import SwiftUI

@main
struct StubsApp: App {
    @State private var store = Store()
    @State private var vault = Vault()

    var body: some Scene {
        WindowGroup {
            LibraryScreen()
                .environment(store)
                .environment(vault)
                .preferredColorScheme(.dark)
                .tint(Color(hex: "#FF5A36"))
        }
    }
}
