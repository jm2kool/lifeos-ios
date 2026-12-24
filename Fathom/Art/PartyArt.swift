import Foundation

/// One firework. It climbs, opens softly, and drifts down.
struct Firework {
    enum Shape: Int, CaseIterable { case ball, ring, willow, heart, star, jelly }
    let from: Pt, to: Pt, shape: Shape, color: RGBA, other: RGBA, size: Double
    /// Below zero it's still on its way up.
    var age: Double
    static let climb = 0.75, life = 2.7
    private struct Ray { var dir: Pt, far: Double, other = false }
    private let rays: [Ray]

    static let colors: [RGBA] = ["#FFD27A", "#FF8BD0", "#7CF5E0", "#8FC8FF", "#C3A4FF", "#FF9F7A", "#FFF0B8"].map { RGBA($0) }

    init(from: Pt, to: Pt, size: Double, calm: Bool, _ dice: inout Seed) {
        self.from = from; self.to = to; self.size = size
        shape = dice.pick(Shape.allCases)
        color = dice.pick(Firework.colors); other = dice.pick(Firework.colors)
        age = calm ? 0 : -Firework.climb
        rays = Firework.rays(shape, lean: dice.range(-0.6...0.6), flat: dice.range(0.45...0.95))
    }

    private static func rays(_ shape: Shape, lean: Double, flat: Double) -> [Ray] {
        let round = 2 * Double.pi, golden = 2.39996
        var r: [Ray] = []
        switch shape {
        case .ball:
            for i in 0..<34 { r.append(Ray(dir: .polar(Double(i) * golden, 1), far: 0.28 + 0.72 * (Double(i) / 33).squareRoot(), other: i % 3 == 0)) }
        case .ring:
            for i in 0..<22 {
                let p = Pt.polar(Double(i) / 22 * round, 1), y = p.y * flat
                r.append(Ray(dir: Pt(p.x * cos(lean) - y * sin(lean), p.x * sin(lean) + y * cos(lean)), far: 1))
            }
            for i in 0..<8 { r.append(Ray(dir: .polar(Double(i) / 8 * round, 1), far: 0.34, other: true)) }
        case .willow:
            for i in 0..<22 { r.append(Ray(dir: .polar(Double(i) * golden, 1), far: 0.45 + 0.125 * Double(i % 5))) }
        case .heart:
            for i in 0..<30 {
                let a = Double(i) / 30 * round, x = pow(sin(a), 3)
                let y: Double = 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)
                r.append(Ray(dir: Pt(x, -y / 16), far: 0.95))
            }
        case .star:
            for i in 0..<30 {
                let q = abs(Double(i % 6) / 6 - 0.5) * 2
                r.append(Ray(dir: .polar(Double(i) / 30 * round - .pi / 2, 1), far: 0.42 + 0.58 * q, other: i % 6 == 0))
            }
        case .jelly:
            // Somebody insisted.
            for i in 0..<17 { r.append(Ray(dir: .polar(.pi * (1 + Double(i) / 16), 1), far: 0.8)) }
            for i in 0..<7 { r.append(Ray(dir: Pt(-0.72 + Double(i) * 0.24, 0.06), far: 1)) }
            for arm in 0..<4 {
                for i in 1..<5 {
                    let q = Double(i), a = Double(arm), sway = sin(q * 1.6 + a) * 0.08
                    r.append(Ray(dir: Pt(-0.51 + a * 0.34 + sway, 0.06 + q * 0.23), far: 1, other: true))
                }
            }
        }
        return r
    }

    func draw(_ b: Brush, calm: Bool) {
        if age < 0 {
            let q = 1 + age / Firework.climb, e = 1 - (1 - q) * (1 - q), p = from + (to - from) * e, back = from + (to - from) * max(0, e - 0.14)
            b.stroke(Outline([.move(back), .line(p)]), .linear([Stop(color.alpha(0), 0), Stop(color.lighter(0.5).alpha(0.8), 1)], from: back, to: p), 2, glow: true)
            b.light(p, 9, color.alpha(0.6))
            return
        }
        let q = age / Firework.life, fade = calm ? sin(.pi * min(1, q)) : (1 - pow(min(1, q), 2.4)) * min(1, age * 14)
        guard fade > 0.01 else { return }
        // A soft bloom of light, never a flash.
        b.light(to, size * 1.9, color.alpha((calm ? 0.12 : 0.2) * fade * min(1, age * 5)))
        for (i, r) in rays.enumerated() {
            let p = place(r.dir, r.far, age), twinkle = q > 0.55 && !calm ? 0.55 + 0.45 * sin(age * 21 + Double(i) * 2.4) : 1
            // Painted, not added, or a bright sky would wash the colour out of it.
            let c = (r.other ? other : color).alpha(fade * twinkle), wide = (shape == .willow ? 2.2 : 3.5) * (1 - q * 0.35)
            // The tails go first, then the sparks.
            let back = place(r.dir, r.far, shape == .willow || shape == .ball ? age * 0.35 : max(0, age - 0.12 - 0.16 * age))
            b.fill(.circle(p, wide * 1.9), c.alpha(0.22))
            if q < (shape == .willow ? 1 : 0.5) { b.stroke(Outline([.move(back), .line(p)]), .linear([Stop(c.alpha(0), 0), Stop(c.alpha(0.85), 1)], from: back, to: p + Pt(0, 0.01)), wide) }
            b.fill(.circle(p, wide * 0.7), c.lighter(0.55))
        }
    }

    private func place(_ dir: Pt, _ k: Double, _ t: Double) -> Pt { to + dir * (size * k * (1 - exp(-3.4 * t))) + Pt(0, t * t * (shape == .willow ? 17 : 7)) }
}

/// The surface at sunrise: sky, sun, clouds, birds, and the water in rows so everyone can sit in it.
enum PartyArt {
    static let rows = 4

    /// `dawn` runs from 0, the last of the night, to 1, the sun well up.
    static func sky(_ b: Brush, _ size: Pt, horizon: Double, dawn: Double, sun: Double, _ t: Double) {
        let W = size.x, k = dawn
        func c(_ a: String, _ z: String) -> RGBA { RGBA(a).mix(RGBA(z), k) }
        let top = -size.y * 0.4
        b.fill(.box(0, top, W, horizon - top + 6, 0), .linear([
            Stop(c("#0B1030", "#25306B"), 0), Stop(c("#0F1538", "#34397F"), 0.3), Stop(c("#241F55", "#6C4F98"), 0.55), Stop(c("#5A2F6B", "#C9689A"), 0.74), Stop(c("#A8506E", "#FF9A85"), 0.88), Stop(c("#E08A62", "#FFD894"), 1),
        ], from: Pt(0, top), to: Pt(0, horizon)))
        for i in 0..<40 {
            let f = Double(i), x = (f * 0.618).truncatingRemainder(dividingBy: 1) * W, y = (f * f * 0.137).truncatingRemainder(dividingBy: 1) * horizon * 0.62
            b.fill(.circle(Pt(x, y), i % 6 == 0 ? 1.3 : 0.8), RGBA("#F2EEFF", (1 - y / horizon) * (0.85 - 0.6 * k) * (0.6 + 0.4 * sin(t * 1.3 + f))), glow: true)
        }
        // The sun, and its long light.
        let s = Pt(W * 0.72, sun)
        b.light(s, W * 0.95, RGBA("#FF9E6B", 0.34 + 0.2 * k))
        b.light(s, W * 0.46, RGBA("#FFC27A", 0.4 + 0.1 * k))
        for i in 0..<14 {
            let a = Double(i) * .pi / 7 + t * 0.025, w = i % 2 == 0 ? 0.07 : 0.035, long = W * (i % 2 == 0 ? 0.95 : 0.7)
            b.fill(.polygon([s, s + .polar(a - w, long), s + .polar(a + w, long)]), .radial([Stop(RGBA("#FFE3AE", 0.17 * k), 0), Stop(RGBA("#FFE3AE", 0), 1)], center: s, radius: long * 0.96), glow: true)
        }
        b.fill(.circle(s, 39), .radial([Stop(RGBA("#FFFFFF"), 0), Stop(RGBA("#FFFBE6"), 0.62), Stop(RGBA("#FFF0BE"), 1)], center: s, radius: 39))
        clouds(b, size, horizon, k, s, t)
        birds(b, size, horizon, k, t)
    }

    private static func clouds(_ b: Brush, _ size: Pt, _ horizon: Double, _ k: Double, _ sun: Pt, _ t: Double) {
        // x, how far up from the horizon, width, thickness
        let all = [(0.1, 0.2, 0.52, 15.0), (0.62, 0.3, 0.6, 18.0), (0.95, 0.13, 0.5, 11.0), (0.32, 0.09, 0.46, 9.0), (0.18, 0.41, 0.34, 11.0)]
        for (i, c) in all.enumerated() {
            let x = (c.0 + t * 0.0016 * (1 + Double(i % 3))).truncatingRemainder(dividingBy: 1.3) * size.x - size.x * 0.08, y = horizon * (1 - c.1), w = c.2 * size.x / 2
            let near = max(0, 1 - (Pt(x, y) - sun).length / (size.x * 0.8))
            let lit = RGBA("#8E5C86").mix(RGBA("#FFC49A"), min(1, 0.25 + 0.5 * k + near * 0.4)), dim = RGBA("#4B3A72").mix(RGBA("#B0648F"), 0.2 + 0.6 * k)
            // Flat underneath, heaped on top, and lit from below, because the sun's down there.
            let n = 7
            var top: [Pt] = []
            for j in 0...n {
                let q = Double(j) / Double(n) * 2 - 1, bump = 0.62 + 0.38 * abs(sin(Double(j * 7 + i * 5)))
                top.append(Pt(x + q * w, y - c.3 * bump * (1 - q * q) * 1.5))
            }
            let shape = Outline.smooth(top + [Pt(x + w * 0.5, y + c.3 * 0.3), Pt(x - w * 0.4, y + c.3 * 0.36)], closed: true)
            b.fill(shape, .linear([Stop(dim.alpha(0.5), 0), Stop(lit.alpha(0.8), 1)], from: Pt(x, y - c.3 * 1.4), to: Pt(x, y + c.3 * 0.4)))
        }
    }

    private static func birds(_ b: Brush, _ size: Pt, _ horizon: Double, _ k: Double, _ t: Double) {
        for i in 0..<5 {
            let f = Double(i), x = ((f * 0.23 + t * (0.012 + f * 0.0014)).truncatingRemainder(dividingBy: 1.2) - 0.1) * size.x, y = horizon * (0.62 + 0.05 * sin(f * 2.1)) + sin(t * 0.7 + f * 2) * 9
            let flap = sin(t * 5.4 + f * 1.7) * (sin(t * 0.5 + f) > -0.2 ? 1 : 0.15), w = 7.5 + f * 0.7
            b.stroke(.smooth([Pt(x - w, y - flap * 3.6), Pt(x - w * 0.45, y - 2.6 - flap * 1.4), Pt(x, y), Pt(x + w * 0.45, y - 2.6 - flap * 1.4), Pt(x + w, y - flap * 3.6)]), RGBA("#2A1F4A", 0.35 + 0.45 * k), 1.6)
        }
    }

    // MARK: Water

    /// How far down the screen each row of water is, from the horizon.
    static func drop(_ row: Int) -> Double { [0, 0.045, 0.115, 0.205][row] }
    static func wave(_ x: Double, _ row: Int, _ size: Pt, horizon: Double, _ t: Double, calm: Bool) -> Double {
        let f = Double(row), k = (row == 0 ? 0.8 : 2.4 + f * 2.2) * (calm ? 0.45 : 1), s = 1 - f * 0.16
        return horizon + drop(row) * size.y + (sin(x * 0.019 * s + t * (0.9 + f * 0.12) + f * 2.2) * 0.65 + sin(x * 0.041 * s - t * 1.3 + f) * 0.35) * k
    }
    static func slope(_ x: Double, _ row: Int, _ size: Pt, horizon: Double, _ t: Double, calm: Bool) -> Double {
        atan((wave(x + 14, row, size, horizon: horizon, t, calm: calm) - wave(x - 14, row, size, horizon: horizon, t, calm: calm)) / 28)
    }

    static func water(_ b: Brush, _ row: Int, _ size: Pt, horizon: Double, dawn: Double, sun: Pt, _ t: Double, calm: Bool, glow: (RGBA, Double)) {
        let line = Outline.smooth(stride(from: -20.0, through: size.x + 20, by: 24).map { Pt($0, wave($0, row, size, horizon: horizon, t, calm: calm)) })
        let y = horizon + drop(row) * size.y, below = row + 1 < rows ? horizon + drop(row + 1) * size.y + 24 : size.y + 10
        let body = Outline(line.steps + [.line(Pt(size.x + 20, below)), .line(Pt(-20, below)), .close])
        let hues: [(String, String)] = [("#8A4A72", "#F2A58C"), ("#4A3468", "#B9719A"), ("#2A2A5C", "#5E5A9E"), ("#141F48", "#2D4C8C")]
        let last = RGBA("#0A1230").mix(RGBA("#0F2A5A"), dawn)
        let c = RGBA(hues[row].0).mix(RGBA(hues[row].1), dawn), n = row + 1 < rows ? RGBA(hues[row + 1].0).mix(RGBA(hues[row + 1].1), dawn) : last
        b.fill(body, .linear([Stop(c, 0), Stop(c.mix(n, row == rows - 1 ? 0.7 : 0.8), 0.55), Stop(n, 1)], from: Pt(0, y - 6), to: Pt(0, below)))
        // Fireworks, seen in the water.
        if glow.1 > 0.01 { b.fill(body, .radial([Stop(glow.0.alpha(0.2 * glow.1), 0), Stop(glow.0.alpha(0), 1)], center: Pt(size.x / 2, y), radius: size.x * 0.75), glow: true) }
        b.stroke(line, RGBA("#FFE9CC", (0.3 + 0.35 * dawn) * (row == 0 ? 0.6 : 1)), 1.1 + Double(row) * 0.35, glow: true)
        // The sun's road, in dashes that come and go.
        let count = row == 0 ? 4 : 7
        for i in 0..<count {
            let f = Double(i), q = (f + 0.5) / Double(count), py = y + 5 + (below - y - 26) * q, wide = (10 + 26 * (Double(row) + q) / 3) * (0.6 + 0.4 * sin(t * 1.7 + f * 2.6 + Double(row)))
            let px = sun.x + sin(t * 0.8 + f * 1.9 + Double(row) * 3) * 9
            b.stroke(.smooth([Pt(px - wide, py), Pt(px, py + 1.6), Pt(px + wide, py)]), RGBA("#FFE0A0", (0.24 + 0.42 * dawn) * (1 - Double(row) * 0.17)), 1.8 + Double(row) * 0.5, glow: true)
        }
        // And smaller ones everywhere else.
        for i in 0..<5 where row > 0 {
            let f = Double(i), x = (f * 0.236 + Double(row) * 0.11).truncatingRemainder(dividingBy: 1) * size.x + sin(t * 0.4 + f) * 8, long = 9 + 8 * sin(t * 0.9 + f * 2), py = y + 16 + f.truncatingRemainder(dividingBy: 3) * 11
            if long > 3 { b.stroke(.smooth([Pt(x - long, py), Pt(x, py + 1.5), Pt(x + long, py)]), RGBA("#FFE9DC", 0.2), 1.3, glow: true) }
        }
    }

    // MARK: Bits and pieces

    /// Little flags on a string, from one place to another.
    static func bunting(_ b: Brush, _ from: Pt, _ to: Pt, sag: Double, _ t: Double) {
        func at(_ q: Double) -> Pt { from + (to - from) * q + Pt(0, sag * 4 * q * (1 - q)) }
        b.stroke(.smooth((0...6).map { at(Double($0) / 6) }), RGBA("#FFF4DC", 0.8), 1)
        for i in 0..<6 {
            let p = at((Double(i) + 0.6) / 6.2), flap = sin(t * 3.2 + Double(i) * 1.1) * 1.8
            b.fill(.polygon([p + Pt(-4, 0), p + Pt(4, 0), p + Pt(flap, 9)]), Firework.colors[(i * 3 + 1) % Firework.colors.count])
        }
    }

    /// A gull who heard there was a party.
    static func gull(_ b: Brush, _ t: Double) {
        let nod = sin(t * 2.4) * 0.05
        for x in [-0.12, 0.1] { b.stroke(Outline([.move(Pt(x, 0.42)), .line(Pt(x, 0.8))]), RGBA("#FF9F5A"), 0.08) }
        b.fill(.smooth([Pt(-0.95, 0.02), Pt(-0.4, -0.22), Pt(0.2, -0.3), Pt(0.55, 0.02), Pt(0.3, 0.42), Pt(-0.2, 0.46)], closed: true), .linear([Stop(RGBA("#FFFFFF"), 0), Stop(RGBA("#C9C6DE"), 1)], from: Pt(0, -0.3), to: Pt(0, 0.5)))
        b.fill(.smooth([Pt(-1.05, 0), Pt(-0.4, -0.16), Pt(0.16, -0.06), Pt(-0.1, 0.24), Pt(-0.6, 0.18)], closed: true), RGBA("#8E93B4"))
        let h = b.at(Pt(0.46, -0.42), angle: nod)
        h.fill(.circle(.zero, 0.31), RGBA("#FFFFFF"))
        h.fill(.polygon([Pt(0.26, -0.06), Pt(0.66, 0.06), Pt(0.26, 0.13)]), RGBA("#FFB04D"))
        h.fill(.circle(Pt(0.1, -0.05), 0.055), RGBA("#1A1626"))
        h.fill(.polygon([Pt(-0.2, -0.24), Pt(0.02, -0.82), Pt(0.2, -0.24)]), .linear([Stop(RGBA("#7CF5E0"), 0), Stop(RGBA("#3A9CC4"), 1)], from: Pt(-0.2, 0), to: Pt(0.2, 0)))
        h.fill(.circle(Pt(0.02, -0.84), 0.09), RGBA("#FFF4CF"))
    }
}
