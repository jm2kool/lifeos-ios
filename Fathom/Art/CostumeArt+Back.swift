import Foundation

/// What you've got on your back. Drawn from the hip with the neck at (0, -0.84), whichever way the body leans.
extension CostumeArt {
    /// `body` is which way you're facing: 0 is at us, pi is away. `low` is how high the hip is, so a cape knows where the floor is.
    static func back(_ b: Brush, _ key: String, _ body: Double, _ t: Double, pace: Double, low: Double, lean: Double) {
        // Where the middle of your back is, how squarely we see it, and which way it sticks out.
        let x = -0.36 * sin(body), k = abs(cos(body)), out = -sin(body), away = cos(body) < 0
        switch key {
        case "airtank":
            let c = RGBA("#4FA8C9"), w = 0.17, two = 0.18 * k + 0.02, steel = RGBA("#C9D6DC"), q = Pt(x + out * 0.08, -0.84)
            for s in (two > 0.08 ? [-1.0, 1] : [1.0]) {
                let p = Pt(q.x + s * two, -0.4)
                b.fill(.box(p.x - 0.05, p.y - 0.47, 0.1, 0.13, 0.03), steel)
                b.fill(.box(p.x - w, p.y - 0.36, w * 2, 0.8, 0.16), .linear([Stop(c.darker(0.4), 0), Stop(c.lighter(0.45), 0.32), Stop(c, 0.55), Stop(c.darker(0.5), 1)], from: Pt(p.x - w, 0), to: Pt(p.x + w, 0)))
                b.fill(.box(p.x - w, p.y - 0.02, w * 2, 0.09, 0.01), RGBA("#FFD65C"))
            }
            b.stroke(.smooth([q + Pt(-two, 0), q + Pt(0, -0.05), q + Pt(two, 0)]), steel.darker(0.3), 0.05)
        case "cape":
            let c = RGBA("#C9302F"), wave = sin(t * 2.1) * (0.05 + 0.05 * pace), top = -0.8
            // It never goes through the floor, and it trails out behind when you walk.
            let stand = abs(cos(lean)), long = stand < 0.4 ? 0.3 : min(0.82, max(0.1, (-low - 0.1) / stand))
            let wide = 0.42 + 0.24 * k, dx = out * (0.24 + 0.5 * pace), neck = 0.33 * (0.45 + 0.55 * k), m = x * 0.7
            func hem(_ s: Double) -> Pt {
                let u = m + dx + s * wide * (0.75 + 0.35 * k) + wave * (1 + s) * 0.6
                return Pt(u, long - 0.1 * pace * abs(out) + 0.035 * sin(t * 2.6 + s * 3))
            }
            /// Lying down, it spreads out along the floor.
            func lie(_ p: Pt) -> Pt {
                let y = p.x * sin(lean) + p.y * cos(lean), floor = -low - 0.02
                return abs(sin(lean)) > 0.5 && y > floor ? Pt((floor - p.y * cos(lean)) / sin(lean), p.y) : p
            }
            let l = Pt(m - neck, top), r = Pt(m + neck, top), half = (top + long) / 2, a = hem(-1), z = hem(1)
            let edge: [Pt] = [l, Pt((l.x + a.x) / 2 - 0.06 * k, half), a, hem(-0.33) + Pt(0, 0.04), hem(0.33), z, Pt((r.x + z.x) / 2 + 0.06 * k, half), r, Pt(m, top - 0.07)]
            b.fill(.smooth(edge.map(lie), closed: true), .linear([Stop(c.lighter(away ? 0.2 : 0), 0), Stop(c.darker(away ? 0.05 : 0.25), 0.5), Stop(c.darker(0.4), 1)], from: Pt(0, top), to: Pt(0, long)))
            for s in [-0.5, 0.1, 0.6] { let h = hem(s); b.stroke(.smooth([Pt(m + s * 0.35, top + 0.14), Pt((m + s * 0.35 + h.x) / 2, half), h + Pt(0, -0.05)].map(lie)), c.darker(0.5).alpha(0.55), 0.035) }
            if away { b.fill(.smooth([l, r, r + Pt(-0.04, 0.13), Pt(m, top + 0.19), l + Pt(0.04, 0.13)], closed: true), c.lighter(0.16)) }
        case "turtleshell":
            let c = RGBA("#5E8F4A"), rx = 0.2 + 0.32 * k, p = Pt(x + out * 0.12, -0.36)
            b.fill(.ellipse(p, rx + 0.05, 0.53), RGBA("#E9D49A"))
            b.fill(.ellipse(p, rx, 0.48), .radial([Stop(c.lighter(0.4), 0), Stop(c, 0.5), Stop(c.darker(0.5), 1)], center: p + Pt(-0.12, -0.2), radius: 0.75))
            // The plates, closing up as it turns.
            for (u, v) in [(0.0, 0.0), (0, -0.58), (0, 0.58), (-0.62, -0.3), (0.62, -0.3), (-0.62, 0.3), (0.62, 0.3)] {
                let m = p + Pt(u * rx, v * 0.48), s = u == 0 && v == 0 ? 0.3 : 0.23
                func plate(_ e: Double) -> Outline { .polygon((0..<6).map { let a = Double($0) * .pi / 3; return m + Pt(cos(a) * s * rx * 1.05 * e, sin(a) * s * 0.55 * e) }) }
                b.fill(plate(1), c.darker(0.22)); b.fill(plate(0.77), c.lighter(0.18))
            }
        case "sharkfin":
            // Straight on from behind, it's thin.
            if away, k > 0.6 {
                b.fill(.smooth([Pt(x - 0.11, -0.1), Pt(x - 0.05, -0.5), Pt(x, -0.78), Pt(x + 0.05, -0.5), Pt(x + 0.11, -0.1)], closed: true), .linear([Stop(shark.lighter(0.35), 0), Stop(shark.darker(0.35), 1)], from: Pt(x - 0.09, 0), to: Pt(x + 0.09, 0)))
            } else { fin(b, Pt(x * 0.6, 0), out * 0.72) }
        case "mantawings":
            let c = RGBA("#3C5A8C"), flap = sin(t * 1.9) * (0.13 + 0.1 * pace)
            for s in [-1.0, 1] {
                // The one on the far side folds away as you turn.
                let w = 1.24 * (k + (s * out > 0 ? 0.75 : 0.1) * abs(out)), tip = Pt(x + s * w, -0.84 - flap)
                let o = Outline.smooth([Pt(x + s * 0.06, -0.78), Pt(x + s * w * 0.5, -0.94 - flap * 0.5), tip, Pt(x + s * w * 0.76, -0.46 - flap * 0.6), Pt(x + s * w * 0.42, -0.2), Pt(x + s * 0.05, -0.04)], closed: true)
                b.fill(o, .linear([Stop(c.lighter(0.32), 0), Stop(c, 0.45), Stop(c.darker(0.4), 1)], from: Pt(0, -1), to: Pt(0, 0)))
                b.stroke(.smooth([Pt(x + s * 0.1, -0.78), Pt(x + s * w * 0.5, -0.93 - flap * 0.5), tip]), RGBA("#9FD0F5", 0.75), 0.035)
                for (q, y) in [(0.35, -0.62), (0.55, -0.68), (0.45, -0.42)] { let p = Pt(x + s * w * q, y - flap * q * 0.8); b.light(p, 0.1, RGBA("#8FE3FF", 0.7)); b.fill(.circle(p, 0.028), RGBA("#D6F6FF")) }
            }
            b.stroke(.smooth([Pt(x, -0.08), Pt(x + out * 0.12 + flap * 0.4, 0.16), Pt(x + out * 0.2 - flap * 0.5, min(0.42, max(0.05, -low - 0.1)))]), c.darker(0.2), 0.05)
        default: break
        }
    }

    private static let shark = RGBA("#7F9DB5")

    /// From the side: up along your back from `o`, and out by `w`, with its point swept down.
    static func fin(_ b: Brush, _ o: Pt, _ w: Double) {
        let tip = o + Pt(w, -0.14)
        b.fill(Outline([.move(o + Pt(0, -0.76)), .curve(o + Pt(w * 0.5, -0.66), o + Pt(w * 0.92, -0.44), tip), .curve(o + Pt(w * 0.72, -0.3), o + Pt(w * 0.4, -0.26), o + Pt(w * 0.3, -0.04)), .line(o + Pt(0, -0.04)), .close]),
               .linear([Stop(shark.lighter(0.35), 0), Stop(shark.darker(0.35), 1)], from: o + Pt(w * 0.4, -0.7), to: o + Pt(w * 0.3, -0.04)))
        b.stroke(Outline([.move(o + Pt(w * 0.12, -0.7)), .curve(o + Pt(w * 0.52, -0.62), o + Pt(w * 0.84, -0.42), o + Pt(w * 0.93, -0.22))]), shark.lighter(0.6).alpha(0.7), 0.03)
    }
}
