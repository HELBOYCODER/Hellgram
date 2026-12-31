import SwiftUI

@main
struct HellboyTVApp: App {
    @StateObject private var store = ChannelStore()
    @StateObject private var island = HellboyLiveIslandController()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(island)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "fa_IR"))
                .preferredColorScheme(.dark)
                .tint(HellboyTheme.accent)
        }
    }
}
