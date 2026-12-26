import Foundation

/// Everyone who comes up for air with flukes.
extension NativeArt {
    /// A whale's tail, spread at the end of its body and pointing along `a`.
    private static func flukes(_ b: Brush, _ p: Pt, _ a: Double, _ size: Double, _ c: RGBA) {
        let half: [Pt] = [Pt(-0.12, 0), Pt(0.02, -0.08), Pt(0.17, -0.34), Pt(0.42, -0.64), Pt(0.4, -0.28), Pt(0.27, 0)]
        glass(b.at(p, scale: size, angle: a, squash: 0.88), both(half), c, center: Pt(0.1, 0), radius: 0.8)
    }

    /// The tail end rises and rolls up and down as it swims.
    private static func roll(_ t: Double, from x0: Double, rise: Double) -> (Double) -> Double {
        { x in
            let k = max(0, x0 - x)
            return k * k * (0.13 * sin(t * 1.7) - rise)
        }
    }

    static func narwhal(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(-0.08, 0.1), angle: 0.03 * sin(t * 0.9))
        let body = Body(ribs: [(-1.2, -0.05, 0.05), (-1.0, -0.11, 0.09), (-0.65, -0.27, 0.22), (-0.2, -0.39, 0.38), (0.2, -0.38, 0.4), (0.45, -0.28, 0.32), (0.6, -0.1, 0.17)],
                        bend: roll(t, from: 0, rise: 0.26))
        // the tusk, twisted like rope
        let root = Pt(0.52, -0.02), tip = Pt(1.56, -0.42), way = (tip - root).unit, side = Pt(-way.y, way.x)
        let ivory = RGBA("#FFF0CF")
        b.light((root + tip) * 0.5, 0.6, ivory.alpha(0.13))
        b.fill(.polygon([root + side * 0.06, tip, root - side * 0.06]), .linear([Stop(ivory.darker(0.25), 0), Stop(ivory, 0.6), Stop(.white, 1)], from: root, to: tip))
        let twist = (1..<11).map { i -> (Pt, Pt) in
            let q = Double(i) / 11.5, w = 0.06 * (1 - q), p = root + (tip - root) * q
            return (p + side * w - way * 0.035, p - side * w + way * 0.035)
        }
        b.stroke(CabinRooms.lines(twist), RGBA("#7A5B3A", 0.9), 0.022)

        let flap = 0.18 * sin(t * 1.7)
        glass(b, petal(Pt(0.3, 0.28), 1.5 + flap, 0.4, 0.2), c.darker(0.35))
        flukes(b, body.at(-1.2, 0.5), .pi + 0.55 + 0.2 * cos(t * 1.7), 0.72, c)
        glass(b, body.outline, c)
        b.fill(body.patch(-0.75, 0.5, 0.68, 0.95), c.lighter(0.75).alpha(0.4))
        // dapples, thick on its back and thin on its sides
        var spots: [Outline] = []
        for i in 0..<30 {
            let q = Double(i), x = -0.95 + (q * 0.618).truncatingRemainder(dividingBy: 1) * 1.3
            let f = 0.07 + 0.52 * (q * q * 0.137).truncatingRemainder(dividingBy: 1)
            spots.append(.ellipse(body.at(x, f), 0.024 + 0.012 * sin(q * 2), 0.018))
        }
        b.fill(CabinRooms.all(spots), RGBA("#2A3558", 0.75))
        glass(b, petal(Pt(0.12, 0.26), 2.0 + flap, 0.44, 0.22), c)
        eye(b, Pt(0.36, -0.02), 0.075)
        b.stroke(.smooth([Pt(0.58, 0.12), Pt(0.47, 0.16), Pt(0.38, 0.12)]), ink.alpha(0.7), 0.028)
        dots(b, [body.at(-0.7, 0.75), body.at(-0.45, 0.8), body.at(-0.2, 0.84), body.at(0.05, 0.84)], 0.022, c, 0.6 + 0.4 * sin(t * 2))
    }

    static func spermWhale(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(0.1, 0.14), angle: 0.025 * sin(t * 0.8))
        // that head is a third of the whale, and square
        let body = Body(ribs: [(-1.25, -0.05, 0.05), (-1.0, -0.11, 0.09), (-0.7, -0.27, 0.2), (-0.35, -0.38, 0.33), (0.1, -0.43, 0.37), (0.5, -0.47, 0.29), (0.9, -0.48, 0.22), (1.04, -0.44, 0.18), (1.09, -0.32, 0.08)],
                        bend: roll(t, from: -0.1, rise: 0.3))
        // blow, low and forward
        for i in 0..<3 {
            let q = (t * 0.45 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            let p = Pt(1.0 + 0.32 * q, -0.52 - 0.5 * q + 0.12 * q * q)
            b.fill(CabinRooms.all([.circle(p, 0.05 + 0.08 * q), .circle(p + Pt(-0.12 * q, -0.04), 0.03 + 0.06 * q)]), RGBA("#DDEBFF", 0.55 * (1 - q)), glow: true)
        }
        glass(b, petal(Pt(-0.1, 0.27), 2.0 + 0.15 * sin(t * 1.7), 0.42, 0.26), c)
        flukes(b, body.at(-1.25, 0.5), .pi + 0.65 + 0.2 * cos(t * 1.7), 0.85, c)
        // the thin jaw hangs a little open
        let jaw = 0.03 + 0.025 * sin(t * 1.1)
        let chin: [Pt] = [Pt(0.12, 0.3), Pt(0.45, 0.37 + jaw), Pt(0.88, 0.31 + jaw)]
        glass(b, .ribbon(chin, width: { 0.15 * (1 - 0.6 * $0) }), c.lighter(0.25), solid: 1)
        glass(b, body.outline, c)
        b.stroke(CabinRooms.all([.smooth(body.along(0.28, 0.98, 0.9))]), RGBA("#E9F0FF", 0.5), 0.05)
        // knuckles down its back, wrinkles down its sides
        let knobs: [Outline] = [-0.4, -0.58, -0.74, -0.88].map { .ellipse(body.at($0, 0.0), 0.075, 0.045) }
        glass(b, CabinRooms.all(knobs), c.lighter(0.1), rim: 0.015)
        var folds: [Outline] = []
        for i in 0..<9 {
            let x = -0.85 + Double(i % 5) * 0.22 + (i > 4 ? 0.1 : 0), f = i > 4 ? 0.62 : 0.34
            folds.append(.smooth([body.at(x - 0.08, f), body.at(x, f + 0.05), body.at(x + 0.09, f - 0.01)]))
        }
        b.stroke(CabinRooms.all(folds), c.darker(0.7).alpha(0.7), 0.025)
        // round scars from arguments with squid
        b.stroke(CabinRooms.all([.circle(Pt(0.72, -0.2), 0.06), .circle(Pt(0.86, -0.06), 0.045), .circle(Pt(0.6, -0.04), 0.035)]), c.lighter(0.6).alpha(0.45), 0.016)
        eye(b, Pt(0.24, 0.1), 0.065)
        b.fill(.ellipse(Pt(0.98, -0.45), 0.06, 0.02), ink.alpha(0.8))
        dots(b, body.along(-0.8, 0.1, 0.8, n: 5), 0.022, c, 0.6 + 0.4 * sin(t * 2))
    }

    /// The humpback's flipper is a third as long as the whale, with knobs down the leading edge.
    private static func longFlipper(_ b: Brush, _ p: Pt, _ a: Double, _ long: Double, _ c: RGBA) {
        var front: [Pt] = [], back: [Pt] = []
        for i in 0...10 {
            let q = Double(i) / 10, w = 0.13 * (1 - q * q * 0.75) + 0.01, mid = -0.16 * sin(q * .pi)
            front.append(Pt(q * long, mid - w - (i % 2 == 1 ? 0.035 : 0)))
            back.append(Pt(q * long, mid + w * 0.8))
        }
        glass(b.at(p, angle: a), .smooth(front + back.reversed(), closed: true), c, center: Pt(0.5, -0.1), radius: 1)
    }

    static func humpback(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(0.02, -0.12), angle: -0.14 + 0.03 * sin(t * 0.8))
        let body = Body(ribs: [(-1.2, -0.05, 0.05), (-1.0, -0.1, 0.08), (-0.6, -0.23, 0.22), (-0.2, -0.32, 0.38), (0.2, -0.34, 0.47), (0.6, -0.26, 0.43), (0.92, -0.13, 0.26), (1.1, -0.02, 0.07)],
                        bend: roll(t, from: -0.1, rise: 0.22))
        let sweep = 0.22 * sin(t * 1.1)
        longFlipper(b, Pt(0.42, 0.28), 1.0 + sweep, 0.85, c.darker(0.3))
        flukes(b, body.at(-1.2, 0.5), .pi + 0.5 + 0.2 * cos(t * 1.7), 0.88, c)
        glass(b, .smooth([body.at(-0.62, 0.15), body.at(-0.5, 0.0) + Pt(-0.06, -0.13), body.at(-0.3, 0.1)], closed: true), c)
        glass(b, body.outline, c)
        // pale pleats that let its throat swell
        b.fill(body.patch(-0.35, 1.02, 0.6, 0.97), RGBA("#EAF4FF", 0.6))
        let pleats: [Outline] = [0.66, 0.74, 0.82, 0.9].map { .smooth(body.along(-0.3, 0.98, $0)) }
        b.stroke(CabinRooms.all(pleats), c.darker(0.6).alpha(0.8), 0.018)
        b.stroke(.smooth([Pt(1.08, 0.02), Pt(0.78, 0.02), Pt(0.5, 0.08), Pt(0.36, 0.17)]), ink.alpha(0.75), 0.03)
        var bumps: [Pt] = []
        for i in 0..<9 { bumps.append(body.at(1.02 - Double(i) * 0.075, i % 2 == 0 ? 0.05 : 0.2)) }
        dots(b, bumps, 0.024, c, 0.8)
        eye(b, Pt(0.34, 0.05), 0.07)
        longFlipper(b, Pt(0.18, 0.3), 2.05 + sweep, 1.12, c.lighter(0.5))
    }

    static func dolphin(_ b: Brush, _ c: RGBA, _ t: Double) {
        // clicks going out ahead, one ring after another
        for i in 0..<4 {
            let q = (t * 0.5 + Double(i) / 4).truncatingRemainder(dividingBy: 1)
            b.stroke(.arc(Pt(0.72, 0.1), 0.38 + 0.52 * q, -0.55, 0.6), RGBA("#9BF0FF", 0.9 * sin(q * .pi)), 0.035, glow: true)
        }
        let b = b.at(Pt(-0.12, 0.02), angle: 0.05 * sin(t * 1.3))
        // arched, mid leap
        let wave = 0.1 * sin(t * 2.4)
        let body = Body(ribs: [(-1.1, -0.04, 0.04), (-0.9, -0.08, 0.07), (-0.55, -0.2, 0.14), (-0.1, -0.31, 0.27), (0.3, -0.3, 0.29), (0.56, -0.2, 0.23), (0.69, -0.07, 0.17), (0.84, -0.02, 0.13), (0.92, 0.02, 0.09)],
                        bend: { x in let k = x - 0.1; return k * k * (k < 0 ? 0.34 + wave : 0.12) - 0.1 })
        glass(b, petal(Pt(0.3, 0.12), 1.35 - wave, 0.4, 0.17), c.darker(0.4))
        flukes(b, body.at(-1.1, 0.5), .pi - 0.75 - wave * 2, 0.66, c)
        glass(b, .smooth([body.at(-0.32, 0.2), Pt(-0.3, -0.52), Pt(-0.4, -0.76), Pt(-0.12, -0.6), body.at(0.14, 0.15)], closed: true), c)
        glass(b, body.outline, c)
        b.fill(body.patch(-0.7, 0.72, 0.62, 0.96), RGBA("#F2FAFF", 0.6))
        glass(b, petal(Pt(0.16, 0.08), 1.95 - wave, 0.48, 0.2), c)
        // the smile is just how its face is made
        b.stroke(.smooth([body.at(0.9, 0.5), body.at(0.78, 0.6), body.at(0.62, 0.68), body.at(0.52, 0.52)]), ink.alpha(0.85), 0.032)
        eye(b, body.at(0.5, 0.36), 0.08)
        dots(b, body.along(-0.75, 0.2, 0.42, n: 6), 0.022, c, 0.6 + 0.4 * sin(t * 2.4))
    }
}
