import AVFoundation
import Combine
import Foundation

/// Bounded retry policy for HLS playback (HELLGRAM_MASTER_DESIGN.md §2.2.1).
/// 6 attempts, exponential backoff capped at 16s (1, 2, 4, 8, 16, 16s) with ±20% jitter,
/// and the budget resets only after 10 seconds of continuous stable playback.
struct PlaybackRetryPolicy {
    let maxAttempts: Int
    let baseDelayMs: Double
    let capDelayMs: Double
    let stableMs: Double
    private let jitter: (Double) -> Double
    private(set) var attempts: Int = 0

    init(
        maxAttempts: Int = 6,
        baseDelayMs: Double = 1_000,
        capDelayMs: Double = 16_000,
        stableMs: Double = 10_000,
        jitter: @escaping (Double) -> Double = { exp in
            exp * 0.2 * (Double.random(in: 0...1) * 2 - 1)
        }
    ) {
        self.maxAttempts = maxAttempts
        self.baseDelayMs = baseDelayMs
        self.capDelayMs = capDelayMs
        self.stableMs = stableMs
        self.jitter = jitter
    }

    /// Delay in seconds for the next attempt, or `nil` when the budget is exhausted.
    mutating func nextDelaySeconds() -> Double? {
        guard attempts < maxAttempts else { return nil }
        let exp = min(baseDelayMs * pow(2, Double(attempts)), capDelayMs)
        attempts += 1
        return max(exp + jitter(exp), 250) / 1_000
    }

    mutating func resetAfterStablePlayback() {
        attempts = 0
    }
}

/// AVPlayer wrapper with bounded reconnect/backoff.
/// Main-thread confined: SwiftUI calls it on the main thread and every observer hops to main.
final class PlayerViewModel: ObservableObject {
    enum Phase: Equatable {
        case idle
        case loading
        case playing
        case buffering
        case paused
        case ended
        case reconnecting(attempt: Int, max: Int)
        case failed(String)
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var isMuted = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var isLive: Bool = true
    @Published private(set) var channelName: String = ""

    let player = AVPlayer()
    private(set) var channel: HelboyChannel?

    private var candidateURLs: [URL] = []
    private var urlIndex = 0
    private var retryPolicy = PlaybackRetryPolicy()
    private var retryWork: DispatchWorkItem?
    private var itemStatusObservation: NSKeyValueObservation?
    private var timeControlObservation: NSKeyValueObservation?
    private var timeObserver: Any?
    private var itemObservers: [NSObjectProtocol] = []
    private var playingSince: Date?
    private var audioConfigured = false

    init() {
        player.automaticallyWaitsToMinimizeStalling = true
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            self?.tick(time)
        }
        timeControlObservation = player.observe(\.timeControlStatus, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async { self?.timeControlChanged() }
        }
    }

    deinit {
        retryWork?.cancel()
        if let observer = timeObserver {
            player.removeTimeObserver(observer)
        }
        itemStatusObservation?.invalidate()
        for observer in itemObservers {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - Public actions

    func load(_ channel: HelboyChannel) {
        self.channel = channel
        self.channelName = channel.name
        let urls = channel.playableURLs
        guard let first = urls.first else {
            candidateURLs = []
            phase = .failed(L10n("player.error.noStream", "این کانال آدرس پخش معتبری ندارد."))
            return
        }
        candidateURLs = urls
        urlIndex = 0
        retryPolicy = PlaybackRetryPolicy()
        self.duration = 0
        self.currentTime = 0
        self.isLive = true
        configureAudioSessionIfNeeded()
        startPlayback(url: first)
    }

    func retry() {
        guard !candidateURLs.isEmpty else { return }
        retryPolicy = PlaybackRetryPolicy()
        startPlayback(url: candidateURLs[urlIndex])
    }

    func togglePlayPause() {
        switch phase {
        case .playing, .buffering, .reconnecting:
            retryWork?.cancel()
            retryWork = nil
            player.pause()
            phase = .paused
        case .paused, .ended:
            if let item = player.currentItem, item.status == .failed {
                retry()
                return
            }
            if phase == .ended {
                player.seek(to: .zero)
            }
            player.play()
            phase = .loading
        case .failed:
            retry()
        case .idle, .loading:
            break
        }
    }

    func toggleMute() {
        isMuted.toggle()
        player.isMuted = isMuted
    }

    func seek(to seconds: Double) {
        let clamped = min(max(seconds, 0), max(duration, 0))
        player.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
        currentTime = clamped
    }

    func stop() {
        retryWork?.cancel()
        retryWork = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        removeItemObservers()
        phase = .idle
        currentTime = 0
        duration = 0
        playingSince = nil
    }

    // MARK: - Playback pipeline

    private func startPlayback(url: URL) {
        retryWork?.cancel()
        retryWork = nil
        removeItemObservers()
        playingSince = nil

        let item = AVPlayerItem(url: url)
        item.preferredForwardBufferDuration = 4

        itemStatusObservation = item.observe(\.status, options: [.new, .initial]) { [weak self] item, _ in
            DispatchQueue.main.async { self?.itemStatusChanged(item) }
        }

        itemObservers.append(NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] note in
            let error = note.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error
            self?.handleFailure(error?.localizedDescription ?? L10n("player.error.stopped", "پخش قطع شد."))
        })

        itemObservers.append(NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.playingSince = nil
            self?.phase = .ended
        })

        itemObservers.append(NotificationCenter.default.addObserver(
            forName: .AVPlayerItemPlaybackStalled,
            object: item,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            if self.phase == .playing {
                self.phase = .buffering
            }
        })

        phase = .loading
        player.replaceCurrentItem(with: item)
        player.play()
    }

    private func itemStatusChanged(_ item: AVPlayerItem) {
        switch item.status {
        case .readyToPlay:
            if phase == .loading || phase == .buffering {
                phase = .playing
            }
        case .failed:
            handleFailure(item.error?.localizedDescription ?? L10n("player.error.unknown", "خطای نامشخص در پخش."))
        case .unknown:
            break
        @unknown default:
            break
        }
    }

    private func timeControlChanged() {
        switch player.timeControlStatus {
        case .playing:
            switch phase {
            case .paused, .ended, .failed, .reconnecting:
                break
            default:
                phase = .playing
            }
        case .waitingToPlayAtSpecifiedRate:
            switch phase {
            case .paused, .ended, .failed, .reconnecting:
                break
            default:
                phase = .buffering
            }
        case .paused:
            break
        @unknown default:
            break
        }
    }

    private func handleFailure(_ message: String) {
        guard !candidateURLs.isEmpty else {
            phase = .failed(message)
            return
        }
        retryWork?.cancel()
        playingSince = nil

        // Try the next stream (if any) before spending the next retry attempt.
        if candidateURLs.count > 1 {
            urlIndex = (urlIndex + 1) % candidateURLs.count
        }

        guard let delay = retryPolicy.nextDelaySeconds() else {
            player.pause()
            phase = .failed(message)
            return
        }

        phase = .reconnecting(attempt: retryPolicy.attempts, max: retryPolicy.maxAttempts)
        let url = candidateURLs[urlIndex]
        let work = DispatchWorkItem { [weak self] in
            self?.startPlayback(url: url)
        }
        retryWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func tick(_ time: CMTime) {
        let seconds = time.seconds
        if seconds.isFinite && seconds >= 0 {
            currentTime = seconds
        }
        if let item = player.currentItem {
            let itemDuration = item.duration.seconds
            if itemDuration.isFinite && itemDuration > 0 {
                duration = itemDuration
                isLive = false
            } else if duration == 0 {
                isLive = true
            }
        }
        if phase == .playing {
            if playingSince == nil {
                playingSince = Date()
            }
            if let since = playingSince,
               Date().timeIntervalSince(since) >= retryPolicy.stableMs / 1_000,
               retryPolicy.attempts != 0 {
                retryPolicy.resetAfterStablePlayback()
            }
        } else {
            playingSince = nil
        }
    }

    private func removeItemObservers() {
        itemStatusObservation?.invalidate()
        itemStatusObservation = nil
        for observer in itemObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        itemObservers.removeAll()
    }

    private func configureAudioSessionIfNeeded() {
        guard !audioConfigured else { return }
        audioConfigured = true
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .moviePlayback, options: [])
            try session.setActive(true)
        } catch {
            // Non-fatal: video still plays, only background audio is unavailable.
        }
    }
}
