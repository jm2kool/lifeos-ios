import Foundation

/// What you're lying on or holding while you're settled in the aquarium. The same measurements as `ReaderArt`: your feet at (0, 0).
enum LoungeArt {
    private static func soft(_ x: Double, _ a: Double, _ z: Double) -> Double { let k = max(0, min(1, (x - a) / (z - a))); return k * k * (3 - 2 * k) }
    /// Things arrive a little before you need them, with a small bounce.
    private static func pop(_ rest: Double, _ a: Double, _ z: Double) -> Double { let k = soft(rest, a, z); return k * (1 + 0.14 * sin(.pi * k)) }

    static func behind(_ b: Brush, _ l: Lounge, _ t: Double, _ rest: Double) {
        switch l {
        case .crossed: mat(b, pop(rest, 0.05, 0.4))
        case .back: pillow(b, Pt(-0.86, 0), 0.52, 0.3, RGBA("#4E9C94"), pop(rest, 0.2, 0.55))
        case .nap: pillow(b, Pt(-0.9, 0), 0.62, 0.36, RGBA("#E9DCC0"), pop(rest, 0.2, 0.55))
        case .slump: bag(b, pop(rest, 0, 0.35), sunk: soft(rest, 0.5, 0.95))
        case .ring: ring(b, t, rest, front: false)
        case .tea: stool(b, pop(rest, 0, 0.35))
        case .tummy: rug(b, pop(rest, 0.1, 0.5))
        case .knees, .handstand: break
        }
    }

    static func front(_ b: Brush, _ l: Lounge, _ t: Double, _ rest: Double) {
        guard l == .nap else { return }
        blanket(b, t, soft(rest, 0.55, 1))
        let k = max(0, (rest - 0.9) * 10)
        guard k > 0 else { return }
        for i in 0..<3 {
            let q = (t * 0.28 + Double(i) / 3).truncatingRemainder(dividingBy: 1), s = 0.1 + 0.13 * q
            let z = b.at(Pt(-0.7 + 0.45 * q + 0.08 * sin(q * 7), -1.25 - 0.95 * q), scale: s, angle: -0.15 + 0.2 * sin(q * 5), strength: k * sin(.pi * q))
            z.stroke(Outline([.move(Pt(-0.7, -0.8)), .line(Pt(0.7, -0.8)), .line(Pt(-0.7, 0.8)), .line(Pt(0.7, 0.8))]), RGBA("#DCEBFF"), 0.34)
        }
    }

    // MARK: Soft things

    private static func cloth(_ c: RGBA, _ at: Pt, _ r: Double) -> Paint { .radial([Stop(c.lighter(0.3), 0), Stop(c, 0.5), Stop(c.darker(0.42), 1)], center: at, radius: r) }

    private static func mat(_ b: Brush, _ k: Double) {
        guard k > 0.01 else { return }
        let c = RGBA("#B5523B"), n = b.at(Pt(0, -0.02), scale: k)
        n.fill(.ellipse(Pt(0, 0.06), 0.98, 0.17), RGBA.black.alpha(0.3))
        n.fill(.smooth([Pt(-0.94, 0.02), Pt(-0.8, -0.13), Pt(0, -0.17), Pt(0.8, -0.13), Pt(0.94, 0.02), Pt(0.78, 0.13), Pt(0, 0.16), Pt(-0.78, 0.13)], closed: true), cloth(c, Pt(-0.2, -0.14), 1.2))
        n.stroke(.ellipse(Pt(0, -0.02), 0.72, 0.09), RGBA("#F3D59B", 0.8), 0.03)
        for s in [-1.0, 1] { for i in 0..<3 { n.stroke(Outline([.move(Pt(s * 0.92, 0.02)), .line(Pt(s * (1.02 + Double(i) * 0.02), 0.02 + Double(i) * 0.04))]), RGBA("#F3D59B"), 0.03) } }
    }

    private static func rug(_ b: Brush, _ k: Double) {
        guard k > 0.01 else { return }
        let n = b.at(Pt(0, 0.02), scale: k), c = RGBA("#3F7F93")
        n.fill(.ellipse(Pt(0, 0.02), 1.42, 0.17), RGBA.black.alpha(0.25))
        n.fill(.ellipse(.zero, 1.4, 0.155), cloth(c, Pt(-0.2, -0.1), 1.6))
        n.stroke(.ellipse(.zero, 1.24, 0.12), RGBA("#F6E2B8", 0.75), 0.03)
        n.stroke(.ellipse(.zero, 1.02, 0.09), RGBA("#F6E2B8", 0.35), 0.03)
    }

    private static func pillow(_ b: Brush, _ at: Pt, _ w: Double, _ h: Double, _ c: RGBA, _ k: Double) {
        guard k > 0.01 else { return }
        let n = b.at(at, scale: k)
        n.fill(.ellipse(Pt(0, 0.02), w * 1.05, 0.07), RGBA.black.alpha(0.3))
        n.fill(.smooth([Pt(-w, -h * 0.95), Pt(-w * 0.5, -h * 0.98), Pt(0, -h * 0.78), Pt(w * 0.5, -h * 0.98), Pt(w, -h * 0.9), Pt(w * 0.95, -h * 0.4), Pt(w, 0.02), Pt(0, 0.04), Pt(-w, 0.02), Pt(-w * 0.95, -h * 0.4)], closed: true), cloth(c, Pt(-w * 0.3, -h), w * 1.7))
        n.stroke(.smooth([Pt(-w * 0.94, -0.03), Pt(0, 0), Pt(w * 0.94, -0.03)]), c.lighter(0.4).alpha(0.6), 0.025)
    }

    /// A great soft cushion that gives way under you.
    private static func bag(_ b: Brush, _ k: Double, sunk: Double) {
        guard k > 0.01 else { return }
        let n = b.at(Pt(-0.42, 0.04), scale: k), c = RGBA("#8C5FA8"), d = 0.12 * sunk
        n.fill(.ellipse(Pt(0.02, 0), 1.16, 0.12), RGBA.black.alpha(0.32))
        let edge: [Pt] = [Pt(-1.02 - d * 0.6, -0.12), Pt(-1.06 - d * 0.5, -0.5), Pt(-0.86 - d * 0.4, -1.12 + d * 0.4), Pt(-0.46, -1.34 + d), Pt(-0.04, -1.02 + d * 1.4), Pt(0.42, -0.56 + d),
                          Pt(0.86 + d, -0.42 + d * 0.4), Pt(1.04 + d, -0.16), Pt(0.8, 0.01), Pt(-0.1, 0.03), Pt(-0.84, 0.01)]
        n.stroke(.smooth([Pt(-0.46, -1.32 + d), Pt(-0.5, -1.46 + d), Pt(-0.4, -1.46 + d), Pt(-0.42, -1.32 + d)]), c.lighter(0.15), 0.06)
        n.fill(.smooth(edge, closed: true), cloth(c, Pt(-0.56, -1.1), 1.7))
        n.stroke(.smooth([Pt(-0.5, -1.28 + d), Pt(-0.7, -0.76), Pt(-0.66, -0.06)]), c.darker(0.4).alpha(0.7), 0.03)
        n.stroke(.smooth([Pt(-0.36, -1.24 + d), Pt(0.0, -0.62 + d), Pt(0.3, -0.06)]), c.darker(0.4).alpha(0.7), 0.03)
        n.stroke(.smooth([Pt(-0.92, -0.86), Pt(-0.8, -1.12 + d * 0.4), Pt(-0.56, -1.26 + d)]), c.lighter(0.5).alpha(0.6), 0.04)
    }

    /// It's pulled up from your feet.
    private static func blanket(_ b: Brush, _ t: Double, _ e: Double) {
        guard e > 0.01 else { return }
        let x = 1.5 - 1.42 * e, h = 0.02 * sin(t * 1.5), c = RGBA("#3E5E9C")
        func top(_ u: Double) -> Double { u > 1.3 ? -0.3 : u > 0.75 ? -0.56 : u > 0.35 ? -0.64 - h : -0.72 - h }
        let over = (0...5).map { i -> Pt in let u = x + (1.62 - x) * Double(i) / 5; return Pt(u, top(u)) }
        let under: [Pt] = [Pt(1.7, -0.04), Pt(1.62 - 0.4 * e, 0.05), Pt(1.62 - 0.8 * e, 0.02), Pt(x + 0.24 * e, 0.05), Pt(x - 0.04, -0.02), Pt(x + 0.03, -0.36)]
        b.fill(.smooth(over + under, closed: true), .linear([Stop(c.lighter(0.25), 0), Stop(c, 0.5), Stop(c.darker(0.4), 1)], from: Pt(0, -0.75), to: Pt(0, 0.05)))
        b.stroke(.smooth([Pt(x + 0.02, top(x) + 0.02), Pt(x + 0.05, -0.36), Pt(x + 0.01, -0.02)]), RGBA("#F6E2B8"), 0.1)
        for (u, v) in [(0.42, -0.42), (0.72, -0.2), (1.04, -0.38), (1.36, -0.16), (0.36, -0.14)] where u > x + 0.16 { star(b, Pt(u, v), 0.075, RGBA("#FFE39A")) }
    }

    static func star(_ b: Brush, _ c: Pt, _ r: Double, _ ink: RGBA) {
        b.fill(.polygon((0..<10).map { (i: Int) -> Pt in
            let a = Double(i) * .pi / 5 - .pi / 2, l = i % 2 == 0 ? r : r * 0.45
            return Pt(c.x + l * cos(a), c.y + l * sin(a))
        }), ink)
    }

    // MARK: The ring

    /// How it's rocking.
    static func roll(_ t: Double) -> Double { 0.09 * sin(t * 1.15) + 0.03 * sin(t * 2.3) }

    static func ringFront(_ b: Brush, _ t: Double, _ rest: Double) { ring(b, t, rest, front: true) }

    private static func ring(_ b: Brush, _ t: Double, _ rest: Double, front: Bool) {
        // You hold it round your middle, then it goes down with you.
        let k = pop(rest, 0.02, 0.3), e = soft(rest, 0.15, 0.7)
        guard k > 0.01 else { return }
        let n = b.at(Pt(roll(t) * 0.4 * rest, -1.0 + 0.66 * e), scale: 0.6 + 0.4 * k, angle: roll(t) * rest, strength: min(1, k))
        if !front { b.fill(.ellipse(Pt(0, 0.02), 1.0 * k, 0.1), RGBA.black.alpha(0.3 * k)) }
        // Eight pieces, the far four before you and the near four after.
        for i in 0..<8 {
            let a = Double(i) * .pi / 4
            guard (sin(a + .pi / 8) > 0) == front else { continue }
            let c = i % 2 == 0 ? RGBA("#E8604C") : RGBA("#FFF6E6")
            let p = (0...6).map { j -> Pt in let u = a + .pi / 4 * Double(j) / 6; return Pt(0.76 * cos(u), 0.17 * sin(u)) }
            n.stroke(.smooth(p.map { $0 + Pt(0, 0.03) }), c.darker(0.38), 0.42)
            n.stroke(.smooth(p), c, 0.36)
            n.stroke(.smooth(p.map { $0 + Pt(0, -0.09) }), c.lighter(0.5).alpha(0.65), 0.07)
        }
    }

    // MARK: Tea

    /// Up for a sip every so often: 0 is in your lap, 1 is at your mouth.
    static func sip(_ t: Double) -> Double {
        let q = (t / 6.4).truncatingRemainder(dividingBy: 1)
        return soft(q, 0.5, 0.64) - soft(q, 0.84, 0.98)
    }
    static func tip(_ t: Double) -> Double { max(0, sip(t) * 2 - 1) }

    private static func stool(_ b: Brush, _ k: Double) {
        guard k > 0.01 else { return }
        let c = RGBA("#96603C"), n = b.at(Pt(-0.08, 0), scale: k)
        n.fill(.ellipse(Pt(0, 0.01), 0.46, 0.07), RGBA.black.alpha(0.32))
        for x in [-0.28, 0.28, 0.0] { n.stroke(Outline([.move(Pt(x * 0.75, -0.5)), .line(Pt(x * 1.15, x == 0 ? 0.02 : -0.02))]), c.darker(x == 0 ? 0.2 : 0.4), 0.075) }
        n.stroke(Outline([.move(Pt(-0.27, -0.2)), .line(Pt(0.27, -0.2))]), c.darker(0.45), 0.045)
        n.fill(.ellipse(Pt(0, -0.5), 0.42, 0.09), c.darker(0.35))
        n.fill(.ellipse(Pt(0, -0.55), 0.42, 0.09), .linear([Stop(c.lighter(0.35), 0), Stop(c, 1)], from: Pt(-0.4, 0), to: Pt(0.4, 0)))
    }

    static func mug(_ b: Brush, _ t: Double, _ rest: Double) {
        let k = pop(rest, 0.4, 0.8), c = RGBA("#5FB7A6")
        guard k > 0.01 else { return }
        let n = b.at(.zero, scale: k * 1.15)
        for i in 0..<3 {
            let q = (t * 0.4 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            n.fill(.circle(Pt(0.05 * sin(q * 6 + t), -0.2 - 0.42 * q), 0.03 + 0.07 * q), RGBA("#F4EEE2", 0.3 * sin(.pi * q)))
        }
        n.stroke(.arc(Pt(0.15, 0), 0.08, -.pi / 2, .pi / 2), c.darker(0.15), 0.045)
        n.fill(.box(-0.15, -0.16, 0.3, 0.32, 0.06), .linear([Stop(c.lighter(0.4), 0), Stop(c, 0.45), Stop(c.darker(0.4), 1)], from: Pt(-0.15, 0), to: Pt(0.15, 0)))
        n.fill(.ellipse(Pt(0, -0.15), 0.14, 0.035), RGBA("#6B3A22"))
        n.stroke(.ellipse(Pt(0, -0.15), 0.145, 0.04), c.lighter(0.5), 0.02)
    }
}
