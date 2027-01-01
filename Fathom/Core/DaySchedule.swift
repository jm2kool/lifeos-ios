import Foundation

/// A stretch of time.
struct Span: Equatable, Sendable {
    var start: Date
    var end: Date
    var length: TimeInterval { end.timeIntervalSince(start) }
    func overlaps(_ o: Span) -> Bool { start < o.end && o.start < end }
    func contains(_ d: Date) -> Bool { d >= start && d < end }
}

struct MealSpan: Equatable, Sendable, Identifiable {
    var name: String
    var span: Span
    var id: Date { span.start }
}

/// What a day has room for: meals stay free, calendar events and other blocks are kept clear.
struct DaySchedule {
    var settings: Settings
    var calendar: Calendar
    static let step: TimeInterval = 15 * 60

    init(settings: Settings, calendar: Calendar = .current) {
        self.settings = settings
        self.calendar = calendar
    }

    func time(_ hhmm: String, on day: Date) -> Date {
        let p = hhmm.split(separator: ":").compactMap { Int($0) }
        let h = p.first ?? 0, m = p.count > 1 ? p[1] : 0
        let start = calendar.startOfDay(for: day)
        if h >= 24 { return calendar.date(byAdding: .day, value: 1, to: start) ?? start }
        return calendar.date(bySettingHour: h, minute: m, second: 0, of: start) ?? start.addingTimeInterval(Double(h * 3600 + m * 60))
    }

    /// "2030-01-08", how a day is written in the database.
    func key(_ day: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: day)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func date(_ key: String) -> Date? {
        let p = key.split(separator: "-").compactMap { Int($0) }
        return p.count == 3 ? calendar.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) : nil
    }

    func meals(on day: Date) -> [MealSpan] {
        (settings.mealDays?[key(day)] ?? settings.meals)
            .map { MealSpan(name: $0.name, span: Span(start: time($0.start, on: day), end: time($0.end, on: day))) }
            .filter { $0.span.length > 0 }
            .sorted { $0.span.start < $1.span.start }
    }

    func meal(at now: Date) -> MealSpan? { meals(on: now).first { $0.span.contains(now) } }

    func waking(on day: Date) -> Span { Span(start: time(settings.dayStart, on: day), end: time(settings.dayEnd, on: day)) }

    func nextMeal(after now: Date) -> MealSpan? { meals(on: now).first { $0.span.start > now } }

    /// How long a dive would be: what you asked for, or the length you last chose. 0 is no limit. One that would run into a
    /// meal comes up in time for it. Starting during a meal is allowed: it's your lunch.
    func diveMinutes(startingAt now: Date, wanting: Int? = nil) -> Int {
        let wanted = wanting ?? settings.dialled
        guard wanted > 0, meal(at: now) == nil, let next = nextMeal(after: now) else { return wanted }
        let room = Int(next.span.start.timeIntervalSince(now) / 60)
        return room >= wanted || room < 10 ? wanted : room
    }

    /// Gaps on a day that can hold a block of this length.
    func free(on day: Date, length: TimeInterval, busy: [Span], from now: Date? = nil) -> [Span] {
        var window = waking(on: day)
        if let now, now > window.start { window.start = roundUp(now) }
        guard window.length >= length else { return [] }
        let taken = (busy + meals(on: day).map(\.span)).filter { $0.overlaps(window) }.sorted { $0.start < $1.start }
        var gaps: [Span] = []
        var cursor = window.start
        for t in taken {
            if t.start > cursor { gaps.append(Span(start: cursor, end: t.start)) }
            cursor = max(cursor, roundUp(t.end))
        }
        if cursor < window.end { gaps.append(Span(start: cursor, end: window.end)) }
        return gaps.filter { $0.length >= length }
    }

    /// The nearest start to where a block was dropped that touches no meal, event or other block.
    func nearestStart(to wanted: Date, length: TimeInterval, busy: [Span], from now: Date? = nil) -> Date? {
        let target = roundNearest(wanted)
        return free(on: wanted, length: length, busy: busy, from: now)
            .map { min(max(target, $0.start), $0.end.addingTimeInterval(-length)) }
            .min { abs($0.timeIntervalSince(target)) < abs($1.timeIntervalSince(target)) }
    }

    /// The first opening from now on, looking up to two weeks ahead.
    func firstOpening(after now: Date, length: TimeInterval, busy: [Span], days: Int = 14) -> Date? {
        for i in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: i, to: calendar.startOfDay(for: now)) else { continue }
            if let gap = free(on: day, length: length, busy: busy, from: now).first { return gap.start }
        }
        return nil
    }

    func roundUp(_ d: Date) -> Date { rounded(d, .up) }
    func roundNearest(_ d: Date) -> Date { rounded(d, .toNearestOrAwayFromZero) }

    private func rounded(_ d: Date, _ rule: FloatingPointRoundingRule) -> Date {
        let day = calendar.startOfDay(for: d)
        return day.addingTimeInterval((d.timeIntervalSince(day) / Self.step).rounded(rule) * Self.step)
    }
}

extension Block {
    var span: Span { Span(start: startAt, end: endAt) }

    /// Moves the block. A small nudge later is free while there are some left. Anything more counts as putting it off, and the block
    /// remembers; past the limit it costs metres as well. Earlier never counts. `finished` is how many chapters are done today.
    @discardableResult
    mutating func move(to start: Date, finished: Int = 0, now: Date) -> Delay.Price {
        let price = Delay.price(self, to: start, finished: finished, now: now)
        shift(to: start)
        switch price {
        case .nothing: break
        case .nudge: nudges = (nudges ?? 0) + 1
        case .move: moves = (moves ?? 0) + 1
        case .over(let m): fineM = (fineM ?? 0) + m
        }
        if price.counts {
            pushCount += 1
            pushedAt = now
        }
        return price
    }

    /// Moved along to make room for another one. That was never its own doing, so it doesn't count.
    mutating func shift(to start: Date) {
        endAt = start.addingTimeInterval(duration)
        startAt = start
    }
}
