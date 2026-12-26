import Foundation

extension SubDecor {
    // MARK: On top

    /// Beside the ring the line's tied to, never in its way. What stands behind the hatch goes on first.
    static func topper(_ b: Brush, _ key: String, _ t: Double, behind: Bool) {
        switch key {
        case "flagtop": if behind { flag(b, t) }
        case "periscope": if behind { periscope(b, t) }
        case "duck": if !behind { duck(b.at(Pt(0.66, -1.05), scale: 0.34, angle: 0.3 + 0.06 * sin(t * 1.6)), t) }
        case "palm": if behind { palm(b.at(Pt(-0.7, -0.93), scale: 0.5, angle: -0.5), t) }
        case "lighthouse": if behind { lighthouse(b.at(Pt(0.56, -0.8), scale: 0.5, angle: 0.26), t) }
        default: if behind { seaTopper(b, key, t) }
        }
    }

    private static func flag(_ b: Brush, _ t: Double) {
        b.stroke(CabinRooms.lines([(Pt(-0.2, -1.05), Pt(-0.27, -2.02))]), RGBA("#8B6A45"), 0.05)
        b.fill(.circle(Pt(-0.272, -2.05), 0.05), RGBA("#FFCF66"))
        // It ripples away from the pole.
        func at(_ q: Double, _ v: Double) -> Pt { Pt(-0.27 - q * 0.74 + v * 0.03, -1.99 + v * 0.48 + sin(q * 5 - t * 3.2) * 0.07 * q) }
        let along = (0...6).map { Double($0) / 6 }, edge = along.map { at($0, 0) } + along.reversed().map { at($0, 1) }
        b.fill(.polygon(edge), .linear([Stop(RGBA("#2B2F3A"), 0), Stop(RGBA("#4A5162"), 0.4), Stop(RGBA("#1C2029"), 0.7), Stop(RGBA("#3A4050"), 1)], from: at(0, 0), to: at(1, 0)))
        let c = at(0.5, 0.42), bone = RGBA("#F5EFE0")
        b.stroke(CabinRooms.lines([(c + Pt(-0.15, 0.05), c + Pt(0.15, 0.17)), (c + Pt(0.15, 0.05), c + Pt(-0.15, 0.17))]), bone, 0.035)
        b.fill(.ellipse(c, 0.105, 0.095), bone); b.fill(.box(c.x - 0.055, c.y + 0.05, 0.11, 0.075, 0.02), bone)
        b.fill(CabinRooms.all([.circle(c + Pt(-0.04, 0.005), 0.027), .circle(c + Pt(0.04, 0.005), 0.027)]), RGBA("#20242E"))
    }

    private static func periscope(_ b: Brush, _ t: Double) {
        let look = sin(t * 0.5), c = RGBA("#C98F3E")
        b.fill(.box(0.13, -1.86, 0.15, 0.95, 0.05), .linear([Stop(c.darker(0.4), 0), Stop(c.lighter(0.45), 0.35), Stop(c.darker(0.5), 1)], from: Pt(0.13, 0), to: Pt(0.28, 0)))
        b.fill(CabinRooms.all([.box(0.1, -1.3, 0.21, 0.07, 0.025), .box(0.1, -1.68, 0.21, 0.07, 0.025)]), c.darker(0.25))
        // The head looks about: long when it's side on.
        let long = 0.17 + 0.17 * (0.5 + 0.5 * look)
        b.fill(.box(0.09, -2.02, 0.2 + long, 0.25, 0.08), .linear([Stop(c.lighter(0.42), 0), Stop(c, 0.4), Stop(c.darker(0.5), 1)], from: Pt(0, -2.02), to: Pt(0, -1.77)))
        let e = Pt(0.29 + long, -1.895)
        b.fill(.ellipse(e, 0.06, 0.14), RGBA("#3A2713")); b.fill(.ellipse(e + Pt(0.01, 0), 0.042, 0.105), RGBA("#9FE4F5")); b.fill(.ellipse(e + Pt(0.005, -0.04), 0.017, 0.032), .white)
    }

    private static func duck(_ b: Brush, _ t: Double) {
        let y = RGBA("#FFD23F")
        b.fill(.smooth([Pt(-1.0, -0.1), Pt(-0.72, 0.1), Pt(-0.3, 0.02), Pt(0.2, 0.0), Pt(0.72, 0.12), Pt(0.78, 0.5), Pt(0.4, 0.78), Pt(-0.4, 0.78), Pt(-0.86, 0.46)], closed: true), ThingArt.ball(y, Pt(-0.05, 0.35), 0.85))
        b.fill(.circle(Pt(0.32, -0.42), 0.5), ThingArt.ball(y, Pt(0.32, -0.42), 0.5))
        b.fill(.smooth([Pt(0.7, -0.5), Pt(0.98, -0.5), Pt(1.1, -0.36), Pt(0.96, -0.24), Pt(0.7, -0.24)], closed: true), .linear([Stop(RGBA("#FF9A3C"), 0), Stop(RGBA("#D9601F"), 1)], from: Pt(0, -0.5), to: Pt(0, -0.24)))
        let blink = (t * 0.21).truncatingRemainder(dividingBy: 1) > 0.96
        b.fill(.ellipse(Pt(0.46, -0.54), 0.085, blink ? 0.015 : 0.105), RGBA("#241503"))
        if !blink { b.fill(.circle(Pt(0.43, -0.58), 0.034), .white) }
        b.stroke(.smooth([Pt(-0.52, 0.28), Pt(-0.24, 0.5), Pt(0.14, 0.42), Pt(0.26, 0.2)]), y.darker(0.24), 0.07)
    }

    private static func palm(_ b: Brush, _ t: Double) {
        let sway = 0.05 * sin(t * 1.1), sand = RGBA("#F0D49A")
        // The trunk leans, and the leaves go with it.
        let top = Pt(0.22 + sway, -1.24)
        b.fill(.ribbon([Pt(-0.1, 0), Pt(-0.08, -0.5), Pt(0.04, -0.94), top], width: { 0.19 - 0.08 * $0 }), .linear([Stop(RGBA("#B98552"), 0), Stop(RGBA("#6E4527"), 1)], from: Pt(-0.2, 0), to: Pt(0.15, 0)))
        b.stroke(CabinRooms.lines([(-0.24, -0.09), (-0.5, -0.07), (-0.74, -0.03), (-0.96, 0.05)].map { (Pt($0.1 - 0.07, $0.0), Pt($0.1 + 0.07, $0.0 - 0.03)) }), RGBA("#4F3019", 0.7), 0.03)
        for (i, a) in [-2.95, -2.35, -1.6, -0.85, -0.2].enumerated() {
            let w = sin(t * 1.5 + Double(i)) * 0.05, long = i == 2 ? 0.55 : 0.78, d = Pt.polar(a + w, long)
            let leaf = [top, top + d * 0.5 + Pt(0, -0.13), top + d + Pt(0, 0.2 + w)]
            b.fill(.ribbon(leaf, width: { 0.06 + 0.24 * sin(.pi * min(1, $0 * 0.9 + 0.05)) }), i % 2 == 0 ? RGBA("#4FAE62") : RGBA("#2F8A54"))
            b.stroke(.smooth(leaf), RGBA("#A9E08A", 0.6), 0.025)
        }
        b.fill(CabinRooms.all([.circle(top + Pt(-0.07, 0.07), 0.075), .circle(top + Pt(0.09, 0.08), 0.075)]), RGBA("#6B3F22"))
        b.fill(.smooth([Pt(-0.84, 0.22), Pt(-0.5, -0.05), Pt(0, -0.14), Pt(0.5, -0.05), Pt(0.84, 0.22), Pt(0, 0.34)], closed: true), .linear([Stop(sand.lighter(0.25), 0), Stop(sand.darker(0.25), 1)], from: Pt(-0.5, -0.14), to: Pt(0.4, 0.3)))
        // The crab, going from one side to the other and back.
        let c = Pt(0.36 + 0.14 * sin(t * 0.7), -0.09), red = RGBA("#E8573F")
        var legs: [(Pt, Pt)] = []
        for s in [-1.0, 1] { legs += [(c, c + Pt(s * 0.17, 0.09)), (c, c + Pt(s * 0.13, 0.11)), (c + Pt(s * 0.05, -0.02), c + Pt(s * 0.17, -0.1))] }
        b.stroke(CabinRooms.lines(legs), red.darker(0.2), 0.028)
        b.fill(.ellipse(c, 0.11, 0.075), red)
        b.fill(CabinRooms.all([.circle(c + Pt(-0.17, -0.12), 0.042), .circle(c + Pt(0.17, -0.12), 0.042)]), red)
        b.fill(CabinRooms.all([.circle(c + Pt(-0.04, -0.075), 0.02), .circle(c + Pt(0.04, -0.075), 0.02)]), RGBA("#20120C"))
    }

    private static func lighthouse(_ b: Brush, _ t: Double) {
        // The light swings round: wide when it's across you, narrow when it's coming at you.
        let turn = t * 0.8, side = cos(turn), lamp = Pt(0, -1.62)
        for s in [-1.0, 1] {
            let k = side * s, to = lamp + Pt(k * 1.7, 0.06), w = 0.12 + 0.24 * abs(k)
            b.fill(.polygon([lamp + Pt(0, -0.05), to + Pt(0, -w), to + Pt(0, w), lamp + Pt(0, 0.05)]), .linear([Stop(RGBA("#FFF0B8", 0.5), 0), Stop(RGBA("#FFF0B8", 0), 1)], from: lamp, to: to + Pt(0.001, 0)), glow: true)
        }
        b.fill(.smooth([Pt(-0.52, 0.28), Pt(-0.42, -0.04), Pt(-0.16, -0.12), Pt(0.18, -0.1), Pt(0.44, 0), Pt(0.52, 0.28)], closed: true), .linear([Stop(RGBA("#8794A3"), 0), Stop(RGBA("#3E4854"), 1)], from: Pt(-0.3, -0.1), to: Pt(0.3, 0.3)))
        func w(_ y: Double) -> Double { 0.2 + 0.12 * (y + 1.4) / 1.4 }
        func band(_ a: Double, _ z: Double) -> Outline { .polygon([Pt(-w(a), a), Pt(w(a), a), Pt(w(z), z), Pt(-w(z), z)]) }
        b.fill(band(-1.42, 0), RGBA("#F7F1E4"))
        b.fill(CabinRooms.all([band(-1.2, -0.94), band(-0.7, -0.44), band(-0.22, 0)]), RGBA("#D9483B"))
        b.fill(band(-1.42, 0), .linear([Stop(RGBA.black.alpha(0.2), 0), Stop(RGBA.white.alpha(0.2), 0.3), Stop(RGBA.black.alpha(0.42), 1)], from: Pt(-0.3, 0), to: Pt(0.3, 0)))
        b.fill(CabinRooms.all([.box(-0.04, -0.84, 0.08, 0.11, 0.03), .box(-0.07, -0.17, 0.14, 0.17, 0.06)]), RGBA("#3A2A2A"))
        b.fill(.box(-0.28, -1.48, 0.56, 0.08, 0.03), RGBA("#39465A"))
        b.fill(.box(-0.15, -1.76, 0.3, 0.29, 0.03), RGBA("#FFE9A0"))
        b.stroke(CabinRooms.lines([(Pt(-0.05, -1.76), Pt(-0.05, -1.48)), (Pt(0.06, -1.76), Pt(0.06, -1.48))]), RGBA("#39465A"), 0.022)
        b.fill(.smooth([Pt(-0.22, -1.74), Pt(-0.12, -1.92), Pt(0, -1.99), Pt(0.12, -1.92), Pt(0.22, -1.74)], closed: true), RGBA("#C23F35"))
        b.fill(.circle(Pt(0, -2.0), 0.04), RGBA("#FFCF66"))
        b.light(lamp, 0.62, RGBA("#FFE9A0", 0.45 + 0.4 * abs(sin(turn))))
    }

    // MARK: Round it

    /// On the hull between the window's rim (0.63) and the edge.
    static func trim(_ b: Brush, _ key: String, _ t: Double) {
        switch key {
        case "stickers": stickers(b)
        case "kelpgarland": garland(b, t)
        case "hulllights": lights(b, t)
        case "sharkteeth": shark(b)
        case "barnacles": barnacles(b, t)
        default: break
        }
    }

    private static func stickers(_ b: Brush) {
        func spot(_ at: Double, _ size: Double, _ angle: Double) -> Brush { b.at(.polar(at, 0.8), scale: size, angle: angle) }
        // White paper round the edge, like all good ones.
        let paper = RGBA("#FBF6EA")
        var n = spot(-2.45, 0.17, -0.4)
        n.fill(star(.zero, 1.12, 0.56, points: 5), paper); n.fill(star(.zero, 0.84, 0.52, points: 5), RGBA("#FFC93C"))
        n = spot(-0.62, 0.17, 0.35)
        n.fill(.circle(.zero, 1), paper); n.fill(.circle(.zero, 0.84), RGBA("#3E9BD1"))
        n.fill(.smooth([Pt(-0.84, 0.1), Pt(-0.45, -0.18), Pt(0, 0.1), Pt(0.4, -0.18), Pt(0.84, 0.1), Pt(0.55, 0.62), Pt(0, 0.84), Pt(-0.55, 0.62)], closed: true), RGBA("#F6F1E2")); n.fill(.circle(Pt(0.25, -0.42), 0.2), RGBA("#FFDA6B"))
        n = spot(2.55, 0.18, 0.25)
        n.fill(heart, paper); n.at(Pt(0, 0.02), scale: 0.76).fill(heart, RGBA("#F0576B"))
        n = spot(0.55, 0.18, -0.25)
        n.fill(.box(-1.1, -0.62, 2.2, 1.24, 0.3), paper); n.fill(.box(-0.95, -0.47, 1.9, 0.94, 0.2), RGBA("#2FA58B"))
        n.fill(.smooth([Pt(-0.62, 0), Pt(-0.2, -0.28), Pt(0.3, 0), Pt(0.62, -0.26), Pt(0.62, 0.26), Pt(0.3, 0), Pt(-0.2, 0.28)], closed: true), paper); n.fill(.circle(Pt(-0.3, -0.05), 0.07), RGBA("#17463B"))
        n = spot(1.98, 0.13, -0.15)
        n.fill(.circle(.zero, 1), paper); n.fill(.circle(.zero, 0.8), RGBA("#8B62D9")); n.fill(star(.zero, 0.6, 0.3), paper)
    }

    static let heart = Outline([.move(Pt(0, 0.95)), .curve(Pt(-1.5, 0), Pt(-0.95, -1.1), Pt(0, -0.42)), .curve(Pt(0.95, -1.1), Pt(1.5, 0), Pt(0, 0.95)), .close])

    private static func garland(_ b: Brush, _ t: Double) {
        var leaves: [[Outline]] = [[], []]
        let n = 30
        for i in 0..<n {
            let a = Double(i) / Double(n) * 2 * .pi + 0.1, sway = 0.1 * sin(t * 1.3 + Double(i) * 0.8), odd = i % 2
            let out = odd == 0 ? 0.72 : -0.5, long = odd == 0 ? 0.2 : 0.15
            let p = Pt.polar(a, 0.8), d = Pt.polar(a + .pi / 2 - out + sway, 1), e = Pt(-d.y, d.x), m = p + d * (long * 0.5)
            leaves[odd].append(.smooth([p, m + e * 0.045, p + d * long, m - e * 0.045], closed: true))
        }
        b.stroke(.circle(.zero, 0.8), RGBA("#1E5A3E"), 0.045)
        b.fill(CabinRooms.all(leaves[0]), RGBA("#3E9A5F")); b.fill(CabinRooms.all(leaves[1]), RGBA("#8CC965"))
        let berries = (0..<7).map { Pt.polar(Double($0) * 0.9 + 0.3, 0.81) }
        b.fill(CabinRooms.all(berries.map { .circle($0, 0.04) }), RGBA("#FF7F66"))
        b.fill(CabinRooms.all(berries.map { .circle($0 + Pt(-0.012, -0.014), 0.013) }), RGBA("#FFE1D6"))
    }

    private static let bulbs = ["#FFD76A", "#FF8A7A", "#7FE3FF", "#B7F29A", "#FFA6DA"].map { RGBA($0) }

    private static func lights(_ b: Brush, _ t: Double) {
        let n = 15, each = 2 * Double.pi / Double(n)
        // The wire sags between one bulb and the next.
        let wire = (0..<n * 2).map { i -> Pt in Pt.polar(Double(i) * each / 2 - .pi / 2, i % 2 == 0 ? 0.86 : 0.76) }
        b.stroke(.smooth(wire, closed: true), RGBA("#0C1016"), 0.024)
        for i in 0..<n {
            let p = Pt.polar(Double(i) * each - .pi / 2, 0.86), c = bulbs[i % 5], on = 0.66 + 0.34 * sin(t * 1.9 + Double(i) * 2.1)
            b.light(p, 0.25, c.alpha(0.75 * on)); b.fill(.circle(p, 0.044), c.lighter(0.2 + 0.45 * on))
        }
    }

    private static func shark(_ b: Brush) {
        // A grin under the window, the width of the hull.
        func arc(_ r: Double, _ from: Double, _ to: Double) -> [Pt] { (0...14).map { .polar(from + (to - from) * Double($0) / 14, r) } }
        let a = 0.1 * Double.pi, z = 0.9 * Double.pi, gum = RGBA("#F3EEE4")
        b.fill(.smooth(arc(0.9, a, z) + arc(0.68, z, a), closed: true), RGBA("#8E1F28"))
        b.stroke(.smooth(arc(0.905, a, z)), gum, 0.03); b.stroke(.smooth(arc(0.675, a, z)), gum, 0.03)
        let n = 11, w = (z - a) / Double(n)
        var teeth: [Outline] = []
        for i in 0..<n {
            let m = a + (Double(i) + 0.5) * w
            teeth.append(.polygon([.polar(m - w * 0.46, 0.68), .polar(m + w * 0.46, 0.68), .polar(m, 0.785)]))
            if i < n - 1 { teeth.append(.polygon([.polar(m, 0.9), .polar(m + w * 0.92, 0.9), .polar(m + w * 0.46, 0.8)])) }
        }
        b.fill(CabinRooms.all(teeth), RGBA("#FFFDF5"))
        for s in [-1.0, 1] {
            let e = Pt(s * 0.6, -0.55)
            b.fill(.smooth([e + Pt(-s * 0.13, -0.1), e + Pt(s * 0.1, -0.02), e + Pt(s * 0.13, 0.1), e + Pt(-s * 0.02, 0.1)], closed: true), RGBA("#FFFDF5"))
            b.fill(.circle(e + Pt(s * 0.03, 0.045), 0.045), RGBA("#14161C"))
            b.stroke(CabinRooms.lines([(e + Pt(-s * 0.16, -0.12), e + Pt(s * 0.14, -0.02))]), RGBA("#14161C"), 0.045)
        }
    }

    private static func barnacles(_ b: Brush, _ t: Double) {
        let c = RGBA("#D8D2C2")
        for (a, r, s) in [(2.2, 0.86, 0.1), (2.42, 0.8, 0.075), (2.0, 0.78, 0.065), (2.6, 0.9, 0.06), (1.85, 0.9, 0.07), (0.55, 0.86, 0.085), (0.36, 0.79, 0.06), (0.75, 0.9, 0.055), (-2.75, 0.86, 0.07), (-2.55, 0.88, 0.05)] {
            let p = Pt.polar(a, r)
            b.fill(star(p, s * 1.12, 0.88, points: 7, turn: a), .radial([Stop(c.lighter(0.4), 0), Stop(c.darker(0.4), 1)], center: p + Pt(-s * 0.3, -s * 0.3), radius: s * 1.7))
            b.fill(.ellipse(p, s * 0.42, s * 0.34), RGBA("#3A3238"))
        }
        starfish(b, .polar(-0.62, 0.82), 0.2, 0.3 + 0.05 * sin(t * 0.5), RGBA("#FF7F50"))
        starfish(b, .polar(2.86, 0.84), 0.13, 1, RGBA("#C56BC9"))
        // A bit of weed that's moved in as well.
        for (i, x) in [-0.52, -0.43, -0.34].enumerated() {
            let f = Double(i), w = sin(t * 1.4 + f), v = sin(t * 1.4 + f - 0.6)
            b.stroke(.smooth([Pt(x, 0.86), Pt(x + 0.03 * w, 1.02), Pt(x + 0.07 * v, 1.16 + Double(i % 2) * 0.07)]), RGBA(i == 1 ? "#6DB36A" : "#3E8C5E"), 0.04)
        }
    }

    static func starfish(_ b: Brush, _ p: Pt, _ r: Double, _ turn: Double, _ ink: RGBA) {
        let arm = 2 * Double.pi / 5
        let edge = (0..<15).map { i -> Pt in let far = i % 3 == 0 ? r : r * 0.42; return p + Pt.polar(Double(i) * arm / 3 + turn, far) }
        b.fill(.smooth(edge, closed: true), .radial([Stop(ink.lighter(0.4), 0), Stop(ink, 0.6), Stop(ink.darker(0.3), 1)], center: p, radius: r))
        let dots = (0..<10).map { i -> Outline in let far = i % 2 == 0 ? 0.3 : 0.58; return .circle(p + Pt.polar(Double(i / 2) * arm + turn, r * far), r * 0.055) }
        b.fill(CabinRooms.all(dots), RGBA("#FFF2DC", 0.85))
    }
}
