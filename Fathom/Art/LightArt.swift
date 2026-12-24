import Foundation

/// The light that grows on a dive with no limit. Its id decides what it will be, and the time under how much of it there is.
struct LightArt {
    private var folds: Int, hue: Double, spin: Double, bend: Double, slim: Double, reach: Double, beads: Int, forked: Bool, style: Int

    init(_ id: UUID) {
        var s = Seed(id)
        for _ in 0..<3 { _ = s.unit() }
        style = Int(s.unit() * 3.99)
        folds = [5, 7, 4, 6][style] + Int(s.unit() * [4.99, 6.99, 3.99, 4.99][style])
        hue = s.unit()
        spin = s.unit() < 0.5 ? -1 : 1
        // Broad petals, needles, loops with a pearl in them, or curling arms.
        bend = style == 3 ? spin * s.range(1.6...2.6) : s.range(-0.5...0.5)
        slim = [s.range(0.7...1.1), s.range(0.24...0.36), s.range(0.9...1.3), s.range(0.45...0.7)][style]
        reach = s.range(0.46...0.6)
        beads = 1 + Int(s.unit() * 2.99)
        forked = s.unit() < 0.5
    }

    private func ink(_ k: Double) -> RGBA { Glow.ink(hue + k) }

    /// How much of a step is there: it unfolds over the ten minutes before it counts.
    private static func grown(_ step: Int, _ seconds: Double) -> Double {
        let k = max(0, min(1, (seconds / 60 - Double(Light.steps[step]) + 10) / 10))
        return k * k * (3 - 2 * k)
    }

    /// Around (0, 0), about radius 1 when it's fully grown.
    func draw(_ b: Brush, seconds: Double, _ t: Double) {
        let g = (0..<5).map { Self.grown($0, seconds) }
        let seed = max(0, min(1, (seconds - 240) / 420))
        guard seed > 0 else { return }
        let beat = 1 + 0.05 * sin(t * 1.5), full = 0.5 + 0.12 * g.reduce(0, +)
        b.light(.zero, full * 2.1 * beat, ink(0).alpha(0.34 * seed))
        b.light(.zero, full * 1.1 * beat, ink(0.22).alpha(0.3 * seed))
        if g[4] > 0 { sun(b, g[4], t) }
        if g[3] > 0 { crown(b, g[3], t) }
        if g[2] > 0 { halo(b, g[2], t) }
        if g[1] > 0 { petals(b, g[1], t, count: folds, long: reach, wide: 0.17 * slim, turn: t * 0.1 * spin, shade: 0.24) }
        if g[0] > 0 { petals(b, g[0], t, count: folds, long: reach * 0.58, wide: 0.11 * slim, turn: -t * 0.16 * spin + .pi / Double(folds), shade: 0.05) }
        b.light(.zero, 0.2 * beat, RGBA.white.alpha(0.55 * seed))
        b.fill(.circle(.zero, 0.055 * (0.7 + 0.3 * seed) * beat), RGBA.white.alpha(seed), glow: true)
    }

    private func petals(_ b: Brush, _ k: Double, _ t: Double, count: Int, long: Double, wide: Double, turn: Double, shade: Double) {
        let l = long * k * (1 + 0.04 * sin(t * 1.5 + shade * 9))
        for i in 0..<count {
            let a = Double(i) / Double(count) * 2 * .pi + turn, c = ink(shade + 0.12 * sin(Double(i) / Double(count) * 2 * .pi))
            let p = b.at(.zero, angle: a)
            let tip = Pt(l, bend * 0.22 * l)
            let shape = Outline([.move(Pt(0.05, 0)), .curve(Pt(l * 0.35, -wide * 1.5), Pt(l * 0.8, -wide), tip), .curve(Pt(l * 0.8, wide * 1.2), Pt(l * 0.35, wide * 1.5), Pt(0.05, 0)), .close])
            p.fill(shape, .linear([Stop(c.alpha(0.1 * k), 0), Stop(c.alpha(0.42 * k), 0.6), Stop(c.alpha(0.12 * k), 1)], from: .zero, to: tip), glow: true)
            p.stroke(shape, c.lighter(0.35).alpha(0.85 * k), 0.013, glow: true)
            p.stroke(Outline([.move(Pt(0.12, 0)), .curve(Pt(l * 0.4, 0), Pt(l * 0.7, bend * 0.1 * l), tip * 0.86)]), c.lighter(0.6).alpha(0.5 * k), 0.008, glow: true)
            if style == 2 { p.fill(.circle(Pt(l * 0.66, bend * 0.1 * l), wide * 0.34), c.lighter(0.5).alpha(0.75 * k), glow: true) }
            p.light(tip, 0.075, c.alpha(0.7 * k))
            p.fill(.circle(tip, 0.017), RGBA.white.alpha(0.9 * k), glow: true)
        }
    }

    private func halo(_ b: Brush, _ k: Double, _ t: Double) {
        let r = 0.7 * (0.8 + 0.2 * k), n = folds * (1 + beads)
        b.stroke(.circle(.zero, r), ink(0.4).alpha(0.22 * k), 0.05, glow: true)
        b.stroke(.circle(.zero, r), ink(0.4).lighter(0.4).alpha(0.8 * k), 0.011, glow: true)
        for i in 0..<n {
            let p = Pt.polar(Double(i) / Double(n) * 2 * .pi + t * 0.07 * spin, r), big = i % (1 + beads) == 0
            if big { b.light(p, 0.1, ink(0.4).alpha(0.6 * k)) }
            b.fill(.circle(p, big ? 0.027 : 0.013), ink(0.4).lighter(0.7).alpha(k * (0.7 + 0.3 * sin(t * 2 + Double(i)))), glow: true)
        }
    }

    private func crown(_ b: Brush, _ k: Double, _ t: Double) {
        let n = folds * 2
        for i in 0..<n {
            let long = i % 2 == 0, p = b.at(.zero, angle: (Double(i) + 0.5) / Double(n) * 2 * .pi - t * 0.05 * spin)
            let from = 0.74, to = from + (long ? 0.25 : 0.14) * k, c = ink(0.58 + (long ? 0 : 0.12))
            p.fill(.polygon([Pt(from, -0.035), Pt(to, 0), Pt(from, 0.035)]), .linear([Stop(c.alpha(0.25 * k), 0), Stop(c.lighter(0.4).alpha(0.9 * k), 1)], from: Pt(from, 0), to: Pt(to, 0)), glow: true)
            if long, forked { for s in [-1.0, 1] { p.stroke(Outline([.move(Pt(from + 0.06, 0)), .curve(Pt(from + 0.12, s * 0.02), Pt(from + 0.15, s * 0.05), Pt(from + 0.16, s * 0.1 * k))]), c.lighter(0.4).alpha(0.7 * k), 0.01, glow: true) } }
            if long { p.light(Pt(to, 0), 0.07, c.alpha(0.8 * k)); p.fill(.circle(Pt(to, 0), 0.016), RGBA.white.alpha(k), glow: true) }
        }
    }

    /// The last of it: long soft rays, turning slowly, and a gold heart.
    private func sun(_ b: Brush, _ k: Double, _ t: Double) {
        b.light(.zero, 1.75, RGBA.lamp.alpha(0.2 * k))
        for i in 0..<(folds * 2) {
            let a = Double(i) / Double(folds * 2) * 2 * .pi + t * 0.035 * spin, long = 1.35 + 0.16 * sin(t * 0.7 + Double(i) * 2.1), p = b.at(.zero, angle: a)
            p.fill(.polygon([Pt(0.1, -0.02), Pt(long, -0.085), Pt(long, 0.085), Pt(0.1, 0.02)]), .linear([Stop(RGBA.lamp.alpha(0), 0), Stop(RGBA.lamp.alpha(0.2 * k), 0.5), Stop(RGBA.lamp.alpha(0), 1)], from: Pt(0.1, 0), to: Pt(long, 0)), glow: true)
        }
        b.light(.zero, 0.55, RGBA.lamp.alpha(0.3 * k))
    }
}
