import ActivityKit
import Combine
import Foundation

/// Starts, updates and ends the local ActivityKit Live Activity that drives the
/// Persian Dynamic Island / Lock Screen views in `HellgramLiveIslandExtension`.
@MainActor
final class LiveIslandController: ObservableObject {
    @Published var mode: IslandMode = .hellboyTV
    @Published var title: String = "Hellboy TV"
    @Published var subtitle: String = "پخش زندهٔ کانال"
    @Published var status: String = "در حال پخش زنده"
    @Published var compactText: String = "زنده"
    @Published var tone: IslandTone = .live
    @Published var showsTimer: Bool = true

    @Published private(set) var activeActivityID: String?
    @Published private(set) var isEnabled: Bool = ActivityAuthorizationInfo().areActivitiesEnabled
    @Published var lastError: String?
    @Published private(set) var lastUpdated: Date?

    private var activity: Activity<HellgramActivityAttributes>?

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
        guard let existing = Activity<HellgramActivityAttributes>.activities.first else { return }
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
    }

    func applyPreset(_ newMode: IslandMode) {
        mode = newMode
        switch newMode {
        case .hellboyTV:
            title = "Hellboy TV"
            subtitle = "پخش زندهٔ کانال"
            status = "در حال پخش زنده"
            compactText = "زنده"
            tone = .live
            showsTimer = true
        case .tunnel:
            title = "وضعیت اتصال"
            subtitle = "تونل Hellgram"
            status = "متصل"
            compactText = "اتصال"
            tone = .ok
            showsTimer = true
        case .stt:
            title = "تبدیل ویس"
            subtitle = "فارسی به متن"
            status = "در حال پردازش صدا"
            compactText = "ویس"
            tone = .progress
            showsTimer = false
        }
    }

    /// Called from the TV player: shows the playing channel in the island, starting one if needed.
    func presentTV(channelName: String) {
        mode = .hellboyTV
        title = channelName
        subtitle = "Hellboy TV"
        status = "در حال پخش زنده"
        compactText = "زنده"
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
            lastError = "لایو اکتیویتی روی این دستگاه غیرفعال است (تنظیمات ← هلگرام ← Live Activities)."
            return
        }
        lastError = nil
        if activity != nil {
            pushUpdate()
            return
        }
        let attributes = HellgramActivityAttributes(sessionStartedAt: Date())
        let state = makeState(startedAt: Date())
        do {
            let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(15 * 60))
            let requested = try Activity.request(attributes: attributes, content: content, pushType: nil)
            activity = requested
            activeActivityID = requested.id
            lastUpdated = Date()
        } catch {
            lastError = "ساخت لایو آیلند ناموفق بود: \(error.localizedDescription)"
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
            self.lastUpdated = Date()
        }
    }

    // MARK: - Private

    private func makeState(startedAt: Date) -> HellgramActivityAttributes.ContentState {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanSubtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanStatus = status.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCompact = compactText.trimmingCharacters(in: .whitespacesAndNewlines)
        return HellgramActivityAttributes.ContentState(
            mode: mode,
            title: cleanTitle.isEmpty ? mode.persianName : cleanTitle,
            subtitle: cleanSubtitle.isEmpty ? "Hellgram" : cleanSubtitle,
            status: cleanStatus.isEmpty ? tone.persianName : cleanStatus,
            compactText: cleanCompact.isEmpty ? String(mode.persianName.prefix(5)) : String(cleanCompact.prefix(8)),
            tone: tone,
            symbolName: mode.defaultSymbol,
            startedAt: startedAt,
            showsTimer: showsTimer,
            progress: nil
        )
    }

    private func pushUpdate() {
        guard let current = activity else { return }
        let state = makeState(startedAt: current.content.state.startedAt)
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(15 * 60))
        Task {
            await current.update(content)
            self.lastUpdated = Date()
        }
    }
}
