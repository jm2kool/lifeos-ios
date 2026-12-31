import Foundation

/// A year of diving, told kindly. Worked out from what's there already, and anything there's nothing to say about is left out.
struct Year: Equatable, Sendable {
    enum Page: String, CaseIterable, Sendable { case hours, reached, deepest, stray, subject, animals, when, poster }

    struct Wild: Equatable, Sendable {
        var id: UUID
        var title: String
        var pushes: Int
        var stage: Int
        var color: String
        var tamed: Bool
        var name: String { Strays.name(for: id) }
    }
    struct Favourite: Equatable, Sendable {
        var name: String
        var color: String
        var seconds: Int
        /// Of all the time, 0 to 1.
        var share: Double
    }
    /// One dive on the line: how long, and in whose colour.
    struct Bead: Equatable, Sendable { var minutes: Int, color: String }
    struct Bar: Equatable, Sendable { var name: String, seconds: Int }
    struct When: Equatable, Sendable {
        /// The months, or the parts of the day while it's all been in one month.
        var bars: [Bar]
        var best: Int
        var monthly: Bool
        /// The part of the day with the most dives, if there's a clear one.
        var part: Rhythm.Part?
        var dives = 0
    }

    /// Nothing for everything so far.
    var number: Int?
    var soFar = false
    var seconds = 0
    var dives = 0
    /// How deep it all adds up to by the end of it, and how much of that was this year.
    var reached = 0
    var sunk = 0
    /// The most metres in one dive, and the longest one.
    var deepest: Session?
    var longest: Session?
    var stray: Wild?
    var favourite: Favourite?
    /// Everyone who turned up, once each.
    var met: [Species] = []
    /// Whoever lives furthest down.
    var star: Species?
    var when: When?
    var fact = ""
    var beads: [Bead] = []

    static let enough = 3
    static let plain = "#7FD6FF"

    // MARK: Which year

    /// This year, or last year's while January is young, or the last one with something in it. Nothing until there are a few dives.
    static func pick(_ log: [Sea.Entry], now: Date, calendar: Calendar) -> (any: Bool, number: Int?) {
        let years = Dictionary(grouping: log) { calendar.component(.year, from: $0.session.startedAt) }.mapValues(\.count)
        let this = calendar.component(.year, from: now)
        let order = calendar.component(.month, from: now) == 1 ? [this - 1, this] : [this]
        if let y = order.first(where: { years[$0, default: 0] >= enough }) { return (true, y) }
        if let y = years.filter({ $0.value >= enough && $0.key <= this }).keys.max() { return (true, y) }
        return (log.count >= enough, nil)
    }

    /// The year worth mentioning on the first screen: only from 26 December to 10 January.
    static func news(_ log: [Sea.Entry], now: Date, calendar: Calendar) -> Int? {
        let c = calendar.dateComponents([.year, .month, .day], from: now)
        guard let y = c.year, let m = c.month, let d = c.day else { return nil }
        let year = m == 12 && d >= 26 ? y : m == 1 && d <= 10 ? y - 1 : nil
        return year.flatMap { y in log.filter { calendar.component(.year, from: $0.session.startedAt) == y }.count >= enough ? y : nil }
    }

    /// Not over yet. The last two weeks are close enough.
    static func running(_ number: Int?, now: Date, calendar: Calendar) -> Bool {
        guard let number else { return true }
        let c = calendar.dateComponents([.year, .month, .day], from: now)
        return number == c.year && ((c.month ?? 1) < 12 || (c.day ?? 1) < 15)
    }

    // MARK: Adding it up

    init() {}

    init(_ number: Int?, log all: [Sea.Entry], blocks: [Block], subjects: [Subject], title: (Block) -> String, now: Date, calendar: Calendar) {
        self.number = number
        func inside(_ d: Date?) -> Bool { d.map { number == nil || calendar.component(.year, from: $0) == number } ?? false }
        let log = all.filter { inside($0.session.startedAt) }, sessions = log.map(\.session)
        soFar = Year.running(number, now: now, calendar: calendar)
        guard let last = log.last else { return }
        func color(_ id: UUID?) -> String { subjects.first { $0.id == id }?.color ?? Year.plain }

        dives = sessions.filter { !$0.wentOn }.count
        seconds = sessions.reduce(0) { $0 + $1.focusedSeconds }
        reached = last.to
        sunk = sessions.reduce(0) { $0 + $1.metres }
        deepest = sessions.max { ($0.metres, $0.focusedSeconds, $1.startedAt) < ($1.metres, $1.focusedSeconds, $0.startedAt) }
        longest = sessions.max { ($0.focusedSeconds, $1.startedAt) < ($1.focusedSeconds, $0.startedAt) }
        beads = sessions.map { Bead(minutes: $0.minutes, color: color($0.subjectId)) }

        // The one put off the most. A friend wins over one that's still at large.
        let friends = log.compactMap { e -> Wild? in
            guard let id = e.tamed else { return nil }
            let pushes = max(e.session.strayPushes, blocks.first { $0.id == id }?.pushCount ?? 0)
            return Wild(id: id, title: e.session.title, pushes: pushes, stage: max(1, min(3, e.session.strayPushes)), color: color(e.session.subjectId), tamed: true)
        }
        let loose = blocks.filter { $0.deletedAt == nil && $0.status == .planned && $0.pushCount > 0 && inside($0.pushedAt ?? $0.startAt) }
            .map { Wild(id: $0.id, title: title($0), pushes: $0.pushCount, stage: max(1, Strays.stage(of: $0, at: now)), color: color($0.subjectId), tamed: false) }
        stray = (loose + friends).max { ($0.pushes, $0.tamed ? 1 : 0) < ($1.pushes, $1.tamed ? 1 : 0) }

        let time = Dictionary(grouping: sessions.filter { $0.subjectId != nil && $0.focusedSeconds > 0 }) { $0.subjectId }.mapValues { $0.reduce(0) { $0 + $1.focusedSeconds } }
        favourite = subjects.compactMap { s in time[s.id].map { Favourite(name: s.name, color: s.color, seconds: $0, share: Double($0) / Double(max(1, seconds))) } }
            .filter { !$0.name.isEmpty }.max { ($0.seconds, $1.name) < ($1.seconds, $0.name) }

        for s in log.compactMap(\.sighting) where !met.contains(where: { $0.name == s.name }) { met.append(s) }
        star = met.max { $0.from < $1.from }

        when = Year.when(sessions, calendar)
        fact = Year.fact(sessions)
    }

    /// What there is to show, in order.
    var pages: [Page] {
        guard dives > 0 else { return [] }
        return Page.allCases.filter { p in
            switch p {
            case .hours, .poster: true
            case .reached: reached > 0
            // With only one, the first page has said it.
            case .deepest: dives > 1 && (deepest?.metres ?? 0) > 0
            case .stray: stray != nil
            case .subject: favourite != nil
            case .animals: !met.isEmpty
            case .when: when != nil
            }
        }
    }

    private static func when(_ s: [Session], _ calendar: Calendar) -> When? {
        guard s.count >= enough else { return nil }
        let hours = Dictionary(grouping: s) { Rhythm.Part(hour: calendar.component(.hour, from: $0.startedAt)) }
        let ranked = Rhythm.Part.allCases.map { ($0, hours[$0]?.count ?? 0) }.sorted { $0.1 > $1.1 }
        let clear = ranked[0].1 > ranked[1].1 ? ranked[0] : nil
        var months = [Int](repeating: 0, count: 12)
        for d in s { months[calendar.component(.month, from: d.startedAt) - 1] += d.focusedSeconds }
        if months.filter({ $0 > 0 }).count > 1, let top = months.max(), let best = months.firstIndex(of: top) {
            let names = calendar.standaloneMonthSymbols
            return When(bars: months.enumerated().map { Bar(name: names[$0], seconds: $1) }, best: best, monthly: true, part: clear?.0, dives: clear?.1 ?? 0)
        }
        guard let clear, let best = Rhythm.Part.allCases.firstIndex(of: clear.0) else { return nil }
        let bars = Rhythm.Part.allCases.map { p in Bar(name: p.rawValue, seconds: (hours[p] ?? []).reduce(0) { $0 + $1.focusedSeconds }) }
        return When(bars: bars, best: best, monthly: false, part: clear.0, dives: clear.1)
    }

    /// One odd, kind thing. Never about what didn't happen.
    static func fact(_ s: [Session]) -> String {
        guard s.count > 1 else { return "One dive. Everything deep starts with one." }
        let gap = zip(s, s.dropFirst()).map { Int($1.startedAt.timeIntervalSince($0.endedAt) / 86_400) }.max() ?? 0
        if gap >= 7 { return "Once, you came back after \(gap) days. The sea hadn't gone anywhere." }
        let short = s.filter { $0.focusedSeconds >= 60 && $0.focusedSeconds < 1_200 }
        if short.count >= enough { return "\(short.count) dives were under 20 minutes. Together they're \(short.reduce(0) { $0 + $1.metres }) m." }
        let still = s.filter { $0.driftCount == 0 && $0.focusedSeconds >= 60 }.count
        if still >= enough { return still == s.count ? "You never wandered off mid-dive. Not once." : "\(still) times you went down and didn't look at anything else." }
        let least = max(1, s.map(\.minutes).filter { $0 > 0 }.min() ?? 1)
        return "The shortest dive was \(least) minute\(least == 1 ? "" : "s"). It counted."
    }

    // MARK: Compared with what

    private static let marks: [(Int, String)] = [
        (30, "about as far as a blue whale is long"), (57, "further than the Tower of Pisa is tall"), (96, "further than Big Ben is tall"), (139, "further than the Great Pyramid is tall"),
        (330, "further than the Eiffel Tower is tall"), (443, "further than the Empire State Building is tall"), (828, "further than the tallest building in the world"), (1_642, "deeper than the deepest lake on Earth"),
        (2_250, "deeper than sperm whales are known to dive"), (2_992, "deeper than any whale has been known to dive"), (3_800, "as deep as the Titanic"), (4_810, "deeper than Mont Blanc is tall"), (5_895, "deeper than Kilimanjaro is tall"),
        (8_849, "deeper than Everest is tall"), (10_935, "the bottom of the deepest trench there is"), (12_262, "deeper than the deepest hole anyone has drilled"),
    ]
    static func compared(_ metres: Int) -> String { marks.last { metres >= $0.0 }?.1 ?? "further than most people ever swim down" }

    /// What the hours are worth in films.
    static func films(_ seconds: Int) -> String {
        let n = Int((Double(seconds) / 7_200).rounded())
        return n < 1 ? "Less than a film, and it did more for you." : n == 1 ? "About one film, minus the popcorn." : "About \(n) films, minus the popcorn."
    }
}
