import Foundation

/// The one thing the first screen is about.
enum Now: Equatable, Sendable {
    /// A block whose time it is.
    case current(Block)
    /// A meal: nothing to do.
    case meal(MealSpan, next: Block?)
    /// A block whose time went by. Still there, still doable.
    case loose(Block)
    case next(Block)
    /// Nothing planned: open water.
    case open

    var block: Block? {
        switch self {
        case .current(let b), .loose(let b), .next(let b): b
        case .meal(_, let next): next
        case .open: nil
        }
    }

    static func find(blocks: [Block], strays: [Stray], schedule: DaySchedule, now: Date) -> Now {
        let planned = blocks.filter { $0.deletedAt == nil && $0.status == .planned }.sorted { $0.startAt < $1.startAt }
        if let b = planned.last(where: { $0.span.contains(now) }) { return .current(b) }
        let next = planned.first { $0.startAt > now }
        let nextToday = next.flatMap { schedule.calendar.isDate($0.startAt, inSameDayAs: now) ? $0 : nil }
        if let meal = schedule.meal(at: now) { return .meal(meal, next: nextToday) }
        if let nextToday, nextToday.startAt.timeIntervalSince(now) <= 20 * 60 { return .next(nextToday) }
        if let slid = strays.first(where: \.slipped) { return .loose(slid.block) }
        if let nextToday { return .next(nextToday) }
        return .open
    }

    /// What follows, for the quiet line underneath.
    static func after(_ shown: Now, blocks: [Block], now: Date, calendar: Calendar) -> Block? {
        blocks.filter { $0.deletedAt == nil && $0.status == .planned && $0.startAt > now && $0.id != shown.block?.id && calendar.isDate($0.startAt, inSameDayAs: now) }
            .min { $0.startAt < $1.startAt }
    }
}
