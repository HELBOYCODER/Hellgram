import ActivityKit
import Combine
import Foundation

/// Starts, updates and ends the local ActivityKit Live Activity that drives the
/// Persian Dynamic Island / Lock Screen views in `HellboyLiveIslandExtension`.
@MainActor
final class HellboyLiveIslandController: ObservableObject {
    @Published var mode: IslandMode = .hellboyTV
    @Published var title: String = "Hellboy TV"
    @Published var subtitle: String = L10n("island.default.subtitle", "پخش زندهٔ کانال")
    @Published var status: String = L10n("island.default.status", "در حال پخش زنده")
    @Published var compactText: String = L10n("island.default.compact", "زنده")
    @Published var tone: IslandTone = .live
    @Published var showsTimer: Bool = true

    @Published private(set) var activeActivityID: String?
    @Published private(set) var isEnabled: Bool = ActivityAuthorizationInfo().areActivitiesEnabled
    @Published var lastError: String?
    @Published private(set) var lastUpdated: Date?

    private var activity: Activity<HellboyActivityAttributes>?
    private var lastPushedState: HellboyActivityAttributes.ContentState?
    private var lastPushAt: Date = .distantPast
    private let minimumPushInterval: TimeInterval = 1.0

    init() {
        reattach()
    }

    var isActive: Bool {
        activity != nil
    }

    func refreshAuthorization() {
        isEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    /// Re-attach to an Activity that survived an app relaunch so the controls stay accurate.
    func reattach() {
        guard let existing = Activity<HellboyActivityAttributes>.activities.first else { return }
        activity = existing
        activeActivityID = existing.id
        let state = existing.content.state
        mode = state.mode
        title = state.title
        subtitle = state.subtitle
        status = state.status
        compactText = state.compactText
        tone = state.tone
        showsTimer = state.showsTimer
        lastPushedState = state
    }

    func applyPreset(_ newMode: IslandMode) {
        mode = newMode
        switch newMode {
        case .hellboyTV:
            title = "Hellboy TV"
            subtitle = L10n("island.default.subtitle", "پخش زندهٔ کانال")
            status = L10n("island.default.status", "در حال پخش زنده")
            compactText = L10n("island.default.compact", "زنده")
            tone = .live
            showsTimer = true
        case .tunnel:
            title = L10n("island.tunnel.title", "وضعیت اتصال")
            subtitle = L10n("island.tunnel.subtitle", "تونل Hellboy")
            status = L10n("island.tunnel.status", "متصل")
            compactText = L10n("island.tunnel.compact", "اتصال")
            tone = .ok
            showsTimer = true
        case .stt:
            title = L10n("island.stt.title", "تبدیل ویس")
            subtitle = L10n("island.stt.subtitle", "فارسی به متن")
            status = L10n("island.stt.status", "در حال پردازش صدا")
            compactText = L10n("island.stt.compact", "ویس")
            tone = .progress
            showsTimer = false
        }
    }

    /// Called from the TV player: shows the playing channel in the island, starting one if needed.
    func presentTV(channelName: String) {
        mode = .hellboyTV
        title = channelName
        subtitle = "Hellboy TV"
        status = L10n("island.default.status", "در حال پخش زنده")
        compactText = L10n("island.default.compact", "زنده")
        tone = .live
        showsTimer = true
        if activity != nil {
            pushUpdate()
        } else {
            start()
        }
    }

    func start() {
        refreshAuthorization()
        guard isEnabled else {
            lastError = L10n(
                "island.error.disabled",
                "لایو اکتیویتی روی این دستگاه غیرفعال است (تنظیمات › Hellboy TV › Live Activities)."
            )
            return
        }
        lastError = nil
        if activity != nil {
            pushUpdate()
            return
        }
        let attributes = HellboyActivityAttributes(sessionStartedAt: Date())
        let state = makeState(startedAt: Date())
        do {
            let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(15 * 60))
            let requested = try Activity.request(attributes: attributes, content: content, pushType: nil)
            activity = requested
            activeActivityID = requested.id
            lastPushedState = state
            lastPushAt = Date()
            lastUpdated = Date()
        } catch {
            lastError = String(
                format: L10n("island.error.request", "ساخت لایو آیلند ناموفق بود: %@"),
                error.localizedDescription
            )
        }
    }

    func update() {
        lastError = nil
        pushUpdate()
    }

    func end() {
        guard let current = activity else { return }
        lastError = nil
        Task {
            await current.end(nil, dismissalPolicy: .immediate)
            self.activity = nil
            self.activeActivityID = nil
            self.lastPushedState = nil
            self.lastUpdated = Date()
        }
    }

    // MARK: - Private

    private func makeState(startedAt: Date) -> HellboyActivityAttributes.ContentState {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanSubtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanStatus = status.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCompact = compactText.trimmingCharacters(in: .whitespacesAndNewlines)
        return HellboyActivityAttributes.ContentState(
            mode: mode,
            title: cleanTitle.isEmpty ? mode.persianName : cleanTitle,
            subtitle: cleanSubtitle.isEmpty ? "Hellboy TV" : cleanSubtitle,
            status: cleanStatus.isEmpty ? tone.persianName : cleanStatus,
            compactText: cleanCompact.isEmpty ? String(mode.persianName.prefix(5)) : String(cleanCompact.prefix(8)),
            tone: tone,
            symbolName: mode.defaultSymbol,
            startedAt: startedAt,
            showsTimer: showsTimer,
            progress: nil
        )
    }

    /// Updates the Live Activity only when the state changed, at most once per second
    /// (ActivityKit rate discipline from HELLGRAM_MASTER_DESIGN.md §3.2.1).
    private func pushUpdate() {
        guard let current = activity else { return }
        let state = makeState(startedAt: current.content.state.startedAt)
        let now = Date()
        if state == lastPushedState && now.timeIntervalSince(lastPushAt) < minimumPushInterval {
            return
        }
        let content = ActivityContent(state: state, staleDate: now.addingTimeInterval(15 * 60))
        Task {
            await current.update(content)
            self.lastPushedState = state
            self.lastPushAt = Date()
            self.lastUpdated = Date()
        }
    }
}
