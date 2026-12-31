import SwiftUI

enum HTheme {
    static let bg = Color(hex: "060A0F")
    static let bgElevated = Color(hex: "0B1218")
    static let surface = Color(hex: "111A23")
    static let surfaceHigh = Color(hex: "182431")
    static let stroke = Color(hex: "223242")
    static let accent = Color(hex: "2AABEE")
    static let accentSoft = Color(hex: "2AABEE", opacity: 0.16)
    static let purple = Color(hex: "7C5CFF")
    static let textPrimary = Color(hex: "F2F7FB")
    static let textSecondary = Color(hex: "8FA3B5")
    static let textDim = Color(hex: "5E7183")
    static let live = Color(hex: "FF3B5C")
    static let ok = Color(hex: "2ED573")
    static let warn = Color(hex: "FFA502")
    static let danger = Color(hex: "FF4757")
}

func L10n(_ key: String, _ fallback: String) -> String {
    Bundle.main.localizedString(forKey: key, value: fallback, table: "Localizable")
}

private let faNumberFormatter: NumberFormatter = {
    let formatter = NumberFormatter()
    formatter.locale = Locale(identifier: "fa_IR")
    formatter.numberStyle = .decimal
    return formatter
}()

extension Int {
    /// Persian digits with thousands separators, e.g. ۲۰۹ or ۱٬۲۳۴.
    var faDigits: String {
        faNumberFormatter.string(from: NSNumber(value: self)) ?? String(self)
    }
}

extension Double {
    /// mm:ss (or h:mm:ss) readout for the player timeline.
    var clockText: String {
        guard isFinite, self >= 0 else { return "0:00" }
        let total = Int(self)
        let seconds = total % 60
        let minutes = (total / 60) % 60
        let hours = total / 3600
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }
}

extension View {
    func hellgramCard(padding: CGFloat = 14, radius: CGFloat = 18) -> some View {
        self
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(HTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(HTheme.stroke, lineWidth: 1)
            )
    }
}

struct SectionTitle: View {
    let title: String
    let subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(HTheme.textPrimary)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(HTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct InfoNote: View {
    let icon: String
    let text: String
    var tint: Color = HTheme.accent

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(tint)
                .padding(.top, 2)
            Text(text)
                .font(.system(size: 12.5))
                .foregroundColor(HTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .hellgramCard(padding: 12, radius: 14)
    }
}

struct PillButtonStyle: ButtonStyle {
    var color: Color = HTheme.accent
    var filled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(filled ? Color.black : color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(filled ? color : color.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(filled ? Color.clear : color.opacity(0.4), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
