import Foundation

extension ChestArt {
    /// Drawn over a chest with a choice in it: another light at the seam, two sparks going round each other, and nobody saying why.
    static func mystery(_ b: Brush, open: Double = 0, _ t: Double = 0) {
        let k = max(0, 1 - open * 1.4), odd = RGBA("#8FE9FF"), odder = RGBA("#C9A0FF")
        b.light(Pt(0, -0.05), 1.7, odder.alpha(0.2 + 0.16 * k))
        if k > 0.02 {
            b.stroke(Outline([.move(Pt(-0.95, -0.045)), .line(Pt(0.95, -0.045))]), RGBA("#B9A8FF", (0.75 + 0.25 * sin(t * 2.1)) * k), 0.05, glow: true)
            b.light(Pt(0, 0.02), 0.42, odd.alpha(0.22 * k))
            // a star where the keyhole was
            b.fill(.polygon((0..<8).map { (i: Int) -> Pt in Pt(0, 0.02) + .polar(Double(i) * .pi / 4 - .pi / 2, i % 2 == 0 ? 0.15 : 0.055) }), RGBA("#2C1450", k))
            b.light(Pt(0, 0.02), 0.09, odd.alpha((0.6 + 0.4 * sin(t * 2.1)) * k))
        }
        for i in 0..<2 {
            let c = i == 0 ? odd : odder, a = t * 0.9 + Double(i) * .pi, wide = 1.3 - 0.45 * open, y = -0.25 - 1.0 * open
            func at(_ back: Double) -> Pt { Pt(cos(a - back) * wide, y + sin(a - back) * 0.34 + 0.1 * sin((a - back) * 2)) }
            b.stroke(.smooth((0...6).map { at(Double($0) * 0.13) }), c.alpha(0.3), 0.035, glow: true)
            ThingArt.glint(b, at(0), 0.2, 0.75 + 0.25 * sin(t * 3 + Double(i)), c.lighter(0.5))
        }
    }
}
