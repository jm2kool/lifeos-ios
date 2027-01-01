import Foundation

let FX = Set((ProcessInfo.processInfo.environment["FX"] ?? "").split(separator: ",").map(String.init))

/// Today as a to-do list: one line for each chapter, even when a block was planned with several. What's still open when its day is
/// over is pulled out, to be given a new time. `fathom.leftovers` in the database picks them the same way.
enum Todo {
    /// How many days back it looks for what wasn't done.
    static let looksBack = 14
    /// Less than this left over isn't worth calling a break.
    static let shortest: TimeInterval = 5 * 60

    struct Item: Identifiable, Equatable, Sendable {
        var block: Block
        /// Nothing for a block nobody has named any for.
        var chapter: UUID?
        /// Its own share of the block's time.
        var span: Span

        var id: String { block.id.uuidString + (chapter?.uuidString ?? "") }
        var done: Bool { block.status == .done }
    }

    /// One line per chapter, in order. `live` leaves out chapters that have been deleted.
    static func items(_ blocks: [Block], live: (UUID) -> Bool = { _ in true }) -> [Item] {
        blocks.flatMap { b -> [Item] in
            let ids = b.chapters.filter(live)
            guard ids.count > 1 else { return [Item(block: b, chapter: ids.first, span: b.span)] }
            let each = share(b, of: ids.count)
            return ids.enumerated().map { i, c in
                let start = b.startAt.addingTimeInterval(each * Double(i))
                return Item(block: b, chapter: c, span: Span(start: start, end: i == ids.count - 1 ? b.endAt : start.addingTimeInterval(each)))
            }
        }
    }

    /// Whole minutes, so the times read well.
    private static func share(_ b: Block, of n: Int) -> TimeInterval {
        let each = b.duration / Double(n)
        return each < 60 ? each : (each / 60).rounded(.down) * 60
    }

    /// Takes one chapter out of a block with several, as a finished block of its own with the first share of the time. The rest stay
    /// planned, in what's left, and keep everything else about the block. Nothing if it's the only one.
    static func finish(_ chapter: UUID, in b: Block, live: (UUID) -> Bool = { _ in true }, at now: Date) -> (done: Block, rest: Block)? {
        let ids = b.chapters.filter(live)
        guard ids.count > 1, ids.contains(chapter) else { return nil }
        let split = b.startAt.addingTimeInterval(share(b, of: ids.count))
        var done = Block(subjectId: b.subjectId, testId: b.testId, startAt: b.startAt, endAt: split, status: .done, doneAt: now, createdAt: now)
        done.chapters = [chapter]
        var rest = b
        rest.chapters = ids.filter { $0 != chapter }
        // Its title named all of them. Without one, it's called after what's left.
        rest.title = ""
        rest.startAt = split
        return (done, rest)
    }

    /// Not done after all, for one chapter of a finished block with several. It gets a planned block of its own, and the rest stay
    /// finished. Nothing if it's the only one.
    static func reopen(_ item: Item, in b: Block, live: (UUID) -> Bool = { _ in true }, at now: Date) -> (open: Block, rest: Block)? {
        let ids = b.chapters.filter(live)
        guard let c = item.chapter, ids.count > 1, ids.contains(c) else { return nil }
        var open = Block(subjectId: b.subjectId, testId: b.testId, startAt: item.span.start, endAt: item.span.end, createdAt: now)
        open.chapters = [c]
        var rest = b
        rest.chapters = ids.filter { $0 != c }
        rest.title = ""
        return (open, rest)
    }

    /// Finished early: until when the time is yours.
    static func free(_ span: Span, at now: Date) -> Date? {
        span.contains(now) && span.end.timeIntervalSince(now) >= shortest ? span.end : nil
    }

    /// Chapters from the days before today that weren't done, haven't been done since, and have no new time yet. The latest first,
    /// and each only once.
    static func leftovers(_ blocks: [Block], now: Date, calendar: Calendar, live: (UUID) -> Bool = { _ in true }) -> [Item] {
        let today = calendar.startOfDay(for: now)
        guard let from = calendar.date(byAdding: .day, value: -looksBack, to: today) else { return [] }
        let all = blocks.filter { $0.deletedAt == nil }
        var seen = Set<UUID>()
        return items(all.filter { $0.status == .planned && $0.startAt >= from && $0.startAt < today && $0.endAt <= now }.sorted { $0.startAt > $1.startAt }, live: live).filter { i in
            guard let c = i.chapter else { return true }
            let sorted = all.contains { b in
                guard b.id != i.block.id, b.chapters.contains(c) else { return false }
                return switch b.status {
                case .planned: b.startAt >= today
                case .done: max(b.startAt, b.doneAt ?? b.startAt) >= i.block.startAt
                case .letGo: false
                }
            }
            return !sorted && seen.insert(c).inserted
        }
    }

    /// Asks Claude for new times, one for each.
    static func request(_ names: [String]) -> String {
        (["I didn't get to \(names.count == 1 ? "this" : "these"). Please replan, with a separate block for each chapter:"] + names.map { "- " + $0 }
            + ["They're in fathom.leftovers. Use fathom.replan for each one."]).joined(separator: "\n")
    }
}
