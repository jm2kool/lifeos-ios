import SwiftUI

@main
struct TabApp: App {
    @State private var store = Store()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .onChange(of: scenePhase) { _, p in
                    if p == .active { Task { await store.refresh() } }
                }
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var tab = ProcessInfo.processInfo.environment["TAB_SCREEN"] ?? "home"

    var body: some View {
        Group {
            switch store.phase {
            case .connect: ConnectView()
            case .signIn: SignInView()
            case .ready:
                TabView(selection: $tab) {
                    SwiftUI.Tab("Tab", systemImage: "chart.pie.fill", value: "home") { HomeScreen() }
                    SwiftUI.Tab("Chats", systemImage: "bubble.left.and.bubble.right.fill", value: "chats") { ChatsScreen() }
                    SwiftUI.Tab("Receipt", systemImage: "receipt.fill", value: "receipt") { ReceiptScreen() }
                }
                .tabBarMinimizeBehavior(.onScrollDown)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .overlay(alignment: .top) {
            if let t = store.toast {
                Label(t, systemImage: store.toastFailed ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .glassEffect(.regular, in: .capsule)
                    .padding(.horizontal, 20).padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onTapGesture { withAnimation(.smooth) { store.toast = nil } }
            }
        }
    }
}
