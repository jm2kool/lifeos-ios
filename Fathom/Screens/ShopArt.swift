import Foundation

/// Pinch, who keeps the shop: a hermit crab in somebody else's shell, drawn round (0, 0), about radius 1.
enum PinchArt {
    /// `joy` is 1 just after a sale.
    static func draw(_ b: Brush, _ t: Double, joy: Double = 0) {
        let red = RGBA("#E8694A"), dark = RGBA("#A63C2B"), shell = RGBA("#EBCB9B"), brown = RGBA("#A9743F")
        let hop = -0.08 * joy * abs(sin(t * 7)), b = b.at(Pt(0, hop))
        // The shell, a size too big.
        b.fill(.smooth([Pt(-0.72, 0.5), Pt(-0.95, 0), Pt(-0.72, -0.55), Pt(-0.2, -0.86), Pt(0.34, -0.55), Pt(0.5, 0.05), Pt(0.36, 0.52), Pt(-0.2, 0.62)], closed: true),
               .radial([Stop(shell.lighter(0.5), 0), Stop(shell, 0.5), Stop(brown, 1)], center: Pt(-0.35, -0.42), radius: 1.35))
        b.stroke(.smooth([Pt(0.36, -0.42), Pt(-0.12, -0.6), Pt(-0.6, -0.36), Pt(-0.74, 0.06), Pt(-0.46, 0.36), Pt(-0.12, 0.24), Pt(-0.1, -0.06), Pt(-0.34, -0.12), Pt(-0.4, 0.05)]), brown.alpha(0.75), 0.06)
        b.stroke(.smooth([Pt(-0.66, -0.4), Pt(-0.42, -0.62), Pt(-0.16, -0.7)]), RGBA.white.alpha(0.55), 0.06)
        // Legs, tapping.
        for i in 0..<3 {
            let x = 0.02 + Double(i) * 0.2, tap = 0.03 * max(0, sin(t * 3 + Double(i) * 1.3))
            b.stroke(.smooth([Pt(x, 0.46), Pt(x + 0.13, 0.6), Pt(x + 0.1, 0.84 - tap)]), dark, 0.11)
        }
        // Eyes on stalks, then the face in front of them.
        let blink = sin(t * 0.9 + 2.6) > 0.985 ? 0.15 : 1.0, peek = 0.03 * sin(t * 0.7)
        for s in [0.0, 1.0] {
            let e = Pt(0.34 + s * 0.27, -0.42 + s * 0.04 + peek)
            b.stroke(.smooth([Pt(0.38 + s * 0.16, 0.1), e]), red, 0.09)
            b.fill(.ellipse(e, 0.135, 0.135 * blink), RGBA("#FFF8EC"))
            b.fill(.ellipse(e + Pt(0.03, 0.015), 0.07, 0.07 * blink), RGBA("#1B1220"))
            b.fill(.circle(e + Pt(0.055, -0.02), 0.022 * blink), .white)
        }
        b.fill(.smooth([Pt(0.14, 0.2), Pt(0.42, 0), Pt(0.74, 0.14), Pt(0.8, 0.42), Pt(0.5, 0.6), Pt(0.18, 0.5)], closed: true),
               .radial([Stop(red.lighter(0.35), 0), Stop(red, 0.6), Stop(dark, 1)], center: Pt(0.45, 0.12), radius: 0.62))
        b.stroke(.smooth([Pt(0.46, 0.34), Pt(0.55, 0.4 + 0.04 * joy), Pt(0.65, 0.33)]), RGBA("#6B2018"), 0.04)
        // One claw waves, the other's on the counter.
        let wave = 0.1 * sin(t * (2 + 6 * joy))
        claw(b.at(Pt(0.95, 0.12 - 0.1 * joy), angle: 0.25 + wave), red, dark, 0.27, open: 0.32 + 0.2 * sin(t * 2.3))
        claw(b.at(Pt(0.2, 0.62), angle: 0.5), red, dark, 0.2, open: 0.2)
    }

    private static func claw(_ b: Brush, _ c: RGBA, _ dark: RGBA, _ r: Double, open: Double) {
        b.fill(.circle(.zero, r * 0.9), .radial([Stop(c.lighter(0.35), 0), Stop(c, 0.6), Stop(dark, 1)], center: Pt(-r * 0.3, -r * 0.3), radius: r * 1.4))
        for s in [-1.0, 1] {
            let n = b.at(Pt(s * r * 0.35, -r * 0.4), angle: s * open)
            n.fill(.smooth([Pt(-s * r * 0.1, r * 0.4), Pt(s * r * 0.6, r * 0.1), Pt(s * r * 0.35, -r * 0.9), Pt(-s * r * 0.25, -r * 1.15), Pt(-s * r * 0.05, -r * 0.4)], closed: true), c)
        }
    }
}

/// Where things are tried on: a little round stage with a warm light over it.
enum StageArt {
    private static func room(_ b: Brush, _ s: Pt, floor: Double, _ t: Double) {
        b.fill(.box(0, 0, s.x, s.y, 0), .linear([Stop(RGBA("#0E2C42"), 0), Stop(RGBA("#081A2A"), 0.7), Stop(RGBA("#050F19"), 1)], from: .zero, to: Pt(0, s.y)))
        let x = s.x / 2, wide = min(s.x * 0.36, s.y * 0.62)
        // Three cones, one inside the other, so the edge is soft.
        for k in [1.0, 0.9, 0.78] {
            b.fill(.polygon([Pt(x - 16 * k, -4), Pt(x + 16 * k, -4), Pt(x + wide * k, floor), Pt(x - wide * k, floor)]), .linear([Stop(.lamp.alpha(0.11), 0), Stop(.lamp.alpha(0.02), 1)], from: .zero, to: Pt(0, floor)), glow: true)
        }
        b.light(Pt(x, 0), s.y * 0.7, .lamp.alpha(0.28))
        b.fill(.ellipse(Pt(x, floor + 5), wide, wide * 0.17), RGBA("#0A1420"))
        b.fill(.ellipse(Pt(x, floor), wide, wide * 0.17), .radial([Stop(RGBA("#8A6A45"), 0), Stop(RGBA("#4B3A2E"), 1)], center: Pt(x, floor), radius: wide))
        b.stroke(.ellipse(Pt(x, floor), wide * 0.94, wide * 0.15), .lamp.alpha(0.35), 1.2)
        // Dust in the light.
        for i in 0..<9 {
            let f = Double(i), y = (f * 0.137 + t * 0.012 * (1 + f.truncatingRemainder(dividingBy: 3))).truncatingRemainder(dividingBy: 1)
            b.fill(.circle(Pt(x + sin(f * 2.4 + t * 0.25) * wide * (0.25 + 0.6 * y), y * floor), 0.9 + f.truncatingRemainder(dividingBy: 2) * 0.5), RGBA.lamp.alpha(0.4 * sin(y * .pi)), glow: true)
        }
    }

    /// You, turning slowly so the back can be seen from both sides.
    static func figure(_ b: Brush, _ s: Pt, _ t: Double, _ look: Look, joy: Double = 0) {
        let floor = s.y * 0.88
        room(b, s, floor: floor, t)
        ReaderArt.draw(b.at(Pt(s.x / 2, floor), scale: s.y * 0.8 / 3.55), t, .init(turn: 0.85 * sin(t * 0.55), look: Pt(0.3 * sin(t * 0.55), 0), joy: joy), look)
    }

    static func thing(_ b: Brush, _ s: Pt, _ t: Double, _ key: String) {
        let floor = s.y * 0.88, r = s.y * 0.37
        room(b, s, floor: floor, t)
        WareArt.draw(b.at(Pt(s.x / 2, floor - r), scale: r), key, t)
    }
}
