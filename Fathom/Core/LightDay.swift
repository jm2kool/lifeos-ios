import Foundation

/// Too much on today: a couple of blocks stay, and the rest find another day. It's a change of plan, so nothing here
/// counts as putting anything off.
enum LightDay {
    static let keeps = 2
    /// Fewer than this left and the day's light already.
    static let from = 3
    static let ahead = 7

    struct Move: Equatable, Sendable {
        var block: Block
        /// Nothing if there's no room before its test. Then it stays where it is.
        var to: Date?
    }

    /// What could still be moved today.
    static func left(_ blocks: [Block], now: Date, calendar: Calendar) -> [Block] {
        blocks.filter { $0.deletedAt == nil && $0.status == .planned && $0.endAt > now && calendar.isDate($0.startAt, inSameDayAs: now) }.sorted { $0.startAt < $1.startAt }
    }

    /// The test a block is for: the one it names, or the next one with any of its chapters, or the next in its subject.
    static func test(for b: Block, _ exams: [Exam], now: Date) -> Exam? {
        let next = exams.filter { $0.deletedAt == nil && !$0.isOver(at: now) }.sorted { $0.heldAt < $1.heldAt }
        return next.first { $0.id == b.testId }
            ?? next.first { $0.chapterIds.contains(where: b.chapters.contains) }
            ?? next.first { b.chapters.isEmpty && b.subjectId != nil && $0.subjectId == b.subjectId }
    }

    /// The one that matters most first: the nearest test, then what you don't know, then the hardest chapters, then what's been put off most.
    static func ranked(_ blocks: [Block], chapters: [Chapter], exams: [Exam], now: Date) -> [Block] {
        let hard = Set(chapters.filter { $0.felt == .hard }.map(\.id)), unknown = Set(chapters.filter(\.isUnknown).map(\.id))
        func weight(_ b: Block) -> Int {
            let new: Int = b.chapters.filter(unknown.contains).count, tough: Int = b.chapters.filter(hard.contains).count
            return new * 100 + tough
        }
        return blocks
            .map { b in (b, test(for: b, exams, now: now)?.heldAt ?? .distantFuture, -weight(b)) }
            .sorted { a, b in (a.1, a.2, -a.0.pushCount, a.0.startAt, a.0.id.uuidString) < (b.1, b.2, -b.0.pushCount, b.0.startAt, b.0.id.uuidString) }
            .map(\.0)
    }

    /// Finds the rest a day before their test, on whichever of the next days has the least on, near the same time of day.
    static func moves(_ ranked: [Block], keeping: Set<UUID>, blocks: [Block], events: [Span], exams: [Exam], schedule: DaySchedule, now: Date) -> [Move] {
        let cal = schedule.calendar, today = cal.startOfDay(for: now), going = ranked.filter { !keeping.contains($0.id) }, ids = Set(going.map(\.id))
        var planned = blocks.filter { $0.deletedAt == nil && $0.status == .planned && !ids.contains($0.id) }.map(\.span)
        return going.map { b in
            let by = test(for: b, exams, now: now)?.heldAt ?? .distantFuture
            let time = b.startAt.timeIntervalSince(cal.startOfDay(for: b.startAt))
            let days: [(on: Int, start: Date)] = (1...ahead).compactMap { i in
                guard let day = cal.date(byAdding: .day, value: i, to: today),
                      let s = schedule.nearestStart(to: day.addingTimeInterval(time), length: b.duration, busy: planned + events), s.addingTimeInterval(b.duration) <= by else { return nil }
                return (planned.filter { cal.isDate($0.start, inSameDayAs: day) }.count, s)
            }
            // The first of the quietest days.
            guard let best = days.min(by: { ($0.on, $0.start) < ($1.on, $1.start) }) else { return Move(block: b, to: nil) }
            planned.append(Span(start: best.start, end: best.start.addingTimeInterval(b.duration)))
            return Move(block: b, to: best.start)
        }
    }
}
