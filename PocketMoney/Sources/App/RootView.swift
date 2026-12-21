import SwiftUI

enum AppTab: Hashable { case home, inbox, upcoming, ask }

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var tab: AppTab = .home

    var body: some View {
        Group {
            switch store.phase {
            case .connect: ConnectView()
            case .signIn: SignInView()
            case .loading: LoadingView()
            case .onboarding: OnboardingView()
            case .ready: tabs
            }
        }
        .overlay(alignment: .top) { ToastView() }
        .task { if store.phase == .loading || store.phase == .ready { await store.refresh() } }
        .animation(.smooth, value: store.phase)
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            Tab("Home", systemImage: "circle.circle", value: AppTab.home) { HomeView() }
            Tab("Inbox", systemImage: "tray", value: AppTab.inbox) { InboxView() }
                .badge(store.inboxCount)
            Tab("Upcoming", systemImage: "calendar", value: AppTab.upcoming) { UpcomingView() }
            Tab(value: AppTab.ask, role: .search) { AskView() }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .onChange(of: store.deepLink, initial: true) { _, link in
            guard let link else { return }
            switch link {
            case .inbox: tab = .inbox; store.deepLink = nil
            case .home: tab = .home; store.deepLink = nil
            case .add, .topUp: tab = .home   // HomeView opens the sheet
            }
        }
    }
}

struct LoadingView: View {
    var body: some View {
        VStack(spacing: 14) {
            ProgressView().controlSize(.large).tint(Theme.gold)
            Text("Getting your money").font(Theme.serif(17)).foregroundStyle(Theme.soft)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { HaloBackground() }
    }
}

struct ToastView: View {
    @Environment(Store.self) private var store
    var body: some View {
        if let t = store.toast {
            HStack(spacing: 10) {
                Image(systemName: t.failed ? "exclamationmark.circle" : "checkmark.circle").foregroundStyle(t.failed ? Theme.alert : Theme.gold)
                Text(t.text).font(.subheadline).foregroundStyle(Theme.ink).lineLimit(3)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .glassEffect(.regular, in: .capsule)
            .padding(.horizontal, 20).padding(.top, 6)
            .transition(.move(edge: .top).combined(with: .opacity))
            .onTapGesture { withAnimation(.smooth) { store.toast = nil } }
            .task(id: t.id) {
                try? await Task.sleep(for: .seconds(t.failed ? 5 : 3))
                withAnimation(.smooth) { if store.toast?.id == t.id { store.toast = nil } }
            }
        }
    }
}
