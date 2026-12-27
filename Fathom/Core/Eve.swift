import Foundation

/// The night before a test. From five in the evening the first screen is only about tomorrow: what was hard, what to pack
/// and when to sleep. On the day it shrinks to the bag and a deep breath, until the test begins.
struct Eve: Equatable, Sendable {
    enum Phase: Sendable { case evening, late, morning }

    var phase: Phase
    /// Tomorrow's tests, or today's that haven't begun. The first one first, and never empty.
    var tests: [Exam]
    var bed: Date

    static let from = 17
    /// Still the night before, for anyone up at this hour.
    static let nightEnds = 4
    static let most = 4
    static let sleep = 510          // minutes: eight and a half hours
    static let upBefore = 120
    static let earliestUp = 330     // 5:30
    static let bedBetween = 1_230...1_380   // 20:30 to 23:00

    static func find(_ exams: [Exam], now: Date, calendar: Calendar) -> Eve? {
        let hour = calendar.component(.hour, from: now), today = ahead(exams, on: now, now: now, calendar)
        if let first = today.first {
            return Eve(phase: hour < nightEnds ? .late : .morning, tests: today, bed: bedtime(for: first.heldAt, calendar))
        }
        guard hour >= from, let day = calendar.date(byAdding: .day, value: 1, to: now), case let next = ahead(exams, on: day, now: now, calendar), let first = next.first else { return nil }
        let bed = bedtime(for: first.heldAt, calendar)
        return Eve(phase: now >= bed ? .late : .evening, tests: next, bed: bed)
    }

    private static func ahead(_ exams: [Exam], on day: Date, now: Date, _ calendar: Calendar) -> [Exam] {
        exams.filter { $0.deletedAt == nil && !$0.isOver(at: now) && calendar.isDate($0.heldAt, inSameDayAs: day) }.sorted { ($0.heldAt, $0.id.uuidString) < ($1.heldAt, $1.id.uuidString) }
    }

    /// Up two hours before it starts, and eight and a half hours of sleep before that, within reason. Always the evening before.
    static func bedtime(for test: Date, _ calendar: Calendar) -> Date {
        let c = calendar.dateComponents([.hour, .minute], from: test)
        let up = max(earliestUp, (c.hour ?? 9) * 60 + (c.minute ?? 0) - upBefore)
        let bed = min(bedBetween.upperBound, max(bedBetween.lowerBound, (1_440 + up - sleep) / 5 * 5))
        let eve = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: test)) ?? test
        return calendar.date(bySettingHour: bed / 60, minute: bed % 60, second: 0, of: eve) ?? eve
    }

    /// The next bedtime worth mentioning, and what it's for. Only one, however many tests there are.
    static func nextBed(_ exams: [Exam], now: Date, calendar: Calendar) -> (at: Date, test: Exam)? {
        let days = Dictionary(grouping: exams.filter { $0.deletedAt == nil && !$0.isOver(at: now) }) { calendar.startOfDay(for: $0.heldAt) }
        return days.values.compactMap { $0.min { $0.heldAt < $1.heldAt } }.map { (at: bedtime(for: $0.heldAt, calendar), test: $0) }.filter { $0.at > now }.min { $0.at < $1.at }
    }

    /// What you don't know and then the hard chapters of each test, or the medium ones if none were, taking turns between tests. The ones left longest come
    /// first. A test that doesn't say what's on it means its whole subject.
    func chapters(_ all: [Chapter]) -> [Chapter] {
        let lists = tests.map { t -> [Chapter] in
            let on = all.filter { c in c.deletedAt == nil && (t.chapterIds.isEmpty ? c.subjectId == t.subjectId : t.chapterIds.contains(c.id)) }
                .sorted { ($0.lastOver ?? .distantPast, $0.sort, $0.id.uuidString) < ($1.lastOver ?? .distantPast, $1.sort, $1.id.uuidString) }
            let hard = on.filter { $0.felt == .hard }
            let first = on.filter(\.isUnknown) + hard
            return first.isEmpty ? on.filter { $0.felt == .medium } : first
        }
        var out: [Chapter] = []
        for i in 0..<(lists.map(\.count).max() ?? 0) { for l in lists where i < l.count && !out.contains(where: { $0.id == l[i].id }) { out.append(l[i]) } }
        return Array(out.prefix(Eve.most))
    }

    // MARK: The bag

    static let usual = ["Pens that work", "Pencil, ruler and eraser", "ID or admit card", "A bottle of water", "A watch"]
    static let calculator = "Calculator"
    private static let sums = ["math", "physic", "chem", "science", "biolog", "statist", "algebra", "calculus", "econom", "account"]

    /// Your own list, or the usual one, with a calculator if there'll be sums.
    func pack(_ mine: [String]?, subject: (UUID?) -> String?) -> [String] {
        if let mine { return mine }
        let about = tests.map { "\($0.title) \(subject($0.subjectId) ?? "")".lowercased() }
        return Eve.usual + (about.contains { a in Eve.sums.contains { a.contains($0) } } ? [Eve.calculator] : [])
    }

    /// One bag, however many tests.
    var packed: Set<String> { Set(tests.flatMap { $0.packed ?? [] }) }

    /// The tests with one thing put in the bag, or taken out again.
    func packing(_ item: String) -> [Exam] {
        let now = packed.symmetricDifference([item]).sorted()
        return tests.map { var t = $0; t.packed = now; return t }
    }

    /// The same night, whatever happens to be on the list: for remembering that you'd rather see everything.
    func key(_ calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: tests[0].heldAt)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)-\(phase == .morning ? "day" : "eve")"
    }
}
