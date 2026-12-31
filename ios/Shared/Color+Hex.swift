import Foundation
import SwiftUI

public extension Color {
    /// Creates a color from a hex string such as "E11D48" or "#E11D48" (3, 6 or 8 digits).
    /// Invalid input falls back to the Hellboy obsidian surface instead of an unrelated blue.
    init(hex: String, opacity: Double = 1.0) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        var r: Double = 0.035
        var g: Double = 0.035
        var b: Double = 0.043
        var a: Double = opacity

        switch cleaned.count {
        case 3:
            r = Double((value >> 8) & 0xF) / 15.0
            g = Double((value >> 4) & 0xF) / 15.0
            b = Double(value & 0xF) / 15.0
        case 6:
            r = Double((value >> 16) & 0xFF) / 255.0
            g = Double((value >> 8) & 0xFF) / 255.0
            b = Double(value & 0xFF) / 255.0
        case 8:
            r = Double((value >> 24) & 0xFF) / 255.0
            g = Double((value >> 16) & 0xFF) / 255.0
            b = Double((value >> 8) & 0xFF) / 255.0
            a = Double(value & 0xFF) / 255.0 * opacity
        default:
            break
        }

        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
