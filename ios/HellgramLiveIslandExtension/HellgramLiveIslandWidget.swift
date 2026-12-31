import ActivityKit
import SwiftUI
import WidgetKit

/// Persian RTL Live Activity / Dynamic Island for Hellgram Companion.
/// Layout note: the app forces `rightToLeft` on every region so leading/trailing are mirrored
/// in Persian, while the system keeps the physical cutout layout.
struct HellgramLiveIslandWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HellgramActivityAttributes.self) { context in
            LockScreenIslandView(state: context.state)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "fa_IR"))
                .activityBackgroundTint(Color(hex: "0B1218"))
                .activitySystemActionForegroundColor(Color(hex: "F2F7FB"))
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
            .widgetURL(URL(string: "hellgram://island"))
        }
    }
}

// MARK: - Shared pieces

private let islandBackground = Color(hex: "0B1218")
private let islandText = Color(hex: "F2F7FB")
private let islandSecondary = Color(hex: "8FA3B5")

struct ModeIconBadge: View {
    let state: HellgramActivityAttributes.ContentState
    var size: CGFloat = 38

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(state.tone.color.opacity(0.22))
            Image(systemName: state.symbolName)
                .font(.system(size: size * 0.44, weight: .bold))
                .foregroundColor(state.tone.color)
        }
        .frame(width: size, height: size)
    }
}

struct IslandStatusPill: View {
    let tone: IslandTone
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(tone.color)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(tone.color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(tone.color.opacity(0.16)))
    }
}

struct IslandTimerText: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "clock")
                .font(.system(size: 11, weight: .semibold))
            Text(state.startedAt, style: .timer)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .monospacedDigit()
        }
        .foregroundColor(state.tone.color)
    }
}

// MARK: - Lock Screen / StandBy banner

struct LockScreenIslandView: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ModeIconBadge(state: state, size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(islandText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(state.subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(islandSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 6)
                IslandStatusPill(tone: state.tone, text: state.status)
            }
            if state.showsTimer || state.progress != nil {
                HStack(spacing: 10) {
                    if state.showsTimer {
                        IslandTimerText(state: state)
                    }
                    if let progress = state.progress {
                        ProgressView(value: min(max(progress, 0), 1))
                            .progressViewStyle(.linear)
                            .tint(state.tone.color)
                    }
                }
            }
        }
        .padding(14)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "fa_IR"))
    }
}

// MARK: - Dynamic Island expanded regions

struct ExpandedLeadingView: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        ModeIconBadge(state: state, size: 34)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ExpandedTrailingView: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        IslandStatusPill(tone: state.tone, text: state.status)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ExpandedCenterView: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        Text(state.compactText)
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(islandText)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ExpandedBottomView: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(state.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(islandText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if state.showsTimer {
                    IslandTimerText(state: state)
                }
            }
            Text(state.subtitle)
                .font(.system(size: 12))
                .foregroundColor(islandSecondary)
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

struct CompactLeadingView: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        Image(systemName: state.symbolName)
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(state.tone.color)
    }
}

struct CompactTrailingView: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        Text(state.compactText)
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(state.tone.color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: 44)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

struct MinimalIslandView: View {
    let state: HellgramActivityAttributes.ContentState

    var body: some View {
        Image(systemName: state.symbolName)
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(state.tone.color)
    }
}
