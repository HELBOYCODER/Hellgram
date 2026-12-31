import SwiftUI

// MARK: - Persian formatting helpers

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

// MARK: - Hellboy brand mark

/// Gradient flame tile used in section headers — matches the app icon's crimson→ember flame.
struct HellboyMark: View {
    var size: CGFloat = HellboyTheme.Size.headerIcon
    var symbol: String = "flame.fill"

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.33, style: .continuous)
                .fill(HellboyTheme.brandGradient)
            RoundedRectangle(cornerRadius: size * 0.33, style: .continuous)
                .stroke(HellboyTheme.ember.opacity(0.45), lineWidth: 1)
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundColor(HellboyTheme.onAccent)
        }
        .frame(width: size, height: size)
        .hellboyGlow(HellboyTheme.accent, radius: 10)
        .accessibilityHidden(true)
    }
}

/// Pulsing crimson live dot with a soft ember halo.
struct LivePulseDot: View {
    var color: Color = HellboyTheme.accent
    var size: CGFloat = 7
    @State private var pulsing = false

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.30))
                .frame(width: size * 2.4, height: size * 2.4)
                .scaleEffect(pulsing ? 1.15 : 0.75)
                .opacity(pulsing ? 0.2 : 0.8)
            Circle()
                .fill(color)
                .frame(width: size, height: size)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: HellboyTheme.Motion.livePulse).repeatForever(autoreverses: true)) {
                pulsing = true
            }
        }
        .accessibilityHidden(true)
    }
}

struct LiveBadge: View {
    let text: String

    var body: some View {
        HStack(spacing: 5) {
            LivePulseDot(color: HellboyTheme.ember, size: 5)
            Text(text)
                .font(HellboyTheme.Typography.xs.weight(.bold))
                .foregroundColor(HellboyTheme.accentText)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill(HellboyTheme.accent.opacity(0.18)))
        .overlay(Capsule().stroke(HellboyTheme.accentBorder, lineWidth: 1))
    }
}

// MARK: - Shared text components

struct SectionTitle: View {
    let title: String
    let subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: HellboyTheme.Spacing.xxs + 1) {
            Text(title)
                .font(HellboyTheme.Typography.lg)
                .foregroundColor(HellboyTheme.textPrimary)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(HellboyTheme.Typography.sm)
                    .foregroundColor(HellboyTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct InfoNote: View {
    let icon: String
    let text: String
    var tint: Color = HellboyTheme.accentText

    var body: some View {
        HStack(alignment: .top, spacing: HellboyTheme.Spacing.sm + 2) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(tint)
                .padding(.top, 2)
            Text(text)
                .font(.system(size: 12.5))
                .foregroundColor(HellboyTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .hellboyCard(padding: HellboyTheme.Spacing.md, radius: HellboyTheme.Radius.md + 2)
    }
}

// MARK: - Buttons

struct PillButtonStyle: ButtonStyle {
    var color: Color = HellboyTheme.accent
    var filled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(HellboyTheme.Typography.button)
            .foregroundColor(filled ? HellboyTheme.onAccent : color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        filled
                            ? AnyShapeStyle(LinearGradient(
                                colors: [color, color.opacity(0.80)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            : AnyShapeStyle(color.opacity(0.12))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(filled ? Color.clear : color.opacity(0.4), lineWidth: 1)
            )
            .shadow(color: filled ? color.opacity(0.32) : .clear, radius: 8, x: 0, y: 2)
            .opacity(configuration.isPressed ? 0.78 : 1)
    }
}

// MARK: - Official Telegram channel CTA

/// Hellboy-themed «عضویت در کانال رسمی تلگرام» card.
/// Hidden while `AppLinks.officialTelegramChannelURL` is `nil` (no verified channel handle yet).
struct TelegramChannelCTA: View {
    var body: some View {
        if let url = AppLinks.officialTelegramChannelURL {
            Link(destination: url) {
                HStack(spacing: HellboyTheme.Spacing.md) {
                    ZStack {
                        RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                            .fill(HellboyTheme.emberGradient)
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(HellboyTheme.onAccent)
                    }
                    .frame(width: 40, height: 40)
                    .hellboyGlow(HellboyTheme.ember, radius: 8)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n("telegram.cta.title", "عضویت در کانال رسمی تلگرام"))
                            .font(HellboyTheme.Typography.md)
                            .foregroundColor(HellboyTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(L10n("telegram.cta.subtitle", "اطلاع‌رسانی و نسخه‌های تازه در کانال تلگرام Hellboy"))
                            .font(HellboyTheme.Typography.xs)
                            .foregroundColor(HellboyTheme.textSecondary)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(HellboyTheme.ember)
                        .padding(8)
                        .background(Circle().fill(HellboyTheme.emberSoft))
                }
                .hellboyCard(padding: HellboyTheme.Spacing.md, radius: HellboyTheme.Radius.lg, highlighted: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n("telegram.cta.title", "عضویت در کانال رسمی تلگرام"))
        }
    }
}
