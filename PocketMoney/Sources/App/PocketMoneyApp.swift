import SwiftUI

@main
struct PocketMoneyApp: App {
    @State private var store = Store()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Theme.gold)
                .onOpenURL { url in store.deepLink = DeepLink(url) }
                .onChange(of: scenePhase) { _, p in
                    if p == .active, store.phase == .ready || store.phase == .loading { Task { await store.refresh() } }
                }
        }
    }
}
