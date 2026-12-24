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

    static func metres(seconds: Int) -> Int { Int((Double(seconds) / 60 * metresPerMinute).rounded()) }

    /// How far one stray lifts the sub while it holds on.
    static func lift(pushes: Int) -> Int { [0, 8, 20, 36][max(0, min(3, pushes))] }

    /// The drop when you finally do a block you'd put off, on top of the lift you get back.
    static func plunge(pushes: Int) -> Int { [0, 20, 40, 60][max(0, min(3, pushes))] }

    static func bonus(block: Block?, startedAt: Date, focusedSeconds: Int) -> Int {
        guard let block, focusedSeconds >= shakesThemOff else { return 0 }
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
