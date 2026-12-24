import Foundation

/// Anything from the shop, drawn on its own.
enum WareArt {
    /// Around (0, 0), about radius 1.
    static func draw(_ b: Brush, _ key: String, _ t: Double) {
        guard let w = Ware.named(key) else { return }
        switch w.slot {
        case .hat, .face, .outfit, .back: CostumeArt.icon(b, key, t)
        case .paint, .topper, .trim, .lamp: SubDecor.icon(b, key, t)
        case .aura, .trail: AuraArt.icon(b, key, t)
        case .room: room(b, key, t)
        }
    }

    /// Room things are gadgets, in points from the foot up, so they're shrunk to fit.
    private static func room(_ b: Brush, _ key: String, _ t: Double) {
        let (tall, mid) = roomSizes[key] ?? (110, -50)
        GadgetArt.draw(b.at(Pt(0, -mid * 2 / tall), scale: 2 / tall), key, t, on: 0, times: 0, .init())
    }

    /// How tall each is, foot to top, and where its middle is.
    static let roomSizes: [String: (Double, Double)] = [
        "beanbag": (124, -24), "rocker": (142, -56), "arcade": (160, -73),
        "popcorn": (172, -78), "trampoline": (132, -8), "disco": (74, -7),
    ]

    /// A sand dollar, around (0, 0), radius 1.
    static func sandDollar(_ b: Brush, _ t: Double) {
        let c = RGBA("#F3E3C3")
        b.fill(.circle(Pt(0, 0.06), 1), RGBA("#8E7551"))
        b.fill(.circle(.zero, 0.97), .radial([Stop(c.lighter(0.6), 0), Stop(c, 0.55), Stop(c.darker(0.28), 1)], center: Pt(-0.35, -0.4), radius: 1.5))
        for i in 0..<5 {
            let a = Double(i) * 2 * .pi / 5 - .pi / 2, d = Pt.polar(a, 1), n = Pt(-d.y, d.x)
            b.fill(.smooth([d * 0.1, d * 0.34 + n * 0.12, d * 0.62, d * 0.34 + n * -0.12], closed: true), RGBA("#A98A5C", 0.85))
            b.stroke(.smooth([d * 0.18, d * 0.56]), c.lighter(0.4), 0.035)
            let e = Pt.polar(a + .pi / 5, 1)
            b.fill(.ellipse(e * 0.72, 0.05, 0.05), RGBA("#8E7551"))
        }
        b.stroke(.arc(.zero, 0.86, .pi * 1.05, .pi * 1.5), RGBA.white.alpha(0.7), 0.06)
    }
}
