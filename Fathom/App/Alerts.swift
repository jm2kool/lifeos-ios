import UserNotifications

/// Local notifications only. Nothing here needs a server or a paid account.
@MainActor
enum Alerts {
    private static var center: UNUserNotificationCenter { .current() }
    static let diveNow = "dive", dipNow = "dip"

    static var wanted: Bool {
        get { !UserDefaults.standard.bool(forKey: "alertsOff") }
        set { UserDefaults.standard.set(!newValue, forKey: "alertsOff") }
    }

    static func setUp(_ delegate: UNUserNotificationCenterDelegate) {
        center.delegate = delegate
        center.setNotificationCategories([
            UNNotificationCategory(identifier: "block", actions: [
                UNNotificationAction(identifier: diveNow, title: "Dive", options: [.foreground]),
                UNNotificationAction(identifier: dipNow, title: "Just 5 minutes", options: [.foreground]),
            ], intentIdentifiers: []),
        ])
    }

    static func ask() async { _ = try? await center.requestAuthorization(options: [.alert, .sound]) }
    static func clearDelivered() { center.removeAllDeliveredNotifications() }

    /// The next two days of blocks: one when it starts, and one light nudge ten minutes in.
    static func plan(_ blocks: [(block: Block, title: String)], diving: UUID?, now: Date) {
        Task {
            let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("block") }
            center.removePendingNotificationRequests(withIdentifiers: old)
            guard wanted else { return }
            let soon = blocks.filter { $0.block.status == .planned && $0.block.endAt > now && $0.block.startAt < now.addingTimeInterval(2 * 86_400) && $0.block.id != diving }
                .sorted { $0.block.startAt < $1.block.startAt }.prefix(20)
            for (b, title) in soon {
                let stage = Strays.stage(of: b, at: b.startAt)
                add("block-\(b.id)", title, stage > 0 ? Voice.strayTime(b, stage) : Voice.time(b), at: b.startAt, now: now, block: b)
                add("block-late-\(b.id)", title, Voice.late(b), at: b.startAt.addingTimeInterval(600), now: now, block: b)
            }
        }
    }

    static func dive(_ d: Dive?, now: Date, meal: MealSpan?, next: String?) {
        center.removePendingNotificationRequests(withIdentifiers: ["dive-end", "dive-meal", "dive-drift", "dive-drift-2", "dive-rest"])
        guard wanted, let d else { return }
        switch d.phase {
        case .down where d.free:
            add("dive-end", "That's a very long dive", "Four hours on \(d.title). It's safely logged. Come up and see the sky.", at: d.endsAt(from: now), now: now)
            if let meal { add("dive-meal", "\(meal.name) time", "Come up when you're ready. Everything so far counts.", at: meal.span.start, now: now) }
        case .down:
            add("dive-end", "You're there", "\(d.title), \(Rules.metres(seconds: d.plannedSeconds)) m deeper. Come and see who turned up.", at: d.endsAt(from: now), now: now)
        case .adrift:
            add("dive-drift", "You're drifting up", Voice.drift(d), at: now, now: now)
            add("dive-drift-2", "The lamp's still on", "\(d.title) is right where you left it.", at: now.addingTimeInterval(300), now: now)
        case .resting:
            if let end = d.restEndsAt { add("dive-rest", "Break's over", next.map { "Next is \($0). Water's lovely." } ?? "Nothing else planned today. Go be a person.", at: end, now: now) }
        case .paused, .arrived: break
        }
    }

    private static func add(_ id: String, _ title: String, _ body: String, at date: Date, now: Date, block: Block? = nil) {
        let wait = date.timeIntervalSince(now)
        guard wait > -1 else { return }
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        c.sound = .default
        if let block {
            c.categoryIdentifier = "block"
            c.userInfo = ["block": block.id.uuidString]
        }
        center.add(UNNotificationRequest(identifier: id, content: c, trigger: wait < 1 ? nil : UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)))
    }
}
