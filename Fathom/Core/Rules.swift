import Foundation

/// The numbers the sea runs on. One place, so the balance is easy to see and to test:
/// putting a block off and then doing it can never beat doing it on time.
enum Rules {
    static let metresPerMinute = 4.0
    /// Started within this of its planned time, and never put off.
    static let onTheBell: TimeInterval = 10 * 60
    static let onTheBellBonus = 60
    /// A stray that has held on this long gets bored and swims off. Nothing piles up.
    static let strayStays: TimeInterval = 3 * 86_400
    static let strayLimit = 5
    static let maxLift = 100
    /// Any dive this long shakes every stray off the line.
    static let shakesThemOff = 5 * 60
    static let sightingNeeds = 15 * 60
    static let trenchFloor = 10_935
    /// A free dive has no end of its own, but one you forgot about shouldn't count all night.
    static let freeLimit = 4 * 3600
    /// What a tap adds to a dive that's under way.
    static let extra = 10 * 60
    /// This long before the end it offers to add some.
    static let endsSoon = 2 * 60
    /// This close to the end, nobody needs telling how long they've been down.
    static let nearlyThere = 5 * 60
    /// The break a dive earns: from this many minutes down, this many off.
    static let breaks = [(0, 3), (15, 5), (30, 10), (60, 15), (90, 20), (120, 30)].map { Earned(from: $0.0, rest: $0.1) }
    struct Earned: Equatable, Sendable { var from: Int, rest: Int }

    static func breakMinutes(seconds: Int) -> Int { breaks.last { seconds >= $0.from * 60 }?.rest ?? 0 }
    /// The next step up, if there is one.
    static func nextBreak(seconds: Int) -> Earned? { breaks.first { seconds < $0.from * 60 } }

    static func metres(seconds: Int) -> Int { Int((Double(seconds) / 60 * metresPerMinute).rounded()) }

    /// With no line to hold it back the sub sinks faster and faster: half as fast again after half an hour, twice as fast after an
    /// hour. What that adds, in metres.
    static func fall(seconds: Int) -> Int {
        let m = Double(seconds) / 60
        return Int(((max(0, m - 30) + max(0, m - 60)) * metresPerMinute / 2).rounded())
    }

    /// How far one stray lifts the sub while it holds on.
    static func lift(pushes: Int) -> Int { [0, 8, 20, 36][max(0, min(3, pushes))] }

    /// The drop when you finally do a block you'd put off, on top of the lift you get back.
    static func plunge(pushes: Int) -> Int { [0, 20, 40, 60][max(0, min(3, pushes))] }

    static func plunge(for b: Block, stage: Int) -> Int { b.fineM ?? 0 > 0 ? 0 : plunge(pushes: stage) }

    static func bonus(block: Block?, startedAt: Date, focusedSeconds: Int) -> Int {
        guard let block, focusedSeconds >= shakesThemOff else { return 0 }
        // Moved past the limit: nothing extra for finally getting round to it. See `Delay`.
        if block.fineM ?? 0 > 0 { return 0 }
        let pushes = Strays.stage(of: block, at: startedAt)
        if pushes > 0 { return plunge(pushes: pushes) }
        return abs(startedAt.timeIntervalSince(block.startAt)) <= onTheBell ? onTheBellBonus : 0
    }
}

struct Zone: Equatable, Sendable {
    var name: String
    var top: Int
    var bottom: Int
    var line: String

    static let all = [
        Zone(name: "Sunlight", top: 0, bottom: 200, line: "Still bright enough to read by."),
        Zone(name: "Twilight", top: 200, bottom: 1_000, line: "The last of the blue."),
        Zone(name: "Midnight", top: 1_000, bottom: 4_000, line: "From here, everything makes its own light."),
        Zone(name: "The Abyss", top: 4_000, bottom: 6_000, line: "Near freezing. Very quiet. Good place to think."),
        Zone(name: "The Trench", top: 6_000, bottom: 10_935, line: "More people have been to space."),
        Zone(name: "Below the Map", top: 10_935, bottom: .max, line: "Nobody has drawn this part yet."),
    ]

    static func at(_ depth: Int) -> Zone { all.last { depth >= $0.top } ?? all[0] }
    var number: Int { Zone.all.firstIndex(of: self) ?? 0 }
}
