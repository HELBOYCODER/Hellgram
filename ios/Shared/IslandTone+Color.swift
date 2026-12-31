import SwiftUI

/// Tone → color mapping for the Live Island, Lock Screen card and Dynamic Island.
/// Every value comes from `HellboyTheme` so the island matches the app and the icon.
public extension IslandTone {
    var color: Color {
        switch self {
        case .live: return HellboyTheme.accent
        case .ok: return HellboyTheme.success
        case .warn: return HellboyTheme.warning
        case .error: return HellboyTheme.danger
        case .progress: return HellboyTheme.ember
        case .idle: return HellboyTheme.textDim
        }
    }

    /// Secondary tone used for the ember highlight on live/progress states.
    var highlight: Color {
        switch self {
        case .live, .progress: return HellboyTheme.ember
        default: return color
        }
    }
}
