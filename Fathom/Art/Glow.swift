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
    /// A subject's sea lights up in that subject's colour, with only a hint of the rest.
    var tint = RGBA("#7CF5E0"), tinted = 0.0
    private func ink(_ k: Double) -> RGBA { let i = Self.ink(k); return tinted < 0.01 ? i : i.mix(tint.mix(i, 0.26), tinted) }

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
            let shades = stride(from: 0.0, through: 1.0, by: 0.25).map { q in Stop(ink(q * 0.7 + f * 0.3 - t * 0.09).alpha(lit * 0.034 * sin(.pi * (0.12 + q * 0.76))), q) }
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
            let k = lit * sin(.pi * up) * (0.3 + 0.7 * near), shade = ink(up + a * 0.4 - t * 0.12), r = 0.8 + near * (1.1 + c * 1.5)
            b.light(p, r * 4.5, shade.alpha(k * 0.42))
            b.fill(.circle(p, r), shade.lighter(0.45).alpha(k), glow: true)
        }
        guard front else { return }
        for i in 0..<3 {
            let from = Double(i) * 0.14, q = (1 - burst - from) / (1 - from)
            if burst > 0, q > 0 { b.stroke(.circle(sub, scale * 1.1 + q * size.y * 0.55), ink(q * 0.8 + from * 2).alpha(pow(1 - q, 1.7) * 0.9), 2 + 7 * (1 - q), glow: true) }
        }
    }

    /// A rim of light around the hull.
    func halo(_ b: Brush, _ sub: Pt, _ scale: Double, _ t: Double) {
        guard lit > 0.01 else { return }
        for i in 0..<4 { b.light(sub + .polar(t * 0.9 + Double(i) * .pi / 2, scale * 0.75), scale * 1.9, ink(Double(i) / 4 + t * 0.1).alpha(0.3 * lit)) }
    }
}

/// The plankton that lights up at night when something goes by. Hardly there when the water's still.
struct Plankton {
    private struct Dot { var x, y, z, hue: Double, stirred = 0.0 }
    private struct Wisp { var at: Pt, drift: Pt, r: Double, hue: Double, age = 0.0, life: Double }
    private static let inks = [RGBA("#7CF5E0"), RGBA("#6FD3FF"), RGBA("#6FA8FF"), RGBA("#A98BFF")]

    private var dots: [Dot] = []
    /// What's been churned up, left hanging where it was.
    private var wisps: [Wisp] = []
    private var strength = 0.0, settled = false
    private var seen: [String: Pt] = [:]
    private var due = 0.0

    init() {
        var d = Seed(1_977)
        dots = (0..<58).map { _ in Dot(x: d.unit(), y: d.unit(), z: d.range(0.35...1), hue: d.unit()) }
    }

    mutating func step(to goal: Double, fall: Double, _ size: Pt, _ dt: Double, calm: Bool, stirred: (Pt) -> Double) {
        strength += (goal - strength) * (settled ? min(1, dt * 1.2) : 1)
        settled = true
        for i in wisps.indices {
            wisps[i].age += dt
            wisps[i].at = wisps[i].at + (wisps[i].drift - Pt(0, fall * 0.5)) * dt
            wisps[i].drift = wisps[i].drift * (1 - min(1, dt * 1.6))
        }
        wisps.removeAll { $0.age > $0.life }
        guard strength > 0.01 else { return }
        for i in dots.indices {
            dots[i].y -= (fall * 0.8 * dots[i].z + (calm ? 0 : 2)) / size.y * dt
            if !calm { dots[i].x += sin(dots[i].y * 9 + dots[i].hue * 20) * 0.006 * dt }
            if dots[i].y < -0.03 { dots[i].y += 1.06; dots[i].x = (dots[i].x + 0.382).truncatingRemainder(dividingBy: 1) }
            if dots[i].y > 1.03 { dots[i].y -= 1.06 }
            let want = max(0, min(1, stirred(Pt(dots[i].x * size.x, dots[i].y * size.y))))
            dots[i].stirred += (want - dots[i].stirred) * min(1, dt * (want > dots[i].stirred ? 12 : 1.1))
        }
    }

    /// Something moving through it leaves a trail. `who` keeps the sub's and the finger's apart.
    mutating func wake(_ who: String, at p: Pt?, spread: Double, _ dt: Double, _ dice: inout Seed) {
        let before = seen[who]
        seen[who] = p
        guard strength > 0.05, let p, let before, dt > 0 else { return }
        let moved = p - before, pace = moved.length / dt
        guard pace > 70, pace < 9_000 else { return }
        due += moved.length / 9 * min(1, strength * 1.5)
        while due >= 1 {
            due -= 1
            guard wisps.count < 64 else { continue }
            wisps.append(Wisp(at: before + moved * dice.unit() + .polar(dice.range(0...6.28), spread * dice.unit().squareRoot()), drift: moved * (0.12 / dt) + Pt(dice.range(-9...9), dice.range(-9...9)),
                              r: dice.range(0.8...2.3), hue: dice.unit(), life: dice.range(1...2.6)))
        }
    }

    func draw(_ b: Brush, _ size: Pt, _ t: Double, words: Double, surface: Double) {
        guard strength > 0.01 else { return }
        // Two faint clouds of it, too small to see one by one.
        for f in [0.0, 1] {
            let p = Pt(size.x * (0.2 + 0.62 * f + 0.05 * sin(t * 0.07 + f)), size.y * (0.86 - 0.42 * f + 0.02 * sin(t * 0.11 + f * 2)))
            b.light(p, size.x * 0.5, Self.inks[f == 0 ? 1 : 0].alpha(0.075 * strength))
        }
        for d in dots {
            let p = Pt(d.x * size.x, d.y * size.y), twinkle = 0.5 + 0.5 * sin(t * (0.5 + d.hue) + d.hue * 40)
            guard p.y > surface else { continue }
            // It keeps out of the way of anything you're reading.
            let k = strength * (0.14 + 0.66 * twinkle * d.z + d.stirred * 0.9) * (p.y < words ? 0.4 : 1)
            spark(b, p, 0.7 + d.z * 0.9 + d.stirred, d.hue, min(1, k))
        }
        for w in wisps where w.at.y > surface { spark(b, w.at, w.r, w.hue, min(1, w.age * 14) * pow(1 - w.age / w.life, 1.4) * min(1, 0.35 + strength)) }
    }

    private func spark(_ b: Brush, _ p: Pt, _ r: Double, _ hue: Double, _ k: Double) {
        guard k > 0.03 else { return }
        let ink = Self.inks[Int(hue * 3.999)]
        if k > 0.24 { b.light(p, r * 6.5, ink.alpha(0.5 * k)) }
        b.fill(.circle(p, r), ink.lighter(0.4).alpha(k), glow: true)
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
