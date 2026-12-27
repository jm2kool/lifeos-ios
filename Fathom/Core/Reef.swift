import Foundation

/// Each subject is a reef and each chapter is one coral on it. How brightly a coral glows is how lately you went over it.
/// Nothing is stored: it all comes from the chapters. A coral never dies. It only waits.
enum Reef {
    /// Just gone over, and as faint as it ever gets.
    static let full = 1.0, floor = 0.24
    /// On the day it's time to go over it again.
    static let whenDue = 0.4
    /// Its tests are over and it isn't coming back: a calm light that stays.
    static let resting = 0.62
    /// It lights up again when you've gone over it, unless that was so long ago that it's old news.
    static let newsFor: TimeInterval = 7 * 86_400

    enum State: Equatable, Sendable { case bud, alive, resting }

    struct Coral: Identifiable, Equatable, Sendable {
        var id: UUID
        var name: String
        var state = State.bud
        var glow = 0.0
        var last: Date?
        /// Not one of the ones you're looking for just now.
        var aside = false
    }

    /// One subject's reef.
    struct Patch: Identifiable, Equatable, Sendable {
        var id: UUID
        var name: String
        var color: String
        var corals: [Coral]
    }

    static func state(_ c: Chapter, tests: [Exam], at now: Date, _ cal: Calendar) -> State {
        // One you don't know hasn't opened yet.
        guard c.felt != nil, !c.isUnknown else { return .bud }
        // One that's only waiting for a test that's still ahead goes on fading like the rest.
        let ahead = tests.contains { $0.deletedAt == nil && $0.chapterIds.contains(c.id) && !$0.isOver(at: now) }
        return !ahead && c.due(cal, tests: tests, at: now) == nil ? .resting : .alive
    }

    static func glow(_ c: Chapter, tests: [Exam] = [], at now: Date, _ cal: Calendar) -> Double {
        switch state(c, tests: tests, at: now, cal) {
        case .bud: return 0
        case .resting: return resting
        case .alive:
            guard let last = c.lastOver else { return 0 }
            let again = c.due(cal, tests: tests, at: now) ?? c.due(cal) ?? last.addingTimeInterval(Double(c.gap) * 86_400)
            return glow(now.timeIntervalSince(last) / max(3600, again.timeIntervalSince(last)))
        }
    }

    /// The light after this much of the gap has gone by: 0 is just now, 1 is time to go over it again. It holds for a while,
    /// slips away gently, and after that there's always a little left.
    static func glow(_ gone: Double) -> Double {
        let x = max(0, gone)
        if x <= 1 { return full - (full - whenDue) * x * x * (3 - 2 * x) }
        return floor + (whenDue - floor) * exp(1 - x)
    }

    static func patch(_ s: Subject, _ chapters: [Chapter], tests: [Exam], only: Effort? = nil, at now: Date, _ cal: Calendar) -> Patch {
        Patch(id: s.id, name: s.name, color: s.color, corals: chapters.map { c in
            Coral(id: c.id, name: c.name, state: state(c, tests: tests, at: now, cal), glow: glow(c, tests: tests, at: now, cal), last: c.lastOver, aside: only != nil && c.felt != only)
        })
    }

    /// Whether going over it is news to somebody who last saw it bloom for the time before.
    static func isNews(_ last: Date?, seen: Date?, at now: Date) -> Bool {
        guard let last, last > now.addingTimeInterval(-newsFor) else { return false }
        return seen.map { last > $0.addingTimeInterval(1) } ?? true
    }

    /// Where everything stands, in points from the left of the seabed. The same chapters always stand in the same places.
    struct Plot: Equatable, Sendable {
        /// Steps up the reef from front to back.
        var tiers: Int
        var width: Double
        /// Sideways from the reef's left edge, and which step it stands on.
        var spots: [Spot]
        struct Spot: Equatable, Sendable { var x: Double, tier: Int, size: Double }
    }

    /// `unit` is about how wide one coral is. With `named`, there's room under a few of them for their names.
    static func plot(_ corals: [UUID], unit: Double, named: Bool) -> Plot {
        let n = corals.count
        let tiers = n <= (named ? 5 : 4) ? 1 : n <= 12 ? 2 : n <= 24 ? 3 : named ? 4 : 3
        let gap = unit * (tiers == 1 ? (named ? 1.5 : 1.42) : 1.3), edge = unit
        let columns = max(1, (n + tiers - 1) / tiers)
        let spots = corals.enumerated().map { i, id -> Plot.Spot in
            var s = Seed(id)
            let tier = i % tiers
            // Steps behind stand in the gaps of the ones in front.
            let x = edge + (Double(i / tiers) + 0.5 + (tiers == 1 ? 0 : (Double(tier) - Double(tiers - 1) / 2) * 0.42)) * gap + s.range(-0.09...0.09) * unit
            return Plot.Spot(x: x, tier: tier, size: s.range(0.84...1.14))
        }
        return Plot(tiers: tiers, width: edge * 2 + Double(columns) * gap, spots: spots)
    }
}
