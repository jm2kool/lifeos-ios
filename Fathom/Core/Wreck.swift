import Foundation

/// What a test leaves behind: a wreck to explore once, and a party after the last one.
enum Wreck {
    /// After this long the first screen stops mentioning it. It can still be explored from Tests, for ever.
    static let mentioned = 7.0 * 86_400

    static func explored(_ e: Exam, _ finds: [Find]) -> Bool { finds.contains { $0.deletedAt == nil && $0.kind == .keepsake && $0.testId == e.id } }

    /// Its lamps are lit: the test's handed in, and nobody has been to look.
    static func waits(_ e: Exam, _ finds: [Find], now: Date) -> Bool { e.deletedAt == nil && e.isFinished(at: now) && !explored(e, finds) }

    /// The one worth a quiet line, if any. Never one you haven't been asked about yet, because that comes first.
    static func mention(_ exams: [Exam], _ finds: [Find], now: Date) -> Exam? {
        exams.filter { waits($0, finds, now: now) && $0.debriefedAt != nil && $0.ended > now.addingTimeInterval(-mentioned) }.max { ($0.ended, $0.id.uuidString) < ($1.ended, $1.id.uuidString) }
    }
}

enum Party {
    static let key = "party"
    /// How long after the last test it can still begin, and how far back the others count.
    static let fresh = 7.0 * 86_400, season = 60.0 * 86_400

    /// The last test, if it's over, nothing's ahead, and nobody has had the party for it. One quiz on its own isn't a season.
    static func due(_ exams: [Exam], _ finds: [Find], now: Date) -> Exam? {
        let live = exams.filter { $0.deletedAt == nil }
        guard live.allSatisfy({ $0.isFinished(at: now) }) else { return nil }
        guard live.filter({ $0.ended > now.addingTimeInterval(-season) }).count > 1, let last = live.max(by: { ($0.ended, $0.id.uuidString) < ($1.ended, $1.id.uuidString) }),
              last.ended > now.addingTimeInterval(-fresh) else { return nil }
        return finds.contains { $0.deletedAt == nil && $0.kind == .party && $0.testId == last.id } ? nil : last
    }

    /// The party you've had, to have again. Not while there's a test ahead.
    static func again(_ exams: [Exam], _ finds: [Find], now: Date) -> Exam? {
        let live = exams.filter { $0.deletedAt == nil }
        guard live.allSatisfy({ $0.isFinished(at: now) }) else { return nil }
        let had = finds.filter { $0.deletedAt == nil && $0.kind == .party }.max { $0.at < $1.at }
        return had.flatMap { h in live.first { $0.id == h.testId } }
    }
}
