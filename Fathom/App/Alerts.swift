import UserNotifications

/// Local notifications only. Nothing here needs a server or a paid account.
@MainActor
enum Alerts {
    private static var center: UNUserNotificationCenter { .current() }
    static let diveNow = "dive", dipNow = "dip", addTime = "extend", imHere = "here", takeBreak = "break", letClaude = "claude", itsFine = "fine", notToday = "later"

    static var wanted: Bool {
        get { !UserDefaults.standard.bool(forKey: "alertsOff") }
        set { UserDefaults.standard.set(!newValue, forKey: "alertsOff") }
    }

    /// How often it says how long you've been down, in minutes. 0 is never.
    static var every: Int {
        get { UserDefaults.standard.object(forKey: "markEvery") as? Int ?? 30 }
        set { UserDefaults.standard.set(newValue, forKey: "markEvery") }
    }
    static let steps = [30, 60, 0]

    static func setUp(_ delegate: UNUserNotificationCenterDelegate) {
        center.delegate = delegate
        center.setNotificationCategories([
            UNNotificationCategory(identifier: "block", actions: [
                UNNotificationAction(identifier: diveNow, title: "Dive", options: [.foreground]),
                UNNotificationAction(identifier: dipNow, title: "Just 5 minutes", options: [.foreground]),
            ], intentIdentifiers: []),
            UNNotificationCategory(identifier: "ending", actions: [UNNotificationAction(identifier: addTime, title: "Add \(Rules.extra / 60) min")], intentIdentifiers: []),
            UNNotificationCategory(identifier: "here", actions: [
                UNNotificationAction(identifier: imHere, title: "I'm here"),
                UNNotificationAction(identifier: takeBreak, title: "Taking a break"),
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

    @discardableResult
    static func ask() async -> Bool { (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false }

    /// One in a few seconds, to see that they get through. False if the phone won't have it.
    static func trial() async -> Bool {
        guard await ask() else { return false }
        do {
            try await center.add(request("trial", "This is how it sounds", "Fathom can tell you when a dive or a break is over.", in: 5))
            return true
        } catch { return false }
    }
    static func clearDelivered() { center.removeAllDeliveredNotifications() }

    /// The next two days of blocks: one when it starts, and one light nudge ten minutes in.
    static func plan(_ blocks: [(block: Block, title: String, again: Chapter?, owed: Int)], diving: UUID?, now: Date) {
        Task {
            let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("block") }
            center.removePendingNotificationRequests(withIdentifiers: old)
            guard wanted else { return }
            let soon = blocks.filter { $0.block.status == .planned && $0.block.endAt > now && $0.block.startAt < now.addingTimeInterval(2 * 86_400) && $0.block.id != diving }
                .sorted { $0.block.startAt < $1.block.startAt }.prefix(20)
            for (b, title, again, owed) in soon {
                let stage = Strays.stage(of: b, at: b.startAt)
                if let again, stage == 0 {
                    add("block-\(b.id)", Voice.beenAWhile(again, at: b.startAt), Voice.onceMore(again), at: b.startAt, now: now, block: b)
                } else {
                    add("block-\(b.id)", title, stage > 0 ? Voice.strayTime(b, stage, owed: owed) : Voice.time(b), at: b.startAt, now: now, block: b)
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

    /// Rated chapters that are due: once a day at most. Not during a dive; landing plans them afresh.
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

    /// The night before a test: one, at bedtime, and that's all.
    static func bedtime(_ next: (at: Date, test: Exam)?, now: Date) {
        center.removePendingNotificationRequests(withIdentifiers: ["eve-bed"])
        guard wanted, let next, next.at < now.addingTimeInterval(2 * 86_400) else { return }
        add("eve-bed", "Lights out", "\(next.test.title) is at \(Words.time(next.test.heldAt)). What you know now you'll know better after sleep.", at: next.at, now: now)
    }

    /// A break that has gone on too long, or one that was saved and then nothing: once, when air starts to leak.
    static func leak(at date: Date?, asks: Bool) {
        center.removePendingNotificationRequests(withIdentifiers: ["air-leak"])
        guard wanted, let date else { return }
        if asks { return add("air-leak", "Are you still here?", "You saved your break, and air is starting to leak. Dive, or say what you're up to.", at: date, now: Date(), category: "here") }
        add("air-leak", "Air's leaking", "A minute goes for every minute you stay up. Dive to stop it, or say what came up.", at: date, now: Date())
    }

    static func dive(_ d: Dive?, now: Date, meal: MealSpan?, next: String?, leaks: Date?) {
        let marks = stride(from: 30, through: Rules.freeLimit / 60, by: 30).map { "dive-mark-\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ["dive-end", "dive-soon", "dive-meal", "dive-drift", "dive-drift-2", "dive-rest"] + marks)
        guard wanted, let d else { return }
        for m in d.marks(every: every, from: now) { add("dive-mark-\(m.minutes)", "\(Words.minutes(m.minutes)) down", "\(d.title). \(Voice.mark(d, m.minutes))", at: m.at, now: now) }
        switch d.phase {
        case .down where d.free:
            add("dive-end", "That's a very long dive", "Four hours on \(d.title). It's safely logged. Come up and see the sky.", at: d.endsAt(from: now), now: now)
            if let meal { add("dive-meal", "\(meal.name) time", "Come up when you're ready. Everything so far counts.", at: meal.span.start, now: now) }
        case .down:
            add("dive-end", "You're there", there(d), at: d.endsAt(from: now), now: now)
            if d.canExtend { add("dive-soon", "\(Words.minutes(Rules.endsSoon / 60)) left", "Not done with \(d.title)? Add some time and carry on.", at: d.endsAt(from: now).addingTimeInterval(-Double(Rules.endsSoon)), now: now, category: "ending") }
        case .adrift:
            add("dive-drift", "You're drifting up", Voice.drift(d), at: now, now: now)
            add("dive-drift-2", "The lamp's still on", "\(d.title) is right where you left it.", at: now.addingTimeInterval(300), now: now)
        case .resting:
            if let end = d.restEndsAt { add("dive-rest", "Break's over", after(next, leaks), at: end, now: now) }
        case .paused, .arrived: break
        }
    }

    /// A dive or a break that ended this second with the app awake. Ending it takes back the one that was waiting, so this
    /// one is sent instead, or it could pass in silence.
    static func over(_ d: Dive, next: String?, leaks: Date? = nil) {
        guard wanted else { return }
        let now = Date()
        if d.phase == .resting { add("dive-rest-here", "Break's over", after(next, leaks), at: now, now: now) } else { add("dive-end-here", "You're there", there(d), at: now, now: now) }
    }

    private static func there(_ d: Dive) -> String {
        let s = d.free ? Rules.freeLimit : d.plannedSeconds
        return "\(Words.minutes(s / 60)) on \(d.title), \(Rules.metres(seconds: s) + (d.kit?.metres(seconds: s) ?? 0) - d.drag(s) - d.fine(s)) m deeper. That's a \(d.earned(s)) min break, now or saved for later."
    }

    private static func after(_ next: String?, _ leaks: Date?) -> String {
        guard let leaks else { return next.map { "Next is \($0). Water's lovely." } ?? "Nothing else planned today. Go be a person." }
        return "\(next.map { "Next is \($0). " } ?? "")Down by \(Words.time(leaks)) and you're on time. After that, air leaks."
    }

    private static func request(_ id: String, _ title: String, _ body: String, in wait: TimeInterval) -> UNNotificationRequest {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        c.sound = .default
        return UNNotificationRequest(identifier: id, content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false))
    }

    private static func add(_ id: String, _ title: String, _ body: String, at date: Date, now: Date, block: Block? = nil, clash: Clash? = nil, chapter: Chapter? = nil, category: String? = nil) {
        let wait = date.timeIntervalSince(now)
        guard wait > -1 else { return }
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        c.sound = .default
        if let category { c.categoryIdentifier = category }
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
