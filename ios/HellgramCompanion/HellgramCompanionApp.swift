import SwiftUI

@main
struct HellgramCompanionApp: App {
    @StateObject private var store = ChannelStore()
    @StateObject private var island = LiveIslandController()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(island)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "fa_IR"))
                .preferredColorScheme(.dark)
                .tint(HTheme.accent)
        }
    }
}
