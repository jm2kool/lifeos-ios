import Foundation

/// No procrastinating: how often a block can be put off, and what it costs after that. They asked for it to start easy and get harder.
/// All the numbers are here, and once more in `fathom.push_rule` in the database for pushes from there. Change both.
enum Delay {
    struct Rule: Equatable, Sendable {
        /// Moves of up to `small` that are free, for each block.
        var nudges: Int
        /// Longer moves, for each block. A block is one chapter.
        var moves: Int
        /// The same, on a day when `busy` chapters are finished already.
        var busyMoves: Int
        /// Metres each move past the limit takes off the block's next dive.
        var hit: Int
    }

    /// 1 January 2027, 11:00 in India. Nothing moved before then counts.
#if DEBUG
    /// For the checks: as if it had begun already.
    static let begins = ProcessInfo.processInfo.environment["FATHOM_LIMITS"] == nil ? starts : .distantPast
#else
    static let begins = starts
#endif
    private static let starts = Date(timeIntervalSince1970: 1_798_781_400)
    static let easy = Rule(nudges: 3, moves: 1, busyMoves: 2, hit: 20)
    /// 20 January 2027, midnight in India.
    static let hardens = Date(timeIntervalSince1970: 1_800_383_400)
    static let full = Rule(nudges: 2, moves: 1, busyMoves: 1, hit: 60)

    static let small: TimeInterval = 10 * 60
    static let busy = 2

    static func rule(at now: Date) -> Rule { now < hardens ? easy : full }

    /// What putting a block off comes to.
    enum Price: Equatable, Sendable {
        /// Earlier, or from before any of this began.
        case nothing
        case nudge
        case move
        /// Past the limit, and how many metres it costs.
        case over(Int)

        /// Whether the stray grows.
        var counts: Bool { self != .nothing && self != .nudge }
    }

    struct Left: Equatable, Sendable {
        var nudges: Int
        var moves: Int
        var hit: Int
    }

    static func left(_ b: Block, finished: Int, now: Date) -> Left {
        let r = rule(at: now), moves = finished >= busy ? max(r.moves, r.busyMoves) : r.moves
        return Left(nudges: max(0, r.nudges - (b.nudges ?? 0)), moves: max(0, moves - (b.moves ?? 0)), hit: r.hit)
    }

    static func price(_ b: Block, to start: Date, finished: Int, now: Date) -> Price {
        let by = start.timeIntervalSince(b.startAt)
        guard by >= 60, now >= begins else { return .nothing }
        let l = left(b, finished: finished, now: now)
        if by <= small, l.nudges > 0 { return .nudge }
        return l.moves > 0 ? .move : .over(l.hit)
    }

    /// Chapters finished on the day it is now, ticked off or dived. One gone over twice is one.
    static func finished(blocks: [Block], sessions: [Session], now: Date, calendar: Calendar) -> Int {
        func today(_ d: Date?) -> Bool { d.map { calendar.isDate($0, inSameDayAs: now) } ?? false }
        let ticked = blocks.filter { $0.deletedAt == nil && $0.status == .done && today($0.doneAt) }.flatMap { $0.chapters.isEmpty ? [$0.id] : $0.chapters }
        let dived = sessions.filter { $0.deletedAt == nil && $0.outcome == .done && today($0.endedAt) }.compactMap(\.chapterId)
        return Set(ticked + dived).count
    }

    // MARK: What it costs

    /// Metres a block still has to make up. What its dives have paid already is written on them.
    static func owed(_ b: Block, _ sessions: [Session]) -> Int {
        guard let fine = b.fineM, fine > 0 else { return 0 }
        return max(0, fine - sessions.filter { $0.blockId == b.id && $0.deletedAt == nil }.reduce(0) { $0 + ($1.fineM ?? 0) })
    }

    /// The dive sinks at half speed until it's made up, so there's always something to show for the time.
    static func slower(_ seconds: Int, owed: Int) -> Int { min(max(0, owed), Rules.metres(seconds: seconds) / 2) }

    /// How long that takes, in minutes.
    static func minutes(_ owed: Int) -> Int { Int((Double(owed) * 2 / Rules.metresPerMinute).rounded(.up)) }
}
