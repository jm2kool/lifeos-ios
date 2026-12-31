import Foundation

/// A block you've put off, or let slide past. It holds onto the sub's line and pulls it up a little.
struct Stray: Identifiable, Equatable, Sendable {
    var block: Block
    /// 1 has eyes, 2 has grown fins and feelers, 3 has a hat.
    var stage: Int
    /// The block's time went by without a dive.
    var slipped: Bool
    /// Still pulling: it grabbed hold after your last proper dive.
    var holding: Bool

    /// How much of its pull is left with what's on top of the sub, from 1 down.
    var pull = 1.0
    /// What it still has to make up for being moved past the limit. It's that much heavier, whatever's on top of the sub.
    var owed = 0

    var id: UUID { block.id }
    var name: String { Strays.name(for: block.id) }
    var lift: Int { holding ? Int((Double(Rules.lift(pushes: stage)) * pull).rounded()) + owed : 0 }
    /// The drop for doing it: the lift you get back, and the plunge if it was never moved past the limit.
    var worth: Int { lift + Rules.plunge(for: block, stage: stage) }
}

enum Strays {
    /// Strays are named after excuses.
    static let names = [
        "Later", "In-a-Bit", "Tomorrow", "After Lunch", "Five More", "Eventually", "Monday", "Soonish", "Not Now",
        "One Episode", "Mañana", "In a Sec", "Nearly", "Quick Nap", "Tonight", "Someday", "After This", "Next Week",
        "Hang On", "Give Me Ten", "Snack First", "Almost Ready", "Low Battery", "New Year",
    ]

    static func name(for id: UUID) -> String { names[Int(Seed(id).value % UInt64(names.count))] }

    static func slipped(_ b: Block, at now: Date) -> Bool { b.status == .planned && b.endAt <= now }

    /// How put-off a block is: every push counts, and so does letting its time go by.
    static func stage(of b: Block, at now: Date) -> Int { min(3, b.pushCount + (slipped(b, at: now) ? 1 : 0)) }

    static func swamOff(_ b: Block, at now: Date) -> Bool { b.endAt < now.addingTimeInterval(-Rules.strayStays) }

    /// The strays around the sub now, most recent first.
    static func around(blocks: [Block], lastDive: Date?, now: Date) -> [Stray] {
        blocks
            .filter { $0.deletedAt == nil && $0.status == .planned && !swamOff($0, at: now) }
            .compactMap { b -> (Stray, Date)? in
                let stage = stage(of: b, at: now)
                guard stage > 0 else { return nil }
                let slid = slipped(b, at: now)
                let grabbed = max(b.pushedAt ?? .distantPast, slid ? b.endAt : .distantPast)
                return (Stray(block: b, stage: stage, slipped: slid, holding: lastDive.map { grabbed > $0 } ?? true), grabbed)
            }
            .sorted { $0.1 > $1.1 }
            .prefix(Rules.strayLimit)
            .map(\.0)
    }
}

/// Small, repeatable randomness: the same id always draws the same creature on every device.
struct Seed: Sendable {
    private(set) var value: UInt64

    init(_ v: UInt64) { value = v &+ 0x9E37_79B9_7F4A_7C15 }

    init(_ id: UUID) {
        let u = id.uuid
        let bytes = [u.0, u.1, u.2, u.3, u.4, u.5, u.6, u.7, u.8, u.9, u.10, u.11, u.12, u.13, u.14, u.15]
        self.init(bytes.reduce(UInt64(0xcbf2_9ce4_8422_2325)) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 })
    }

    mutating func next() -> UInt64 {
        value = value &+ 0x9E37_79B9_7F4A_7C15
        var z = value
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
    mutating func range(_ r: ClosedRange<Double>) -> Double { r.lowerBound + unit() * (r.upperBound - r.lowerBound) }
    mutating func pick<T>(_ a: [T]) -> T { a[Int(next() % UInt64(a.count))] }
}
