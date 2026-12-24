import Foundation

extension ThingArt {
    static func mug(_ b: Brush, _ t: Double) {
        shadow(b, 0.95)
        for i in 0..<3 {
            let x = -0.3 + Double(i) * 0.24, o = Double(i) * 1.9
            let p = (0...6).map { (n: Int) -> Pt in let q = Double(n) / 6; return Pt(x + (0.04 + 0.09 * q) * sin(q * 5 - t * 1.3 + o), -0.2 - q * (0.62 + 0.14 * sin(o + 1))) }
            b.fill(.ribbon(p) { 0.13 * sin(.pi * min(1, 0.12 + $0 * 0.88)) }, .linear([Stop(RGBA("#FFE9C8", 0.42), 0), Stop(RGBA("#FFE9C8", 0), 1)], from: Pt(0, -0.2), to: Pt(0, -0.98)), glow: true)
        }
        let c = RGBA("#F6E7CC")
        b.stroke(.smooth([Pt(0.42, 0.1), Pt(0.78, 0.08), Pt(0.9, 0.36), Pt(0.74, 0.64), Pt(0.4, 0.7)]), c.darker(0.42), 0.17)
        b.stroke(.smooth([Pt(0.42, 0.08), Pt(0.77, 0.06), Pt(0.88, 0.35), Pt(0.72, 0.62), Pt(0.4, 0.68)]), c.darker(0.12), 0.11)
        b.fill(Outline([.move(Pt(-0.68, -0.12)), .line(Pt(-0.6, 0.78)), .curve(Pt(-0.58, 0.94), Pt(-0.4, 1), Pt(-0.08, 1)), .curve(Pt(0.24, 1), Pt(0.42, 0.94), Pt(0.44, 0.78)), .line(Pt(0.52, -0.12)), .close]),
               .linear([Stop(c.darker(0.1), 0), Stop(c.lighter(0.5), 0.2), Stop(c, 0.45), Stop(c.darker(0.5), 1)], from: Pt(-0.68, 0), to: Pt(0.52, 0.2)))
        // a blue band with a wave in it
        b.fill(.smooth([Pt(-0.615, 0.42), Pt(-0.45, 0.36), Pt(-0.27, 0.47), Pt(-0.08, 0.37), Pt(0.12, 0.47), Pt(0.3, 0.37), Pt(0.455, 0.42), Pt(0.43, 0.7), Pt(-0.08, 0.77), Pt(-0.59, 0.7)], closed: true),
               .linear([Stop(RGBA("#4FA3CC"), 0), Stop(RGBA("#2B6E96"), 0.5), Stop(RGBA("#123650"), 1)], from: Pt(-0.62, 0), to: Pt(0.48, 0)))
        b.fill(.ellipse(Pt(-0.08, -0.12), 0.6, 0.15), c.lighter(0.55))
        b.fill(.ellipse(Pt(-0.08, -0.1), 0.52, 0.115), .linear([Stop(RGBA("#3B1B0E"), 0), Stop(RGBA("#8C4F2A"), 1)], from: Pt(0, -0.2), to: Pt(0, 0.02)))
        b.fill(.ellipse(Pt(-0.2, -0.07), 0.16, 0.03), RGBA("#E8B27C", 0.6))
        b.stroke(.smooth([Pt(-0.54, 0.08), Pt(-0.51, 0.3)]), RGBA.white.alpha(0.75), 0.05)
    }

    static func plant(_ b: Brush, _ t: Double) {
        shadow(b, 0.75)
        let leaves: [(Double, Double, Double)] = [(-1.25, 0.8, 0.9), (1.2, 0.82, 0.92), (-0.8, 1.02, 1), (0.85, 1.0, 1), (-0.36, 1.2, 1.08), (0.42, 1.24, 1.04), (0.02, 1.06, 1.05)]
        for (i, l) in leaves.enumerated() {
            let sway = 0.05 * sin(t * 0.8 + Double(i) * 1.7), a = l.0 + sway, root = Pt(l.0 * 0.12, 0.4)
            let tip = root + Pt(sin(a) * l.1 * 0.62, -cos(a) * l.1 * 0.62), mid = root + Pt(sin(a * 0.5) * l.1 * 0.34, -cos(a * 0.5) * l.1 * 0.34)
            b.stroke(.smooth([root, mid, tip]), RGBA("#4E8A4C"), 0.045)
            leaf(b.at(tip, scale: l.2, angle: a * 1.15), i % 3)
        }
        let pot = RGBA("#D07A4C")
        b.fill(.polygon([Pt(-0.42, 0.48), Pt(0.42, 0.48), Pt(0.32, 1), Pt(-0.32, 1)]), .linear([Stop(pot.lighter(0.12), 0), Stop(pot.lighter(0.25), 0.22), Stop(pot, 0.5), Stop(pot.darker(0.55), 1)], from: Pt(-0.42, 0), to: Pt(0.42, 0.1)))
        b.fill(.box(-0.5, 0.34, 1, 0.19, 0.05), .linear([Stop(pot.lighter(0.2), 0), Stop(pot.lighter(0.4), 0.22), Stop(pot, 0.5), Stop(pot.darker(0.45), 1)], from: Pt(-0.5, 0), to: Pt(0.5, 0.1)))
        b.stroke(.smooth([Pt(-0.4, 0.55), Pt(0, 0.57), Pt(0.4, 0.55)]), RGBA("#4A1D0C", 0.4), 0.04)
    }

    /// A leaf from (0, 0.1) up, with a rib.
    private static func leaf(_ b: Brush, _ n: Int) {
        let g = [RGBA("#58B368"), RGBA("#3F9A63"), RGBA("#7CC46A")][n]
        let o = Outline([.move(Pt(0, 0.12)), .curve(Pt(-0.32, 0.04), Pt(-0.26, -0.34), Pt(0, -0.52)), .curve(Pt(0.26, -0.34), Pt(0.32, 0.04), Pt(0, 0.12)), .close])
        b.fill(o, .linear([Stop(g.lighter(0.32), 0), Stop(g, 0.45), Stop(g.darker(0.5), 1)], from: Pt(-0.2, -0.4), to: Pt(0.2, 0.15)))
        b.stroke(line(Pt(0, 0.1), Pt(0, -0.42)), g.lighter(0.5).alpha(0.7), 0.022)
    }

    static func lights(_ b: Brush, _ t: Double, _ glow: Double) {
        let colors = [RGBA("#FFC46B"), RGBA("#FF8D7A"), RGBA("#8FE3C0"), RGBA("#FFE08A"), RGBA("#8CCBFF")]
        let rows: [(Pt, Pt, Double, Int)] = [(Pt(-1, -0.94), Pt(1, -0.94), 0.62, 6), (Pt(-1, -0.94), Pt(1, -0.94), 1.55, 7)]
        for (r, row) in rows.enumerated() {
            let (p, q, sag, n) = row
            func rope(_ k: Double) -> Pt { p + (q - p) * k + Pt(0.02 * sin(t * 0.7 + Double(r)), sag * 4 * k * (1 - k) * 0.72) }
            b.stroke(.smooth((0...12).map { rope(Double($0) / 12) }), RGBA("#46586B"), 0.03)
            for i in 0..<n {
                let c = colors[(i * 2 + r) % 5], at = rope((Double(i) + 0.8) / (Double(n) + 0.6))
                let k = glow * (0.72 + 0.28 * sin(t * (1.1 + 0.23 * Double(i)) + Double(i * 5 + r * 3)))
                b.light(at + Pt(0, 0.15), 0.42, c.alpha(0.55 * k))
                b.fill(.box(at.x - 0.04, at.y - 0.02, 0.08, 0.09, 0.02), RGBA("#7F93AB"))
                b.fill(.smooth([at + Pt(-0.045, 0.06), at + Pt(-0.085, 0.16), at + Pt(0, 0.28), at + Pt(0.085, 0.16), at + Pt(0.045, 0.06)], closed: true),
                       .radial([Stop(c.lighter(0.8).darker(0.4 * (1 - k)), 0), Stop(c.darker(0.4 * (1 - k)), 1)], center: at + Pt(-0.01, 0.15), radius: 0.13))
            }
        }
    }

    static func radio(_ b: Brush, _ t: Double, _ glow: Double) {
        shadow(b, 1)
        for x in [-0.66, 0.5] { b.fill(.box(x, 0.88, 0.16, 0.12, 0.03), wood.darker(0.6)) }
        func arch(_ w: Double, _ top: Double, _ bottom: Double) -> Outline {
            Outline([.move(Pt(-w, bottom)), .line(Pt(-w, top + w * 0.9)), .curve(Pt(-w, top + w * 0.3), Pt(-w * 0.55, top), Pt(0, top)), .curve(Pt(w * 0.55, top), Pt(w, top + w * 0.3), Pt(w, top + w * 0.9)), .line(Pt(w, bottom)), .close])
        }
        b.fill(arch(0.8, -0.86, 0.92), sheen(wood.lighter(0.1), Pt(-0.7, -0.8), Pt(0.75, 1)))
        b.stroke(arch(0.77, -0.83, 0.89), RGBA("#F2BE86", 0.5), 0.03)
        b.fill(arch(0.6, -0.68, 0.18), .linear([Stop(RGBA("#D9B27A"), 0), Stop(RGBA("#8C6237"), 1)], from: Pt(0, -0.7), to: Pt(0, 0.2)))
        for x in [-0.4, -0.2, 0, 0.2, 0.4] { b.fill(.box(x - 0.035, -0.66 + abs(x) * abs(x) * 1.5, 0.07, 0.85 - x * x * 1.5, 0.03), sheen(wood.darker(0.25), Pt(x - 0.04, 0), Pt(x + 0.05, 0))) }
        // the dial, always looking for something
        b.light(Pt(0, 0.4), 0.8, RGBA.lamp.alpha(0.4 * glow))
        b.fill(.box(-0.38, 0.27, 0.76, 0.26, 0.09), sheen(brass, Pt(0, 0.25), Pt(0, 0.55)))
        b.fill(.box(-0.33, 0.31, 0.66, 0.18, 0.06), .linear([Stop(RGBA("#FFF0C4").darker(0.5 * (1 - glow)), 0), Stop(RGBA.lamp.darker(0.5 * (1 - glow)), 1)], from: Pt(0, 0.3), to: Pt(0, 0.5)))
        for i in 0..<7 { let x = -0.27 + Double(i) * 0.09; b.stroke(line(Pt(x, 0.34), Pt(x, i % 3 == 0 ? 0.42 : 0.38)), RGBA("#6B3A12", 0.8), 0.016) }
        let n = 0.16 * sin(t * 0.31) + 0.06 * sin(t * 1.27)
        b.stroke(line(Pt(n, 0.33), Pt(n, 0.475)), RGBA("#C8301E"), 0.028)
        for x in [-0.55, 0.55] {
            b.fill(.circle(Pt(x, 0.68), 0.125), ball(RGBA("#EFD9AE"), Pt(x, 0.68), 0.125))
            let a = x < 0 ? n * 5 : 0.8
            b.stroke(line(Pt(x, 0.68), Pt(x, 0.68) + .polar(a - 1.57, 0.095)), RGBA("#5A3413"), 0.025)
        }
        b.stroke(line(Pt(-0.26, 0.7), Pt(0.26, 0.7)), RGBA("#3A1D0D", 0.6), 0.03)
        b.stroke(.smooth([Pt(-0.71, -0.2), Pt(-0.6, -0.56), Pt(-0.32, -0.75)]), RGBA.white.alpha(0.4), 0.045)
    }

    /// Lies on the floor, so it's all in the lower half.
    static func rug(_ b: Brush) {
        func at(_ x: Double, _ y: Double) -> Pt { Pt(x * (0.68 + 0.24 * y), 0.4 + 0.56 * y) }
        func quad(_ x: Double, _ y: Double) -> Outline { .polygon([at(-x, y), at(x, y), at(x, 1 - y), at(-x, 1 - y)]) }
        for i in 0...8 { for s in [-1.0, 1] { let y = 0.03 + Double(i) * 0.1175; b.stroke(line(at(s, y), at(s * 1.1, y + 0.02)), RGBA("#F0DDB6"), 0.028) } }
        b.fill(.polygon([at(-1, 0), at(1, 0), at(1, 1), at(1, 1) + Pt(-0.01, 0.045), at(-1, 1) + Pt(0.01, 0.045), at(-1, 1)]), RGBA("#4A1420"))
        b.fill(quad(1, 0), .linear([Stop(RGBA("#8E2B38"), 0), Stop(RGBA("#D0504B"), 1)], from: Pt(-0.3, 0.4), to: Pt(0.2, 1)))
        b.stroke(quad(0.91, 0.09), RGBA("#F3C987"), 0.035)
        b.fill(quad(0.8, 0.19), .linear([Stop(RGBA("#1D4860"), 0), Stop(RGBA("#2F7088"), 1)], from: Pt(0, 0.45), to: Pt(0, 0.9)))
        for x in [-0.52, 0.52] { b.fill(.polygon([at(x - 0.17, 0.5), at(x, 0.27), at(x + 0.17, 0.5), at(x, 0.73)]), RGBA("#E9A25A")); b.fill(.polygon([at(x - 0.08, 0.5), at(x, 0.39), at(x + 0.08, 0.5), at(x, 0.61)]), RGBA("#8E2B38")) }
        b.fill(.polygon([at(-0.32, 0.5), at(0, 0.22), at(0.32, 0.5), at(0, 0.78)]), RGBA("#F6DFB4"))
        b.fill(.polygon([at(-0.22, 0.5), at(0, 0.31), at(0.22, 0.5), at(0, 0.69)]), RGBA("#C74748"))
        b.fill(.ellipse(at(0, 0.5), 0.07, 0.045), RGBA("#FFD98F"))
        b.fill(quad(1, 0), .radial([Stop(RGBA.lamp.alpha(0.2), 0), Stop(RGBA.lamp.alpha(0), 1)], center: Pt(-0.2, 0.55), radius: 0.8), glow: true)
    }

    static func gramophone(_ b: Brush, _ t: Double) {
        shadow(b, 0.95)
        // neck
        b.stroke(.smooth([Pt(0.56, 0.46), Pt(0.66, 0.2), Pt(0.5, 0.02), Pt(0.2, -0.12)]), brass.darker(0.45), 0.15)
        b.stroke(.smooth([Pt(0.54, 0.45), Pt(0.635, 0.2), Pt(0.48, 0.03), Pt(0.2, -0.13)]), brass.lighter(0.15), 0.085)
        // box
        b.fill(.box(-0.74, 0.52, 1.48, 0.42, 0.05), sheen(wood, Pt(-0.6, 0.45), Pt(0.6, 1.05)))
        b.fill(.box(-0.82, 0.88, 1.64, 0.12, 0.04), sheen(wood.darker(0.15), Pt(-0.6, 0.85), Pt(0.6, 1.05)))
        b.stroke(.box(-0.62, 0.62, 1.24, 0.2, 0.04), RGBA("#F2BE86", 0.4), 0.025)
        b.fill(.circle(Pt(0, 0.72), 0.05), ball(brass, Pt(0, 0.72), 0.05))
        b.fill(.polygon([Pt(-0.74, 0.53), Pt(0.74, 0.53), Pt(0.64, 0.4), Pt(-0.64, 0.4)]), wood.lighter(0.2))
        // the record goes round: a shine that travels, and the label's mark with it
        b.fill(.ellipse(Pt(-0.08, 0.45), 0.54, 0.09), RGBA("#0C0A10"))
        b.stroke(.ellipse(Pt(-0.08, 0.445), 0.4, 0.062), RGBA("#4A4654"), 0.014)
        b.stroke(.smooth([Pt(-0.58, 0.44), Pt(-0.35, 0.385), Pt(-0.1, 0.37)]), RGBA("#B9C7DA", 0.5), 0.02)
        b.fill(.ellipse(Pt(-0.08, 0.445), 0.17, 0.03), RGBA("#D9493F"))
        let a = t * 2.4
        b.fill(.circle(Pt(-0.08 + cos(a) * 0.11, 0.445 + sin(a) * 0.018), 0.022), cream)
        b.fill(.ellipse(Pt(-0.08 + cos(a + 1) * 0.42, 0.445 + sin(a + 1) * 0.066), 0.07, 0.013), RGBA("#C9D6E8", 0.4))
        // horn, open towards you
        let c = Pt(-0.12, -0.34), hum = 1 + 0.008 * sin(t * 4.8)
        let rim = (0..<16).map { (i: Int) -> Pt in c + .polar(Double(i) * .pi / 8, (i % 2 == 0 ? 0.68 : 0.61) * hum) }
        b.fill(.smooth(rim.map { $0 + Pt(0.05, 0.035) }, closed: true), brass.darker(0.6))
        b.fill(.smooth(rim, closed: true), .linear([Stop(gold.lighter(0.55), 0), Stop(gold, 0.35), Stop(brass.darker(0.25), 0.75), Stop(brass.darker(0.45), 1)], from: c + Pt(-0.45, -0.5), to: c + Pt(0.45, 0.5)))
        for i in 0..<8 { b.stroke(line(c + Pt(0.08, 0.06), c + .polar((Double(i) + 0.5) * .pi / 4, 0.6)), RGBA("#7A4712", 0.5), 0.022) }
        b.fill(.circle(c + Pt(0.05, 0.04), 0.33), .radial([Stop(RGBA("#2A1206"), 0), Stop(RGBA("#7A4416", 0.95), 0.5), Stop(RGBA("#B9782A", 0), 1)], center: c + Pt(0.07, 0.055), radius: 0.33))
        glint(b, c + Pt(-0.36, -0.4), 0.17, 0.9)
    }

    static func telescope(_ b: Brush) {
        shadow(b, 0.8)
        let hub = Pt(0.02, 0.06)
        for (x, d) in [(0.08, 0.35), (-0.56, 0.0), (0.62, 0.0)] {
            let foot = Pt(x, 0.99 - d * 0.12)
            b.stroke(line(hub, foot), wood.darker(d > 0 ? 0.6 : 0.4), 0.115)
            b.stroke(line(hub + Pt(-0.015, 0), foot + Pt(-0.015, -0.01)), wood.lighter(d > 0 ? 0 : 0.25), 0.05)
        }
        b.stroke(line(Pt(-0.29, 0.56), Pt(0.32, 0.56)), brass.darker(0.2), 0.035)
        b.fill(.box(-0.1, -0.04, 0.24, 0.22, 0.05), sheen(steel, Pt(-0.1, 0), Pt(0.14, 0.15)))
        let s = b.at(Pt(0, -0.2), angle: -0.5)
        s.fill(.box(-0.98, -0.07, 0.24, 0.14, 0.04), tube(steel.darker(0.2), -0.07, 0.07))
        s.fill(.box(-0.78, -0.105, 0.42, 0.21, 0.03), tube(brass, -0.105, 0.105))
        s.fill(.box(-0.42, -0.155, 0.98, 0.31, 0.04), tube(RGBA("#2F6C86"), -0.155, 0.155))
        s.fill(.box(0.5, -0.2, 0.4, 0.4, 0.05), tube(brass, -0.2, 0.2))
        for x in [-0.44, -0.02, 0.48] { s.fill(.box(x, -0.18, 0.09, 0.36, 0.03), tube(gold, -0.18, 0.18)) }
        s.fill(.ellipse(Pt(0.9, 0), 0.06, 0.195), .linear([Stop(RGBA("#E8FBFF"), 0), Stop(RGBA("#6FC4E8"), 0.5), Stop(RGBA("#1D4B66"), 1)], from: Pt(0.9, -0.2), to: Pt(0.9, 0.2)))
        s.light(Pt(0.93, -0.04), 0.3, RGBA("#8FDFFF", 0.4))
    }

    static func hammock(_ b: Brush, _ t: Double) {
        let s = sin(t * 0.75) * 0.05, l = Pt(-0.98, -0.62), r = Pt(0.98, -0.62)
        func cloth(_ k: Double, _ y: Double) -> Pt { Pt(-0.78 + 1.56 * k + s * sin(.pi * k), -0.2 + y + 0.4 * sin(.pi * k)) }
        for i in 0..<4 { let y = -0.1 + Double(i) * 0.1; b.stroke(line(l, cloth(0, y)), RGBA("#D9C29A"), 0.018); b.stroke(line(r, cloth(1, y)), RGBA("#D9C29A"), 0.018) }
        for p in [l, r] { b.stroke(.circle(p + Pt(0, -0.04), 0.07), sheen(brass, p + Pt(-0.1, -0.1), p + Pt(0.1, 0.1)), 0.045) }
        // the far edge, a pillow, then the near side
        let far: [Pt] = (0...8).map { (i: Int) -> Pt in cloth(Double(i) / 8, -0.16) }, near: [Pt] = (0...8).map { (i: Int) -> Pt in cloth(1 - Double(i) / 8, 0.2) }
        b.fill(.smooth(far + near, closed: true), RGBA("#7D3A31"))
        b.fill(.smooth([cloth(0.1, -0.2), cloth(0.17, -0.32), cloth(0.3, -0.36), cloth(0.42, -0.27), cloth(0.42, 0), cloth(0.25, 0.06), cloth(0.12, 0)], closed: true), .linear([Stop(RGBA("#FFF6E2"), 0), Stop(RGBA("#D9BF92"), 1)], from: Pt(-0.4, -0.3), to: Pt(-0.2, 0.3)))
        let bands: [RGBA] = [RGBA("#E9695A"), RGBA("#FBE3B8"), RGBA("#3E8FA3"), RGBA("#FBE3B8"), RGBA("#E9A24E")]
        for (i, c) in bands.enumerated() {
            let y0 = 0.0 + Double(i) * 0.085, y1 = y0 + 0.095
            func dip(_ k: Double, _ y: Double) -> Pt { cloth(k, y * (0.45 + 2.2 * k * (1 - k)) + 0.03) }
            let upper: [Pt] = (0...10).map { (i: Int) -> Pt in dip(Double(i) / 10, y0) }, lower: [Pt] = (0...10).map { (i: Int) -> Pt in dip(1 - Double(i) / 10, y1) }
            b.fill(.smooth(upper + lower, closed: true),
                   .linear([Stop(c.darker(0.3), 0), Stop(c.lighter(0.1), 0.35), Stop(c.darker(0.08), 0.6), Stop(c.darker(0.5), 1)], from: Pt(-0.75, 0), to: Pt(0.75, 0.1)))
        }
        for i in 0..<7 { let p = cloth(0.2 + Double(i) * 0.1, 0.03 + 0.425 * (0.45 + 2.2 * (0.2 + Double(i) * 0.1) * (0.8 - Double(i) * 0.1))); b.stroke(line(p, p + Pt(s * 0.4, 0.1)), RGBA("#FBE3B8"), 0.03) }
    }

    static func globe(_ b: Brush, _ t: Double) {
        shadow(b, 0.7)
        let c = Pt(0, -0.18), r = 0.62
        b.fill(.smooth([Pt(-0.44, 0.99), Pt(-0.36, 0.87), Pt(-0.1, 0.8), Pt(0.1, 0.8), Pt(0.36, 0.87), Pt(0.44, 0.99)], closed: true), sheen(wood, Pt(-0.4, 0.8), Pt(0.35, 1.02)))
        b.fill(.box(-0.065, 0.55, 0.13, 0.3, 0.04), sheen(brass, Pt(-0.07, 0.7), Pt(0.08, 0.72)))
        let g = b.at(c, angle: 0.38)
        g.stroke(.arc(.zero, 0.75, -.pi * 0.5, .pi * 0.5), brass.darker(0.5), 0.1)
        g.stroke(.arc(.zero, 0.755, -.pi * 0.5, .pi * 0.5), brass.lighter(0.15), 0.055)
        b.fill(.circle(c, r), .radial([Stop(RGBA("#A9E6FF"), 0), Stop(RGBA("#3FA0D0"), 0.35), Stop(RGBA("#17608F"), 0.7), Stop(RGBA("#0A2E4C"), 1)], center: c + Pt(-0.24, -0.27), radius: r * 1.6))
        // land going round: longitude, latitude, across, high
        let land: [(Double, Double, Double, Double)] = [(0, 0.45, 0.46, 0.25), (0.45, -0.2, 0.3, 0.4), (1.5, 0.52, 0.36, 0.2), (2.3, 0.3, 0.46, 0.3), (2.8, -0.42, 0.28, 0.16), (3.7, 0.42, 0.42, 0.28), (4.2, -0.25, 0.27, 0.36), (5.2, 0.1, 0.14, 0.1), (5.6, 0.6, 0.26, 0.14)]
        for (i, l) in land.enumerated() {
            var seen = false
            let coast: [Pt] = (0..<9).map { (n: Int) -> Pt in
                let q = Double(n) * 0.698, w = 1 + 0.24 * sin(Double(n * n + i * 3)), lat = l.1 * 1.1 + sin(q) * l.3 * w, lon = l.0 + t * 0.25 + cos(q) * l.2 * w / cos(l.1)
                let p = Pt(cos(lat) * sin(lon), -sin(lat)), front = cos(lat) * cos(lon) > 0
                if front { seen = true }
                // What's gone round the back stays on the edge.
                return (front ? p : p.unit) * (r * 0.985)
            }
            guard seen else { continue }
            g.fill(.smooth(coast, closed: true), .linear([Stop(RGBA("#D9D98A"), 0), Stop(RGBA("#6FAE62"), 0.5), Stop(RGBA("#2C6B50"), 1)], from: Pt(-0.5, -0.5), to: Pt(0.5, 0.5)))
        }
        b.fill(.circle(c, r), .radial([Stop(RGBA("#04101C", 0), 0), Stop(RGBA("#04101C", 0), 0.62), Stop(RGBA("#04101C", 0.72), 1)], center: c + Pt(-0.16, -0.18), radius: r * 1.36))
        b.fill(.ellipse(c + Pt(-0.27, -0.34), 0.14, 0.08), RGBA.white.alpha(0.55))
        for y in [-0.75, 0.75] { g.fill(.circle(Pt(0, y), 0.075), ball(gold, Pt(0, y), 0.075)) }
    }

    static func lava(_ b: Brush, _ t: Double, _ glow: Double) {
        shadow(b, 0.6)
        let hot = RGBA("#FF5C7A"), k = 0.35 + 0.65 * glow
        b.light(Pt(0, 0), 1.25, hot.alpha(0.42 * glow))
        let glass = Outline([.move(Pt(-0.33, 0.5)), .curve(Pt(-0.42, 0.2), Pt(-0.32, -0.3), Pt(-0.19, -0.74)), .line(Pt(0.19, -0.74)), .curve(Pt(0.32, -0.3), Pt(0.42, 0.2), Pt(0.33, 0.5)), .close])
        b.fill(glass, .linear([Stop(RGBA("#54204F").darker(1 - k), 0), Stop(RGBA("#8E2A5E").darker(1 - k), 0.5), Stop(RGBA("#FF7A5C").darker(1 - k), 1)], from: Pt(0, -0.74), to: Pt(0, 0.5)))
        let wax: Paint = .linear([Stop(RGBA("#FFB45C").darker(0.5 * (1 - k)), 0), Stop(RGBA("#FF8A5C").darker(0.5 * (1 - k)), 0.5), Stop(RGBA("#FFE08A").darker(0.5 * (1 - k)), 1)], from: Pt(0, -0.7), to: Pt(0, 0.5))
        b.fill(.smooth([Pt(-0.32, 0.49), Pt(-0.3, 0.36 + 0.02 * sin(t * 0.6)), Pt(-0.08, 0.29 + 0.04 * sin(t * 0.5)), Pt(0.12, 0.33 + 0.03 * cos(t * 0.43)), Pt(0.3, 0.38), Pt(0.32, 0.49)], closed: true), wax)
        for i in 0..<5 {
            let o = Double(i), y = -0.13 + 0.42 * sin(t * (0.21 + 0.035 * o) + o * 2.3), room = 0.2 + 0.11 * (y + 0.6)
            let r = 0.075 + 0.028 * o.truncatingRemainder(dividingBy: 3) + 0.01, x = (room - r) * 0.8 * sin(t * 0.17 + o * 1.9), v = 0.22 * cos(t * (0.21 + 0.035 * o) + o * 2.3)
            b.fill(.ellipse(Pt(x, y), r * (1 - v * 0.6), r * (1 + abs(v) + 0.12)), wax)
            b.fill(.ellipse(Pt(x - r * 0.3, y - r * 0.4), r * 0.3, r * 0.22), RGBA("#FFF2CF", 0.6 * k))
        }
        b.stroke(.smooth([Pt(-0.18, -0.6), Pt(-0.27, -0.2), Pt(-0.3, 0.15)]), RGBA.white.alpha(0.45), 0.04)
        let m = RGBA("#9FB1C6")
        b.fill(.polygon([Pt(-0.21, -0.72), Pt(0.21, -0.72), Pt(0.13, -0.98), Pt(-0.13, -0.98)]), sheen(m, Pt(-0.2, -0.8), Pt(0.2, -0.78)))
        b.fill(.polygon([Pt(-0.36, 0.47), Pt(0.36, 0.47), Pt(0.2, 0.72), Pt(-0.2, 0.72)]), sheen(m, Pt(-0.36, 0.6), Pt(0.34, 0.62)))
        b.fill(.polygon([Pt(-0.2, 0.71), Pt(0.2, 0.71), Pt(0.42, 1), Pt(-0.42, 1)]), sheen(m, Pt(-0.4, 0.8), Pt(0.4, 0.82)))
        b.stroke(line(Pt(-0.33, 0.49), Pt(0.33, 0.49)), RGBA("#FFC9A0", 0.7 * glow), 0.03, glow: true)
    }

    static func piano(_ b: Brush, _ t: Double, _ glow: Double) {
        shadow(b, 1.05)
        let c = RGBA("#7A3B2C")
        b.fill(.box(-0.88, -0.62, 1.76, 1.58, 0.05), sheen(c, Pt(-0.8, -0.6), Pt(0.8, 0.95)))
        b.fill(.box(-0.96, -0.74, 1.92, 0.15, 0.05), sheen(c.lighter(0.12), Pt(0, -0.78), Pt(0, -0.56)))
        for x in [-0.78, 0.18] { b.stroke(.box(x, -0.48, 0.6, 0.52, 0.05), RGBA("#F2B488", 0.32), 0.025) }
        // something to play from
        b.fill(.polygon([Pt(-0.27, -0.42), Pt(0, -0.38), Pt(0.27, -0.42), Pt(0.27, 0.06), Pt(0, 0.1), Pt(-0.27, 0.06)]), .linear([Stop(cream.lighter(0.4), 0), Stop(cream.darker(0.08), 0.49), Stop(cream.lighter(0.2), 0.52), Stop(cream.darker(0.15), 1)], from: Pt(-0.27, 0), to: Pt(0.27, 0)))
        for y in [-0.29, -0.17, -0.05] { b.stroke(line(Pt(-0.21, y), Pt(-0.05, y + 0.02)), RGBA("#4A3626", 0.7), 0.025); b.stroke(line(Pt(0.05, y + 0.02), Pt(0.21, y)), RGBA("#4A3626", 0.7), 0.025) }
        // keys
        b.fill(.box(-0.98, 0.14, 1.96, 0.36, 0.05), sheen(c.darker(0.1), Pt(0, 0.1), Pt(0, 0.55)))
        b.fill(.box(-0.86, 0.18, 1.72, 0.22, 0.02), .linear([Stop(RGBA("#D9C7A6"), 0), Stop(RGBA("#FFF8E8"), 0.4), Stop(RGBA("#FFFDF5"), 1)], from: Pt(0, 0.18), to: Pt(0, 0.4)))
        var cracks = Outline()
        for i in 1..<14 { let x = -0.86 + Double(i) * 1.72 / 14; cracks.steps += [.move(Pt(x, 0.19)), .line(Pt(x, 0.4))] }
        b.stroke(cracks, RGBA("#8A7458"), 0.014)
        var black = Outline()
        for i in 1..<14 where ![3, 7, 10].contains(i) { black.steps += Outline.box(-0.86 + Double(i) * 1.72 / 14 - 0.033, 0.18, 0.066, 0.13, 0.015).steps }
        b.fill(black, RGBA("#17131A"))
        for x in [-0.9, 0.76] { b.fill(.box(x, 0.5, 0.14, 0.5, 0.03), sheen(c.lighter(0.05), Pt(x, 0.5), Pt(x + 0.16, 0.6))) }
        for x in [-0.11, 0.05] { b.fill(.ellipse(Pt(x + 0.03, 0.94), 0.055, 0.035), gold) }
        b.fill(.box(-0.88, 0.5, 1.76, 0.1, 0.01), RGBA.black.alpha(0.35))
        // a candle for the high notes
        b.fill(.ellipse(Pt(0.66, -0.74), 0.13, 0.035), brass)
        b.fill(.box(0.62, -0.88, 0.08, 0.14, 0.02), cream)
        b.light(Pt(0.66, -0.94), 0.5, RGBA.lamp.alpha(0.6 * glow))
        let f = 0.012 * sin(t * 6.1) * sin(t * 1.9)
        b.fill(.smooth([Pt(0.66, -0.88), Pt(0.63, -0.93), Pt(0.66 + f, -1.02), Pt(0.69, -0.93)], closed: true), RGBA("#FFE6A8").darker(0.5 * (1 - glow)))
    }

    static func helmet(_ b: Brush, _ t: Double, _ glow: Double) {
        shadow(b, 0.95)
        b.light(Pt(0, -0.05), 1.5, gold.alpha(0.3 * glow))
        for s in [-1.0, 1] { b.fill(.ellipse(Pt(s * 0.66, -0.12), 0.16, 0.24), sheen(brass, Pt(s * 0.66 - 0.15, -0.3), Pt(s * 0.66 + 0.15, 0.1))); b.fill(.ellipse(Pt(s * 0.71, -0.12), 0.085, 0.15), RGBA("#0E2C3C")) }
        b.fill(.box(-0.13, -0.98, 0.26, 0.24, 0.06), sheen(brass, Pt(-0.13, -0.9), Pt(0.14, -0.85)))
        b.fill(.box(-0.2, -0.86, 0.4, 0.09, 0.04), sheen(gold, Pt(-0.2, -0.9), Pt(0.2, -0.8)))
        b.fill(.smooth([Pt(-0.96, 0.98), Pt(-0.9, 0.74), Pt(-0.52, 0.56), Pt(0.52, 0.56), Pt(0.9, 0.74), Pt(0.96, 0.98), Pt(0, 1.0)], closed: true), sheen(gold, Pt(-0.7, 0.5), Pt(0.6, 1.1)))
        b.fill(.circle(Pt(0, -0.14), 0.7), .radial([Stop(RGBA("#FFF7D9"), 0), Stop(RGBA("#FFD676"), 0.25), Stop(RGBA("#D9912F"), 0.62), Stop(RGBA("#6E3D10"), 1)], center: Pt(-0.28, -0.45), radius: 1.18))
        b.fill(.box(-0.62, 0.47, 1.24, 0.15, 0.06), sheen(gold, Pt(-0.6, 0.45), Pt(0.6, 0.66)))
        for i in 0..<5 { let x = -0.68 + Double(i) * 0.34; b.fill(.circle(Pt(x, 0.79 - 0.05 * (1 - x * x)), 0.055), ball(gold.lighter(0.1), Pt(x, 0.79 - 0.05 * (1 - x * x)), 0.055)) }
        // the window: the sea on the glass, and bars
        let w = Pt(0, -0.12)
        b.fill(.circle(w, 0.44), sheen(gold.lighter(0.1), w + Pt(-0.35, -0.35), w + Pt(0.35, 0.35)))
        for i in 0..<8 { b.fill(.circle(w + .polar(Double(i) * .pi / 4 + .pi / 8, 0.385), 0.028), RGBA("#7A4712")) }
        b.fill(.circle(w, 0.33), .radial([Stop(RGBA("#5FC0DE"), 0), Stop(RGBA("#1C5F80"), 0.45), Stop(RGBA("#061A28"), 1)], center: w + Pt(-0.12, 0.16), radius: 0.5))
        b.stroke(.arc(w, 0.26, .pi * 1.05, .pi * 1.45), RGBA.white.alpha(0.75), 0.04)
        for x in [-0.12, 0.12] { b.stroke(line(w + Pt(x, -0.31), w + Pt(x, 0.31)), brass.darker(0.15), 0.045); b.stroke(line(w + Pt(x - 0.012, -0.3), w + Pt(x - 0.012, 0.3)), gold.lighter(0.4), 0.014) }
        b.stroke(line(w + Pt(-0.33, 0), w + Pt(0.33, 0)), gold, 0.045)
        b.stroke(.arc(Pt(0, -0.14), 0.665, .pi * 1.08, .pi * 1.5), RGBA("#FFFBEA", 0.75), 0.035)
        glint(b, Pt(-0.38, -0.55), 0.3, 0.45 + 0.55 * wink(t, 4.2, 0, 0.3))
        glint(b, Pt(0.72, 0.7), 0.16, wink(t, 5.1, 0.5, 0.2))
    }
}
