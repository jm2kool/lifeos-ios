import Foundation

/// The air tank your saved breaks go in. The fuller it is, the higher the light stands in its window.
enum TankArt {
    /// As high as the light goes: an hour of air.
    static func fill(_ minutes: Int) -> Double { minutes <= 0 ? 0 : min(1, 0.16 + 0.84 * Double(minutes) / 60) }

    /// Drawn around (0, 0), about one across and two high. `full` goes from 0 to 1.
    static func draw(_ b: Brush, full: Double, _ t: Double = 0) {
        let k = max(0, min(1, full)), air = RGBA("#8FEBFF")
        b.light(Pt(0, 0.2), 1.5, air.alpha(0.1 + 0.2 * k))
        b.fill(.ellipse(Pt(0, 1.0), 0.62, 0.07), .fade(RGBA.black.alpha(0.5), center: Pt(0, 1.0), radius: 0.62))
        valve(b)
        // The body: lamp yellow, lit from the left.
        let coat = [Stop(RGBA("#8A5A1E"), 0), Stop(RGBA("#FFD88F"), 0.24), Stop(RGBA("#E9A445"), 0.55), Stop(RGBA("#6E4212"), 1)]
        b.fill(body, .linear(coat, from: Pt(-0.5, 0), to: Pt(0.5, 0)))
        b.stroke(.smooth([Pt(-0.34, -0.42), Pt(-0.36, 0.1), Pt(-0.35, 0.72)]), RGBA.white.alpha(0.4), 0.045)
        for y in [-0.24, 0.74] {
            b.fill(.box(-0.53, y, 1.06, 0.12, 0.04), .linear([Stop(RGBA("#2B3A46"), 0), Stop(RGBA("#7F97A8"), 0.3), Stop(RGBA("#1B262E"), 1)], from: Pt(-0.53, 0), to: Pt(0.53, 0)))
        }
        window(b, k, air, t)
    }

    private static let body = Outline([
        .move(Pt(-0.5, -0.32)), .curve(Pt(-0.5, -0.58), Pt(-0.3, -0.7), Pt(0, -0.7)), .curve(Pt(0.3, -0.7), Pt(0.5, -0.58), Pt(0.5, -0.32)),
        .line(Pt(0.5, 0.86)), .curve(Pt(0.5, 0.95), Pt(0.43, 1), Pt(0.34, 1)), .line(Pt(-0.34, 1)), .curve(Pt(-0.43, 1), Pt(-0.5, 0.95), Pt(-0.5, 0.86)), .close,
    ])

    private static func valve(_ b: Brush) {
        let steel = [Stop(RGBA("#5D7383"), 0), Stop(RGBA("#D3E2EC"), 0.35), Stop(RGBA("#3B4B57"), 1)]
        b.fill(.box(-0.11, -0.9, 0.22, 0.26, 0.04), .linear(steel, from: Pt(-0.11, 0), to: Pt(0.11, 0)))
        b.fill(.box(-0.3, -1.0, 0.6, 0.16, 0.07), .linear(steel, from: Pt(0, -1.0), to: Pt(0, -0.84)))
        b.fill(.circle(Pt(0.36, -0.92), 0.12), .linear(steel, from: Pt(0.24, -1.04), to: Pt(0.48, -0.8)))
        b.fill(.circle(Pt(0.36, -0.92), 0.045), RGBA("#26323B"))
    }

    private static func window(_ b: Brush, _ k: Double, _ air: RGBA, _ t: Double) {
        let top = 0.0, high = 0.62, x = 0.19
        b.fill(.box(-x - 0.05, top - 0.05, 2 * x + 0.1, high + 0.1, 0.2), RGBA("#3A2508"))
        b.fill(.box(-x, top, 2 * x, high, 0.16), RGBA("#04121C"))
        guard k > 0 else { return }
        let level = top + high * (1 - k), r = min(0.16, level - top), c = r * 0.4477
        b.fill(.box(-x, top, 2 * x, high, 0.16), .linear([Stop(air.lighter(0.35), 0), Stop(RGBA("#2E9CC4"), 1)], from: Pt(0, level), to: Pt(0, top + high)))
        if r > 0.005 {
            b.fill(Outline([.move(Pt(-x, level)), .line(Pt(-x, top + r)), .curve(Pt(-x, top + c), Pt(-x + c, top), Pt(-x + r, top)), .line(Pt(x - r, top)),
                            .curve(Pt(x - c, top), Pt(x, top + c), Pt(x, top + r)), .line(Pt(x, level)), .close]), RGBA("#04121C"))
        }
        b.light(Pt(0, level + high * k / 2), 0.55, air.alpha(0.4))
        var s = Seed(5)
        for _ in 0..<5 {
            let at = s.range(-0.1...0.1), speed = s.range(0.12...0.3), size = s.range(0.018...0.035), up = (t * speed + s.unit()).truncatingRemainder(dividingBy: 1)
            guard high * k > 0.14 else { continue }
            b.fill(.circle(Pt(at + 0.02 * sin(t * 2 + at * 30), top + high - 0.05 - up * (high * k - 0.1)), size), RGBA.white.alpha(0.75 * (1 - up * 0.6)))
        }
    }
}
