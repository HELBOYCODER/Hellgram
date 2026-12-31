import SwiftUI

/// Live Island pieces shared verbatim between the in-app preview (`LiveIslandView`) and the
/// WidgetKit / ActivityKit extension (`HellboyLiveIslandWidget`), so the Lock Screen card and
/// the Persian Dynamic Island use the exact same Hellboy tokens.
public struct HellboyModeBadge: View {
    public let state: HellboyActivityAttributes.ContentState
    public var size: CGFloat

    public init(state: HellboyActivityAttributes.ContentState, size: CGFloat = HellboyTheme.Size.islandBadge) {
        self.state = state
        self.size = size
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(state.tone.color.opacity(0.22))
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .stroke(state.tone.color.opacity(0.45), lineWidth: 1)
            Image(systemName: state.symbolName)
                .font(.system(size: size * 0.44, weight: .bold))
                .foregroundColor(state.tone.color)
        }
        .frame(width: size, height: size)
    }
}

public struct HellboyStatusPill: View {
    public let tone: IslandTone
    public let text: String

    public init(tone: IslandTone, text: String) {
        self.tone = tone
        self.text = text
    }

    public var body: some View {
        HStack(spacing: HellboyTheme.Spacing.xs) {
            Circle()
                .fill(tone.highlight)
                .frame(width: 6, height: 6)
                .shadow(color: tone.color.opacity(0.8), radius: 3)
            Text(text)
                .font(HellboyTheme.Typography.xs.weight(.semibold))
                .foregroundColor(tone.color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, HellboyTheme.Spacing.sm)
        .padding(.vertical, HellboyTheme.Spacing.xs)
        .background(Capsule().fill(tone.color.opacity(0.16)))
        .overlay(Capsule().stroke(tone.color.opacity(0.35), lineWidth: 1))
    }
}

public struct HellboyTimerText: View {
    public let state: HellboyActivityAttributes.ContentState

    public init(state: HellboyActivityAttributes.ContentState) {
        self.state = state
    }

    public var body: some View {
        HStack(spacing: HellboyTheme.Spacing.xs) {
            Image(systemName: "clock")
                .font(.system(size: 11, weight: .semibold))
            Text(state.startedAt, style: .timer)
                .font(HellboyTheme.Typography.timer)
                .monospacedDigit()
        }
        .foregroundColor(state.tone.color)
    }
}
