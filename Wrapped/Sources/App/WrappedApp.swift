import SwiftUI

@main
struct WrappedApp: App {
    @State private var store = Store()

    var body: some Scene {
        WindowGroup {
            ZStack {
                if store.playing, let r = store.recap {
                    StoryView(recap: r) { withAnimation(.smooth(duration: 0.5)) { store.playing = false } }
                        .transition(.opacity)
                } else {
                    StartView().transition(.opacity)
                }
            }
            .environment(store)
            .animation(.smooth(duration: 0.5), value: store.playing)
            .preferredColorScheme(.dark)
            .persistentSystemOverlays(.hidden)
            .statusBarHidden(store.playing)
        }
    }
}
