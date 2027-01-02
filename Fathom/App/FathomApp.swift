import SwiftUI
import UserNotifications

@main
struct FathomApp: App {
    @UIApplicationDelegateAdaptor(Deck.self) private var deck
    @Environment(\.scenePhase) private var phase
    @State private var ship = Ship.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(ship)
                .environment(ship.store)
                .environment(ship.captain)
                .preferredColorScheme(.dark)
                .tint(.lamp)
                .onOpenURL { ship.follow($0) }
        }
        .onChange(of: phase) { old, new in
            if new == .active { ship.opened() }
            if new == .background { ship.closed() }
        }
    }
}

/// The few things that still need an app delegate: notification taps and hearing the phone lock.
final class Deck: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        Alerts.setUp(self)
        NotificationCenter.default.addObserver(forName: UIApplication.protectedDataWillBecomeUnavailableNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { Ship.shared.captain.phoneLocked() }
        }
        // Sent the moment the screen locks, even on a phone with no passcode.
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { Ship.shared.captain.phoneLocked() } }
        }, "com.apple.springboard.lockcomplete" as CFString, nil, .deliverImmediately)
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent n: UNNotification) async -> UNNotificationPresentationOptions {
        // While you're looking at the sea, the sea says it. And nothing about lunch during a dive.
        let id = n.request.identifier
        if id.hasPrefix("clash") || id.hasPrefix("again") { return await MainActor.run { Ship.shared.captain.dive?.isUnderway == true ? [] : [.banner, .sound] } }
        // A screen that's stayed on through the dive still makes a sound when it's time to look up.
        if id == "dive-end-here" || id.hasPrefix("dive-mark") { return [.sound] }
        return id.hasPrefix("block") || id == "dive-rest-here" || id == "air-leak" || id == "dive-soon" || id == "trial" ? [.banner, .sound] : []
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive r: UNNotificationResponse) async {
        let id = (r.notification.request.content.userInfo["block"] as? String).flatMap(UUID.init(uuidString:))
        let action = r.actionIdentifier
        if let clash = r.notification.request.content.userInfo["clash"] as? String { return await Ship.shared.sort(clash, action) }
        if let chapter = (r.notification.request.content.userInfo["chapter"] as? String).flatMap(UUID.init(uuidString:)) { return await Ship.shared.remind(chapter, action) }
        if ["air-leak", "dive-soon"].contains(r.notification.request.identifier) { return await Ship.shared.answer(action) }
        await MainActor.run {
            let ship = Ship.shared
            guard let block = ship.store.block(id) else { return }
            switch action {
            case Alerts.diveNow: ship.dive(block)
            case Alerts.dipNow: ship.dive(block, minutes: 5)
            default:
                ship.place = .now
                ship.visited = nil
                ship.store.chosen = block.id
            }
        }
    }
}
