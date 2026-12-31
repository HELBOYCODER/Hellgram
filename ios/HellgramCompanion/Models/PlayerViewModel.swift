import AVFoundation
import Combine
import Foundation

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

    private var currentURL: URL?
    private var failures = 0
    private let maxAttempts = 5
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
        guard let url = channel.playableURL else {
            self.channel = channel
            self.channelName = channel.name
            phase = .failed("این کانال آدرس پخش معتبری ندارد.")
            return
        }
        self.channel = channel
        self.channelName = channel.name
        self.currentURL = url
        self.failures = 0
        self.duration = 0
        self.currentTime = 0
        self.isLive = true
        configureAudioSessionIfNeeded()
        startPlayback(url: url)
    }

    func retry() {
        guard let url = currentURL else { return }
        failures = 0
        startPlayback(url: url)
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
            self?.handleFailure(error?.localizedDescription ?? "پخش قطع شد.")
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
            handleFailure(item.error?.localizedDescription ?? "خطای نامشخص در پخش.")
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

    /// Capped exponential backoff: 1s, 2s, 4s, 8s, 16s, then a terminal error with a Retry button.
    /// The failure counter only resets after 10 seconds of stable playback so a flapping stream
    /// cannot reconnect forever.
    private func handleFailure(_ message: String) {
        guard let url = currentURL else {
            phase = .failed(message)
            return
        }
        retryWork?.cancel()
        playingSince = nil
        failures += 1
        if failures > maxAttempts {
            player.pause()
            phase = .failed(message)
            return
        }
        let delay = min(pow(2.0, Double(failures - 1)), 16.0)
        phase = .reconnecting(attempt: failures, max: maxAttempts)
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
            if let since = playingSince, Date().timeIntervalSince(since) >= 10, failures != 0 {
                failures = 0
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
