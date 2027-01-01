import Foundation

/// Today in another order. The blocks swap times: whatever comes first takes the first one's time, the breaks between them stay as they were where
/// there's room, and nothing lands on a meal, the calendar or another block.
enum Reorder {
    struct Move: Equatable, Sendable {
        var block: Block
        var to: Date
    }

    private static let tight: TimeInterval = 5 * 60

    /// What has to move for `id` to come where it is in `order`, which is the whole list as it was left. Empty when that changes nothing, and nothing at all
    /// when the day has no room for it. `blocks` are the ones on that day, and `events` the time that's taken by anything else.
    static func moves(_ id: UUID, order: [UUID], blocks: [Block], events: [Span], schedule: DaySchedule, now: Date) -> [Move]? {
        let day = blocks.filter { $0.deletedAt == nil && $0.status == .planned }.sorted { ($0.startAt, $0.id.uuidString) < ($1.startAt, $1.id.uuidString) }
        guard let block = day.first(where: { $0.id == id }) else { return [] }
        // What slipped by keeps its place in the past. It can be brought back in, but nothing can go before it.
        let old = day.filter { $0.endAt > now }, was = old.firstIndex { $0.id == id }
        var new = old.filter { $0.id != id }
        let before = Set(order.prefix { $0 != id }), at = new.filter { before.contains($0.id) }.count
        if was == at { return [] }
        new.insert(block, at: at)

        let taken = (events + schedule.meals(on: block.startAt).map(\.span)).filter { $0.length > 0 }.sorted { $0.start < $1.start }
        let soonest = up(now), last = max(schedule.waking(on: block.startAt).end, old.last?.endAt ?? .distantPast)
        let first = was.map { min($0, at) } ?? at
        var start = soonest
        if was != nil { start = old[first].startAt } else if at > 0 { start = up(new[at - 1].endAt) }
        start = start < now ? soonest : start

        /// The break in front of each one, without the time that's taken anyway.
        func gap(_ k: Int) -> TimeInterval {
            let i = was == nil ? k - 1 : k
            guard k > first, i > 0, was != nil || k > at + 1 else { return 0 }
            let a = old[i - 1].endAt, b = old[i].startAt
            guard b > a else { return 0 }
            var free = 0.0, from = a
            for t in taken where t.end > from && t.start < b {
                free += max(0, t.start.timeIntervalSince(from))
                from = max(from, t.end)
            }
            return free + max(0, b.timeIntervalSince(from))
        }

        /// That much free time later, stepping over what's taken.
        func after(_ d: Date, _ free: TimeInterval) -> Date {
            var left = free, from = d
            for t in taken where t.end > from {
                let room = max(0, t.start.timeIntervalSince(from))
                if left <= room { break }
                left -= room
                from = t.end
            }
            return from.addingTimeInterval(left)
        }

        func lay(to end: Int, breaks: TimeInterval) -> [Move]? {
            var out: [Move] = [], cursor = start
            for k in first...end {
                var s = k == first ? cursor : after(cursor, min(breaks, gap(k)))
                for t in taken where t.overlaps(Span(start: s, end: s.addingTimeInterval(new[k].duration))) { s = up(t.end) }
                cursor = s.addingTimeInterval(new[k].duration)
                out.append(Move(block: new[k], to: s))
            }
            return cursor <= (end + 1 < new.count ? new[end + 1].startAt : last) ? out : nil
        }

        // As few as possible move. The breaks get shorter before anything else is pushed along.
        for end in (was.map { max($0, at) } ?? at)..<new.count {
            for breaks in [TimeInterval.infinity, tight, 0] {
                if let out = lay(to: end, breaks: breaks) { return out.filter { abs($0.to.timeIntervalSince($0.block.startAt)) >= 60 } }
            }
        }
        return nil
    }

    /// The planned block that's on at `time`, for dropping `id` onto. Not one that's over, and not for one that slipped by: it has no time to swap.
    static func under(_ id: UUID, at time: Date, blocks: [Block], now: Date) -> Block? {
        let live = blocks.filter { $0.deletedAt == nil && $0.status == .planned && $0.endAt > now }
        guard live.contains(where: { $0.id == id }) else { return nil }
        return live.first { $0.id != id && $0.startAt <= time && time < $0.endAt }
    }

    /// What has to move for `id` to take the place of `other`, which is next to it or further along the same day.
    static func moves(_ id: UUID, onto other: UUID, blocks: [Block], events: [Span], schedule: DaySchedule, now: Date) -> [Move]? {
        var order = blocks.sorted { ($0.startAt, $0.id.uuidString) < ($1.startAt, $1.id.uuidString) }.map(\.id)
        guard let i = order.firstIndex(of: id), let j = order.firstIndex(of: other) else { return nil }
        order.insert(order.remove(at: i), at: j)
        return moves(id, order: order, blocks: blocks, events: events, schedule: schedule, now: now)
    }

    /// What has to move along so nothing overlaps `block`, which is where it's going to be. Only what's in the way moves, and only as far as it must:
    /// what follows that is pushed in turn, and nothing lands on a meal or the calendar.
    static func room(for block: Block, among blocks: [Block], events: [Span], schedule: DaySchedule, now: Date) -> [Move] {
        let taken = events + schedule.meals(on: block.startAt).map(\.span)
        var set = [block.span], out: [Move] = []
        for b in blocks.filter({ $0.id != block.id && $0.deletedAt == nil && $0.status == .planned && $0.endAt > now }).sorted(by: { ($0.startAt, $0.id.uuidString) < ($1.startAt, $1.id.uuidString) })
        where set.contains(where: { $0.overlaps(b.span) }) {
            var s = b.span
            while let end = (set + taken).filter({ $0.overlaps(s) }).map(\.end).max() { s = Span(start: end, end: end.addingTimeInterval(b.duration)) }
            set.append(s)
            out.append(Move(block: b, to: s.start))
        }
        return out
    }

    /// The next five minutes.
    private static func up(_ d: Date) -> Date { Date(timeIntervalSinceReferenceDate: (d.timeIntervalSinceReferenceDate / 300).rounded(.up) * 300) }
}
