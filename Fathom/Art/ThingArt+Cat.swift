import Foundation

extension ThingArt {
    private static let fur = RGBA("#F0964A"), stripe = RGBA("#B9581F"), bib = RGBA("#FFF0DA")

    /// Sits very upright, follows something out of the window, and pretends not to have seen you.
    static func cat(_ b: Brush, _ t: Double) {
        shadow(b, 0.8)
        let breath = 0.5 + 0.5 * sin(t * 1.5)
        // It watches one fish for a while, then another one.
        let q = t * 0.22, a = floor(q), k = min(1, (q - a) * 7), ease = k * k * (3 - 2 * k)
        func spot(_ n: Double) -> Pt { Pt(sin(n * 2.4 + 0.6), 0.5 * sin(n * 1.7) - 0.2) }
        let look = spot(a - 1) * (1 - ease) + spot(a) * ease

        tail(b, t)
        // haunches, back and chest
        let w = 0.52 + 0.012 * breath
        for s in [-1.0, 1] { b.fill(.ellipse(Pt(s * 0.33, 0.72), 0.29, 0.28), ball(fur.darker(0.08), Pt(s * 0.33, 0.72), 0.34)) }
        b.fill(.smooth([Pt(-0.2, -0.22), Pt(-0.37, 0.08), Pt(-w, 0.56), Pt(-0.46, 0.93), Pt(0, 0.98), Pt(0.46, 0.93), Pt(w, 0.56), Pt(0.37, 0.08), Pt(0.2, -0.22)], closed: true),
               .radial([Stop(fur.lighter(0.22), 0), Stop(fur, 0.4), Stop(fur.darker(0.4), 1)], center: Pt(-0.18, 0.1), radius: 1.05))
        for (y, x) in [(0.3, 0.4), (0.48, 0.47), (0.66, 0.5)] { for s in [-1.0, 1] {
            b.stroke(.smooth([Pt(s * x, y), Pt(s * (x - 0.1), y - 0.015), Pt(s * (x - 0.19), y + 0.04)]), stripe.alpha(0.75), 0.05)
        } }
        b.fill(.smooth([Pt(-0.2, 0), Pt(-0.23, 0.2 + 0.01 * breath), Pt(-0.13, 0.48), Pt(0, 0.6), Pt(0.13, 0.48), Pt(0.23, 0.2 + 0.01 * breath), Pt(0.2, 0)], closed: true),
               .linear([Stop(bib, 0), Stop(bib.darker(0.13), 1)], from: Pt(0, 0), to: Pt(0, 0.6)))
        // front legs, side by side, with their socks on
        for s in [-1.0, 1] {
            b.fill(.smooth([Pt(s * 0.03, 0.46), Pt(s * 0.035, 0.94), Pt(s * 0.21, 0.94), Pt(s * 0.21, 0.5)], closed: true), .linear([Stop(fur.alpha(0), 0), Stop(fur.lighter(0.12), 0.35), Stop(fur, 1)], from: Pt(0, 0.44), to: Pt(0, 0.95)))
            b.fill(.ellipse(Pt(s * 0.135, 0.92), 0.13, 0.08), bib)
            b.stroke(line(Pt(s * 0.1, 0.925), Pt(s * 0.1, 0.975)), stripe.alpha(0.5), 0.016)
            b.stroke(line(Pt(s * 0.17, 0.925), Pt(s * 0.17, 0.975)), stripe.alpha(0.5), 0.016)
        }
        b.stroke(line(Pt(0, 0.62), Pt(0, 0.93)), RGBA("#6E2F0E", 0.5), 0.022)
        head(b.at(Pt(look.x * 0.035, -0.4 - 0.012 * breath), angle: look.x * 0.07), t, look)
        // collar and a bell
        b.stroke(.smooth([Pt(-0.26, -0.03), Pt(0, 0.06), Pt(0.26, -0.03)]), RGBA("#2F7FA8"), 0.075)
        b.fill(.circle(Pt(0, 0.11), 0.065), ball(gold, Pt(0, 0.11), 0.065))
        b.stroke(line(Pt(0, 0.12), Pt(0, 0.17)), RGBA("#6B430F"), 0.018)
    }

    private static func tail(_ b: Brush, _ t: Double) {
        let flick = wink(t, 5.3, 0.1, 0.22), lazy = sin(t * 0.9)
        let p = [Pt(0.3, 0.88), Pt(0.62, 0.9), Pt(0.86, 0.7), Pt(0.84 + 0.02 * lazy, 0.4), Pt(0.72 + 0.05 * lazy, 0.14 - 0.03 * flick), Pt(0.78 + 0.08 * lazy + 0.18 * flick, -0.1 - 0.04 * flick)]
        b.fill(.ribbon(p) { 0.2 - 0.05 * $0 }, .linear([Stop(fur.lighter(0.15), 0), Stop(fur.darker(0.1), 0.5), Stop(fur.darker(0.42), 1)], from: Pt(0.5, -0.1), to: Pt(0.9, 0.95)))
        for (o, d) in [(p[3] + Pt(0.005, 0), Pt(0.055, -0.01)), (p[2] + Pt(0.005, -0.02), Pt(0.05, 0.03))] { b.stroke(.smooth([o - d, o + Pt(0, 0.02), o + d]), stripe.alpha(0.75), 0.05) }
        b.fill(.circle(p[5] + Pt(0, 0.02), 0.085), bib)
    }

    private static func head(_ b: Brush, _ t: Double, _ look: Pt) {
        let twitch = wink(t, 6.1, 0.45, 0.05), sleepy = wink(t, 9.7, 0.62, 0.17)
        let blink = max(wink(t, 4.3, 0.3, 0.045), sleepy)
        for s in [-1.0, 1] {
            let e = b.at(Pt(s * 0.25, -0.24), angle: s * (0.24 + (s > 0 ? 0.22 * twitch : 0)))
            b.fillEar(e, fur, 1)
            b.fillEar(e.at(Pt(0, 0.0)), RGBA("#F7A998"), 0.6)
        }
        b.fill(.smooth([Pt(0, -0.385), Pt(-0.26, -0.31), Pt(-0.44, -0.04), Pt(-0.43, 0.17), Pt(-0.25, 0.33), Pt(0, 0.37), Pt(0.25, 0.33), Pt(0.43, 0.17), Pt(0.44, -0.04), Pt(0.26, -0.31)], closed: true),
               .radial([Stop(fur.lighter(0.34), 0), Stop(fur.lighter(0.04), 0.45), Stop(fur.darker(0.34), 1)], center: Pt(-0.14, -0.2), radius: 0.8))
        // an M on the forehead, stripes on the cheeks
        for (x, y) in [(-0.11, -0.2), (0, -0.17), (0.11, -0.2)] { b.stroke(line(Pt(x * 0.9, x == 0 ? -0.355 : -0.325), Pt(x, y)), stripe, 0.045) }
        for s in [-1.0, 1] { b.stroke(.smooth([Pt(s * 0.43, 0.06), Pt(s * 0.33, 0.085)]), stripe.alpha(0.85), 0.04); b.stroke(.smooth([Pt(s * 0.4, 0.18), Pt(s * 0.31, 0.17)]), stripe.alpha(0.85), 0.04) }
        for s in [-1.0, 1] { b.fill(.ellipse(Pt(s * 0.095, 0.205), 0.135, 0.105), bib) }
        b.fill(.ellipse(Pt(0, 0.28), 0.09, 0.06), bib)
        for s in [-1.0, 1] { eye(b, Pt(s * 0.19, -0.005), look, blink) }
        b.fill(.smooth([Pt(-0.05, 0.125), Pt(0.05, 0.125), Pt(0, 0.18)], closed: true), RGBA("#E8707A"))
        let smile = 0.05 + 0.02 * sleepy
        b.stroke(Outline([.move(Pt(-0.13, 0.215)), .curve(Pt(-0.12, 0.215 + smile), Pt(-0.005, 0.22 + smile), Pt(0, 0.175)), .curve(Pt(0.005, 0.22 + smile), Pt(0.12, 0.215 + smile), Pt(0.13, 0.215))]), RGBA("#5A2A18"), 0.024)
        for s in [-1.0, 1] { for (y, d) in [(0.18, -0.05), (0.225, 0.03)] {
            b.stroke(.smooth([Pt(s * 0.2, y), Pt(s * 0.38, y + d * 0.5), Pt(s * 0.58, y + d + 0.012 * sin(t * 1.5))]), RGBA("#FFF7EA", 0.75), 0.012)
        } }
    }

    private static func eye(_ b: Brush, _ e: Pt, _ look: Pt, _ blink: Double) {
        guard blink < 0.75 else {
            b.stroke(.smooth([e + Pt(-0.1, 0), e + Pt(0, 0.045), e + Pt(0.1, 0)]), RGBA("#4A1F0C"), 0.032)
            return
        }
        let h = 0.115 * (1 - blink), p = e + Pt(look.x * 0.035, look.y * 0.03 * (1 - blink))
        b.fill(.ellipse(e, 0.115, h + 0.012), RGBA("#4A1F0C"))
        b.fill(.ellipse(e, 0.1, h), .radial([Stop(RGBA("#E9FF9A"), 0), Stop(RGBA("#8FD65A"), 0.6), Stop(RGBA("#3F8A3E"), 1)], center: e + Pt(0, 0.04), radius: 0.13))
        b.fill(.ellipse(p, 0.056, min(0.085, h)), RGBA("#0B0D10"))
        if h > 0.05 { b.fill(.circle(p + Pt(-0.025, -0.035), 0.026), .white); b.fill(.circle(p + Pt(0.025, 0.03), 0.012), RGBA.white.alpha(0.7)) }
    }
}

private extension Brush {
    /// One ear, its base at (0, 0).
    func fillEar(_ e: Brush, _ c: RGBA, _ k: Double) {
        e.fill(.smooth([Pt(-0.17 * k, 0.08), Pt(-0.12 * k, -0.12 * k), Pt(0.02 * k, -0.33 * k), Pt(0.05 * k, -0.33 * k), Pt(0.14 * k, -0.1 * k), Pt(0.17 * k, 0.08)], closed: true), ThingArt.sheen(c, Pt(-0.15, -0.4), Pt(0.2, 0.3)))
    }
}
