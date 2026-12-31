import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case tv
    case island
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tv: return L10n("tab.tv", "Hellboy TV")
        case .island: return L10n("tab.island", "لایو آیلند")
        case .about: return L10n("tab.about", "درباره")
        }
    }

    var icon: String {
        switch self {
        case .tv: return "tv.fill"
        case .island: return "dot.radiowaves.left.and.right"
        case .about: return "info.circle.fill"
        }
    }
}

struct RootView: View {
    @State private var tab: AppTab = .tv

    var body: some View {
        ZStack(alignment: .bottom) {
            HellboyTheme.background.ignoresSafeArea()
            Group {
                switch tab {
                case .tv:
                    HellboyTVView()
                case .island:
                    LiveIslandView()
                case .about:
                    AboutView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            tabBar
        }
        .onOpenURL { url in
            // Validate the deep link before routing: only hellboytv://island is accepted.
            guard url.scheme?.lowercased() == "hellboytv", url.host?.lowercased() == "island" else { return }
            withAnimation(HellboyTheme.Motion.animation) {
                tab = .island
            }
        }
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { item in
                let active = tab == item
                Button {
                    withAnimation(.easeInOut(duration: HellboyTheme.Motion.fast)) {
                        tab = item
                    }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if active {
                                Capsule()
                                    .fill(HellboyTheme.accentSoft)
                                    .frame(width: 44, height: 26)
                            }
                            Image(systemName: item.icon)
                                .font(.system(size: HellboyTheme.Size.tabBarIcon, weight: active ? .bold : .semibold))
                                .foregroundColor(active ? HellboyTheme.accentText : HellboyTheme.textDim)
                        }
                        .frame(height: 26)
                        Text(item.title)
                            .font(.system(size: 11, weight: active ? .bold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundColor(active ? HellboyTheme.accentText : HellboyTheme.textDim)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 9)
                    .padding(.bottom, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(active ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, 8)
        .background(
            HellboyTheme.backgroundElevated
                .overlay(
                    Rectangle()
                        .fill(HellboyTheme.border)
                        .frame(height: 1),
                    alignment: .top
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
