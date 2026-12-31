import SwiftUI

/// Hellboy TV — single unified design-token system.
///
/// Compiled into both the `HellboyTV` app target and the `HellboyLiveIslandExtension`
/// (ActivityKit / Dynamic Island) target so every surface — home header, category chips,
/// channel cards, player overlay, Live Island preview, Tools/STT screen, Lock Screen card and
/// Persian Dynamic Island — reads the same colors, borders, radii, typography, spacing and
/// glow values.
///
/// Source of truth for the numbers: `ios/design/tokens.json` (checked with the replica-design
/// contrast tool; see `ios/design/contrast-report.txt` — 24/24 pairs pass WCAG AA).
public enum HellboyTheme {

    // MARK: - Palette (hex values mirrored from ios/design/tokens.json)

    public enum Palette {
        public static let bg = "#09090B"
        public static let bgElevated = "#110D10"
        public static let surface = "#171316"
        public static let surfaceHigh = "#1F181C"
        public static let border = "#2A1A1D"
        public static let borderStrong = "#3A2226"
        public static let borderInput = "#9F5563"
        public static let text = "#F8FAFC"
        public static let textMuted = "#A1A1AA"
        public static let textDim = "#8B8B96"
        public static let accent = "#E11D48"
        public static let accentDeep = "#C8102E"
        public static let accentText = "#FB7185"
        public static let ember = "#F97316"
        public static let onAccent = "#FFFFFF"
        public static let danger = "#F87171"
        public static let success = "#4ADE80"
        public static let warning = "#FBBF24"
    }

    // MARK: - Color roles

    /// Deep obsidian root canvas (#09090B).
    public static let background = Color(hex: Palette.bg)
    /// Elevated obsidian for tab bars, sheets, island/Lock Screen cards (#110D10).
    public static let backgroundElevated = Color(hex: Palette.bgElevated)
    /// Smoked-glass card surface (#171316).
    public static let surface = Color(hex: Palette.surface)
    /// Raised surface for inputs, secondary chips and logo wells (#1F181C).
    public static let surfaceHigh = Color(hex: Palette.surfaceHigh)
    /// Subtle ember hairline border (#2A1A1D).
    public static let border = Color(hex: Palette.border)
    /// Stronger ember border for pressed/featured cards (#3A2226).
    public static let borderStrong = Color(hex: Palette.borderStrong)
    /// Input boundary that clears 3:1 UI contrast on dark surfaces (#9F5563).
    public static let borderInput = Color(hex: Palette.borderInput)

    /// Crisp off-white primary text (#F8FAFC).
    public static let textPrimary = Color(hex: Palette.text)
    /// Muted slate secondary text (#A1A1AA).
    public static let textSecondary = Color(hex: Palette.textMuted)
    /// Dim meta text that still clears AA (#8B8B96).
    public static let textDim = Color(hex: Palette.textDim)

    /// Signature Hellboy crimson fill (#E11D48).
    public static let accent = Color(hex: Palette.accent)
    /// Deep crimson for gradient ends and pressed fills (#C8102E).
    public static let accentDeep = Color(hex: Palette.accentDeep)
    /// Crimson tuned for small text on dark surfaces (#FB7185, 7.39:1 on bg).
    public static let accentText = Color(hex: Palette.accentText)
    /// Warm ember highlight (#F97316).
    public static let ember = Color(hex: Palette.ember)
    /// Label color on filled crimson (#FFFFFF, 4.70:1 on accent).
    public static let onAccent = Color(hex: Palette.onAccent)

    public static let danger = Color(hex: Palette.danger)
    public static let success = Color(hex: Palette.success)
    public static let warning = Color(hex: Palette.warning)

    // Soft fills & scrims
    public static let accentSoft = accent.opacity(0.16)
    public static let accentBorder = accent.opacity(0.55)
    public static let emberSoft = ember.opacity(0.16)
    public static let scrim = Color(hex: Palette.bg).opacity(0.82)
    public static let playerGlass = Color(hex: Palette.bgElevated).opacity(0.72)
    public static let overlayCard = Color(hex: Palette.bgElevated).opacity(0.90)

    // MARK: - Gradients

    /// Crimson → ember brand gradient (flame mark, active accents).
    public static let brandGradient = LinearGradient(
        colors: [accent, ember],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    /// Crimson → deep crimson gradient (filled buttons, active category pill).
    public static let crimsonGradient = LinearGradient(
        colors: [accent, accentDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    /// Top → bottom ember flame gradient (island compact live dot, glow strokes).
    public static let emberGradient = LinearGradient(
        colors: [ember, accent],
        startPoint: .top,
        endPoint: .bottom
    )
    /// Smoked-glass sheen for raised surfaces.
    public static let surfaceGradient = LinearGradient(
        colors: [surfaceHigh, surface],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Spacing (4pt base scale)

    public enum Spacing {
        public static let xxs: CGFloat = 2
        public static let xs: CGFloat = 4
        public static let sm: CGFloat = 8
        public static let md: CGFloat = 12
        public static let lg: CGFloat = 16
        public static let xl: CGFloat = 24
        public static let xxl: CGFloat = 32
        public static let screenHorizontal: CGFloat = 16
    }

    // MARK: - Corner radii

    public enum Radius {
        public static let xs: CGFloat = 6
        public static let sm: CGFloat = 8
        public static let md: CGFloat = 12
        public static let lg: CGFloat = 16
        public static let xl: CGFloat = 20
        public static let card: CGFloat = 18
        public static let pill: CGFloat = 999
    }

    // MARK: - Typography scale

    public enum Typography {
        public static let xs = Font.system(size: 11, weight: .medium)
        public static let sm = Font.system(size: 12, weight: .medium)
        public static let base = Font.system(size: 14, weight: .regular)
        public static let md = Font.system(size: 15, weight: .semibold)
        public static let lg = Font.system(size: 17, weight: .bold)
        public static let xl = Font.system(size: 20, weight: .heavy)
        public static let display = Font.system(size: 28, weight: .heavy)
        public static let button = Font.system(size: 14, weight: .bold)
        public static let captionBold = Font.system(size: 12, weight: .semibold)
        public static let timer = Font.system(size: 12, weight: .semibold).monospacedDigit()
        public static let mono = Font.system(size: 11, design: .monospaced)
        public static let roundedBadge = Font.system(size: 16, weight: .bold, design: .rounded)
    }

    // MARK: - Control sizes

    public enum Size {
        public static let headerIcon: CGFloat = 42
        public static let headerIconRadius: CGFloat = 14
        public static let chipHeight: CGFloat = 34
        public static let searchHeight: CGFloat = 42
        public static let channelLogo: CGFloat = 52
        public static let playButton: CGFloat = 36
        public static let playerControl: CGFloat = 38
        public static let islandBadge: CGFloat = 38
        public static let islandBadgeCompact: CGFloat = 34
        public static let tabBarIcon: CGFloat = 19
        public static let minTouchTarget: CGFloat = 44
    }

    // MARK: - Glow / shadow

    public enum Glow {
        public static let crimsonRadius: CGFloat = 12
        public static let emberRadius: CGFloat = 10
    }

    public static let cardShadow = Color.black.opacity(0.35)
    public static let cardShadowRadius: CGFloat = 10
    public static let cardShadowY: CGFloat = 5

    // MARK: - Motion

    public enum Motion {
        public static let fast: Double = 0.15
        public static let base: Double = 0.22
        public static let livePulse: Double = 1.1
        public static let animation = Animation.easeInOut(duration: base)
    }
}

// MARK: - Reusable surface & glow modifiers

public struct HellboyCardModifier: ViewModifier {
    public var padding: CGFloat
    public var radius: CGFloat
    public var elevated: Bool
    public var highlighted: Bool

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(elevated ? HellboyTheme.surfaceGradient : LinearGradient(
                        colors: [HellboyTheme.surface, HellboyTheme.surface],
                        startPoint: .top,
                        endPoint: .bottom
                    ))
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(
                        highlighted ? HellboyTheme.accentBorder : HellboyTheme.border,
                        lineWidth: highlighted ? 1.2 : 1
                    )
            )
            .shadow(
                color: highlighted ? HellboyTheme.accent.opacity(0.28) : HellboyTheme.cardShadow,
                radius: highlighted ? HellboyTheme.Glow.crimsonRadius : HellboyTheme.cardShadowRadius,
                x: 0,
                y: highlighted ? 0 : HellboyTheme.cardShadowY
            )
    }
}

public extension View {
    /// Smoked-glass Hellboy card surface used by every card in both the app and the extension.
    func hellboyCard(
        padding: CGFloat = HellboyTheme.Spacing.md + 2,
        radius: CGFloat = HellboyTheme.Radius.card,
        elevated: Bool = false,
        highlighted: Bool = false
    ) -> some View {
        modifier(HellboyCardModifier(padding: padding, radius: radius, elevated: elevated, highlighted: highlighted))
    }

    /// Crimson/ember outer glow for active accents and live badges.
    func hellboyGlow(_ color: Color = HellboyTheme.accent, radius: CGFloat = HellboyTheme.Glow.crimsonRadius) -> some View {
        shadow(color: color.opacity(0.45), radius: radius, x: 0, y: 0)
    }
}
