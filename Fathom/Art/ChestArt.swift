import Foundation

/// The chest a reward comes up in. Better fittings for a bigger one, and light inside like your own lamp's.
enum ChestArt {
    /// Drawn around (0, 0), about two across and a bit less high. `open` goes from 0 to 1.
    static func draw(_ b: Brush, _ size: RewardSize, open: Double = 0, _ t: Double = 0) {
        let k = max(0, min(1, open)), metal = metal(size), glow = 0.18 + 0.1 * Double(size.rank)
        b.light(Pt(0, 0.1), 2 + 0.15 * Double(size.rank), RGBA.lamp.alpha(glow + 0.35 * k))
        b.fill(.ellipse(Pt(0, 0.98), 1.15, 0.1), .fade(RGBA.black.alpha(0.5), center: Pt(0, 0.98), radius: 1.15))
        if k > 0.02 { raised(b, metal, k); inside(b, size, k, t) }
        front(b, metal, size)
        if k <= 0.02 { closed(b, metal, size, t) }
    }

    /// Steel, copper, brass, then gold.
    static func metal(_ s: RewardSize) -> RGBA {
        switch s {
        case .nice: RGBA("#8FA6B8")
        case .great: RGBA("#E0945E")
        case .intense: RGBA("#F0B34E")
        case .superIntense: RGBA("#FFDF8E")
        }
    }

    private static let wood = [Stop(RGBA("#8A5638"), 0), Stop(RGBA("#5C3522"), 0.55), Stop(RGBA("#331B12"), 1)]
    private static let straps = [-0.62, 0.62]

    private static func shine(_ m: RGBA, _ from: Double, _ to: Double) -> Paint {
        .linear([Stop(m.lighter(0.35), 0), Stop(m, 0.4), Stop(m.darker(0.45), 1)], from: Pt(0, from), to: Pt(0, to))
    }

    private static func front(_ b: Brush, _ m: RGBA, _ size: RewardSize) {
        b.fill(.box(-1, -0.02, 2, 1, 0.09), .linear(wood, from: Pt(0, -0.02), to: Pt(0, 0.98)))
        for y in [0.32, 0.64] { b.stroke(Outline([.move(Pt(-0.96, y)), .line(Pt(0.96, y))]), RGBA("#1E0F09", 0.55), 0.025) }
        for x in straps {
            b.fill(.box(x - 0.1, -0.02, 0.2, 1, 0.03), shine(m, 0, 1))
            for y in [0.17, 0.8] { b.fill(.circle(Pt(x, y), 0.038), m.darker(0.5)) }
        }
        b.fill(.box(-1.03, -0.07, 2.06, 0.15, 0.05), shine(m, -0.07, 0.1))
        if size >= .intense {
            for s in [-1.0, 1] { b.fill(.polygon([Pt(s * 1.01, 0.99), Pt(s * 0.72, 0.99), Pt(s * 1.01, 0.68)]), shine(m, 0.68, 1)) }
        }
    }

    private static func dome(_ top: Double, _ bottom: Double) -> Outline {
        let h = bottom - top
        return Outline([.move(Pt(-1.02, bottom)), .line(Pt(-1.02, bottom - h * 0.3)),
                        .curve(Pt(-1, top + h * 0.12), Pt(-0.74, top), Pt(-0.4, top)), .line(Pt(0.4, top)),
                        .curve(Pt(0.74, top), Pt(1, top + h * 0.12), Pt(1.02, bottom - h * 0.3)), .line(Pt(1.02, bottom)), .close])
    }

    private static func closed(_ b: Brush, _ m: RGBA, _ size: RewardSize, _ t: Double) {
        b.fill(dome(-0.68, -0.05), .linear(wood, from: Pt(0, -0.68), to: Pt(0, 0.02)))
        b.stroke(.smooth([Pt(-0.94, -0.3), Pt(-0.6, -0.37), Pt(0.6, -0.37), Pt(0.94, -0.3)]), RGBA("#1E0F09", 0.5), 0.025)
        for x in straps {
            b.fill(.box(x - 0.1, -0.67, 0.2, 0.63, 0.05), shine(m, -0.7, 0))
            b.fill(.circle(Pt(x, -0.47), 0.038), m.darker(0.5))
        }
        b.fill(.box(-1.04, -0.17, 2.08, 0.13, 0.05), shine(m, -0.17, 0))
        // Light getting out at the seam.
        b.stroke(Outline([.move(Pt(-0.95, -0.045)), .line(Pt(0.95, -0.045))]), RGBA.lamp.alpha(0.65 + 0.25 * sin(t * 1.6)), 0.03, glow: true)
        b.fill(.box(-0.17, -0.2, 0.34, 0.42, 0.08), shine(m, -0.2, 0.24))
        b.fill(.circle(Pt(0, -0.02), 0.055), RGBA("#1A0D07"))
        b.fill(.polygon([Pt(-0.022, -0.02), Pt(0.022, -0.02), Pt(0.045, 0.12), Pt(-0.045, 0.12)]), RGBA("#1A0D07"))
        if size == .superIntense {
            for x in straps {
                b.light(Pt(x, -0.3), 0.3, RGBA("#7FE6FF", 0.7))
                b.fill(.polygon([Pt(x, -0.39), Pt(x + 0.075, -0.3), Pt(x, -0.21), Pt(x - 0.075, -0.3)]), RGBA("#A9F0FF"))
            }
        }
    }

    /// The lid tipped back, seen from underneath.
    private static func raised(_ b: Brush, _ m: RGBA, _ k: Double) {
        let top = -0.3 - 0.72 * k
        b.fill(dome(top, -0.02), shine(m, top, 0))
        b.fill(Outline([.move(Pt(-0.9, -0.02)), .line(Pt(-0.9, top * 0.6)), .curve(Pt(-0.88, top * 0.88), Pt(-0.68, top + 0.1), Pt(-0.38, top + 0.1)), .line(Pt(0.38, top + 0.1)),
                        .curve(Pt(0.68, top + 0.1), Pt(0.88, top * 0.88), Pt(0.9, top * 0.6)), .line(Pt(0.9, -0.02)), .close]),
               .linear([Stop(RGBA("#2A150D"), 0), Stop(RGBA("#7A4526"), 1)], from: Pt(0, top), to: Pt(0, 0)))
    }

    private static func inside(_ b: Brush, _ size: RewardSize, _ k: Double, _ t: Double) {
        b.fill(.ellipse(Pt(0, -0.05), 0.92, 0.16 * k), .linear([Stop(RGBA("#FFF3D6"), 0), Stop(.lamp, 1)], from: Pt(0, -0.2), to: Pt(0, 0.1)))
        b.light(Pt(0, -0.15), 1.5 * k, RGBA.lamp.alpha(0.85))
        // A beam, and bubbles going up in it.
        for i in 1...6 {
            let w = 0.3 + 0.7 * Double(i) / 6
            b.fill(.polygon([Pt(-0.85 * w, -0.05), Pt(0.85 * w, -0.05), Pt(1.3 * w, -1.9 * k - 0.05), Pt(-1.3 * w, -1.9 * k - 0.05)]),
                   .linear([Stop(RGBA.lamp.alpha(0.07 * k), 0), Stop(RGBA.lamp.alpha(0), 1)], from: Pt(0, -0.05), to: Pt(0, -1.9 * k - 0.05)), glow: true)
        }
        var s = Seed(UInt64(size.rank) &+ 11)
        for _ in 0..<(8 + size.rank * 4) {
            let x = s.range(-0.75...0.75), speed = s.range(0.25...0.6), r = s.range(0.018...0.055), up = (t * speed + s.unit()).truncatingRemainder(dividingBy: 1)
            let p = Pt(x * (1 + up * 0.5) + 0.05 * sin(t * 2 + x * 9), -0.1 - up * 1.75 * k)
            b.fill(.circle(p, r), RGBA("#FFE9C2", 0.85 * (1 - up) * k), glow: true)
        }
    }
}
