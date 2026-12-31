import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case tv
    case island
    case tools

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tv: return L10n("tab.tv", "Hellboy TV")
        case .island: return L10n("tab.island", "لایو آیلند")
        case .tools: return L10n("tab.tools", "ابزارها")
        }
    }

    var icon: String {
        switch self {
        case .tv: return "tv.fill"
        case .island: return "dot.radiowaves.left.and.right"
        case .tools: return "wrench.and.screwdriver.fill"
        }
    }
}

struct RootView: View {
    @State private var tab: AppTab = .tv

    var body: some View {
        ZStack(alignment: .bottom) {
            HTheme.bg.ignoresSafeArea()
            Group {
                switch tab {
                case .tv:
                    HellboyTVView()
                case .island:
                    LiveIslandView()
                case .tools:
                    ToolsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            tabBar
        }
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        tab = item
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 19, weight: .semibold))
                        Text(item.title)
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundColor(tab == item ? HTheme.accent : HTheme.textDim)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .background(
            HTheme.bgElevated
                .overlay(
                    Rectangle()
                        .fill(HTheme.stroke)
                        .frame(height: 1),
                    alignment: .top
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
