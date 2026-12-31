import ActivityKit
import SwiftUI
import WidgetKit

/// Persian RTL Live Activity / Dynamic Island for Hellboy TV.
/// Every color, radius, font and spacing value comes from the shared `HellboyTheme` tokens so
/// the Lock Screen card and the Dynamic Island match the app and the app icon exactly.
/// Layout note: the view forces `rightToLeft` on every region so leading/trailing are mirrored
/// in Persian, while the system keeps the physical cutout layout.
struct HellboyLiveIslandWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HellboyActivityAttributes.self) { context in
            LockScreenIslandView(state: context.state)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "fa_IR"))
                .activityBackgroundTint(HellboyTheme.backgroundElevated)
                .activitySystemActionForegroundColor(HellboyTheme.textPrimary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    ExpandedLeadingView(state: context.state)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ExpandedTrailingView(state: context.state)
                }
                DynamicIslandExpandedRegion(.center) {
                    ExpandedCenterView(state: context.state)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ExpandedBottomView(state: context.state)
                }
            } compactLeading: {
                CompactLeadingView(state: context.state)
            } compactTrailing: {
                CompactTrailingView(state: context.state)
            } minimal: {
                MinimalIslandView(state: context.state)
            }
            .keylineTint(context.state.tone.color)
            .widgetURL(URL(string: "hellboytv://island"))
        }
    }
}

// MARK: - Lock Screen / StandBy banner

struct LockScreenIslandView: View {
    let state: HellboyActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: HellboyTheme.Spacing.sm + 2) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(HellboyTheme.ember)
                Text(L10n("app.name", "Hellgram"))
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(HellboyTheme.accentText)
                Spacer(minLength: 4)
                HellboyStatusPill(tone: state.tone, text: state.status)
            }
            HStack(spacing: HellboyTheme.Spacing.sm + 2) {
                HellboyModeBadge(state: state, size: HellboyTheme.Size.islandBadge)
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.title)
                        .font(HellboyTheme.Typography.md)
                        .foregroundColor(HellboyTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(state.subtitle)
                        .font(HellboyTheme.Typography.sm)
                        .foregroundColor(HellboyTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 6)
            }
            if state.showsTimer || state.progress != nil {
                HStack(spacing: HellboyTheme.Spacing.md) {
                    if state.showsTimer {
                        HellboyTimerText(state: state)
                    }
                    if let progress = state.progress {
                        ProgressView(value: min(max(progress, 0), 1))
                            .progressViewStyle(.linear)
                            .tint(state.tone.color)
                    }
                }
            }
        }
        .padding(HellboyTheme.Spacing.lg - 2)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "fa_IR"))
    }
}

// MARK: - Dynamic Island expanded regions

struct ExpandedLeadingView: View {
    let state: HellboyActivityAttributes.ContentState

    var body: some View {
        HellboyModeBadge(state: state, size: HellboyTheme.Size.islandBadgeCompact)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ExpandedTrailingView: View {
    let state: HellboyActivityAttributes.ContentState

    var body: some View {
        HellboyStatusPill(tone: state.tone, text: state.status)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ExpandedCenterView: View {
    let state: HellboyActivityAttributes.ContentState

    var body: some View {
        Text(state.compactText)
            .font(.system(size: 12, weight: .heavy))
            .foregroundColor(HellboyTheme.accentText)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ExpandedBottomView: View {
    let state: HellboyActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: HellboyTheme.Spacing.sm) {
                Text(state.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(HellboyTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if state.showsTimer {
                    HellboyTimerText(state: state)
                }
            }
            Text(state.subtitle)
                .font(HellboyTheme.Typography.sm)
                .foregroundColor(HellboyTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if let progress = state.progress {
                ProgressView(value: min(max(progress, 0), 1))
                    .progressViewStyle(.linear)
                    .tint(state.tone.color)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "fa_IR"))
    }
}

// MARK: - Compact and minimal presentations

/// Compact leading: mode symbol + live/status dot in the Hellboy tone colors.
struct CompactLeadingView: View {
    let state: HellboyActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: state.symbolName)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(state.tone.color)
            Circle()
                .fill(state.tone.highlight)
                .frame(width: 5, height: 5)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

/// Compact trailing: short channel/status badge (e.g. «زنده», «اتصال»).
struct CompactTrailingView: View {
    let state: HellboyActivityAttributes.ContentState

    var body: some View {
        Text(state.compactText)
            .font(.system(size: 12, weight: .heavy))
            .foregroundColor(state.tone.color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: 44)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

struct MinimalIslandView: View {
    let state: HellboyActivityAttributes.ContentState

    var body: some View {
        Image(systemName: state.symbolName)
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(state.tone.color)
    }
}
