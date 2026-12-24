import Foundation

/// What the sea does for a dive with no limit: the line lets go, and everything that makes its own light wakes up.
struct Glow {
    /// The light of living things, cool on purpose: the lamp stays the only warm one.
    static let colors = ["#7CF5E0", "#6FB8FF", "#A98BFF", "#FF8BD0"]
    private static let inks = colors.map { RGBA($0) }

    /// Any place on the wheel, going round and round.
    static func ink(_ k: Double) -> RGBA {
        let n = Double(inks.count), x = (k - k.rounded(.down)) * n, i = Int(x) % inks.count
        return inks[i].mix(inks[(i + 1) % inks.count], x - x.rounded(.down))
    }

    /// The same number between 0 and 1 for the same speck, every time.
    private static func any(_ f: Double) -> Double { let x = sin(f * 12.9898 + 4.1) * 43758.5453; return x - x.rounded(.down) }

    private(set) var strength = 0.0
    private var burst = 0.0

    mutating func wake() { burst = 1 }

    mutating func step(to goal: Double, _ dt: Double) {
        strength += (goal - strength) * min(1, dt * (goal > strength ? 5 : 2.2))
        burst = max(0, burst - dt * 0.62)
    }

    private var lit: Double { min(1.25, strength + burst * 0.7) }

    /// Long curtains of light, far behind the sub.
    func curtains(_ b: Brush, _ size: Pt, _ t: Double) {
        guard lit > 0.01 else { return }
        for r in 0..<3 {
            let f = Double(r)
            let line = (0...8).map { j -> Pt in
                let q = Double(j) / 8
                return Pt(size.x * (0.1 + 0.4 * f) + sin(q * 4.2 + t * 0.42 + f * 1.9) * size.x * 0.2, size.y * (1.06 - 1.12 * q))
            }
            let shades = stride(from: 0.0, through: 1.0, by: 0.25).map { q in Stop(Self.ink(q * 0.7 + f * 0.3 - t * 0.09).alpha(lit * 0.034 * sin(.pi * (0.12 + q * 0.76))), q) }
            for wide in [0.56, 0.46, 0.37, 0.29, 0.21, 0.14, 0.08, 0.035] {
                b.fill(.ribbon(line) { q in size.x * wide * (0.35 + 0.65 * sin(.pi * q)) * (1 + 0.25 * sin(t * 0.8 + q * 7 + f)) }, .linear(shades, from: Pt(0, size.y), to: .zero), glow: true)
            }
        }
    }

    /// Plankton, winding up around the sub. Half of it passes behind and half in front.
    func plankton(_ b: Brush, _ size: Pt, around sub: Pt, _ scale: Double, _ t: Double, front: Bool) {
        guard lit > 0.01 else { return }
        for i in 0..<64 {
            let f = Double(i), a = Self.any(f), c = Self.any(f + 100)
            let up = (a + t * (0.045 + 0.05 * c)).truncatingRemainder(dividingBy: 1)
            let turn = t * (0.5 + c * 0.7) + Self.any(f + 200) * 6.28 + up * 5
            guard (sin(turn) > 0) == front else { continue }
            let near = 0.5 + 0.5 * sin(turn)
            let p = Pt(sub.x + cos(turn) * (scale * 1.25 + c * size.x * 0.3), size.y * (1.04 - 1.08 * up))
            let k = lit * sin(.pi * up) * (0.3 + 0.7 * near), ink = Self.ink(up + a * 0.4 - t * 0.12), r = 0.8 + near * (1.1 + c * 1.5)
            b.light(p, r * 4.5, ink.alpha(k * 0.42))
            b.fill(.circle(p, r), ink.lighter(0.45).alpha(k), glow: true)
        }
        guard front else { return }
        for i in 0..<3 {
            let from = Double(i) * 0.14, q = (1 - burst - from) / (1 - from)
            if burst > 0, q > 0 { b.stroke(.circle(sub, scale * 1.1 + q * size.y * 0.55), Self.ink(q * 0.8 + from * 2).alpha(pow(1 - q, 1.7) * 0.9), 2 + 7 * (1 - q), glow: true) }
        }
    }

    /// A rim of light around the hull.
    func halo(_ b: Brush, _ sub: Pt, _ scale: Double, _ t: Double) {
        guard lit > 0.01 else { return }
        for i in 0..<4 { b.light(sub + .polar(t * 0.9 + Double(i) * .pi / 2, scale * 0.75), scale * 1.9, Self.ink(Double(i) / 4 + t * 0.1).alpha(0.3 * lit)) }
    }
}

/// Bubbles: from the sub when it's thrown about, and from wherever you poke the water.
struct Bubbles {
    private struct One { var at: Pt, r: Double, age = 0.0, life: Double, sway: Double }
    private var all: [One] = []
    private var due = 0.0

    mutating func puff(_ p: Pt, _ n: Int, spread: Double, _ dice: inout Seed) {
        for _ in 0..<min(n, 70 - all.count) where all.count < 70 {
            all.append(One(at: p + Pt(dice.range(-spread...spread), dice.range(-spread...spread) * 0.6), r: dice.range(1.4...5.2), life: dice.range(1.1...2.6), sway: dice.range(0...6.28)))
        }
    }

    /// A trail, thicker the faster it goes.
    mutating func trail(_ p: Pt, speed: Double, _ dt: Double, _ dice: inout Seed) {
        guard speed > 90 else { return due = 0 }
        due += dt * min(34, speed * 0.05)
        while due >= 1 { due -= 1; puff(p, 1, spread: 24, &dice) }
    }

    mutating func step(_ dt: Double, _ t: Double, surface: Double) {
        for i in all.indices {
            all[i].age += dt
            all[i].at = all[i].at + Pt(sin(t * 4 + all[i].sway) * 15, -46 - all[i].r * 12) * dt
        }
        all.removeAll { $0.age > $0.life || $0.at.y < surface + 4 }
    }

    func draw(_ b: Brush) {
        for o in all {
            let k = min(1, o.age * 8) * min(1, (o.life - o.age) * 3), r = o.r * (0.8 + 0.25 * o.age)
            b.fill(.circle(o.at, r), RGBA("#BFE9FF", 0.1 * k), glow: true)
            b.stroke(.circle(o.at, r), RGBA("#D3EEFB", 0.55 * k), 0.9)
            b.fill(.circle(o.at + Pt(-r * 0.35, -r * 0.35), r * 0.22), RGBA.white.alpha(0.8 * k))
        }
    }
}
