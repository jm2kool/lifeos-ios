import SwiftUI

/// Random numbers from a seed, so a line always gets the same place and look: scrub back and it's where it was.
struct Seeded {
    private var state: UInt64

    init(_ seed: Int) { state = UInt64(bitPattern: Int64(seed)) &* 0x9E37_79B9_7F4A_7C15 &+ 0x2545_F491_4F6C_DD1D }

    mutating func next() -> Double {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return Double(z >> 11) / Double(UInt64(1) << 53)
    }

    mutating func range(_ a: Double, _ b: Double) -> Double { a + (b - a) * next() }
    mutating func pick<T>(_ items: [T]) -> T { items[min(items.count - 1, Int(next() * Double(items.count)))] }
}

/// How a line of the lyric video moves, after the way COTODAMA's Lyric Speaker sets songs on its see-through
/// screen: every line gets its own scene, gentle ones for slow lines and punchy ones for fast lines, somewhere
/// new on the screen each time.
enum KineticScene: CaseIterable {
    /// The line drifting slowly across the screen, a little tilted.
    case drift
    /// One word to a row in huge condensed letters, sliding in from the side.
    case stack
    /// Each word somewhere different on the screen, popping in as it's sung.
    case scatter
    /// The line turned on its side along an edge, rising slowly.
    case vertical
    /// One huge word at a time, the rest of the line small above it.
    case punch
    /// Typed out letter by letter in a monospaced face inside corner brackets, cursor blinking.
    case typewriter
}

/// Where and how one line plays: its scene, where on the screen (as a share of it), the way it drifts, its tilt
/// and letter size. Made from the line alone (and the one before it), so it never changes once chosen.
struct KineticPlan {
    let scene: KineticScene
    /// The middle of the line, as a share of the screen.
    let anchor: CGPoint
    /// How far it drifts each second, as a share of the screen.
    let drift: CGVector
    let tilt: Double
    let size: CGFloat
    let leading: Bool
    let seed: Int

    /// Words a second: fast lines get punchy scenes, slow ones gentle.
    static func energy(_ line: Lyrics.Line) -> Double {
        let end = line.end > line.time ? line.end : (line.words.last?.end ?? line.time + 3)
        return Double(max(line.words.count, 1)) / max(0.4, end - line.time)
    }

    static func make(_ lines: [Lyrics.Line], _ i: Int, reduceMotion: Bool) -> KineticPlan {
        let line = lines[i]
        var rng = Seeded(line.id &* 7919 &+ line.text.count)
        var scene = base(line)
        if i > 0, base(lines[i - 1]) == scene { scene = alternative(line, not: scene) }
        if line.isBackground { scene = .drift }

        // Somewhere new each time: one of six zones, never the previous line's, with a bit of jitter.
        let zones = [CGPoint(x: 0.32, y: 0.26), CGPoint(x: 0.68, y: 0.3), CGPoint(x: 0.5, y: 0.46),
                     CGPoint(x: 0.3, y: 0.6), CGPoint(x: 0.7, y: 0.64), CGPoint(x: 0.5, y: 0.74)]
        var zone = Int(rng.next() * 6) % 6
        if i > 0 { let before = zoneOf(lines[i - 1]); if zone == before { zone = (zone + 2) % 6 } }
        let z = zones[zone]
        let anchor = CGPoint(x: z.x + rng.range(-0.05, 0.05), y: z.y + rng.range(-0.04, 0.04))

        let speed = reduceMotion ? 0 : rng.range(0.006, 0.016)
        let angle = rng.range(0, 2 * .pi)
        let chars = CGFloat(line.text.count)
        let size: CGFloat = switch scene {
        case .drift: line.isBackground ? 22 : (chars < 18 ? 46 : chars < 34 ? 38 : 31)
        case .stack: 0 // fitted to the screen width when drawn
        case .scatter: chars < 24 ? 40 : 32
        case .vertical: chars < 20 ? 54 : 42
        case .punch: 0
        case .typewriter: chars < 30 ? 26 : 22
        }
        return KineticPlan(scene: scene, anchor: anchor, drift: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                           tilt: reduceMotion || scene == .typewriter ? 0 : rng.range(-5, 5), size: size,
                           leading: anchor.x < 0.5, seed: line.id)
    }

    /// The scene a line would have on its own, from its pace and length.
    private static func base(_ line: Lyrics.Line) -> KineticScene {
        var rng = Seeded(line.id &* 31 &+ 17)
        return rng.pick(candidates(line))
    }

    private static func alternative(_ line: Lyrics.Line, not scene: KineticScene) -> KineticScene {
        let others = candidates(line).filter { $0 != scene }
        var rng = Seeded(line.id &* 131 &+ 5)
        return others.isEmpty ? (scene == .drift ? .typewriter : .drift) : rng.pick(others)
    }

    private static func candidates(_ line: Lyrics.Line) -> [KineticScene] {
        let e = energy(line), words = line.words.count, chars = line.text.count
        var list: [KineticScene] = e > 3 ? [.punch, .scatter, .stack, .punch]
            : e < 1.4 ? [.drift, .vertical, .typewriter, .drift] : [.drift, .stack, .scatter, .typewriter, .vertical]
        if chars > 38 { list.removeAll { $0 == .vertical || $0 == .punch } }
        if words > 6 { list.removeAll { $0 == .stack } }
        if words > 9 || words < 2 { list.removeAll { $0 == .scatter } }
        return list.isEmpty ? [.drift] : list
    }

    private static func zoneOf(_ line: Lyrics.Line) -> Int {
        var rng = Seeded(line.id &* 7919 &+ line.text.count) // the same first draw `make` uses for its zone
        return Int(rng.next() * 6) % 6
    }
}
