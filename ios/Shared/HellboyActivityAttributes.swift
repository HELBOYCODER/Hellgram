import ActivityKit
import Foundation

/// The three things the Persian Live Island can show while the app is running.
public enum IslandMode: String, Codable, Hashable, CaseIterable {
    case hellboyTV = "tv"
    case tunnel = "tunnel"
    case stt = "stt"

    public var persianName: String {
        switch self {
        case .hellboyTV:
            return L10n("mode.tv", "Hellboy TV")
        case .tunnel:
            return L10n("mode.tunnel", "وضعیت اتصال")
        case .stt:
            return L10n("mode.stt", "تبدیل ویس")
        }
    }

    public var defaultSymbol: String {
        switch self {
        case .hellboyTV: return "tv.fill"
        case .tunnel: return "bolt.horizontal.circle.fill"
        case .stt: return "waveform"
        }
    }
}

/// Semantic colour of a status badge, kept as a plain string so the extension and app agree.
public enum IslandTone: String, Codable, Hashable, CaseIterable {
    case live
    case ok
    case warn
    case error
    case progress
    case idle

    public var persianName: String {
        switch self {
        case .live: return L10n("tone.live", "زنده")
        case .ok: return L10n("tone.ok", "موفق")
        case .warn: return L10n("tone.warn", "هشدار")
        case .error: return L10n("tone.error", "خطا")
        case .progress: return L10n("tone.progress", "در حال انجام")
        case .idle: return L10n("tone.idle", "بی‌کار")
        }
    }
}

/// Shared ActivityKit attributes. This file is compiled into both the app target and the
/// Widget/ActivityKit extension target. Keeping all state inside `ContentState` means no App
/// Group entitlement is needed (which keeps free-account sideloading simpler).
public struct HellboyActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var mode: IslandMode
        public var title: String
        public var subtitle: String
        public var status: String
        public var compactText: String
        public var tone: IslandTone
        public var symbolName: String
        public var startedAt: Date
        public var showsTimer: Bool
        public var progress: Double?

        public init(
            mode: IslandMode,
            title: String,
            subtitle: String,
            status: String,
            compactText: String,
            tone: IslandTone,
            symbolName: String,
            startedAt: Date,
            showsTimer: Bool = false,
            progress: Double? = nil
        ) {
            self.mode = mode
            self.title = title
            self.subtitle = subtitle
            self.status = status
            self.compactText = compactText
            self.tone = tone
            self.symbolName = symbolName
            self.startedAt = startedAt
            self.showsTimer = showsTimer
            self.progress = progress
        }
    }

    public var sessionStartedAt: Date

    public init(sessionStartedAt: Date = Date()) {
        self.sessionStartedAt = sessionStartedAt
    }
}
