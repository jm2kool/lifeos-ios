import Foundation

/// The time after a break, until you're back down. Air leaks out of the tank for as long as it lasts, but never while there's
/// somewhere else to be: a meal, something in the calendar, bed, a gap you'd planned, or a day with nothing left on it.
struct Lull: Codable, Equatable, Sendable {
    /// The break it came after.
    var id: UUID
    var since: Date
    /// It was saved, not had, so you get a little longer, and it asks whether you're still there.
    var saved: Bool?
    /// When you said you were.
    var here: Date?
    private var grace: TimeInterval { saved == true ? Air.checkIn : Air.grace }

    /// What there is to do that day, and what gets in the way of it.
    struct Day {
        var schedule: DaySchedule
        var blocks: [Block] = []
        var events: [CalendarEvent] = []
        var exams: [Exam] = []
    }

    enum Return: Equatable, Sendable { case onTime, late, neither }

    /// The row for what leaked.
    var leak: UUID { id.beside(1) }

    /// It's over by midnight, whatever happens.
    func end(_ c: Calendar) -> Date { c.date(byAdding: .day, value: 1, to: c.startOfDay(for: since)) ?? since.addingTimeInterval(86_400) }

    /// When nobody expects you to be studying, in order and never overlapping.
    func free(_ day: Day) -> [Span] {
        let s = day.schedule, c = s.calendar, start = c.startOfDay(for: since), end = self.end(c)
        // One that slipped by earlier today is still waiting, so it counts.
        let waiting = day.blocks.filter { $0.deletedAt == nil && $0.status == .planned && c.isDate($0.startAt, inSameDayAs: since) }
        guard let first = waiting.map(\.startAt).min() else { return [Span(start: since, end: end)] }
        var out = s.meals(on: since).map(\.span) + day.events.filter { $0.deletedAt == nil && !$0.allDay }.map(\.span)
        if saved == true { out += gaps(day) } else if first.timeIntervalSince(since) > Air.gap { out.append(Span(start: since, end: first)) }
        let up = s.waking(on: since), bed = Eve.nextBed(day.exams, now: start, calendar: c)?.at ?? end
        out.append(Span(start: start, end: up.start))
        // A moment off, so the time to get down starts again and what has leaked stays gone.
        if let here { out.append(Span(start: here, end: here.addingTimeInterval(1))) }
        out.append(Span(start: min(bed, up.end > up.start ? up.end : end), end: end))
        return out.map { Span(start: max($0.start, since), end: min($0.end, end)) }.filter { $0.length > 0 }.sorted { $0.start < $1.start }
            .reduce(into: []) { all, n in
                if let last = all.last, n.start <= last.end { all[all.count - 1].end = max(last.end, n.end) } else { all.append(n) }
            }
    }

    /// Every stretch the plan leaves empty before something in it, however short. Nobody's asked where they are in those.
    private func gaps(_ day: Day) -> [Span] {
        var out: [Span] = [], at = since
        for b in day.blocks.filter({ $0.deletedAt == nil && $0.status != .letGo && day.schedule.calendar.isDate($0.startAt, inSameDayAs: since) }).sorted(by: { $0.startAt < $1.startAt }) where b.endAt > since {
            if b.startAt > at { out.append(Span(start: at, end: b.startAt)) }
            at = max(at, b.endAt)
        }
        return out
    }

    /// The rest of it, up to a moment.
    private func stretches(until now: Date, _ day: Day) -> [Span] {
        var out: [Span] = [], at = since
        for f in free(day) {
            out.append(Span(start: at, end: min(f.start, now)))
            at = f.end
        }
        out.append(Span(start: at, end: min(now, end(day.schedule.calendar))))
        return out.filter { $0.end >= $0.start }
    }

    func isFree(at now: Date, _ day: Day) -> Bool { free(day).contains { $0.contains(now) } }

    /// Minutes of air it has cost by now, if there was that much. Each time you're expected back there's a little while to get there.
    func late(at now: Date, _ day: Day) -> Int { stretches(until: now, day).reduce(0) { $0 + Int(max(0, $1.length - grace) / 60) } }

    /// When air first leaks, if nothing changes. Once you've said you're there, from then on.
    func leaks(_ day: Day) -> Date? { stretches(until: end(day.schedule.calendar), day).first { $0.length > grace && $0.start >= here ?? since }?.start.addingTimeInterval(grace) }

    /// Whether it's asking if you're still there.
    func asks(at now: Date, _ day: Day) -> Bool { saved == true && here == nil && !isFree(at: now, day) && leaks(day).map { $0 <= now } ?? false }

    /// Going back down now: on time, late, or in the middle of time off, which is neither.
    func back(at now: Date, _ day: Day) -> Return {
        if late(at: now, day) > 0 { return .late }
        // No break was had, so there's nothing to be back from.
        if saved == true { return .neither }
        if now.timeIntervalSince(since) <= Air.grace { return .onTime }
        guard !isFree(at: now, day), let last = stretches(until: now, day).last else { return .neither }
        return now.timeIntervalSince(last.start) <= Air.grace ? .onTime : .neither
    }
}
