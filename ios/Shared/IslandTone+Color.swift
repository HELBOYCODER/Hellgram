import SwiftUI

public extension IslandTone {
    var color: Color {
        switch self {
        case .live: return Color(hex: "FF3B5C")
        case .ok: return Color(hex: "2ED573")
        case .warn: return Color(hex: "FFA502")
        case .error: return Color(hex: "FF4757")
        case .progress: return Color(hex: "2AABEE")
        case .idle: return Color(hex: "8FA3B5")
        }
    }
}
