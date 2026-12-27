import Foundation

/// How hard a chapter was: how deep the water felt. One you don't know yet is past hard: it comes before everything else, every
/// day, and doesn't count as done until you say something else.
enum Effort: String, Codable, Sendable, CaseIterable { case easy, medium, hard, unknown = "dont_know" }

/// Going back over chapters, for as long as there are tests. Saying how hard one is starts it off. The gap grows each time it goes well and shrinks when it was hard, and the
/// harder it was, the longer the next one gets. `fathom.revisions` in the database reads the same columns.
enum Revision {
    /// Days from one time to the next. Medium moves one step along, easy two, and hard goes one back.
    static let gaps = [2, 4, 7, 12, 20, 35, 60]
    /// Reminders come from this time of day on.
    static let bringUpFrom = "16:00"
    /// A hard chapter is brought back this many days before its test, if it wasn't coming back anyway.
    static let eve = 3
    /// How many days running a chapter is brought up before it goes quiet. It stays in the app.
    static let bringUpDays = 3

    static func gap(after last: Int?, _ e: Effort) -> Int {
        // Still wanted today.
        if e == .unknown { return 0 }
        let at = last.flatMap { l in gaps.lastIndex { $0 <= l } } ?? 0
        return gaps[max(0, min(gaps.count - 1, at + step(e)))]
    }

    /// The same gap if the answer had been a different one.
    static func gap(_ gap: Int, from old: Effort, to new: Effort) -> Int {
        // Knowing it at last starts it from the beginning.
        if old == .unknown || new == .unknown { return self.gap(after: nil, new) }
        let at = gaps.lastIndex { $0 <= gap } ?? 0
        return gaps[max(0, min(gaps.count - 1, at + step(new) - step(old)))]
    }

    private static func step(_ e: Effort) -> Int { switch e { case .easy: 2; case .medium: 1; case .hard, .unknown: -1 } }

    static func minutes(_ e: Effort) -> Int { switch e { case .easy: 15; case .medium: 25; case .hard: 40; case .unknown: 45 } }

    /// What it's time to go back over: what you don't know, then the hardest, then whatever has waited longest. A chapter that already has
    /// a block isn't here, because the plan is looking after it.
    static func due(_ chapters: [Chapter], blocks: [Block], tests: [Exam] = [], now: Date, calendar: Calendar) -> [Chapter] {
        let planned = planned(blocks, at: now)
        return chapters
            .compactMap { c in c.due(calendar, tests: tests, at: now).map { (c, $0) } }
            .filter { $0.1 <= now && !planned.contains($0.0.id) }
            .sorted { a, b in
                if a.0.isUnknown != b.0.isUnknown { return a.0.isUnknown }
                return (a.0.minutes, b.1, a.0.id.uuidString) > (b.0.minutes, a.1, b.0.id.uuidString)
            }
            .map(\.0)
    }

    private static func planned(_ blocks: [Block], at now: Date) -> Set<UUID> {
        Set(blocks.filter { $0.deletedAt == nil && $0.status == .planned && !Strays.swamOff($0, at: now) }.flatMap(\.chapters))
    }

    /// Everything rated that has no block yet, due or not: what you don't know, then the soonest, and the harder one first on the same day.
    static func toPlan(_ chapters: [Chapter], blocks: [Block], tests: [Exam] = [], now: Date, calendar: Calendar) -> [Chapter] {
        let planned = planned(blocks, at: now)
        return chapters
            .compactMap { c in c.due(calendar, tests: tests, at: now).map { (c, $0) } }
            .filter { !planned.contains($0.0.id) }
            .sorted { a, b in
                if a.0.isUnknown != b.0.isUnknown { return a.0.isUnknown }
                return (a.1, b.0.minutes, a.0.id.uuidString) < (b.1, a.0.minutes, b.0.id.uuidString)
            }
            .map(\.0)
    }

    /// Asks Claude for a plan, saying how hard each one was, when it's time again and how long to give it.
    static func request(_ chapters: [Chapter], subject: (UUID) -> String?, note: String = "", tests: [Exam] = [], now: Date, calendar: Calendar) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.dateFormat = "EEE d MMM"
        let list = chapters.map { c in
            let day = c.due(calendar, tests: tests, at: now).map { ($0 < calendar.startOfDay(for: now) ? "was due " : "due ") + f.string(from: $0) }
            return "- " + c.name + (subject(c.subjectId).map { " (\($0))" } ?? "") + ": " + [c.isUnknown ? "don't know it yet, most important" : (c.felt ?? .medium).rawValue, day, "\(c.minutes) min"].compactMap { $0 }.joined(separator: ", ")
        }
        return (["Please plan when I go over \(chapters.count == 1 ? "this" : "these") again."] + list + (note.isEmpty ? [] : [note])).joined(separator: "\n")
    }

    struct Reminder: Equatable, Sendable {
        var at: Date
        var chapters: [Chapter]
    }

    /// When to bring them up over the next week: once a day at most, and only at a time that's free.
    static func reminders(_ chapters: [Chapter], blocks: [Block], tests: [Exam] = [], schedule: DaySchedule, busy: [Span], now: Date) -> [Reminder] {
        let cal = schedule.calendar, today = cal.startOfDay(for: now)
        return (0..<7).compactMap { i in
            guard let day = cal.date(byAdding: .day, value: i, to: today) else { return nil }
            let up = due(chapters, blocks: blocks, tests: tests, now: max(now, day), calendar: cal).filter { c in
                // One you don't know never goes quiet.
                c.isUnknown || c.due(cal, tests: tests, at: max(now, day)).flatMap { cal.dateComponents([.day], from: $0, to: day).day }.map { $0 < bringUpDays } ?? false
            }
            guard let first = up.first else { return nil }
            let free = schedule.free(on: day, length: Double(first.minutes * 60), busy: busy, from: schedule.time(bringUpFrom, on: day))
            return free.first.flatMap { $0.start > now ? Reminder(at: $0.start, chapters: up) : nil }
        }
    }
}

extension Chapter {
    /// One started off somewhere that didn't ask how hard it was counts as medium.
    var felt: Effort? { doneAt == nil ? nil : effort ?? .medium }
    /// Started, but you don't know it, so it isn't done.
    var isUnknown: Bool { felt == .unknown }
    var gap: Int { gapDays ?? Revision.gap(after: nil, .medium) }
    var minutes: Int { reviseMinutes ?? Revision.minutes(effort ?? .medium) }
    var lastOver: Date? { doneAt == nil ? nil : revisedAt ?? doneAt }
    var name: String { title.isEmpty ? "Chapter \(number ?? 0)" : title }

    /// The day to go over it again, from its first minute. With the tests, nothing comes back on the day of one or after the
    /// last one it's in, and a hard chapter always comes back just before. `fathom.due_day` works it out the same way.
    func due(_ cal: Calendar, tests: [Exam] = [], at now: Date = .distantPast) -> Date? {
        guard deletedAt == nil, let last = lastOver, let usual = cal.date(byAdding: .day, value: gap, to: cal.startOfDay(for: last)) else { return nil }
        let mine = tests.filter { $0.deletedAt == nil && $0.chapterIds.contains(id) }
        guard let end = mine.map(\.ended).max() else { return usual }
        let ahead = mine.filter { !$0.isOver(at: now) }.sorted { $0.heldAt < $1.heldAt }
        // Gone over since the last of its tests, so it's wanted again.
        if ahead.isEmpty { return last >= end ? usual : nil }
        for t in ahead {
            let day = cal.startOfDay(for: t.heldAt)
            if usual < day { return usual }
            if felt == .hard, let eve = cal.date(byAdding: .day, value: -Revision.eve, to: day), last < eve, (skippedAt ?? .distantPast) < eve { return eve }
        }
        return nil
    }

    /// Days until then. 0 is today, and less than that is overdue.
    func daysLeft(at now: Date, _ cal: Calendar, tests: [Exam] = []) -> Int? {
        due(cal, tests: tests, at: now).flatMap { cal.dateComponents([.day], from: cal.startOfDay(for: now), to: $0).day }
    }

    func daysSince(at now: Date, _ cal: Calendar) -> Int {
        lastOver.flatMap { cal.dateComponents([.day], from: cal.startOfDay(for: $0), to: cal.startOfDay(for: now)).day } ?? 0
    }

    /// Says how hard it is, without having gone over it. The first time starts it coming back round. After that only the
    /// answer changes, and with it the time to the next one: when you last went over it stays as it was.
    func rated(_ e: Effort, at now: Date) -> Chapter {
        guard let first = doneAt else { return goneOver(e, at: now) }
        guard e != felt else { return self }
        var c = self
        if let at = revisedAt, at > first {
            // As far along the steps as the new answer would have taken it.
            c.gapDays = Revision.gap(gap, from: felt ?? .medium, to: e)
        } else {
            c.gapDays = Revision.gap(after: nil, e)
        }
        c.reviseMinutes = Revision.minutes(e)
        c.effort = e
        return c
    }

    /// Gone over once more. The time to the next one starts here.
    func goneOver(_ e: Effort, at now: Date) -> Chapter {
        var c = self
        c.gapDays = Revision.gap(after: doneAt == nil || isUnknown ? nil : gap, e)
        c.reviseMinutes = Revision.minutes(e)
        c.effort = e
        c.doneAt = doneAt ?? now
        c.revisedAt = now
        return c
    }

    /// Asks again tomorrow. Nothing's lost, and it's not putting anything off.
    func notToday(at now: Date, _ cal: Calendar) -> Chapter {
        var c = self
        c.gapDays = daysSince(at: now, cal) + 1
        c.skippedAt = now
        return c
    }

    /// The test found it out. Sitting it counts as going over it, and it comes back as soon as anything does.
    func wentBadly(at now: Date) -> Chapter {
        var c = goneOver(.hard, at: now)
        c.gapDays = Revision.gaps[0]
        return c
    }

    /// Not rated after all, so there's nothing to bring back round.
    func unrated() -> Chapter {
        var c = self
        c.doneAt = nil
        c.effort = nil
        c.revisedAt = nil
        c.gapDays = nil
        c.reviseMinutes = nil
        c.skippedAt = nil
        return c
    }
}
