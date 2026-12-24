import UserNotifications

/// Local notifications only. Nothing here needs a server or a paid account.
@MainActor
enum Alerts {
    private static var center: UNUserNotificationCenter { .current() }
    static let diveNow = "dive", dipNow = "dip", letClaude = "claude", itsFine = "fine", notToday = "later"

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
            UNNotificationCategory(identifier: "clash", actions: [
                UNNotificationAction(identifier: letClaude, title: "Let Claude sort it"),
                UNNotificationAction(identifier: itsFine, title: "It's fine"),
            ], intentIdentifiers: []),
            UNNotificationCategory(identifier: "again", actions: [
                UNNotificationAction(identifier: diveNow, title: "Dive", options: [.foreground]),
                UNNotificationAction(identifier: notToday, title: "Not today"),
            ], intentIdentifiers: []),
        ])
    }

    static func ask() async { _ = try? await center.requestAuthorization(options: [.alert, .sound]) }
    static func clearDelivered() { center.removeAllDeliveredNotifications() }

    /// The next two days of blocks: one when it starts, and one light nudge ten minutes in.
    static func plan(_ blocks: [(block: Block, title: String, again: Chapter?)], diving: UUID?, now: Date) {
        Task {
            let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("block") }
            center.removePendingNotificationRequests(withIdentifiers: old)
            guard wanted else { return }
            let soon = blocks.filter { $0.block.status == .planned && $0.block.endAt > now && $0.block.startAt < now.addingTimeInterval(2 * 86_400) && $0.block.id != diving }
                .sorted { $0.block.startAt < $1.block.startAt }.prefix(20)
            for (b, title, again) in soon {
                let stage = Strays.stage(of: b, at: b.startAt)
                if let again, stage == 0 {
                    add("block-\(b.id)", Voice.beenAWhile(again, at: b.startAt), Voice.onceMore(again), at: b.startAt, now: now, block: b)
                } else {
                    add("block-\(b.id)", title, stage > 0 ? Voice.strayTime(b, stage) : Voice.time(b), at: b.startAt, now: now, block: b)
                }
                add("block-late-\(b.id)", title, Voice.late(b), at: b.startAt.addingTimeInterval(600), now: now, block: b)
            }
        }
    }

    /// Meals that something runs into: once when it turns up, and again two hours before if it's still there.
    static func clashes(_ open: [Clash], now: Date) {
        Task {
            let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("clash") }
            center.removePendingNotificationRequests(withIdentifiers: old)
            let stale = await center.deliveredNotifications().filter { n in
                (n.request.content.userInfo["clash"] as? String).map { id in !open.contains { $0.id == id } } ?? false
            }
            center.removeDeliveredNotifications(withIdentifiers: stale.map(\.request.identifier))
            var told = UserDefaults.standard.stringArray(forKey: "clashesTold") ?? []
            let new = open.filter { !told.contains($0.id) }
            told = told.filter { id in open.contains { $0.id == id } }
            defer { UserDefaults.standard.set(told, forKey: "clashesTold") }
            guard wanted, !open.isEmpty else { return }
            if await center.notificationSettings().authorizationStatus == .notDetermined { await ask() }
            if let c = new.first {
                add("clash", c.headline, "\(Words.day(c.begins))\n\(c.detail)\(new.count > 1 ? "\nAnd \(new.count - 1) more like it." : "")", at: now, now: now, clash: c)
                told += new.map(\.id)
            }
            for (i, c) in open.prefix(4).enumerated() where c.begins < now.addingTimeInterval(2 * 86_400) {
                add("clash-soon-\(i)", c.headline, "\(c.detail)\nStill time to sort it out.", at: c.begins.addingTimeInterval(-7200), now: now, clash: c)
            }
        }
    }

    /// Finished chapters that are due: once a day at most. Not during a dive; landing plans them afresh.
    static func again(_ list: [Revision.Reminder], diving: Bool, now: Date) {
        Task {
            center.removePendingNotificationRequests(withIdentifiers: (0..<7).map { "again-\($0)" })
            guard wanted else { return }
            for (i, r) in list.prefix(7).enumerated() where !(diving && Calendar.current.isDate(r.at, inSameDayAs: now)) {
                guard let c = r.chapters.first else { continue }
                let more = r.chapters.count - 1
                add("again-\(i)", Voice.beenAWhile(c, at: r.at), "\(Voice.onceMore(c))\(more > 0 ? " \(more) more after that, if you like." : "")", at: r.at, now: now, chapter: c)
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

    private static func add(_ id: String, _ title: String, _ body: String, at date: Date, now: Date, block: Block? = nil, clash: Clash? = nil, chapter: Chapter? = nil) {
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
        if let clash {
            c.categoryIdentifier = "clash"
            c.userInfo = ["clash": clash.id]
        }
        if let chapter {
            c.categoryIdentifier = "again"
            c.userInfo = ["chapter": chapter.id.uuidString]
        }
        center.add(UNNotificationRequest(identifier: id, content: c, trigger: wait < 1 ? nil : UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)))
    }
}
