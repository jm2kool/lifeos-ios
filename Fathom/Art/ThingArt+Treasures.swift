import Foundation

extension ThingArt {
    static func compass(_ b: Brush, _ t: Double) {
        shadow(b, 0.7)
        let c = Pt(0, 0.2)
        b.stroke(.circle(Pt(0, -0.8), 0.13), sheen(brass, Pt(-0.12, -0.9), Pt(0.12, -0.65)), 0.055)
        b.fill(.box(-0.11, -0.7, 0.22, 0.18, 0.05), sheen(brass, Pt(-0.11, -0.65), Pt(0.12, -0.6)))
        b.fill(.circle(c, 0.79), sheen(brass, c + Pt(-0.55, -0.6), c + Pt(0.55, 0.6)))
        b.stroke(.circle(c, 0.7), RGBA("#7A4712", 0.7), 0.025)
        b.fill(.circle(c, 0.62), .radial([Stop(RGBA("#FFF9E8"), 0), Stop(RGBA("#F3DDB0"), 0.65), Stop(RGBA("#B98F55"), 1)], center: c + Pt(-0.12, -0.15), radius: 0.85))
        for i in 0..<16 { let a = Double(i) * .pi / 8; b.stroke(line(c + .polar(a, 0.57), c + .polar(a, i % 4 == 0 ? 0.44 : 0.51)), RGBA("#6B4420"), i % 4 == 0 ? 0.035 : 0.018) }
        for i in 0..<4 { let r = b.at(c, angle: Double(i) * .pi / 2 + .pi / 4); r.fill(.polygon([Pt(0, -0.3), Pt(0.05, -0.05), Pt(-0.05, -0.05)]), RGBA("#C9A56B", 0.8)) }
        // it never quite makes up its mind
        let n = b.at(c, angle: 0.5 + 0.11 * sin(t * 1.3) + 0.05 * sin(t * 3.1))
        n.fill(.polygon([Pt(0, -0.5), Pt(0.095, 0), Pt(-0.095, 0)]), .linear([Stop(RGBA("#FF7A5C"), 0), Stop(RGBA("#C22E2A"), 1)], from: Pt(-0.09, 0), to: Pt(0.09, 0)))
        n.fill(.polygon([Pt(0, 0.5), Pt(0.095, 0), Pt(-0.095, 0)]), .linear([Stop(RGBA("#5F8FB0"), 0), Stop(RGBA("#1E4562"), 1)], from: Pt(-0.09, 0), to: Pt(0.09, 0)))
        b.fill(.circle(c, 0.065), ball(gold, c, 0.065))
        b.stroke(.arc(c, 0.55, .pi * 1.06, .pi * 1.4), RGBA.white.alpha(0.8), 0.05)
    }

    /// A nautilus: one long horn, rolled up.
    static func shell(_ b: Brush) {
        shadow(b, 0.8)
        let b = b.at(Pt(-0.17, -0.13), scale: 1.18)
        let c = Pt(0.12, 0.12), grow = 0.176, end = 0.35, big = 0.86
        func edge(_ a: Double) -> Pt { c + .polar(end - a, big * exp(-grow * a)) }
        let pearl = RGBA("#FBE6CF")
        // the mouth, dark inside
        let coil = Outline.smooth((0...20).map { edge(Double($0) * 2 * .pi / 20) } + [edge(2 * .pi) + Pt(0.02, 0.08), Pt(0.55, 0.62)], closed: true)
        b.fill(coil, .radial([Stop(pearl.lighter(0.5), 0), Stop(pearl, 0.4), Stop(RGBA("#D99C7C"), 0.8), Stop(RGBA("#8E5148"), 1)], center: c + Pt(-0.35, -0.4), radius: 1.55))
        for i in 0..<11 {
            let a = 1.05 + Double(i) * 0.47, out = edge(a), m = c + .polar(end - a - 0.16, big * exp(-grow * a) * 0.72), q = c + .polar(end - a - 0.1, big * exp(-grow * a) * 0.5)
            b.fill(.ribbon([out, m, q]) { 0.135 * (1 - $0) * exp(-0.09 * a) + 0.012 }, .linear([Stop(RGBA("#C4553A"), 0), Stop(RGBA("#D98658", 0.75), 1)], from: out, to: q))
        }
        b.stroke(.smooth((0...26).map { edge(2 * .pi * 0.98 + Double($0) * 0.36) }), RGBA("#7E3F35", 0.85), 0.035)
        b.fill(.circle(c, 0.075), RGBA("#7E3F35"))
        b.fill(.smooth([edge(0.02), Pt(0.99, 0.62), Pt(0.82, 0.86), Pt(0.5, 0.95), Pt(0.34, 0.72), edge(2 * .pi) + Pt(-0.05, 0.13), Pt(0.6, 0.38)], closed: true),
               .linear([Stop(RGBA("#FFF4E4"), 0), Stop(RGBA("#F0B9A0"), 0.45), Stop(RGBA("#7A3B40"), 1)], from: Pt(1, 0.45), to: Pt(0.4, 0.85)))
        b.stroke(.smooth((3...9).map { c + (edge(Double($0) * 0.36 + 1.2) - c) * 0.9 }), RGBA.white.alpha(0.6), 0.045)
    }

    static func coin(_ b: Brush, _ t: Double) {
        shadow(b, 0.65)
        let c = Pt(0, 0.14), s = RGBA("#C3CEDC")
        b.fill(.circle(c + Pt(0.05, 0.02), 0.84), s.darker(0.62))
        b.fill(.circle(c + Pt(-0.02, 0), 0.84), sheen(s, c + Pt(-0.55, -0.65), c + Pt(0.65, 0.7)))
        b.stroke(.circle(c + Pt(-0.02, 0), 0.66), s.darker(0.4).alpha(0.7), 0.028)
        var dots = Outline()
        for i in 0..<24 { dots.steps += Outline.circle(c + Pt(-0.02, 0) + .polar(Double(i) * .pi / 12, 0.75), 0.026).steps }
        b.fill(dots, s.lighter(0.55))
        // whoever he was: a nose, a beard and a crown
        func king(_ o: Pt) -> Outline {
            .smooth([Pt(-0.16, -0.26), Pt(0.14, -0.26), Pt(0.18, -0.12), Pt(0.29, 0.03), Pt(0.2, 0.07), Pt(0.2, 0.15), Pt(0.2, 0.26), Pt(0.06, 0.36), Pt(0.02, 0.42), Pt(0.16, 0.54), Pt(-0.32, 0.54), Pt(-0.2, 0.34), Pt(-0.27, 0.05)].map { $0 + c + o }, closed: true)
        }
        b.fill(king(Pt(0.025, 0.03)), s.darker(0.55))
        b.fill(king(.zero), .linear([Stop(s.lighter(0.65), 0), Stop(s, 0.6), Stop(s.darker(0.2), 1)], from: c + Pt(-0.25, -0.3), to: c + Pt(0.3, 0.5)))
        b.fill(.polygon([Pt(-0.22, -0.24), Pt(-0.27, -0.5), Pt(-0.12, -0.38), Pt(-0.01, -0.55), Pt(0.1, -0.38), Pt(0.25, -0.5), Pt(0.2, -0.24)].map { $0 + c }), sheen(s.lighter(0.3), c + Pt(-0.2, -0.5), c + Pt(0.3, -0.15)))
        b.fill(.circle(c + Pt(0.11, -0.05), 0.026), s.darker(0.6))
        b.stroke(.smooth([c + Pt(0.02, 0.2), c + Pt(0.1, 0.17), c + Pt(0.19, 0.16)]), s.darker(0.5), 0.022)
        b.stroke(.arc(c + Pt(-0.02, 0), 0.8, .pi * 1.05, .pi * 1.5), RGBA.white.alpha(0.85), 0.035)
        glint(b, c + Pt(-0.55, -0.55), 0.26, 0.3 + 0.7 * wink(t, 4.7, 0.05, 0.25))
    }

    /// A scallop, its hinge at (0, 0), opening upwards.
    private static func fan(_ b: Brush, _ c: RGBA, _ w: Double, _ h: Double, inside: Bool) {
        let rim = (0...12).map { (i: Int) -> Pt in let a = .pi * (1.03 + 0.94 * Double(i) / 12), k = i % 2 == 0 ? 1 : 0.93; return Pt(cos(a) * w * k, sin(a) * h * k) }
        b.fill(.smooth([Pt(-0.12, 0)] + rim + [Pt(0.12, 0)], closed: true), inside
            ? .radial([Stop(c.lighter(0.75), 0), Stop(c.lighter(0.3), 0.5), Stop(c.darker(0.12), 1)], center: Pt(0, -h * 0.25), radius: max(w, h) * 1.05)
            : sheen(c, Pt(-w * 0.6, -h), Pt(w * 0.5, 0.1)))
        for i in stride(from: 1, through: 11, by: 2) { b.stroke(line(Pt(rim[i].x * 0.12, 0), rim[i] * 0.95), c.darker(0.4).alpha(inside ? 0.35 : 0.6), 0.025) }
    }

    static func pearl(_ b: Brush, _ t: Double, _ glow: Double) {
        shadow(b, 1)
        let c = RGBA("#C58BA6")
        fan(b.at(Pt(0, 0.56)), c.darker(0.35), 0.96, 1.42, inside: false)
        fan(b.at(Pt(0, 0.57)), RGBA("#F2B8C6"), 0.88, 1.3, inside: true)
        fan(b.at(Pt(0, 0.5), angle: .pi), c, 0.98, 0.5, inside: false)
        b.fill(.ellipse(Pt(0, 0.52), 0.86, 0.17), .linear([Stop(RGBA("#8E4F68"), 0), Stop(RGBA("#FFD9DC"), 1)], from: Pt(0, 0.36), to: Pt(0, 0.7)))
        let p = Pt(0, 0.24), k = glow * (0.8 + 0.2 * sin(t * 1.1))
        b.light(p, 0.95, RGBA("#FFF0F4", 0.42 * k))
        b.fill(.circle(p, 0.34), .radial([Stop(.white, 0), Stop(RGBA("#FFF3EC"), 0.3), Stop(RGBA("#E3D3EA"), 0.66), Stop(RGBA("#9C8FB8"), 1)], center: p + Pt(-0.12, -0.14), radius: 0.52))
        b.stroke(.arc(p, 0.28, .pi * 0.15, .pi * 0.6), RGBA("#FFC9B8", 0.7), 0.05)
        b.fill(.ellipse(p + Pt(-0.12, -0.15), 0.085, 0.06), .white)
        glint(b, p + Pt(0.2, -0.24), 0.22, wink(t, 5.6, 0.2, 0.22))
    }

    static func shipbottle(_ b: Brush, _ t: Double) {
        shadow(b, 0.95)
        for x in [-0.6, 0.18] { b.fill(.polygon([Pt(x - 0.13, 1), Pt(x + 0.13, 1), Pt(x + 0.1, 0.62), Pt(x - 0.1, 0.62)]), sheen(wood, Pt(x - 0.1, 0.65), Pt(x + 0.15, 1))) }
        b.fill(.box(-0.82, 0.84, 1.26, 0.1, 0.03), sheen(wood.lighter(0.1), Pt(0, 0.82), Pt(0, 0.96)))
        let glass = Outline([.move(Pt(-0.6, -0.46)), .line(Pt(0.2, -0.46)), .curve(Pt(0.44, -0.46), Pt(0.5, -0.04), Pt(0.66, -0.04)), .line(Pt(0.84, -0.04)), .line(Pt(0.84, 0.28)), .line(Pt(0.66, 0.28)),
                             .curve(Pt(0.5, 0.28), Pt(0.44, 0.72), Pt(0.2, 0.72)), .line(Pt(-0.6, 0.72)), .curve(Pt(-1.08, 0.72), Pt(-1.08, -0.46), Pt(-0.6, -0.46)), .close])
        b.fill(.box(0.8, -0.02, 0.19, 0.28, 0.04), sheen(RGBA("#C98F57"), Pt(0.8, 0), Pt(0.96, 0.25)))
        b.fill(glass, .linear([Stop(RGBA("#BDEBFF", 0.5), 0), Stop(RGBA("#3E86A8", 0.4), 0.45), Stop(RGBA("#12384F", 0.75), 1)], from: Pt(-0.2, -0.46), to: Pt(0, 0.72)))
        // the little ship, on its little sea
        let s = b.at(Pt(-0.26, 0.36 + 0.012 * sin(t * 1.1)), angle: 0.045 * sin(t * 0.9))
        for (x, h) in [(-0.2, 0.52), (0.1, 0.64)] { s.stroke(line(Pt(x, 0), Pt(x, -h - 0.02)), RGBA("#5A3520"), 0.03) }
        for (x, y, w, h) in [(-0.2, -0.47, 0.13, 0.17), (-0.2, -0.27, 0.17, 0.2), (0.1, -0.59, 0.14, 0.2), (0.1, -0.35, 0.19, 0.27)] {
            s.fill(.smooth([Pt(x - w, y + h), Pt(x - w * 0.8, y), Pt(x + w * 0.8, y), Pt(x + w + 0.02, y + h), Pt(x + 0.06, y + h - 0.05)], closed: true), .linear([Stop(RGBA("#FFFDF2"), 0), Stop(RGBA("#D9C29A"), 1)], from: Pt(x - w, y), to: Pt(x + w, y + h)))
        }
        s.fill(.polygon([Pt(0.1, -0.7), Pt(0.27, -0.66), Pt(0.1, -0.62)]), RGBA("#F0604E"))
        s.fill(.smooth([Pt(-0.44, -0.07), Pt(-0.36, 0.13), Pt(0.26, 0.13), Pt(0.46, -0.08), Pt(0.2, -0.02), Pt(-0.2, -0.02)], closed: true), sheen(RGBA("#B5633A"), Pt(0, -0.08), Pt(0, 0.16)))
        let sea = (0...8).map { (i: Int) -> Pt in let x = -0.92 + Double(i) * 0.165; return Pt(x, 0.42 + 0.025 * sin(Double(i) * 1.9 + t * 1.4)) }
        b.fill(Outline(Outline.smooth(sea).steps + [.curve(Pt(0.36, 0.62), Pt(0.3, 0.68), Pt(0.18, 0.68)), .line(Pt(-0.6, 0.68)), .curve(Pt(-0.82, 0.68), Pt(-0.9, 0.56), sea[0]), .close]),
               .linear([Stop(RGBA("#6FD3E6"), 0), Stop(RGBA("#1F7396"), 1)], from: Pt(0, 0.4), to: Pt(0, 0.7)))
        b.stroke(glass, RGBA("#CDEFFF", 0.7), 0.028)
        b.stroke(.smooth([Pt(-0.84, 0.0), Pt(-0.76, -0.24), Pt(-0.56, -0.36), Pt(0.12, -0.36)]), RGBA.white.alpha(0.75), 0.045)
        b.fill(.box(0.68, -0.08, 0.1, 0.4, 0.03), tube(RGBA("#9FD5EA", 0.75), -0.08, 0.32))
    }

    static func map(_ b: Brush, _ t: Double) {
        let b = b.at(Pt(0, -0.9), angle: 0.018 * sin(t * 0.6)).at(Pt(0, 0.9))
        let torn: [Pt] = [Pt(0.62, -0.88), Pt(0.52, -0.66), Pt(0.66, -0.5), Pt(0.5, -0.26), Pt(0.62, -0.08), Pt(0.46, 0.14), Pt(0.6, 0.36), Pt(0.48, 0.56), Pt(0.58, 0.84)]
        let sheet = Outline([.move(Pt(-0.86, -0.86)), .curve(Pt(-0.5, -0.94), Pt(0.1, -0.84), torn[0])] + torn.dropFirst().map { .line($0) } + [.curve(Pt(0.1, 0.92), Pt(-0.4, 0.78), Pt(-0.84, 0.88)), .curve(Pt(-0.9, 0.4), Pt(-0.8, -0.3), Pt(-0.86, -0.86)), .close])
        b.at(Pt(0.04, 0.05)).fill(sheet, RGBA.black.alpha(0.35))
        b.fill(sheet, .linear([Stop(RGBA("#F8E3B2"), 0), Stop(RGBA("#E3BE80"), 0.55), Stop(RGBA("#A87843"), 1)], from: Pt(-0.7, -0.8), to: Pt(0.6, 0.9)))
        b.stroke(Outline([.move(torn[0])] + torn.dropFirst().map { .line($0) }), RGBA("#FFF4D6"), 0.045)
        for y in [-0.3, 0.3] { b.stroke(line(Pt(-0.85, y), Pt(0.5, y - 0.02)), RGBA("#8A5C2C", 0.28), 0.025) }
        b.stroke(line(Pt(-0.18, -0.88), Pt(-0.18, 0.84)), RGBA("#8A5C2C", 0.28), 0.025)
        for (c, s) in [(Pt(-0.44, 0.42), 1.0), (Pt(0.18, -0.52), 0.72)] {
            let o = Outline.smooth([Pt(-0.27, 0.02), Pt(-0.16, -0.17), Pt(0.05, -0.13), Pt(0.24, -0.16), Pt(0.27, 0.05), Pt(0.08, 0.18), Pt(-0.14, 0.13)].map { c + $0 * s }, closed: true)
            b.fill(o, RGBA("#7FA66A")); b.stroke(o, RGBA("#5A3A1C"), 0.028)
        }
        b.stroke(.smooth([Pt(-0.5, -0.12), Pt(-0.44, -0.16), Pt(-0.38, -0.12), Pt(-0.32, -0.16), Pt(-0.26, -0.12)]), RGBA("#3F7C96"), 0.03)
        b.stroke(.smooth([Pt(0.08, 0.6), Pt(0.14, 0.56), Pt(0.2, 0.6), Pt(0.26, 0.56), Pt(0.32, 0.6)]), RGBA("#3F7C96"), 0.03)
        // dashes that go right off the edge, exactly where it matters
        for i in 0..<8 {
            func way(_ k: Double) -> Pt { Pt(-0.36 + 0.92 * k, 0.32 - 0.34 * sin(k * 2.6) + 0.03 * k) }
            b.stroke(line(way(Double(i) / 8), way((Double(i) + 0.55) / 8)), RGBA("#B8322A"), 0.055)
        }
        let r = b.at(Pt(-0.55, -0.55), angle: 0.1)
        r.fill(.polygon([Pt(0, -0.22), Pt(0.05, -0.05), Pt(0.17, 0), Pt(0.05, 0.05), Pt(0, 0.17), Pt(-0.05, 0.05), Pt(-0.17, 0), Pt(-0.05, -0.05)]), RGBA("#7A4A22"))
        r.stroke(.circle(.zero, 0.12), RGBA("#7A4A22", 0.7), 0.02)
        for x in [-0.72, 0.46] { b.fill(.circle(Pt(x, -0.8), 0.065), ball(brass, Pt(x, -0.8), 0.065)) }
    }

    static func spyglass(_ b: Brush, _ t: Double) {
        shadow(b, 0.95)
        let s = b.at(Pt(0, 0.32), angle: -0.62)
        s.fill(.box(-1.1, -0.13, 0.7, 0.26, 0.04), tube(gold, -0.13, 0.13))
        s.fill(.box(-0.52, -0.19, 0.6, 0.38, 0.04), tube(brass, -0.19, 0.19))
        s.fill(.box(0, -0.265, 0.94, 0.53, 0.05), tube(RGBA("#8A3E2C"), -0.265, 0.265))
        for i in 0..<3 { s.stroke(line(Pt(0.26 + Double(i) * 0.17, -0.25), Pt(0.26 + Double(i) * 0.17, 0.25)), RGBA("#3A130B", 0.45), 0.02) }
        for (x, w, h) in [(-1.14, 0.12, 0.17), (-0.56, 0.12, 0.235), (-0.04, 0.14, 0.3), (0.82, 0.2, 0.31)] { s.fill(.box(x, -h, w, h * 2, 0.035), tube(gold, -h, h)) }
        s.fill(.ellipse(Pt(1.02, 0), 0.1, 0.3), brass.darker(0.45))
        s.fill(.ellipse(Pt(1.03, 0), 0.08, 0.25), .linear([Stop(RGBA("#F0FCFF"), 0), Stop(RGBA("#7FD0EE"), 0.45), Stop(RGBA("#1F5674"), 1)], from: Pt(1, -0.25), to: Pt(1.05, 0.25)))
        s.light(Pt(1.05, 0), 0.4, RGBA("#8FDFFF", 0.4))
        glint(b, Pt(0.72, -0.45), 0.22, wink(t, 5.2, 0.3, 0.2))
    }

    static func tooth(_ b: Brush) {
        shadow(b, 0.7)
        b.fill(.box(-0.5, 0.86, 1, 0.14, 0.05), sheen(wood, Pt(-0.4, 0.85), Pt(0.4, 1.02)))
        for s in [-1.0, 1] { b.stroke(.smooth([Pt(s * 0.1, 0.88), Pt(s * 0.4, 0.66), Pt(s * 0.45, 0.3)]), brass.darker(0.25), 0.06) }
        let e = 13
        // both edges finely toothed
        func side(_ s: Double) -> [Pt] { (0...e).map { (i: Int) -> Pt in let k = Double(i) / Double(e); return Pt(s * (0.84 * pow(1 - k, 0.94) + (i % 2 == 0 ? 0.0 : 0.022)), -0.5 + 1.36 * k) } }
        b.fill(.polygon(side(-1) + side(1).reversed()), .linear([Stop(RGBA("#FFFDF4"), 0), Stop(RGBA("#EADCC0"), 0.45), Stop(RGBA("#9C8A74"), 1)], from: Pt(-0.55, -0.2), to: Pt(0.5, 0.3)))
        for x in [-0.22, 0.02, 0.26] { b.stroke(.smooth([Pt(x, -0.26), Pt(x * 0.75, 0.1), Pt(x * 0.4, 0.4)]), RGBA("#A8957A", 0.45), 0.022) }
        b.fill(.smooth([Pt(-0.86, -0.4), Pt(-0.86, -0.76), Pt(-0.62, -0.97), Pt(-0.34, -0.84), Pt(0, -0.62), Pt(0.34, -0.84), Pt(0.62, -0.97), Pt(0.86, -0.76), Pt(0.86, -0.4), Pt(0.5, -0.45), Pt(0, -0.24), Pt(-0.5, -0.45)], closed: true),
               .linear([Stop(RGBA("#B7A48A"), 0), Stop(RGBA("#7C6A58"), 0.5), Stop(RGBA("#3E342E"), 1)], from: Pt(-0.6, -0.95), to: Pt(0.6, -0.2)))
        for (x, y) in [(-0.5, -0.62), (0.42, -0.6), (0.62, -0.48), (-0.66, -0.46), (-0.2, -0.52)] { b.fill(.ellipse(Pt(x, y), 0.05, 0.028), RGBA("#352B26", 0.55)) }
        b.stroke(.smooth([Pt(-0.52, -0.16), Pt(-0.36, 0.14), Pt(-0.18, 0.44)]), RGBA.white.alpha(0.85), 0.05)
        b.fill(.box(-0.16, 0.82, 0.32, 0.09, 0.03), sheen(brass, Pt(0, 0.8), Pt(0, 0.93)))
    }

    static func idol(_ b: Brush) {
        shadow(b, 0.85)
        let s = RGBA("#93A39F")
        b.fill(.box(-0.66, 0.78, 1.32, 0.22, 0.05), sheen(s.darker(0.25), Pt(-0.5, 0.75), Pt(0.5, 1.05)))
        b.fill(.box(-0.48, 0.62, 0.96, 0.2, 0.05), sheen(s.darker(0.12), Pt(-0.4, 0.6), Pt(0.4, 0.85)))
        for x in [-0.42, -0.14, 0.14, 0.42] { b.stroke(line(Pt(x - 0.07, 0.94), Pt(x, 0.85), Pt(x + 0.07, 0.94)), RGBA("#2B3533", 0.65), 0.03) }
        // tail, fins, then a round and patient body
        b.fill(.smooth([Pt(0.5, 0.02), Pt(0.74, -0.34), Pt(0.98, -0.46), Pt(0.9, 0.02), Pt(0.96, 0.46), Pt(0.72, 0.34)], closed: true), sheen(s.darker(0.1), Pt(0.55, -0.4), Pt(0.95, 0.5)))
        b.fill(.smooth([Pt(-0.36, -0.46), Pt(-0.12, -0.88), Pt(0.22, -0.92), Pt(0.36, -0.42)], closed: true), sheen(s.darker(0.08), Pt(-0.2, -0.9), Pt(0.3, -0.4)))
        for x in [-0.06, 0.1] { b.stroke(line(Pt(x, -0.78), Pt(x + 0.03, -0.5)), RGBA("#2B3533", 0.55), 0.03) }
        b.fill(.smooth([Pt(-0.94, 0.04), Pt(-0.76, -0.32), Pt(-0.32, -0.57), Pt(0.16, -0.5), Pt(0.62, -0.1), Pt(0.62, 0.16), Pt(0.2, 0.56), Pt(-0.32, 0.66), Pt(-0.76, 0.42)], closed: true),
               .radial([Stop(s.lighter(0.42), 0), Stop(s, 0.4), Stop(s.darker(0.42), 0.8), Stop(s.darker(0.62), 1)], center: Pt(-0.42, -0.3), radius: 1.35))
        for (x, y) in [(0.02, -0.2), (0.02, 0.08), (0.02, 0.36), (0.26, -0.08), (0.26, 0.2), (0.46, 0.06)] { b.stroke(.arc(Pt(x, y), 0.13, -.pi * 0.45, .pi * 0.45), RGBA("#26302E", 0.6), 0.035) }
        b.stroke(.smooth([Pt(-0.2, -0.46), Pt(-0.08, 0.02), Pt(-0.24, 0.54)]), RGBA("#26302E", 0.6), 0.04)
        b.fill(.circle(Pt(-0.52, -0.1), 0.16), RGBA("#2C3735"))
        b.stroke(.circle(Pt(-0.52, -0.1), 0.16), s.lighter(0.45), 0.035)
        b.fill(.circle(Pt(-0.52, -0.1), 0.07), ball(gold, Pt(-0.52, -0.1), 0.07))
        b.stroke(.smooth([Pt(-0.86, 0.17), Pt(-0.72, 0.25), Pt(-0.55, 0.22)]), RGBA("#26302E", 0.85), 0.045)
        // moss: it's been somewhere
        for (p, r) in [(Pt(-0.4, 0.66), 0.09), (Pt(-0.27, 0.69), 0.07), (Pt(0.5, 0.79), 0.08), (Pt(0.6, 0.81), 0.06), (Pt(0.05, -0.88), 0.06), (Pt(0.17, -0.87), 0.075)] { b.fill(.ellipse(p, r, r * 0.6), sheen(RGBA("#74A85E"), p + Pt(-r, -r), p + Pt(r, r))) }
    }

    static func ruby(_ b: Brush, _ t: Double, _ glow: Double) {
        shadow(b, 0.6)
        let beat = 0.5 + 0.5 * sin(t * 1.4), k = glow * (0.62 + 0.38 * beat), c = RGBA("#F02A4C")
        b.light(Pt(0, 0.05), 1.55, c.alpha(0.5 * k))
        let top = -0.62, girdle = -0.16
        let g: [Pt] = [Pt(-0.86, girdle), Pt(-0.42, girdle + 0.07), Pt(0, girdle + 0.09), Pt(0.42, girdle + 0.07), Pt(0.86, girdle)], u: [Pt] = [Pt(-0.5, top), Pt(-0.18, top + 0.03), Pt(0.18, top + 0.03), Pt(0.5, top)], end = Pt(0, 0.98)
        let faces: [([Pt], Double)] = [([g[0], u[0], g[1]], 0.35), ([u[0], u[1], g[1]], 0.62), ([u[1], g[2], g[1]], 0.18), ([u[1], u[2], g[2]], 0.45), ([u[2], g[3], g[2]], 0.02), ([u[2], u[3], g[3]], 0.22), ([u[3], g[4], g[3]], -0.22),
                                       ([g[0], g[1], end], 0.12), ([g[1], g[2], end], -0.12), ([g[2], g[3], end], -0.34), ([g[3], g[4], end], -0.52)]
        for (p, l) in faces { let q = l > 0 ? c.lighter(l) : c.darker(-l); b.fill(.polygon(p), .linear([Stop(q.lighter(0.12), 0), Stop(q.darker(0.22), 1)], from: p[0], to: p[2])); b.stroke(.polygon(p), RGBA("#FFC2CC", 0.35), 0.014) }
        b.fill(.polygon([Pt(-0.5, top), Pt(0, top - 0.09), Pt(0.5, top), Pt(0.18, top + 0.03), Pt(-0.18, top + 0.03)]), c.lighter(0.6))
        b.light(Pt(0, 0.2), 0.6, RGBA("#FF7A6B", 0.75 * k))
        glint(b, Pt(-0.42, -0.5), 0.3, 0.35 + 0.65 * beat * glow)
        glint(b, Pt(0.52, 0.02), 0.15, wink(t, 3.7, 0.4, 0.25))
    }

    /// The minute hand says twenty past. The other one is missing.
    static func clock(_ b: Brush) {
        let c = Pt(0, 0.08)
        b.stroke(.circle(Pt(0, -0.86), 0.09), sheen(brass, Pt(-0.1, -0.95), Pt(0.1, -0.75)), 0.05)
        for s in [-1.0, 1] {
            b.fill(.circle(Pt(s * 0.46, -0.66), 0.24), sheen(brass, Pt(s * 0.46 - 0.2, -0.9), Pt(s * 0.46 + 0.2, -0.4)))
            b.stroke(line(Pt(s * 0.5, 0.76), Pt(s * 0.6, 0.97)), brass.darker(0.2), 0.11)
        }
        b.fill(.circle(c, 0.86), sheen(brass, c + Pt(-0.6, -0.65), c + Pt(0.6, 0.65)))
        b.fill(.circle(c, 0.7), .radial([Stop(RGBA("#FFFAEA"), 0), Stop(RGBA("#F1DDB4"), 0.7), Stop(RGBA("#B08A58"), 1)], center: c + Pt(-0.15, -0.2), radius: 1))
        for i in 0..<12 { let a = Double(i) * .pi / 6; b.stroke(line(c + .polar(a, 0.61), c + .polar(a, i % 3 == 0 ? 0.45 : 0.53)), RGBA("#3A2614"), i % 3 == 0 ? 0.06 : 0.03) }
        b.stroke(line(c + .polar(.pi / 6 + .pi, 0.14), c + .polar(.pi / 6, 0.5)), RGBA("#1D1410"), 0.06)
        b.fill(.circle(c, 0.085), RGBA("#1D1410"))
        b.fill(.circle(c, 0.04), gold)
        b.stroke(line(c + .polar(-1.0, 0.7), c + Pt(0.24, -0.3), c + Pt(0.3, -0.14), c + Pt(0.08, 0.1)), RGBA("#6E8EA0", 0.85), 0.018)
        b.stroke(line(c + Pt(0.24, -0.3), c + Pt(0.02, -0.36)), RGBA("#6E8EA0", 0.85), 0.016)
        b.stroke(line(c + Pt(0.3, -0.14), c + Pt(0.55, -0.06)), RGBA("#6E8EA0", 0.85), 0.016)
        b.stroke(.arc(c, 0.6, .pi * 1.05, .pi * 1.38), RGBA.white.alpha(0.8), 0.055)
        b.stroke(.arc(c, 0.8, .pi * 1.1, .pi * 1.45), RGBA("#FFF4D6", 0.8), 0.03)
    }

    static func crown(_ b: Brush, _ t: Double, _ glow: Double) {
        shadow(b, 0.9)
        let coral = RGBA("#FF6F61")
        b.light(Pt(0, 0.1), 1.4, RGBA("#FF9A7A", 0.32 * glow))
        b.fill(.ellipse(Pt(0, 0.5), 0.72, 0.14), RGBA("#5E1F28"))
        // branches, the tall one in the middle
        for (i, l) in [(-0.62, -0.3, 0.72), (0.62, 0.3, 0.72), (-0.33, -0.13, 0.95), (0.33, 0.13, 0.95), (0.0, 0.0, 1.16)].enumerated() {
            let r = b.at(Pt(l.0, 0.6), angle: l.1 + 0.012 * sin(t * 0.9 + Double(i))), h = l.2, c = i < 2 ? coral.darker(0.14) : coral
            let p: Paint = .linear([Stop(c.lighter(0.55), 0), Stop(c, 0.45), Stop(c.darker(0.4), 1)], from: Pt(-0.1, -h), to: Pt(0.1, 0))
            r.fill(.ribbon([Pt(0, 0.05), Pt(0.02, -h * 0.35), Pt(-0.01, -h * 0.7), Pt(0.01, -h)]) { 0.2 - 0.07 * $0 }, p)
            for (y, s, len) in [(0.36, 1.0, 0.24), (0.5, -1.0, 0.25), (0.74, 1.0, 0.17)] {
                let o = Pt(0, -h * y), e = o + Pt(s * len * 0.75, -len)
                r.fill(.ribbon([o, o + Pt(s * len * 0.55, -len * 0.35), e]) { 0.115 - 0.02 * $0 }, p)
                r.fill(.circle(e, 0.052), c.lighter(0.6))
            }
            r.fill(.circle(Pt(0.01, -h), 0.072), c.lighter(0.62))
        }
        b.fill(.smooth([Pt(-0.76, 0.5), Pt(-0.4, 0.62), Pt(0, 0.66), Pt(0.4, 0.62), Pt(0.76, 0.5), Pt(0.71, 0.86), Pt(0.38, 0.97), Pt(0, 1.0), Pt(-0.38, 0.97), Pt(-0.71, 0.86)], closed: true),
               .linear([Stop(gold.darker(0.1), 0), Stop(gold.lighter(0.55), 0.24), Stop(gold, 0.5), Stop(brass.darker(0.5), 1)], from: Pt(-0.76, 0.6), to: Pt(0.76, 0.8)))
        b.stroke(.smooth([Pt(-0.73, 0.55), Pt(-0.4, 0.665), Pt(0, 0.705), Pt(0.4, 0.665), Pt(0.73, 0.55)]), RGBA("#FFF4CC", 0.8), 0.025)
        for (x, y, r) in [(-0.54, 0.755, 0.075), (-0.28, 0.815, 0.085), (0.28, 0.815, 0.085), (0.54, 0.755, 0.075)] { b.fill(.circle(Pt(x, y), r), .radial([Stop(.white, 0), Stop(RGBA("#F6E6EE"), 0.5), Stop(RGBA("#9A86A8"), 1)], center: Pt(x - r * 0.3, y - r * 0.35), radius: r * 1.5)) }
        b.fill(.polygon([Pt(0, 0.7), Pt(0.11, 0.83), Pt(0, 0.96), Pt(-0.11, 0.83)]), .linear([Stop(RGBA("#B8FFF2"), 0), Stop(RGBA("#1FA7A0"), 1)], from: Pt(-0.1, 0.72), to: Pt(0.1, 0.94)))
        b.light(Pt(0, 0.83), 0.3, RGBA("#7FFFE6", (0.35 + 0.25 * sin(t * 1.2)) * glow))
        glint(b, Pt(-0.55, 0.66), 0.22, wink(t, 4.4, 0, 0.25) * 0.7 + 0.3)
        glint(b, Pt(0.02, -0.55), 0.2, wink(t, 5.3, 0.5, 0.22))
    }

    static func star(_ b: Brush, _ t: Double, _ glow: Double) {
        let beat = 0.5 + 0.5 * sin(t * 1.25), k = glow * (0.75 + 0.25 * beat)
        pool(b, 0.8, RGBA("#FFD98A", 0.3 * k), glow: true)
        let c = Pt(0, 0.08 + 0.025 * sin(t * 0.9))
        b.light(c, 1.9, RGBA("#FFC96B", 0.5 * k))
        // long soft rays, turning slowly
        let r = b.at(c, angle: t * 0.06)
        for i in 0..<6 {
            let q = r.at(.zero, angle: Double(i) * .pi / 3), l = 1.05 + 0.15 * sin(t * 0.8 + Double(i) * 2.1)
            q.fill(.polygon([Pt(-0.07, 0), Pt(0, -l), Pt(0.07, 0)]), .linear([Stop(RGBA("#FFF0C0", 0.5 * k), 0), Stop(RGBA("#FFD98A", 0), 1)], from: .zero, to: Pt(0, -l)), glow: true)
        }
        let s = b.at(c, angle: 0.16 + 0.03 * sin(t * 0.7))
        func body(_ k: Double) -> Outline {
            var o: [Outline.Step] = []
            func ring(_ from: Double, _ r: Double) -> [Pt] { (0..<5).map { (i: Int) -> Pt in Pt.polar((Double(i) + from) * 1.2566 - 1.5708, r * k) } }
            let tip = ring(0, 0.84), dent = ring(0.5, 0.43)
            for i in 0..<5 {
                let a = dent[(i + 4) % 5], p = tip[i], z = dent[i], e = p + (a - p) * 0.16, f = p + (z - p) * 0.16
                o += i == 0 ? [.move(e)] : [.line(e)]
                o += [.curve(p + (a - p) * 0.03, p + (z - p) * 0.03, f), .line(z + (p - z) * 0.12), .curve(z, z, z + (tip[(i + 1) % 5] - z) * 0.12)]
            }
            return Outline(o + [.close])
        }
        s.fill(body(1), .radial([Stop(RGBA("#FFFFF2"), 0), Stop(RGBA("#FFE79A"), 0.36), Stop(RGBA("#FFB648"), 0.75), Stop(RGBA("#E07A2A"), 1)], center: Pt(-0.1, -0.12), radius: 0.92))
        for i in 0..<5 { let p = Pt.polar(Double(i) * .pi * 0.4 - .pi / 2, 0.74), d = Pt.polar((Double(i) + 0.5) * .pi * 0.4 - .pi / 2, 0.41); s.fill(.polygon([.zero, p, d]), RGBA("#C8541A", 0.2)) }
        s.fill(body(0.62), .radial([Stop(RGBA("#FFFFFF", 0.85 * k), 0), Stop(RGBA("#FFF2B8", 0), 1)], center: .zero, radius: 0.5), glow: true)
        for i in 0..<4 {
            let a = t * 0.3 + Double(i) * 1.7, d = 0.86 + 0.1 * sin(Double(i) * 3)
            glint(b, c + Pt(cos(a) * d, sin(a) * d * 0.85), 0.1 + 0.03 * Double(i % 2), k * (0.4 + 0.6 * abs(sin(t * 1.1 + Double(i) * 2))))
        }
    }
}
