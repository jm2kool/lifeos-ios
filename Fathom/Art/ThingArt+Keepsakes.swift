import Foundation

extension ThingArt {
    static func bell(_ b: Brush, _ t: Double) {
        b.fill(.box(-0.4, -1, 0.8, 0.13, 0.04), sheen(steel, Pt(0, -1), Pt(0, -0.86)))
        let s = b.at(Pt(0, -0.86), angle: 0.05 * sin(t * 1.3)), r = b.at(Pt(0, -0.86), angle: 0.075 * sin(t * 1.3 - 0.5))
        s.stroke(.circle(Pt(0, 0.08), 0.1), brass.darker(0.2), 0.06)
        // clapper, with a rope to pull
        r.fill(.circle(Pt(0, 1.4), 0.125), ball(brass.darker(0.25), Pt(0, 1.4), 0.125))
        r.stroke(.smooth([Pt(0, 1.5), Pt(0.01, 1.64), Pt(0, 1.8)]), RGBA("#E9D3A4"), 0.055)
        r.fill(.circle(Pt(0, 1.8), 0.06), RGBA("#C9A56B"))
        s.fill(Outline([.move(Pt(-0.8, 1.4)), .curve(Pt(-0.52, 1.12), Pt(-0.6, 0.62), Pt(-0.42, 0.36)), .curve(Pt(-0.3, 0.18), Pt(-0.14, 0.15), Pt(0, 0.15)),
                        .curve(Pt(0.14, 0.15), Pt(0.3, 0.18), Pt(0.42, 0.36)), .curve(Pt(0.6, 0.62), Pt(0.52, 1.12), Pt(0.8, 1.4)), .close]),
               .linear([Stop(brass.darker(0.22), 0), Stop(RGBA("#FFF0BF"), 0.27), Stop(gold, 0.42), Stop(brass.darker(0.3), 0.76), Stop(brass.darker(0.6), 1)], from: Pt(-0.72, 0.8), to: Pt(0.72, 0.95)))
        s.fill(.ellipse(Pt(0, 1.4), 0.8, 0.1), sheen(brass, Pt(-0.7, 1.3), Pt(0.6, 1.5)))
        s.fill(.ellipse(Pt(0, 1.415), 0.66, 0.06), RGBA("#3A1D08"))
        for y in [0.5, 1.12] { let w = y < 0.8 ? 0.485 : 0.6; s.stroke(.smooth([Pt(-w, y), Pt(-w * 0.5, y + 0.05), Pt(0, y + 0.065), Pt(w * 0.5, y + 0.05), Pt(w, y)]), RGBA("#7A4712", 0.7), 0.028) }
        s.stroke(.circle(Pt(0, 0.79), 0.06), RGBA("#7A4712", 0.75), 0.028)
        s.stroke(line(Pt(0, 0.85), Pt(0, 1.03)), RGBA("#7A4712", 0.75), 0.028)
        s.stroke(.smooth([Pt(-0.13, 0.94), Pt(-0.08, 1.02), Pt(0, 1.04), Pt(0.08, 1.02), Pt(0.13, 0.94)]), RGBA("#7A4712", 0.75), 0.028)
        r.fill(.ellipse(Pt(0, 1.46), 0.1, 0.06), brass.darker(0.2))
    }

    static func wheel(_ b: Brush) {
        shadow(b, 0.5)
        let w = wood.lighter(0.06)
        for i in 0..<8 {
            let r = b.at(.zero, angle: Double(i) * .pi / 4)
            r.fill(.box(-0.045, -0.7, 0.09, 0.6, 0.02), sheen(w, Pt(-0.05, 0), Pt(0.06, 0)))
            r.fill(.smooth([Pt(-0.045, -0.7), Pt(-0.07, -0.84), Pt(-0.05, -0.98), Pt(0.05, -0.98), Pt(0.07, -0.84), Pt(0.045, -0.7)], closed: true), sheen(w.lighter(0.1), Pt(-0.08, -0.9), Pt(0.09, -0.85)))
            r.fill(.ellipse(Pt(0, -0.42), 0.075, 0.05), sheen(w.lighter(0.1), Pt(-0.07, -0.45), Pt(0.08, -0.4)))
        }
        b.stroke(.circle(.zero, 0.66), w.darker(0.55), 0.21)
        b.stroke(.circle(.zero, 0.66), sheen(w, Pt(-0.55, -0.6), Pt(0.55, 0.6)), 0.17)
        b.stroke(.circle(.zero, 0.66), brass.lighter(0.2), 0.035)
        for i in 0..<8 { b.fill(.circle(.polar(Double(i) * .pi / 4 + .pi / 8, 0.66), 0.032), gold.lighter(0.4)) }
        b.stroke(.arc(.zero, 0.725, .pi * 1.08, .pi * 1.46), RGBA("#FFE2BC", 0.7), 0.03)
        b.fill(.circle(.zero, 0.22), sheen(brass, Pt(-0.16, -0.18), Pt(0.17, 0.18)))
        b.fill(.circle(.zero, 0.13), wood.darker(0.4))
        b.fill(.circle(.zero, 0.075), ball(gold, .zero, 0.075))
    }

    static func lantern(_ b: Brush, _ t: Double, _ glow: Double) {
        shadow(b, 0.7)
        let green = RGBA("#5FE8A0"), k = glow * (0.88 + 0.12 * sin(t * 5.3) * sin(t * 1.7))
        b.light(Pt(0, 0.2), 1.5, green.alpha(0.5 * k))
        b.stroke(.smooth([Pt(-0.36, -0.42), Pt(-0.42, -0.78), Pt(0, -0.97), Pt(0.42, -0.78), Pt(0.36, -0.42)]), RGBA("#8FA5BF"), 0.05)
        b.fill(.smooth([Pt(-0.42, -0.28), Pt(-0.24, -0.5), Pt(-0.12, -0.68), Pt(0.12, -0.68), Pt(0.24, -0.5), Pt(0.42, -0.28)], closed: true), sheen(steel, Pt(-0.35, -0.6), Pt(0.35, -0.3)))
        b.fill(.box(-0.14, -0.76, 0.28, 0.1, 0.03), sheen(steel, Pt(-0.14, -0.7), Pt(0.14, -0.7)))
        let glass = Outline.smooth([Pt(-0.32, -0.24), Pt(-0.5, 0.05), Pt(-0.51, 0.35), Pt(-0.34, 0.66), Pt(0.34, 0.66), Pt(0.51, 0.35), Pt(0.5, 0.05), Pt(0.32, -0.24)], closed: true)
        b.fill(glass, .radial([Stop(RGBA("#F2FFE9").darker(0.6 * (1 - k)), 0), Stop(RGBA("#8CF5B4").darker(0.6 * (1 - k)), 0.25), Stop(RGBA("#2FA872").darker(0.6 * (1 - k)), 0.65), Stop(RGBA("#0D4A3A").darker(0.4 * (1 - k)), 1)], center: Pt(0, 0.3), radius: 0.72))
        let f = 0.02 * sin(t * 4.1)
        b.fill(.smooth([Pt(0, 0.52), Pt(-0.1, 0.38), Pt(-0.05 + f, 0.2), Pt(f, 0.04), Pt(0.06 + f, 0.2), Pt(0.1, 0.38)], closed: true), .linear([Stop(RGBA("#FFFDE0", k), 0), Stop(RGBA("#FFF7B8", k), 0.6), Stop(RGBA("#B8FFC8", k), 1)], from: Pt(0, 0.04), to: Pt(0, 0.52)))
        for x in [-0.27, 0.27] { b.stroke(.smooth([Pt(x * 0.75, -0.26), Pt(x * 1.25, 0.2), Pt(x * 0.85, 0.66)]), RGBA("#3E4E60"), 0.04) }
        b.stroke(.smooth([Pt(-0.5, 0.2), Pt(0, 0.27), Pt(0.5, 0.2)]), RGBA("#3E4E60"), 0.04)
        b.stroke(.smooth([Pt(-0.39, 0.0), Pt(-0.43, 0.12)]), RGBA.white.alpha(0.8), 0.05)
        b.fill(.box(-0.46, -0.32, 0.92, 0.1, 0.04), sheen(steel.lighter(0.1), Pt(-0.45, -0.3), Pt(0.45, -0.25)))
        b.fill(.smooth([Pt(-0.4, 0.64), Pt(-0.5, 0.86), Pt(-0.56, 0.98), Pt(0.56, 0.98), Pt(0.5, 0.86), Pt(0.4, 0.64)], closed: true), sheen(steel, Pt(-0.5, 0.65), Pt(0.5, 0.95)))
        b.stroke(line(Pt(-0.36, 0.68), Pt(0.36, 0.68)), green.alpha(0.6 * k), 0.03, glow: true)
        b.fill(.circle(Pt(0.5, 0.82), 0.07), ball(brass, Pt(0.5, 0.82), 0.07))
    }

    static func teacup(_ b: Brush) {
        shadow(b, 1)
        let c = RGBA("#EEF3F8"), blue = RGBA("#2F6FB0")
        b.fill(.ellipse(Pt(-0.02, 0.87), 0.96, 0.13), c.darker(0.5))
        b.fill(.ellipse(Pt(-0.02, 0.84), 0.96, 0.125), .linear([Stop(c.lighter(0.5), 0), Stop(c, 0.5), Stop(c.darker(0.35), 1)], from: Pt(-0.9, 0.8), to: Pt(0.9, 0.9)))
        b.stroke(.ellipse(Pt(-0.02, 0.84), 0.85, 0.1), blue.alpha(0.75), 0.03)
        b.fill(.ellipse(Pt(-0.08, 0.84), 0.42, 0.055), c.darker(0.4))
        b.stroke(.smooth([Pt(0.5, 0.02), Pt(0.82, -0.1), Pt(0.94, 0.13), Pt(0.76, 0.38), Pt(0.42, 0.44)]), c.darker(0.42), 0.12)
        b.stroke(.smooth([Pt(0.5, 0.0), Pt(0.81, -0.12), Pt(0.92, 0.12), Pt(0.74, 0.36), Pt(0.42, 0.42)]), c, 0.075)
        b.fill(Outline([.move(Pt(-0.8, -0.22)), .curve(Pt(-0.78, 0.3), Pt(-0.56, 0.64), Pt(-0.34, 0.74)), .line(Pt(-0.32, 0.84)), .line(Pt(0.16, 0.84)), .line(Pt(0.18, 0.74)), .curve(Pt(0.4, 0.64), Pt(0.62, 0.3), Pt(0.64, -0.22)), .close]),
               .linear([Stop(c.darker(0.08), 0), Stop(.white, 0.22), Stop(c, 0.5), Stop(c.darker(0.52), 1)], from: Pt(-0.8, 0), to: Pt(0.64, 0.3)))
        // one blue flower and its leaves, as on every good cup
        let f = Pt(-0.14, 0.26)
        b.stroke(.smooth([Pt(-0.6, 0.2), Pt(-0.4, 0.34), f, Pt(0.12, 0.36), Pt(0.36, 0.16)]), blue.alpha(0.85), 0.032)
        for (p, a) in [(Pt(-0.44, 0.24), 0.9), (Pt(-0.38, 0.42), 2.4), (Pt(0.12, 0.44), 0.8), (Pt(0.2, 0.2), 2.2)] { b.at(p, angle: a).fill(.ellipse(.zero, 0.1, 0.042), blue) }
        for i in 0..<5 { b.fill(.circle(f + .polar(Double(i) * .pi * 0.4 - .pi / 2, 0.1), 0.075), blue.lighter(i % 2 == 0 ? 0.12 : 0.25)) }
        b.fill(.circle(f, 0.055), gold)
        b.fill(.ellipse(Pt(-0.08, -0.22), 0.72, 0.15), .linear([Stop(c.darker(0.4), 0), Stop(c.darker(0.12), 1)], from: Pt(0, -0.36), to: Pt(0, -0.08)))
        b.fill(.ellipse(Pt(-0.08, -0.17), 0.6, 0.09), .linear([Stop(RGBA("#6E3416"), 0), Stop(RGBA("#D07E3C"), 1)], from: Pt(0, -0.26), to: Pt(0, -0.08)))
        b.stroke(.ellipse(Pt(-0.08, -0.22), 0.72, 0.15), gold, 0.035)
        b.stroke(.smooth([Pt(-0.69, 0.0), Pt(-0.63, 0.22)]), RGBA.white, 0.05)
    }

    static func sextant(_ b: Brush) {
        shadow(b, 0.85)
        let top = Pt(-0.05, -0.72), l = Pt(-0.72, 0.62), r = Pt(0.72, 0.62)
        // the arc with its scale
        let arc = Outline.smooth([l, Pt(-0.4, 0.8), Pt(0, 0.87), Pt(0.4, 0.8), r])
        b.stroke(arc, brass.darker(0.5), 0.25)
        b.stroke(arc, .linear([Stop(brass.lighter(0.45), 0), Stop(brass, 0.45), Stop(brass.darker(0.35), 1)], from: Pt(-0.7, 0.5), to: Pt(0.7, 0.9)), 0.2)
        for i in 0..<13 { let k = Double(i) / 12 * 2 - 1, p = Pt(k * 0.7, 0.87 - 0.235 * k * k), d = (p - top).unit; b.stroke(line(p + d * 0.07, p + d * (i % 3 == 0 ? -0.05 : 0.01)), RGBA("#4A2A0C"), 0.02) }
        for p in [l, r] { b.stroke(line(top, p), brass.darker(0.5), 0.13); b.stroke(line(top + Pt(-0.01, 0), p + Pt(-0.01, 0)), brass.lighter(0.12), 0.08) }
        b.stroke(line(Pt(-0.4, 0.02), Pt(0.36, 0.02)), brass.darker(0.1), 0.06)
        b.stroke(line(Pt(-0.2, 0.05), Pt(0.02, 0.75)), brass.darker(0.25), 0.045)
        // the arm
        let e = Pt(0.3, 0.86)
        b.stroke(line(top, e), steel.darker(0.5), 0.12)
        b.stroke(line(top, e), steel.lighter(0.5), 0.07)
        b.at(e, angle: -0.22).fill(.box(-0.14, -0.08, 0.28, 0.19, 0.04), sheen(steel.lighter(0.25), Pt(-0.1, -0.1), Pt(0.12, 0.12)))
        b.fill(.circle(top, 0.14), sheen(gold, top + Pt(-0.1, -0.12), top + Pt(0.1, 0.12)))
        // mirror up top, and a little scope to look through
        b.at(top + Pt(0.02, -0.12), angle: 0.42).fill(.box(-0.15, -0.13, 0.3, 0.2, 0.03), .linear([Stop(RGBA("#F0FCFF"), 0), Stop(RGBA("#6FB9D9"), 1)], from: Pt(-0.12, -0.12), to: Pt(0.12, 0.08)))
        let s = b.at(Pt(0.42, -0.12), angle: 0.0)
        s.fill(.box(-0.12, -0.13, 0.42, 0.26, 0.04), tube(brass, -0.13, 0.13))
        s.fill(.box(0.26, -0.1, 0.26, 0.2, 0.03), tube(steel, -0.1, 0.1))
        s.fill(.box(-0.18, -0.165, 0.1, 0.33, 0.03), tube(gold, -0.165, 0.165))
        b.fill(.box(-0.72, -0.24, 0.12, 0.34, 0.03), .linear([Stop(RGBA("#F0FCFF"), 0), Stop(RGBA("#5FA8CC"), 1)], from: Pt(-0.7, -0.2), to: Pt(-0.6, 0.1)))
        b.stroke(line(Pt(-0.62, 0.04), Pt(-0.42, 0.04)), brass, 0.06)
        glint(b, Pt(-0.02, -0.92), 0.16, 0.8)
    }

    static func musicbox(_ b: Brush, _ t: Double) {
        shadow(b, 0.95)
        // the lid, lined
        b.fill(.polygon([Pt(-0.76, 0.34), Pt(0.76, 0.34), Pt(0.7, -0.56), Pt(-0.7, -0.56)]), sheen(wood, Pt(-0.6, -0.6), Pt(0.6, 0.4)))
        b.fill(.polygon([Pt(-0.65, 0.3), Pt(0.65, 0.3), Pt(0.6, -0.46), Pt(-0.6, -0.46)]), .radial([Stop(RGBA("#F08A9C"), 0), Stop(RGBA("#A33A5C"), 0.6), Stop(RGBA("#5A1A38"), 1)], center: Pt(0, 0), radius: 0.8))
        b.light(Pt(0, 0.05), 0.8, RGBA.lamp.alpha(0.35))
        // someone very small, turning
        let turn = cos(t * 1.1), d = b.at(Pt(0, 0.3 + 0.01 * sin(t * 2.2))), dress = RGBA("#FFF3E2"), skin = RGBA("#FFD9B8")
        let w = 0.1 + 0.06 * abs(turn)
        d.stroke(line(Pt(0, 0.08), Pt(0, -0.2)), skin, 0.045)
        d.stroke(.smooth([Pt(0, -0.17), Pt(0.13 * turn, -0.1), Pt(0.02 * turn, -0.02)]), skin, 0.04)
        for s in [-1.0, 1] { d.stroke(.smooth([Pt(0, -0.42), Pt(s * (0.09 + w * 0.5), -0.56), Pt(s * 0.03, -0.76)]), skin, 0.036) }
        d.fill(.smooth([Pt(-0.045, -0.34), Pt(-0.27, -0.21 + 0.02 * turn), Pt(-0.13, -0.17), Pt(0, -0.14), Pt(0.13, -0.17), Pt(0.27, -0.21 - 0.02 * turn), Pt(0.045, -0.34)], closed: true), .linear([Stop(.white, 0), Stop(RGBA("#F2B8C6"), 1)], from: Pt(-0.15, -0.34), to: Pt(0.15, -0.14)))
        d.fill(.box(-0.052, -0.46, 0.104, 0.16, 0.04), dress)
        d.fill(.circle(Pt(0, -0.55), 0.078), skin)
        d.fill(.smooth([Pt(-0.08, -0.55), Pt(-0.07, -0.63), Pt(0, -0.655), Pt(0.07, -0.63), Pt(0.08, -0.55), Pt(0, -0.6)], closed: true), RGBA("#5A2C1A"))
        d.fill(.circle(Pt(-0.03 * turn, -0.67), 0.036), RGBA("#5A2C1A"))
        // the box
        b.fill(.polygon([Pt(-0.76, 0.42), Pt(-0.66, 0.31), Pt(0.66, 0.31), Pt(0.76, 0.42)]), RGBA("#6E2440"))
        b.fill(.ellipse(Pt(0, 0.375), 0.2, 0.04), gold)
        b.fill(.box(-0.82, 0.42, 1.64, 0.54, 0.05), sheen(wood.lighter(0.05), Pt(-0.7, 0.4), Pt(0.7, 1.05)))
        for x in [-0.8, 0.66] { b.fill(.box(x, 0.93, 0.14, 0.07, 0.02), brass.darker(0.2)) }
        b.stroke(.box(-0.7, 0.52, 1.4, 0.34, 0.04), gold.alpha(0.85), 0.025)
        b.fill(.ellipse(Pt(-0.1, 0.77), 0.062, 0.047), gold); b.fill(.ellipse(Pt(0.13, 0.74), 0.062, 0.047), gold)
        b.stroke(line(Pt(-0.045, 0.76), Pt(-0.045, 0.59), Pt(0.185, 0.56), Pt(0.185, 0.73)), gold, 0.032)
        // the handle
        let a = t * 1.1, h = Pt(0.9, 0.68) + Pt(0, 0.13 * sin(a))
        b.stroke(line(Pt(0.82, 0.68), Pt(0.9, 0.68), h), steel.lighter(0.3), 0.045)
        b.fill(.circle(h + Pt(0.03, 0), 0.06), ball(RGBA("#E9695A"), h + Pt(0.03, 0), 0.06))
        // half a tune
        for i in 0..<3 {
            let q = (t * 0.13 + Double(i) / 3).truncatingRemainder(dividingBy: 1), p = Pt((i % 2 == 0 ? 0.5 : -0.52) + 0.1 * sin(q * 7 + Double(i)), -0.1 - q * 0.85), k = sin(.pi * q)
            b.fill(.ellipse(p, 0.052, 0.04), RGBA("#FFE3A8", 0.9 * k)); b.stroke(line(p + Pt(0.045, 0), p + Pt(0.045, -0.17), p + Pt(0.11, -0.12)), RGBA("#FFE3A8", 0.9 * k), 0.026)
        }
    }

    static func anchor(_ b: Brush) {
        shadow(b, 0.7)
        let c = RGBA("#7E93AC")
        func iron(_ o: Outline, _ w: Double) { b.stroke(o, c.darker(0.62), w); b.stroke(o, .linear([Stop(c.lighter(0.5), 0), Stop(c, 0.4), Stop(c.darker(0.4), 1)], from: Pt(-0.6, -0.8), to: Pt(0.6, 0.9)), w * 0.72) }
        iron(.circle(Pt(0, -0.8), 0.15), 0.085)
        iron(.smooth([Pt(-0.74, 0.3), Pt(-0.6, 0.62), Pt(-0.3, 0.84), Pt(0, 0.9), Pt(0.3, 0.84), Pt(0.6, 0.62), Pt(0.74, 0.3)]), 0.19)
        for s in [-1.0, 1] { b.fill(.polygon([Pt(s * 0.86, 0.02), Pt(s * 0.96, 0.44), Pt(s * 0.52, 0.36)]), sheen(c.lighter(0.08), Pt(s * 0.74 - 0.2, 0), Pt(s * 0.74 + 0.25, 0.5))) }
        iron(line(Pt(0, -0.62), Pt(0, 0.88)), 0.2)
        iron(line(Pt(-0.46, -0.4), Pt(0.46, -0.4)), 0.13)
        for x in [-0.48, 0.48] { b.fill(.circle(Pt(x, -0.4), 0.095), ball(c, Pt(x, -0.4), 0.095)) }
        // a bit of rope that came along
        let rope = Outline.smooth([Pt(0.1, -0.9), Pt(0.32, -0.62), Pt(0.14, -0.2), Pt(-0.16, 0.0), Pt(-0.15, 0.2), Pt(0.16, 0.26), Pt(0.3, 0.46), Pt(0.24, 0.62)])
        b.stroke(rope, RGBA("#7A5A30"), 0.1)
        b.stroke(rope, RGBA("#E3C48C"), 0.06)
        b.stroke(line(Pt(-0.05, -0.55), Pt(-0.05, -0.05)), RGBA.white.alpha(0.5), 0.03)
    }

    static func hat(_ b: Brush) {
        shadow(b, 0.95)
        let w = RGBA("#F4F1EA"), navy = RGBA("#23324F")
        b.fill(.smooth([Pt(-0.72, 0.28), Pt(-0.97, 0.0), Pt(-0.9, -0.26), Pt(-0.5, -0.48), Pt(0, -0.58), Pt(0.5, -0.48), Pt(0.9, -0.26), Pt(0.97, 0.0), Pt(0.72, 0.28)], closed: true),
               .radial([Stop(.white, 0), Stop(w, 0.4), Stop(RGBA("#B6B4B8"), 0.8), Stop(RGBA("#77778A"), 1)], center: Pt(-0.3, -0.35), radius: 1.45))
        b.stroke(.smooth([Pt(-0.9, 0.0), Pt(-0.5, 0.1), Pt(0, 0.13), Pt(0.5, 0.1), Pt(0.9, 0.0)]), RGBA("#8C8A96", 0.6), 0.035)
        b.fill(.smooth([Pt(-0.7, 0.2), Pt(-0.35, 0.25), Pt(0, 0.27), Pt(0.35, 0.25), Pt(0.7, 0.2), Pt(0.7, 0.58), Pt(0.35, 0.68), Pt(0, 0.71), Pt(-0.35, 0.68), Pt(-0.7, 0.58)], closed: true),
               .linear([Stop(navy.lighter(0.12), 0), Stop(navy.lighter(0.22), 0.25), Stop(navy, 0.55), Stop(navy.darker(0.55), 1)], from: Pt(-0.7, 0), to: Pt(0.7, 0.1)))
        b.fill(.smooth([Pt(-0.76, 0.58), Pt(-0.4, 0.64), Pt(0, 0.66), Pt(0.4, 0.64), Pt(0.76, 0.58), Pt(0.72, 0.82), Pt(0.4, 0.96), Pt(0, 1.0), Pt(-0.4, 0.96), Pt(-0.72, 0.82)], closed: true),
               .linear([Stop(RGBA("#4A4C5C"), 0), Stop(RGBA("#15151D"), 0.5), Stop(RGBA("#08080C"), 1)], from: Pt(-0.2, 0.6), to: Pt(0.1, 1)))
        b.stroke(.smooth([Pt(-0.55, 0.78), Pt(-0.32, 0.86), Pt(-0.05, 0.885)]), RGBA("#C9D6E8", 0.65), 0.035)
        let cord = Outline.smooth([Pt(-0.71, 0.54), Pt(-0.35, 0.615), Pt(0, 0.64), Pt(0.35, 0.615), Pt(0.71, 0.54)])
        b.stroke(cord, brass.darker(0.45), 0.09)
        b.stroke(cord, gold, 0.06)
        for x in [-0.7, 0.7] { b.fill(.circle(Pt(x, 0.53), 0.06), ball(gold, Pt(x, 0.53), 0.06)) }
        // laurel and anchor
        for s in [-1.0, 1] { for i in 0..<4 { let a = 0.45 + Double(i) * 0.55; b.at(Pt(s * sin(a) * 0.27, 0.13 + cos(a) * 0.27), angle: s * (1.2 - a)).fill(.ellipse(.zero, 0.095, 0.042), gold.darker(i % 2 == 0 ? 0 : 0.14)) } }
        let g = gold.lighter(0.35)
        b.stroke(.circle(Pt(0, -0.07), 0.05), g, 0.03)
        b.stroke(line(Pt(0, -0.02), Pt(0, 0.28)), g, 0.045)
        b.stroke(line(Pt(-0.08, 0.04), Pt(0.08, 0.04)), g, 0.035)
        b.stroke(.smooth([Pt(-0.14, 0.15), Pt(-0.09, 0.26), Pt(0, 0.29), Pt(0.09, 0.26), Pt(0.14, 0.15)]), g, 0.042)
    }

    static func key_(_ b: Brush) {
        shadow(b, 0.5)
        let c = RGBA("#8593A3"), k = b.at(Pt(0, 0), angle: 0.16)
        func iron(_ o: Outline, _ w: Double) { k.stroke(o, c.darker(0.65), w); k.stroke(o, .linear([Stop(c.lighter(0.5), 0), Stop(c, 0.45), Stop(c.darker(0.4), 1)], from: Pt(-0.4, -0.8), to: Pt(0.35, 0.2)), w * 0.68) }
        for a in [-1.0, 0, 1] { iron(.circle(Pt(0, -0.56) + .polar(a * 1.75 - .pi / 2, 0.21), 0.165), 0.105) }
        iron(line(Pt(0, -0.42), Pt(0, 0.92)), 0.155)
        k.fill(.box(-0.14, -0.33, 0.28, 0.1, 0.04), sheen(c, Pt(-0.14, -0.3), Pt(0.15, -0.25)))
        k.fill(.box(-0.115, -0.18, 0.23, 0.07, 0.03), sheen(c, Pt(-0.12, -0.2), Pt(0.13, -0.1)))
        k.fill(.polygon([Pt(0.05, 0.48), Pt(0.44, 0.48), Pt(0.44, 0.63), Pt(0.3, 0.63), Pt(0.3, 0.69), Pt(0.44, 0.69), Pt(0.44, 0.86), Pt(0.05, 0.86)]), sheen(c, Pt(0.05, 0.45), Pt(0.4, 0.95)))
        k.stroke(line(Pt(0.05, 0.485), Pt(0.43, 0.485)), c.lighter(0.6), 0.025)
        for (p, r) in [(Pt(0.02, 0.2), 0.045), (Pt(0.32, 0.78), 0.04), (Pt(-0.23, -0.44), 0.035), (Pt(0.03, 0.72), 0.04)] { k.fill(.ellipse(p, r, r * 1.4), RGBA("#C06A34", 0.65)) }
        k.stroke(line(Pt(-0.03, -0.05), Pt(-0.03, 0.42)), RGBA.white.alpha(0.55), 0.026)
        // a paper label, long since washed clean
        b.stroke(.smooth([Pt(0.24, -0.5), Pt(0.42, -0.34), Pt(0.5, -0.14)]), RGBA("#D9C29A"), 0.024)
        b.at(Pt(0.53, 0.06), angle: -0.2).fill(.polygon([Pt(0, -0.24), Pt(0.14, -0.13), Pt(0.14, 0.22), Pt(-0.14, 0.22), Pt(-0.14, -0.13)]), .linear([Stop(cream, 0), Stop(cream.darker(0.35), 1)], from: Pt(-0.12, -0.2), to: Pt(0.14, 0.22)))
    }

    static func flag(_ b: Brush, _ t: Double) {
        b.fill(.box(-0.98, -0.97, 1.96, 0.1, 0.05), tube(wood, -0.97, -0.87))
        for x in [-0.96, 0.96] { b.fill(.circle(Pt(x, -0.92), 0.085), ball(gold, Pt(x, -0.92), 0.085)) }
        func at(_ x: Double, _ y: Double) -> Pt { Pt(x + 0.05 * y * sin(t * 0.8 + y * 2.2), -0.86 + y * 1.72 + 0.03 * y * sin(x * 6 + t * 1.1)) }
        func band(_ y0: Double, _ y1: Double, _ c: RGBA) {
            let upper: [Pt] = (0...6).map { (i: Int) -> Pt in at(-0.76 + Double(i) * 0.2533, y0) }, lower: [Pt] = (0...6).map { (i: Int) -> Pt in at(0.76 - Double(i) * 0.2533, y1) }
            b.fill(.smooth(upper + lower, closed: true),
                   .linear([Stop(c.darker(0.12), 0), Stop(c.lighter(0.16), 0.2), Stop(c.darker(0.22), 0.42), Stop(c.lighter(0.08), 0.62), Stop(c.darker(0.32), 0.84), Stop(c.darker(0.12), 1)], from: Pt(-0.76, 0), to: Pt(0.76, 0.1)))
        }
        let red = RGBA("#C9625A"), blue = RGBA("#4C7F9A"), white = RGBA("#EADCC2")
        // the hem has been through things
        b.fill(.polygon([at(-0.76, 0.7), at(0.76, 0.7), at(0.76, 0.92), at(0.6, 1), at(0.46, 0.86), at(0.28, 0.97), at(0.16, 0.8), at(-0.02, 0.98), at(-0.2, 0.88), at(-0.36, 1), at(-0.54, 0.84), at(-0.76, 0.96)]), .linear([Stop(blue.lighter(0.1), 0), Stop(blue.darker(0.3), 0.45), Stop(blue, 0.65), Stop(blue.darker(0.35), 1)], from: Pt(-0.76, 0), to: Pt(0.76, 0.1)))
        band(0.0, 0.32, red); band(0.3, 0.72, white)
        b.fill(.polygon([at(-0.76, 0.02), at(-0.76, 0.3), at(-0.74, 0.3), at(-0.74, 0.02)]), red.darker(0.3))
        for x in [-0.55, 0, 0.55] { b.stroke(.circle(Pt(x, -0.91), 0.075), RGBA("#E9D3A4"), 0.03) }
        // a fish, or what's left of one
        let f = b.at(at(0, 0.51), angle: 0.06 * sin(t * 0.8))
        f.fill(.smooth([Pt(-0.34, 0), Pt(-0.12, -0.17), Pt(0.14, -0.1), Pt(0.26, 0), Pt(0.14, 0.1), Pt(-0.12, 0.17)], closed: true), blue)
        f.fill(.polygon([Pt(0.18, 0), Pt(0.4, -0.15), Pt(0.35, 0), Pt(0.4, 0.15)]), blue)
        f.fill(.circle(Pt(-0.19, -0.03), 0.03), white)
        b.at(at(0.48, 0.2), angle: 0.4).fill(.ellipse(.zero, 0.05, 0.085), RGBA("#0E1B28", 0.75))
    }

    static func figurehead(_ b: Brush) {
        shadow(b, 0.75)
        let skin = RGBA("#D79A62"), hair = RGBA("#E8B04A"), dress = RGBA("#2F7F8E"), cut = RGBA("#5A2E14")
        // the scroll she rides on
        b.fill(.smooth([Pt(-0.6, 0.99), Pt(-0.66, 0.78), Pt(-0.36, 0.66), Pt(0.36, 0.66), Pt(0.66, 0.78), Pt(0.6, 0.99)], closed: true), sheen(wood, Pt(-0.5, 0.65), Pt(0.5, 1.02)))
        // hair behind, swept back by a hundred storms
        b.fill(.smooth([Pt(0, -0.98), Pt(-0.4, -0.86), Pt(-0.54, -0.5), Pt(-0.52, -0.16), Pt(-0.78, 0.14), Pt(-0.66, 0.42), Pt(-0.36, 0.34), Pt(0.36, 0.34), Pt(0.66, 0.42), Pt(0.78, 0.14), Pt(0.52, -0.16), Pt(0.54, -0.5), Pt(0.4, -0.86)], closed: true),
               .radial([Stop(hair.lighter(0.35), 0), Stop(hair, 0.4), Stop(hair.darker(0.55), 1)], center: Pt(-0.25, -0.6), radius: 1.3))
        // shoulders and dress
        b.fill(.smooth([Pt(-0.14, 0.0), Pt(-0.2, 0.16), Pt(-0.52, 0.3), Pt(-0.5, 0.56), Pt(0, 0.66), Pt(0.5, 0.56), Pt(0.52, 0.3), Pt(0.2, 0.16), Pt(0.14, 0.0)], closed: true), sheen(skin, Pt(-0.4, 0), Pt(0.45, 0.6)))
        b.fill(.smooth([Pt(-0.54, 0.38), Pt(-0.3, 0.42), Pt(0, 0.54), Pt(0.3, 0.42), Pt(0.54, 0.38), Pt(0.46, 0.84), Pt(0, 0.96), Pt(-0.46, 0.84)], closed: true), sheen(dress, Pt(-0.45, 0.35), Pt(0.45, 0.95)))
        for x in [-0.28, -0.1, 0.1, 0.28] { b.stroke(.smooth([Pt(x, 0.58), Pt(x * 1.1, 0.74), Pt(x * 0.95, 0.9)]), RGBA("#0E3A46", 0.55), 0.028) }
        b.stroke(.smooth([Pt(-0.53, 0.38), Pt(-0.3, 0.42), Pt(0, 0.54), Pt(0.3, 0.42), Pt(0.53, 0.38)]), gold, 0.045)
        b.fill(.circle(Pt(0, 0.54), 0.065), ball(RGBA("#F0604E"), Pt(0, 0.54), 0.065))
        // face
        b.fill(.smooth([Pt(0, -0.78), Pt(-0.27, -0.7), Pt(-0.35, -0.42), Pt(-0.27, -0.14), Pt(0, 0.05), Pt(0.27, -0.14), Pt(0.35, -0.42), Pt(0.27, -0.7)], closed: true),
               .radial([Stop(skin.lighter(0.4), 0), Stop(skin.lighter(0.05), 0.45), Stop(skin.darker(0.42), 1)], center: Pt(-0.12, -0.48), radius: 0.68))
        for s in [-1.0, 1] {
            b.stroke(.smooth([Pt(s * 0.23, -0.4), Pt(s * 0.15, -0.35), Pt(s * 0.065, -0.385)]), cut, 0.034)
            b.stroke(.smooth([Pt(s * 0.25, -0.53), Pt(s * 0.16, -0.575), Pt(s * 0.07, -0.545)]), cut.alpha(0.8), 0.028)
            b.fill(.circle(Pt(s * 0.21, -0.22), 0.075), .fade(RGBA("#D9503F", 0.6), center: Pt(s * 0.21, -0.22), radius: 0.075))
            // locks down each side, carved deep
            b.fill(.ribbon([Pt(s * 0.05, -0.92), Pt(s * 0.32, -0.76), Pt(s * 0.42, -0.42), Pt(s * 0.4, -0.08), Pt(s * 0.58, 0.18), Pt(s * 0.5, 0.36)]) { 0.2 - 0.1 * abs($0 - 0.4) }, sheen(hair.lighter(0.08), Pt(s * 0.4 - 0.2, -0.8), Pt(s * 0.4 + 0.25, 0.4)))
            b.stroke(.smooth([Pt(s * 0.12, -0.88), Pt(s * 0.34, -0.7), Pt(s * 0.43, -0.4), Pt(s * 0.42, -0.08), Pt(s * 0.58, 0.16)]), RGBA("#7A4A12", 0.6), 0.024)
            b.stroke(.arc(Pt(s * 0.5, 0.82), 0.09, 0, .pi * 1.6), RGBA("#F2BE86", 0.6), 0.03)
        }
        b.stroke(.smooth([Pt(-0.025, -0.36), Pt(-0.045, -0.23), Pt(0.025, -0.215)]), cut.alpha(0.6), 0.024)
        b.stroke(.smooth([Pt(-0.085, -0.115), Pt(0, -0.1), Pt(0.09, -0.125)]), RGBA("#A8382E"), 0.042)
        // a small crown of shells
        for i in 0..<5 { let a = -.pi / 2 + (Double(i) - 2) * 0.33, p = Pt(0, -0.46) + .polar(a, 0.46); b.fill(.circle(p, i == 2 ? 0.085 : 0.062), ball(RGBA("#FFE9DC"), p, 0.075)) }
    }

    static func quill(_ b: Brush, _ t: Double) {
        shadow(b, 0.7)
        let f = b.at(Pt(-0.12, 0.42), angle: 0.42 + 0.025 * sin(t * 0.9))
        func spine(_ k: Double) -> Pt { Pt(-0.13 * sin(k * 2.2), -1.5 * k) }
        let n = 14, vane = RGBA("#7FC3DE")
        func wide(_ k: Double) -> Double { 0.27 * sin(.pi * pow(k, 0.72)) * (1 - 0.25 * k) + 0.012 }
        let l = (0...n).map { (i: Int) -> Pt in let k = Double(i) / Double(n); return spine(0.2 + 0.8 * k) + Pt(-wide(k) * ([4, 9].contains(i) ? 0.62 : 1), -0.05) }
        let r = (0...n).map { (i: Int) -> Pt in let k = Double(i) / Double(n); return spine(0.2 + 0.8 * k) + Pt(wide(k) * 0.85 * ([6, 11].contains(i) ? 0.6 : 1), -0.05) }
        f.fill(.smooth([spine(0.2)] + l + r.reversed(), closed: true), .linear([Stop(RGBA("#F4FCFF"), 0), Stop(vane.lighter(0.3), 0.4), Stop(vane, 0.65), Stop(RGBA("#2B6684"), 1)], from: Pt(-0.35, -1.0), to: Pt(0.25, -0.7)))
        for i in 1..<9 { let k = 0.26 + Double(i) * 0.077, p = spine(k), q = wide((k - 0.2) / 0.8) * 0.78; f.stroke(line(p + Pt(-q, -0.13), p, p + Pt(q * 0.85, -0.13)), RGBA("#2B6684", 0.4), 0.014) }
        f.stroke(.smooth((0...8).map { spine(Double($0) / 8 * 0.97) }), RGBA("#FFF6E2"), 0.036)
        // the bottle, and ink that never dried
        let g = Outline([.move(Pt(-0.27, 0.42)), .line(Pt(0.05, 0.42)), .line(Pt(0.05, 0.53)), .curve(Pt(0.3, 0.56), Pt(0.42, 0.68), Pt(0.42, 0.82)), .line(Pt(0.42, 0.92)), .curve(Pt(0.42, 0.98), Pt(0.38, 1), Pt(0.32, 1)),
                         .line(Pt(-0.54, 1)), .curve(Pt(-0.6, 1), Pt(-0.64, 0.98), Pt(-0.64, 0.92)), .line(Pt(-0.64, 0.82)), .curve(Pt(-0.64, 0.68), Pt(-0.52, 0.56), Pt(-0.27, 0.53)), .close])
        b.fill(g, .linear([Stop(RGBA("#9CCBE6", 0.9), 0), Stop(RGBA("#3A6C94", 0.95), 0.4), Stop(RGBA("#122C48"), 1)], from: Pt(-0.5, 0.5), to: Pt(0.35, 1)))
        b.fill(.smooth([Pt(-0.57, 0.78), Pt(-0.11, 0.75), Pt(0.35, 0.78), Pt(0.36, 0.92), Pt(0.28, 0.955), Pt(-0.5, 0.955), Pt(-0.58, 0.92)], closed: true), .linear([Stop(RGBA("#3A3FA0"), 0), Stop(RGBA("#0D0F35"), 1)], from: Pt(0, 0.74), to: Pt(0, 0.96)))
        b.fill(.box(-0.33, 0.36, 0.44, 0.1, 0.04), sheen(brass, Pt(-0.33, 0.36), Pt(0.12, 0.44)))
        b.stroke(.smooth([Pt(-0.55, 0.8), Pt(-0.49, 0.67), Pt(-0.34, 0.6)]), RGBA.white.alpha(0.8), 0.04)
    }
}
