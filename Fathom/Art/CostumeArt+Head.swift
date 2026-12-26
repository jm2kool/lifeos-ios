import Foundation

/// Everything for a head. The head is a ball of about 0.6 round (0, 0) with its hair up to -0.68, and `turn` is how far round it's
/// facing, in radians.
extension CostumeArt {
    private static func cloth(_ c: RGBA, _ at: Pt = Pt(-0.22, -0.8), _ r: Double = 1) -> Paint { .radial([Stop(c.lighter(0.35), 0), Stop(c, 0.5), Stop(c.darker(0.42), 1)], center: at, radius: r) }

    /// Where the bottom of a hat is, for putting it down on the floor.
    static func sits(_ key: String) -> Double {
        switch key {
        case "divehelm": 0.88
        case "tophat", "partyhat": -0.45
        case "jellyhat": 0.1
        case "cubehat": -0.32
        case "crestedhelm": 0.24
        default: -0.14
        }
    }

    /// What goes on before the head does.
    static func behindHat(_ b: Brush, _ key: String, _ turn: Double, _ t: Double) {
        switch key {
        case "souwester":
            // The long bit, down the back of your neck.
            let x = -0.34 * sin(turn)
            if cos(turn) > -0.2 { b.fill(.smooth([Pt(-0.66 + x * 0.6, -0.3), Pt(0.66 + x * 0.6, -0.3), Pt(0.56 + x * 1.5, 0.3), Pt(x * 1.7, 0.44), Pt(-0.56 + x * 1.5, 0.3)], closed: true), RGBA("#C98F14")) }
        case "jellyhat": feelers(b, turn, t, back: true)
        case "kelpwreath": wreath(b, turn, t, back: true)
        default: seaBehind(b, key, turn, t)
        }
    }

    static func hat(_ b: Brush, _ key: String, _ turn: Double, _ t: Double) {
        /// A place on a hat of this radius, going round with your head.
        func on(_ a: Double, _ y: Double, _ r: Double = 0.58) -> (Pt, Double) { (Pt(r * sin(a + turn), y), cos(a + turn)) }
        switch key {
        case "beanie":
            let c = RGBA("#CF3F35")
            b.fill(.circle(Pt(0.04, -1.0 + 0.012 * sin(t * 3)), 0.17), cloth(ReaderArt.cream, Pt(-0.02, -1.06), 0.3))
            b.fill(.smooth([Pt(-0.62, -0.28), Pt(-0.58, -0.58), Pt(-0.32, -0.86), Pt(0.04, -0.93), Pt(0.38, -0.84), Pt(0.6, -0.56), Pt(0.62, -0.28), Pt(0, -0.18)], closed: true), cloth(c))
            for i in 0..<8 { let (p, k) = on(Double(i) * .pi / 4, -0.4); if k > 0.05 { b.stroke(.smooth([p, Pt(p.x * 0.75, -0.7), Pt(p.x * 0.2 + 0.03, -0.9)]), c.darker(0.3).alpha(0.7), 0.025) } }
            b.fill(.smooth([Pt(-0.66, -0.42), Pt(0, -0.36), Pt(0.66, -0.42), Pt(0.66, -0.2), Pt(0, -0.12), Pt(-0.66, -0.2)], closed: true), cloth(c.lighter(0.1), Pt(-0.3, -0.4), 1))
            for i in 0..<20 { let (p, k) = on(Double(i) * .pi / 10, 0, 0.65); if k > 0.05 { b.stroke(Outline([.move(Pt(p.x, -0.42 + 0.07 * k)), .line(Pt(p.x, -0.21 + 0.07 * k))]), c.darker(0.28).alpha(0.7), 0.025) } }
        case "partyhat":
            let n = b.at(Pt(0.05, -0.56), angle: 0.12), tip = Pt(0, -0.86)
            func at(_ q: Double, _ s: Double) -> Pt { Pt(s * 0.33 * (1 - q), -0.86 * q) }
            n.fill(Outline([.move(Pt(-0.33, 0)), .line(tip), .line(Pt(0.33, 0)), .curve(Pt(0.2, 0.1), Pt(-0.2, 0.1), Pt(-0.33, 0)), .close]), .linear([Stop(RGBA("#4FC3D9"), 0), Stop(RGBA("#2D7FB8"), 1)], from: Pt(-0.3, 0), to: Pt(0.3, 0)))
            // Stripes that go round as you do.
            for (i, c) in ["#FFD65C", "#FF7A9C", "#FFF6E6"].enumerated() {
                let q = 0.1 + Double(i) * 0.25, tilt = 0.06 * cos(turn)
                n.fill(.polygon([at(q - tilt, -1), at(q + tilt, 1), at(q + tilt + 0.11, 1), at(q - tilt + 0.11, -1)]), RGBA(c))
            }
            n.fill(.circle(tip, 0.09), RGBA("#FFF6E6"))
            for i in 0..<9 { n.fill(.circle(tip + .polar(Double(i) * 0.7 + 0.1 * sin(t * 2), 0.09), 0.055), RGBA(["#FF7A9C", "#FFD65C", "#FFF6E6"][i % 3])) }
        case "buckethat":
            let c = RGBA("#5E8F6A")
            b.fill(.smooth([Pt(-0.52, -0.4), Pt(-0.42, -0.82), Pt(-0.3, -0.9), Pt(0.3, -0.9), Pt(0.42, -0.82), Pt(0.52, -0.4)], closed: true), cloth(c))
            b.stroke(.smooth([Pt(-0.4, -0.82), Pt(0, -0.77), Pt(0.4, -0.82)]), c.darker(0.3).alpha(0.7), 0.025)
            b.fill(.smooth([Pt(-0.52, -0.52), Pt(0, -0.46), Pt(0.52, -0.52), Pt(0.72, -0.28), Pt(0.8, -0.16), Pt(0.4, -0.13), Pt(0, -0.1), Pt(-0.4, -0.13), Pt(-0.8, -0.16), Pt(-0.72, -0.28)], closed: true), cloth(c.lighter(0.08), Pt(-0.3, -0.5), 1.1))
            for (k, y) in [(0.6, -0.36), (0.68, -0.27)] { b.stroke(.smooth([Pt(-k, y), Pt(0, y + 0.09), Pt(k, y)]), c.darker(0.28).alpha(0.7), 0.018) }
            // A small orange fish sewn on it.
            let (p, k) = on(0.35, -0.64, 0.46), fish = RGBA("#FFB35C")
            if k > 0.2 { b.fill(.smooth([p + Pt(-0.1 * k, 0), p + Pt(0, -0.06), p + Pt(0.08 * k, 0), p + Pt(0, 0.06)], closed: true), fish); b.fill(.polygon([p + Pt(0.07 * k, 0), p + Pt(0.15 * k, -0.06), p + Pt(0.15 * k, 0.06)]), fish) }
        case "tophat":
            let c = RGBA("#2C3146")
            b.fill(.ellipse(Pt(0, -0.5), 0.7, 0.13), c.darker(0.4))
            b.fill(.ellipse(Pt(0, -0.53), 0.7, 0.12), cloth(c.lighter(0.1), Pt(-0.3, -0.6), 0.9))
            b.fill(.smooth([Pt(-0.4, -0.53), Pt(-0.4, -0.85), Pt(-0.46, -1.24), Pt(0.46, -1.24), Pt(0.4, -0.85), Pt(0.4, -0.53), Pt(0, -0.46)], closed: true), .linear([Stop(c.darker(0.2), 0), Stop(c.lighter(0.32), 0.28), Stop(c, 0.55), Stop(c.darker(0.4), 1)], from: Pt(-0.45, 0), to: Pt(0.45, 0)))
            b.fill(.ellipse(Pt(0, -1.24), 0.45, 0.075), c.lighter(0.2))
            b.fill(.smooth([Pt(-0.41, -0.74), Pt(0, -0.67), Pt(0.41, -0.74), Pt(0.405, -0.57), Pt(0, -0.5), Pt(-0.405, -0.57)], closed: true), RGBA("#C8402F"))
        case "jellyhat":
            let c = RGBA("#FF9AD0"), puff = 1 + 0.03 * sin(t * 1.8)
            b.light(Pt(0, -0.6), 1.15, c.alpha(0.3))
            b.fill(.smooth([Pt(-0.72 * puff, -0.28), Pt(-0.68 * puff, -0.68), Pt(-0.36, -1.0), Pt(0, -1.08), Pt(0.36, -1.0), Pt(0.68 * puff, -0.68), Pt(0.72 * puff, -0.28), Pt(0, -0.2)], closed: true), .radial([Stop(RGBA("#FFF0FA"), 0), Stop(c, 0.45), Stop(RGBA("#A85BC8"), 1)], center: Pt(-0.2, -0.86), radius: 1.05))
            for (a, y, r) in [(-0.6, -0.62, 0.075), (0.15, -0.72, 0.1), (0.9, -0.6, 0.07), (2.6, -0.66, 0.09), (3.6, -0.6, 0.075)] { let (p, k) = on(a, y, 0.6); if k > 0.1 { b.fill(.ellipse(p, r * k, r), RGBA("#FFF6FD", 0.65)) } }
            // What hangs off it, and a frill.
            feelers(b, turn, t, back: false)
            for i in 0..<9 { let x = (Double(i) - 4) / 4 * 0.68 * puff; b.fill(.circle(Pt(x, -0.25 + 0.05 * (1 - x * x) + 0.01 * sin(t * 3 + Double(i))), 0.105), i % 2 == 0 ? RGBA("#FFC4E6") : RGBA("#F0A0D8")) }
            b.stroke(.arc(Pt(0, -0.55), 0.48, .pi * 1.1, .pi * 1.4), RGBA.white.alpha(0.8), 0.05)
        case "souwester":
            let c = RGBA("#FFC928"), x = 0.1 * sin(turn), low = cos(turn) < 0 ? 0.34 : 0.0
            b.fill(.smooth([Pt(-0.54, -0.36), Pt(-0.46, -0.76), Pt(-0.2, -0.95), Pt(0.2, -0.95), Pt(0.46, -0.76), Pt(0.54, -0.36), Pt(0, -0.28)], closed: true), cloth(c))
            for i in 0..<6 { let (p, k) = on(Double(i) * .pi / 3, -0.4, 0.5); if k > 0.05 { b.stroke(.smooth([p, Pt(p.x * 0.85, -0.7), Pt(0, -0.94)]), c.darker(0.28), 0.022) } }
            b.fill(.smooth([Pt(-0.52, -0.48), Pt(0, -0.4), Pt(0.52, -0.48), Pt(0.76 + x, -0.24), Pt(0.6 + x, -0.13 + low), Pt(x, -0.08 + low * 1.3), Pt(-0.6 + x, -0.13 + low), Pt(-0.76 + x, -0.24)], closed: true), cloth(c.lighter(0.06), Pt(-0.3, -0.46), 1.1))
            b.stroke(.smooth([Pt(-0.5, -0.46), Pt(0, -0.38), Pt(0.5, -0.46)]), c.darker(0.32), 0.03)
            b.stroke(.smooth([Pt(-0.36, -0.6), Pt(-0.3, -0.76), Pt(-0.16, -0.86)]), RGBA.white.alpha(0.6), 0.05)
        case "kelpwreath": wreath(b, turn, t, back: false)
        case "tricorn":
            let c = RGBA("#4A3438"), gold = RGBA("#E9B54D"), x = 0.2 * sin(turn), back = cos(turn) < 0
            b.fill(.smooth([Pt(-0.46, -0.4), Pt(-0.4, -0.8), Pt(-0.16, -0.95), Pt(0.18, -0.95), Pt(0.42, -0.8), Pt(0.46, -0.4)], closed: true), cloth(c.lighter(0.06)))
            let brim = [Pt(-0.86, -0.5), Pt(-0.46, -0.62 + x * 0.2), Pt(x, back ? -0.78 : -0.86), Pt(0.46, -0.62 - x * 0.2), Pt(0.86, -0.5)]
            // A feather, tucked in behind the brim.
            let f = on(1.3, -0.6, 0.5).0
            b.fill(.smooth([f, f + Pt(0.06, -0.28), f + Pt(0.24, -0.52 + 0.02 * sin(t * 2)), f + Pt(0.4, -0.5), f + Pt(0.32, -0.2), f + Pt(0.12, 0.04)], closed: true), .linear([Stop(RGBA("#D9573F"), 0), Stop(RGBA("#FF9F7A"), 1)], from: f, to: f + Pt(0.4, -0.5)))
            b.fill(.smooth(brim + [Pt(0.52, -0.26), Pt(x * 0.8, back ? -0.24 : -0.14), Pt(-0.52, -0.26)], closed: true), cloth(c.lighter(0.12), Pt(-0.3, -0.7), 1.1))
            b.stroke(.smooth(brim), gold, 0.05)
            let (p, k) = on(0, -0.46, 0.5)
            if k > 0.15 {
                let n = b.at(p, scale: 0.13), w = RGBA("#FFF6E6")
                for s in [-1.0, 1] { n.stroke(Outline([.move(Pt(-1.2 * k * s, 0.2)), .line(Pt(1.2 * k * s, 1.1))]), w, 0.24) }
                n.fill(.ellipse(Pt(0, -0.2), 0.85 * k, 0.8), w); n.fill(.box(-0.42 * k, 0.3, 0.84 * k, 0.5, 0.14), w)
                for s in [-1.0, 1] { n.fill(.ellipse(Pt(s * 0.34 * k, -0.12), 0.22 * k, 0.26), c) }
            }
        case "divehelm": helmet(b, turn)
        default: seaHat(b, key, turn, t)
        }
    }

    private static func feelers(_ b: Brush, _ turn: Double, _ t: Double, back: Bool) {
        for i in 0..<10 {
            let a = Double(i) * .pi / 5 + 0.3 + turn, k = cos(a)
            // Never down over your eyes: in front, only the ones at the sides.
            guard (k < 0) == back, back || abs(sin(a)) > 0.8 || cos(turn) < 0 else { continue }
            let x = 0.66 * sin(a), s = 0.07 * sin(t * 1.7 + Double(i) * 1.3), long = 0.5 + 0.14 * sin(Double(i) * 2.2)
            b.stroke(.smooth([Pt(x, -0.24), Pt(x * 1.06 + s, -0.24 + long * 0.4), Pt(x * 1.04 - s, -0.24 + long * 0.75), Pt(x * 1.1 + s * 1.4, -0.24 + long)]), i % 2 == 0 ? RGBA("#FFC4E6", 0.9) : RGBA("#D88BE8", 0.9), 0.05)
        }
    }

    static func wreath(_ b: Brush, _ turn: Double, _ t: Double, back: Bool, tilt: Double = 0.09) {
        let greens = ["#3E8F4E", "#6BB35A", "#2D6E4A", "#8CC265"].map { RGBA($0) }
        for i in 0..<20 {
            let a = Double(i) * .pi / 10 + turn, k = cos(a), s = i % 2 == 0 ? -1.0 : 1
            guard (k < 0) == back else { continue }
            let p = Pt(0.61 * sin(a), -0.42 + tilt * k), c = greens[i % 4].darker(back ? 0.35 : 0)
            let tip = p + Pt(0.08 + 0.12 * k, s * (0.17 + 0.02 * sin(t * 1.4 + Double(i)))), mid = (p + tip) * 0.5
            b.fill(.smooth([p + Pt(-0.08, 0), mid + Pt(-0.075, 0), tip, mid + Pt(0.075, 0.01), p + Pt(0.06, 0.02)], closed: true), c)
            b.stroke(Outline([.move(p), .line(tip)]), c.lighter(0.35).alpha(0.7), 0.015)
        }
        guard !back else { return }
        // Starfish and pearls.
        for (i, a) in [-0.85, 0.25, 1.15, 2.4, 3.6, 4.4].enumerated() {
            let k = cos(a + turn), p = Pt(0.63 * sin(a + turn), -0.41 + tilt * k)
            guard k > 0.1 else { continue }
            if i % 2 == 0 { LoungeArt.star(b, p, 0.115, RGBA("#FF9F6B")) } else { b.fill(.circle(p, 0.065), cloth(RGBA("#F6EEF8"), p + Pt(-0.03, -0.03), 0.12)) }
        }
    }

    // MARK: The big copper one

    private static let copper = RGBA("#C97B45"), brass = RGBA("#F0C060")

    static func helmetBack(_ b: Brush) { b.fill(.circle(Pt(0, -0.04), 0.84), RGBA("#3A2418")) }

    private static func helmet(_ b: Brush, _ turn: Double) {
        let c = Pt(0, -0.04), w = Pt(0.5 * sin(turn), 0.06), rx = 0.5 * max(0, cos(turn) * 1.1 - 0.05), ry = 0.47, open = rx > 0.02
        // All round, with a hole to look out of: the hole is drawn the other way round, so it's left empty.
        var shell = Outline.circle(c, 0.84)
        if open { shell.steps += Outline.smooth((0..<16).map { let a = -Double($0) * .pi / 8; return Pt(w.x + rx * cos(a), w.y + ry * sin(a)) }, closed: true).steps }
        b.fill(shell, .radial([Stop(copper.lighter(0.55), 0), Stop(copper.lighter(0.1), 0.3), Stop(copper.darker(0.25), 0.7), Stop(copper.darker(0.6), 1)], center: c + Pt(-0.3, -0.42), radius: 1.45))
        // Little windows at the sides and one behind.
        for a in [-1.35, 1.35, .pi] {
            let q = cos(a + turn), p = Pt(0.72 * sin(a + turn), 0.02)
            guard q > 0.12 else { continue }
            b.fill(.ellipse(p, 0.2 * q, 0.2), RGBA("#14303C")); b.stroke(.ellipse(p, 0.2 * q, 0.2), brass, 0.06)
            b.stroke(Outline([.move(p + Pt(0, -0.18)), .line(p + Pt(0, 0.18))]), brass.darker(0.1), 0.025)
        }
        if open {
            b.fill(.ellipse(w, rx, ry), .linear([Stop(RGBA("#BFEFFF", 0.3), 0), Stop(RGBA("#BFEFFF", 0.05), 0.5), Stop(RGBA("#0B2A3A", 0.2), 1)], from: w + Pt(-0.3, -0.4), to: w + Pt(0.3, 0.4)))
            b.stroke(.arc(w, min(rx, ry) * 0.78, .pi * 1.1, .pi * 1.4), RGBA.white.alpha(0.7), 0.045)
            b.stroke(.ellipse(w, rx + 0.03, ry + 0.03), brass.darker(0.35), 0.13)
            b.stroke(.ellipse(w, rx + 0.03, ry + 0.03), brass, 0.085)
            for i in 0..<8 { let a = Double(i) * .pi / 4 + 0.39; b.fill(.circle(w + Pt((rx + 0.03) * cos(a), (ry + 0.03) * sin(a)), 0.026), brass.lighter(0.55)) }
        }
        b.fill(.box(-0.12, -0.99, 0.24, 0.16, 0.05), .linear([Stop(brass.lighter(0.4), 0), Stop(brass.darker(0.4), 1)], from: Pt(-0.12, 0), to: Pt(0.12, 0)))
        // The collar it's bolted to.
        b.fill(.smooth([Pt(-0.58, 0.58), Pt(0, 0.7), Pt(0.58, 0.58), Pt(0.68, 0.76), Pt(0, 0.92), Pt(-0.68, 0.76)], closed: true), .linear([Stop(copper.darker(0.3), 0), Stop(copper.lighter(0.35), 0.3), Stop(copper.darker(0.45), 1)], from: Pt(-0.66, 0), to: Pt(0.66, 0)))
        for x in [-0.46, -0.16, 0.16, 0.46] { b.fill(.circle(Pt(x, 0.79 - 0.1 * x * x), 0.036), brass.lighter(0.4)) }
    }

    // MARK: On your face

    static func face(_ b: Brush, _ key: String, _ turn: Double, _ t: Double) {
        func on(_ a: Double, _ y: Double, _ r: Double = 0.56) -> (Pt, Double) { (Pt(r * sin(a + turn), y), cos(a + turn)) }
        /// Two of something over your eyes, a bridge, and arms going back to your ears.
        func frames(_ c: RGBA, _ wide: Double, _ lens: (Pt, Double) -> Void) {
            for s in [-1.0, 1] {
                let (e, k) = on(s * 0.38, 0.08), (a, z) = on(s * 0.7, 0.05)
                if z > -0.1 { b.stroke(Outline([.move(a), .line(on(s * 1.45, 0.02).0)]), c, wide) }
                if k > 0.15 { lens(e, k) }
            }
            let l = on(-0.1, 0.06).0, (r, k) = on(0.1, 0.06)
            if k > 0 { b.stroke(.smooth([l, (l + r) * 0.5 + Pt(0, -0.03), r]), c, wide) }
        }
        func gleam(_ p: Pt, _ k: Double) { b.stroke(.arc(p, 0.11 * k, .pi * 1.05, .pi * 1.45), RGBA.white.alpha(0.85), 0.026) }
        let gold = RGBA("#F2C45A"), glass = RGBA("#DDF4FF", 0.25)
        switch key {
        case "roundglasses":
            frames(gold, 0.035) { p, k in b.fill(.ellipse(p, 0.165 * k, 0.17), glass); b.stroke(.ellipse(p, 0.165 * k, 0.17), gold, 0.042); gleam(p, k) }
        case "shades":
            let c = RGBA("#282B3A")
            frames(c, 0.05) { p, k in
                b.fill(.smooth([p + Pt(-0.18 * k, -0.11), p + Pt(0.18 * k, -0.11), p + Pt(0.17 * k, 0.05), p + Pt(0.04 * k, 0.13), p + Pt(-0.13 * k, 0.09)], closed: true), .linear([Stop(c, 0), Stop(RGBA("#4A3C78"), 1)], from: p + Pt(0, -0.12), to: p + Pt(0, 0.14)))
                b.stroke(Outline([.move(p + Pt(-0.1 * k, 0.03)), .line(p + Pt(-0.02 * k, -0.07))]), RGBA.white.alpha(0.75), 0.03)
            }
        case "moustache":
            let (m, k) = on(0, 0.215, 0.58), c = RGBA("#5A3520"), w = 0.008 * sin(t * 2)
            guard k > 0.1 else { return }
            for s in [-1.0, 1] {
                b.fill(.smooth([m + Pt(0, -0.035), m + Pt(s * 0.12 * k, -0.045), m + Pt(s * 0.23 * k, 0.02), m + Pt(s * 0.33 * k, -0.06 + w), m + Pt(s * 0.29 * k, 0.05 + w), m + Pt(s * 0.16 * k, 0.085), m + Pt(0, 0.035)], closed: true), .linear([Stop(c.lighter(0.25), 0), Stop(c, 1)], from: m + Pt(0, -0.06), to: m + Pt(0, 0.09)))
            }
        case "snorkel":
            let c = RGBA("#1FA5B8"), (p, k) = on(0, 0.05, 0.4), (h, z) = on(1.2, 0.1, 0.62)
            for s in [-1.0, 1] { let (e, q) = on(s * 0.85, 0.02); if q > 0 { b.stroke(Outline([.move(e), .line(on(s * 1.5, 0).0)]), RGBA("#20303A"), 0.09) } }
            let o = Outline.smooth([p + Pt(-0.4 * k, -0.17), p + Pt(0, -0.2), p + Pt(0.4 * k, -0.17), p + Pt(0.42 * k, 0.05), p + Pt(0.22 * k, 0.16), p + Pt(0, 0.08), p + Pt(-0.22 * k, 0.16), p + Pt(-0.42 * k, 0.05)], closed: true)
            b.fill(o, RGBA("#BFF1FF", 0.32)); b.stroke(o, c.darker(0.25), 0.1); b.stroke(o, c, 0.06)
            b.stroke(Outline([.move(p + Pt(-0.26 * k, 0.02)), .line(p + Pt(-0.14 * k, -0.11))]), RGBA.white.alpha(0.8), 0.035)
            if z > -0.2 {
                let tube: [Pt] = [on(0.1, 0.3).0, on(0.6, 0.38).0, h + Pt(0.05, 0.1), h + Pt(0.08, -0.3), h + Pt(0.06, -0.78)]
                b.stroke(.smooth(tube), RGBA("#C8640F"), 0.12); b.stroke(.smooth(tube), RGBA("#FF9A3C"), 0.08)
                b.stroke(Outline([.move(h + Pt(0.06, -0.66)), .line(h + Pt(0.06, -0.78))]), RGBA("#FFF6E6"), 0.13)
            }
        case "eyepatch":
            let c = RGBA("#34303F"), (e, k) = on(0.38, 0.08, 0.57)
            let strap = [-1.45, -0.7, 0.0, 0.38].map { on($0, -0.3 + 0.38 * max(0, ($0 + 1.2) / 1.58)) }.filter { $0.1 > -0.15 }.map(\.0)
            if strap.count > 1 { b.stroke(.smooth(strap), c, 0.045) }
            let (h, z) = on(1.45, 0.0)
            if z > -0.4, k > 0 { b.stroke(Outline([.move(e), .line(h)]), c, 0.045) }
            if k > 0.15 { b.fill(.smooth([e + Pt(-0.16 * k, -0.11), e + Pt(0.16 * k, -0.11), e + Pt(0.14 * k, 0.07), e + Pt(0, 0.16), e + Pt(-0.14 * k, 0.07)], closed: true), .linear([Stop(c.lighter(0.25), 0), Stop(c, 1)], from: e + Pt(-0.1, -0.12), to: e + Pt(0.1, 0.14))) }
        case "monocle":
            let (e, k) = on(0.38, 0.08, 0.57), sway = 0.025 * sin(t * 1.9)
            guard k > 0.15 else { return }
            b.stroke(.smooth([e + Pt(0.13 * k, 0.12), e + Pt(0.17 * k + sway, 0.34), e + Pt(0.08 * k + sway, 0.54)]), gold.darker(0.1), 0.022)
            b.fill(.ellipse(e, 0.17 * k, 0.175), glass); b.stroke(.ellipse(e, 0.17 * k, 0.175), gold.darker(0.3), 0.06); b.stroke(.ellipse(e, 0.17 * k, 0.175), gold, 0.038)
            gleam(e, k)
        default: break
        }
    }
}
