import Foundation

/// What can stand on the sub that only turns up in one sea each, and what each sea's hat looks like in the window.
extension SubDecor {
    /// The middle of each on the hull, and how big a circle it fills, for the shop.
    static let seaMiddles: [String: (Pt, Double)] = [
        "bookstop": (Pt(0.76, -1.27), 0.56), "megaphone": (Pt(0.92, -1.3), 0.66), "diya": (Pt(0.68, -1.1), 0.5), "abacus": (Pt(0.76, -1.3), 0.6),
        "orrery": (Pt(0.81, -1.18), 0.62), "flask": (Pt(0.68, -1.24), 0.56), "helix": (Pt(0.66, -1.4), 0.72), "globe": (Pt(0.72, -1.2), 0.56),
        "column": (Pt(-0.68, -1.3), 0.62), "dish": (Pt(0.76, -1.26), 0.62), "trident": (Pt(0.68, -1.42), 0.76),
    ]

    /// All of them stand behind the hull, clear of the ring.
    static func seaTopper(_ b: Brush, _ key: String, _ t: Double) {
        switch key {
        case "bookstop": openBook(b.at(Pt(0.7, -0.74), scale: 0.5, angle: 0.16), t)
        case "megaphone": megaphone(b.at(Pt(0.62, -0.78), scale: 0.5, angle: 0.1), t)
        case "diya": diya(b.at(Pt(0.63, -0.8), scale: 0.5, angle: 0.18), t)
        case "abacus": abacus(b.at(Pt(0.66, -0.76), scale: 0.5, angle: 0.18), t)
        case "orrery": orrery(b.at(Pt(0.76, -0.68), scale: 0.5, angle: 0.08), t)
        case "flask": flask(b.at(Pt(0.62, -0.78), scale: 0.5, angle: 0.16), t)
        case "helix": helix(b.at(Pt(0.58, -0.8), scale: 0.5, angle: 0.14), t)
        case "globe": globe(b.at(Pt(0.66, -0.76), scale: 0.5, angle: 0.14), t)
        case "column": column(b.at(Pt(-0.6, -0.78), scale: 0.5, angle: -0.16), t)
        case "dish": dish(b.at(Pt(0.64, -0.77), scale: 0.5, angle: 0.12), t)
        case "trident": trident(b.at(Pt(0.58, -0.8), scale: 0.5, angle: 0.16), t)
        default: break
        }
    }

    /// Rare: only on long dives. Gold, and humming a little.
    private static func trident(_ b: Brush, _ t: Double) {
        let gold = RGBA("#F0B83A"), k = 0.75 + 0.25 * sin(t * 1.7)
        b.light(Pt(0, -1.75), 1.1, RGBA("#7FF0FF", 0.42 * k))
        foot(b, gold, 0.36)
        b.fill(.box(-0.06, -1.5, 0.12, 1.5, 0.03), side(gold, -0.06, 0.12))
        for y in [-0.45, -0.75, -1.3] { b.fill(.box(-0.1, y, 0.2, 0.08, 0.03), side(gold.lighter(0.2), -0.1, 0.2)) }
        for (c, w) in [(gold.darker(0.5), 0.17), (gold, 0.12), (gold.lighter(0.6), 0.035)] { b.stroke(.smooth([Pt(-0.44, -2.02), Pt(-0.42, -1.66), Pt(-0.24, -1.42), Pt(0, -1.36), Pt(0.24, -1.42), Pt(0.42, -1.66), Pt(0.44, -2.02)]), c, w) }
        b.fill(.box(-0.06, -2.1, 0.12, 0.75, 0.02), side(gold, -0.06, 0.12))
        for (x, y) in [(-0.44, -2.0), (0.0, -2.08), (0.44, -2.0)] { b.fill(.polygon([Pt(x - 0.15, y + 0.06), Pt(x, y - 0.32), Pt(x + 0.15, y + 0.06), Pt(x, y)]), side(gold.lighter(0.12), x - 0.15, 0.3)) }
        b.fill(.circle(Pt(0, -1.36), 0.13), .radial([Stop(.white, 0), Stop(RGBA("#59E0F5"), 0.6), Stop(RGBA("#1C7E9A"), 1)], center: Pt(-0.04, -1.4), radius: 0.15))
    }

    private static let brass = RGBA("#E0AC4C"), steel = RGBA("#7F93AB")

    private static func side(_ c: RGBA, _ x: Double, _ w: Double) -> Paint {
        .linear([Stop(c.darker(0.38), 0), Stop(c.lighter(0.48), 0.3), Stop(c, 0.55), Stop(c.darker(0.55), 1)], from: Pt(x, 0), to: Pt(x + w, 0))
    }

    /// What it's bolted to the hull with.
    private static func foot(_ b: Brush, _ c: RGBA, _ w: Double = 0.42) {
        b.fill(.smooth([Pt(-w, 0.34), Pt(-w * 0.86, 0.02), Pt(-w * 0.45, -0.08), Pt(w * 0.45, -0.08), Pt(w * 0.86, 0.02), Pt(w, 0.34), Pt(0, 0.42)], closed: true), side(c, -w, w * 2))
        b.fill(CabinRooms.all([.circle(Pt(-w * 0.55, 0.08), 0.035), .circle(Pt(w * 0.55, 0.08), 0.035)]), c.lighter(0.6))
    }

    // MARK: Stories

    private static func openBook(_ b: Brush, _ t: Double) {
        let leather = RGBA("#7A3FA0"), paper = RGBA("#FFF6DF"), ink = RGBA("#5B4A5E")
        foot(b, brass)
        b.fill(.box(-0.07, -0.62, 0.14, 0.6, 0.04), side(brass, -0.07, 0.14))
        let n = b.at(Pt(0, -0.62 + 0.012 * sin(t * 1.4)))
        // The cover, then a thick half of pages either side.
        for s in [-1.0, 1] {
            n.fill(.smooth([Pt(0, 0.06), Pt(s * 0.4, -0.02), Pt(s * 0.9, -0.12), Pt(s * 0.93, -0.98), Pt(s * 0.42, -0.92), Pt(0, -0.82)], closed: true), leather.darker(s > 0 ? 0.25 : 0))
        }
        func page(_ x: Double, _ v: Double) -> Pt { Pt(x * 0.84, -0.03 - 0.78 * v - 0.13 * sin(abs(x) * 2.1) - 0.01 * abs(x)) }
        func half(_ s: Double, _ low: Double) -> Outline {
            let across: [Double] = [0, 0.2, 0.45, 0.75, 1]
            let bottom = across.map { page($0 * s, 0) + Pt(0, low) }, top = across.reversed().map { page($0 * s, 1) }
            return .polygon(bottom + top)
        }
        n.fill(CabinRooms.all([half(-1, 0.05), half(1, 0.05)]), paper.darker(0.3))
        n.fill(half(-1, 0), .linear([Stop(paper, 0), Stop(.white, 0.6), Stop(paper.darker(0.35), 1)], from: Pt(-0.84, 0), to: .zero))
        n.fill(half(1, 0), .linear([Stop(paper.darker(0.4), 0), Stop(paper, 0.35), Stop(paper.darker(0.12), 1)], from: .zero, to: Pt(0.84, 0)))
        var lines: [(Pt, Pt)] = []
        for i in 0..<6 {
            let v = 0.14 + 0.13 * Double(i)
            lines.append((page(-0.84, v), page(-0.5, v))); lines.append((page(-0.5, v), page(i == 0 ? -0.36 : -0.16, v)))
            if i < 3 { lines.append((page(0.16, v), page(0.5, v))); lines.append((page(0.5, v), page(i == 0 ? 0.6 : 0.84, v))) }
        }
        n.stroke(CabinRooms.lines(lines), ink.alpha(0.6), 0.028)
        // The picture: a small boat, a big moon.
        let c = page(0.5, 0.72)
        n.fill(.box(c.x - 0.25, c.y - 0.16, 0.5, 0.33, 0.03), RGBA("#33548F")); n.fill(.circle(c + Pt(0.12, -0.06), 0.06), RGBA("#FFE39A"))
        n.fill(.polygon([c + Pt(-0.16, 0.06), c + Pt(0.06, 0.06), c + Pt(0.01, 0.12), c + Pt(-0.11, 0.12)]), RGBA("#F0805A")); n.fill(.polygon([c + Pt(-0.05, 0.05), c + Pt(-0.05, -0.1), c + Pt(0.05, 0.04)]), paper)
        // One page going over, from right to left.
        let q = min(1, (t / 3.4).truncatingRemainder(dividingBy: 1) * 1.8), e = q * q * (3 - 2 * q)
        if e > 0.01, e < 0.99 {
            let x = cos(.pi * e), up = sin(.pi * e)
            let mid = Pt(x * 0.44 + 0.1 * up, -0.13 - 0.2 * up), far = Pt(x * 0.84, -0.12 - 0.34 * up), tall = Pt(0, -0.78)
            n.fill(.smooth([Pt(0, -0.03), mid, far, far + tall, mid + tall, Pt(0, -0.81)], closed: true), .linear([Stop(paper.darker(0.28), 0), Stop(.white, 0.5), Stop(paper.darker(0.1), 1)], from: Pt(0, 0), to: far))
        }
        let w = 0.03 * sin(t * 1.8)
        n.stroke(.smooth([Pt(0, -0.8), Pt(0.02, -0.3), Pt(-0.02, 0.06), Pt(0.05 + w, 0.3)]), RGBA("#E5483F"), 0.05)
    }

    // MARK: Words

    private static func megaphone(_ b: Brush, _ t: Double) {
        let red = RGBA("#EE5A4E"), cream = RGBA("#FFF4E0"), shout = (t / 2.6).truncatingRemainder(dividingBy: 1), kick = 0.035 * sin(min(1, shout * 3) * .pi)
        foot(b, steel)
        b.stroke(.smooth([Pt(0, 0), Pt(-0.02, -0.4), Pt(0.02, -0.72)]), steel.darker(0.2), 0.13)
        b.stroke(.smooth([Pt(-0.03, 0), Pt(-0.05, -0.4), Pt(-0.01, -0.7)]), steel.lighter(0.5), 0.03)
        let n = b.at(Pt(0.06, -0.98), angle: -0.3 + 0.04 * sin(t * 0.9) - kick)
        n.stroke(.smooth([Pt(-0.12, 0.12), Pt(-0.1, 0.36), Pt(0.08, 0.36), Pt(0.12, 0.16)]), RGBA("#3A4353"), 0.075)
        n.fill(.box(-0.5, -0.17, 0.3, 0.34, 0.09), .linear([Stop(RGBA("#6B7789"), 0), Stop(RGBA("#2A313D"), 1)], from: Pt(0, -0.17), to: Pt(0, 0.17)))
        let shade: (RGBA) -> Paint = { c in .linear([Stop(c.darker(0.12), 0), Stop(c.lighter(0.45), 0.28), Stop(c, 0.52), Stop(c.darker(0.45), 1)], from: Pt(0, -0.42), to: Pt(0, 0.44)) }
        n.fill(.smooth([Pt(-0.3, -0.18), Pt(0.1, -0.2), Pt(0.5, -0.33), Pt(0.78, -0.52), Pt(0.78, 0.52), Pt(0.5, 0.33), Pt(0.1, 0.2), Pt(-0.3, 0.18)], closed: true), shade(red))
        n.fill(.polygon([Pt(-0.02, -0.19), Pt(0.14, -0.21), Pt(0.14, 0.21), Pt(-0.02, 0.19)]), shade(cream))
        n.fill(.ellipse(Pt(0.8, 0), 0.17, 0.54), shade(cream))
        n.fill(.ellipse(Pt(0.82, 0), 0.125, 0.46), .linear([Stop(red.darker(0.72), 0), Stop(red.darker(0.35), 1)], from: Pt(0.7, -0.3), to: Pt(0.92, 0.3)))
        n.fill(.ellipse(Pt(0.77, 0), 0.05, 0.14), RGBA("#FFD27A"))
        // Letters come out, and drift off to find a sentence.
        let shapes: [[Pt]] = [[Pt(-0.5, 0.6), Pt(0, -0.6), Pt(0.5, 0.6), Pt(0.27, 0.1), Pt(-0.27, 0.1)], [Pt(0.45, -0.6), Pt(-0.4, -0.6), Pt(-0.4, 0), Pt(0.25, 0), Pt(-0.4, 0), Pt(-0.4, 0.6), Pt(0.45, 0.6)], [Pt(-0.45, 0.6), Pt(-0.45, -0.6), Pt(0, 0.1), Pt(0.45, -0.6), Pt(0.45, 0.6)]]
        for i in 0..<3 {
            let q = (t / 4.2 + Double(i) / 3).truncatingRemainder(dividingBy: 1), a = min(1, min(q * 6, (1 - q) * 3)), y = (Double(i) - 1) * 0.42 * q
            let l = n.at(Pt(0.92 + 0.62 * q, y + 0.05 * sin(q * 9)), scale: 0.13 + 0.12 * q, angle: 0.3 + 0.35 * sin(t * 1.3 + Double(i) * 2))
            l.stroke(Outline([.move(shapes[i][0])] + shapes[i].dropFirst().map { .line($0) }), RGBA(["#FFE08A", "#FFB3C4", "#A8ECFF"][i], a), 0.3)
        }
    }

    // MARK: Verses

    private static func diya(_ b: Brush, _ t: Double) {
        let clay = RGBA("#C8623A"), gold = RGBA("#FFD36B")
        foot(b, brass, 0.46)
        b.fill(.smooth([Pt(-0.2, 0), Pt(-0.08, -0.16), Pt(-0.2, -0.3), Pt(0.2, -0.3), Pt(0.08, -0.16), Pt(0.2, 0)], closed: true), side(brass, -0.2, 0.4))
        // Marigolds, all round the plate.
        var petals: [Outline] = [], hearts: [Outline] = []
        for i in 0..<7 { let x = (Double(i) - 3) * 0.23, p = Pt(x, -0.27 - 0.04 * (1 - x * x)); for j in 0..<7 { petals.append(.circle(p + .polar(Double(j) * 0.9, 0.075), 0.05)) }; hearts.append(.circle(p, 0.05)) }
        b.fill(.ellipse(Pt(0, -0.28), 0.86, 0.1), side(brass, -0.86, 1.72))
        let flame = Pt(0.52, -0.86), a = sin(t * 9.1) * sin(t * 3.7), lean = 0.05 * sin(t * 2.3) + 0.025 * a, tall = 0.56 + 0.045 * a
        b.light(flame + Pt(0, -0.24), 1.15, RGBA("#FFB04A", 0.5 + 0.06 * a))
        // A bowl with a lip pinched out for the wick.
        b.fill(.smooth([Pt(-0.66, -0.78), Pt(-0.58, -0.5), Pt(-0.28, -0.3), Pt(0.2, -0.3), Pt(0.48, -0.52), Pt(0.74, -0.84), Pt(0.4, -0.76), Pt(0, -0.72)], closed: true), .radial([Stop(clay.lighter(0.5), 0), Stop(clay, 0.45), Stop(clay.darker(0.55), 1)], center: Pt(0.2, -0.72), radius: 0.95))
        b.fill(.smooth([Pt(-0.66, -0.79), Pt(-0.3, -0.88), Pt(0.2, -0.88), Pt(0.74, -0.86), Pt(0.3, -0.72), Pt(-0.3, -0.7)], closed: true), clay.lighter(0.25))
        b.fill(.smooth([Pt(-0.56, -0.79), Pt(-0.26, -0.85), Pt(0.2, -0.85), Pt(0.58, -0.85), Pt(0.24, -0.75), Pt(-0.26, -0.73)], closed: true), .linear([Stop(RGBA("#7A3A12"), 0), Stop(gold, 1)], from: Pt(-0.5, 0), to: Pt(0.55, 0)))
        // Painted by hand.
        let loops: [Outline] = (0..<5).map { i -> Outline in let x = -0.4 + 0.19 * Double(i); return .smooth([Pt(x - 0.09, -0.61), Pt(x, -0.5), Pt(x + 0.09, -0.61)]) }
        b.stroke(CabinRooms.all(loops), RGBA("#FFF3DC"), 0.028)
        b.fill(CabinRooms.all((0..<5).map { i -> Outline in .circle(Pt(-0.4 + 0.19 * Double(i), -0.61), 0.03) }), gold)
        b.fill(CabinRooms.all(petals), .linear([Stop(RGBA("#FFC23C"), 0), Stop(RGBA("#E87514"), 1)], from: Pt(0, -0.42), to: Pt(0, -0.16)))
        b.fill(CabinRooms.all(hearts), RGBA("#C94F10"))
        b.stroke(.smooth([Pt(0.3, -0.8), Pt(0.42, -0.83), flame]), RGBA("#FFF1D6"), 0.05)
        func tongue(_ w: Double, _ h: Double) -> Outline {
            let q = lean * h / 0.5, base = flame + Pt(0, 0.04)
            let edge: [Pt] = [base, base + Pt(-w, -h * 0.26), base + Pt(-w * 0.6 + q * 0.4, -h * 0.62), base + Pt(q, -h), base + Pt(w * 0.6 + q * 0.4, -h * 0.62), base + Pt(w, -h * 0.26)]
            return .smooth(edge, closed: true)
        }
        b.fill(tongue(0.16, tall), .linear([Stop(RGBA("#FF6A1E"), 0), Stop(RGBA("#FFAA32"), 0.55), Stop(RGBA("#FFE07A"), 1)], from: flame + Pt(0, -tall), to: flame))
        b.fill(tongue(0.09, tall * 0.62), RGBA("#FFF6C8")); b.fill(tongue(0.045, tall * 0.2), RGBA("#7FB6FF", 0.85))
    }

    // MARK: Numbers

    private static func abacus(_ b: Brush, _ t: Double) {
        let wood = RGBA("#B5713C"), inks = ["#F2574A", "#FFC23C", "#48C08A", "#4B9BEA"].map { RGBA($0) }
        foot(b, wood.darker(0.25), 0.5)
        b.fill(CabinRooms.all([.box(-0.76, -1.66, 0.15, 1.66, 0.06), .box(0.61, -1.66, 0.15, 1.66, 0.06)]), .linear([Stop(wood.lighter(0.4), 0), Stop(wood, 0.5), Stop(wood.darker(0.45), 1)], from: Pt(-0.7, -1.6), to: Pt(0.7, 0)))
        b.stroke(CabinRooms.lines((0..<4).map { i -> (Pt, Pt) in let y = -1.36 + 0.33 * Double(i); return (Pt(-0.62, y), Pt(0.62, y)) }), RGBA("#D7E0E8"), 0.034)
        // It counts in fives: the bottom row fastest, and each full row moves one on the row above.
        let count = t / 1.5, whole = count.rounded(.down), slide = min(1, (count - whole) * 3), ease = slide * slide * (3 - 2 * slide)
        var shines: [Outline] = []
        for row in 0..<4 {
            let y = -1.36 + 0.33 * Double(row), step = pow(5, Double(3 - row))
            func digit(_ n: Double) -> Double { (n / step).rounded(.down).truncatingRemainder(dividingBy: 5) }
            let was = digit(whole + 87), now = digit(whole + 88)
            var beads: [Outline] = []
            for i in 0..<5 {
                let k = Double(i), rest = -0.5 + 0.155 * k, over = rest + 0.38
                // From the right-hand end, however many it's got to.
                let a = k >= 5 - was ? over : rest, z = k >= 5 - now ? over : rest, x = a + (z - a) * ease
                beads.append(.ellipse(Pt(x, y), 0.075, 0.125)); shines.append(.ellipse(Pt(x - 0.022, y - 0.055), 0.02, 0.032))
            }
            b.fill(CabinRooms.all(beads), .linear([Stop(inks[row].lighter(0.35), 0), Stop(inks[row], 0.45), Stop(inks[row].darker(0.5), 1)], from: Pt(0, y - 0.13), to: Pt(0, y + 0.13)))
        }
        b.fill(CabinRooms.all(shines), RGBA.white.alpha(0.75))
        b.fill(CabinRooms.all([.box(-0.84, -1.76, 1.68, 0.17, 0.07), .box(-0.84, -0.16, 1.68, 0.17, 0.07)]), .linear([Stop(wood.lighter(0.45), 0), Stop(wood, 0.5), Stop(wood.darker(0.4), 1)], from: Pt(-0.8, 0), to: Pt(0.84, 0)))
        b.stroke(CabinRooms.lines([(Pt(-0.76, -1.72), Pt(0.7, -1.72)), (Pt(-0.76, -0.12), Pt(0.7, -0.12))]), RGBA.white.alpha(0.3), 0.02)
        // A bubble rests on the top rail, waiting to be counted.
        let q = (t / 4.5).truncatingRemainder(dividingBy: 1), p = Pt(0.3 + 0.05 * sin(t * 2), -1.86 - 0.35 * max(0, q - 0.5) * 2), a = q > 0.8 ? (1 - q) * 5 : min(1, q * 6)
        b.fill(.circle(p, 0.1), RGBA("#CFF3FF", 0.25 * a)); b.stroke(.circle(p, 0.1), RGBA("#DDF6FF", 0.8 * a), 0.022)
    }

    // MARK: Forces

    private static func orrery(_ b: Brush, _ t: Double) {
        let sun = Pt(0, -1.2)
        foot(b, brass)
        b.fill(.smooth([Pt(-0.12, 0), Pt(-0.045, -0.2), Pt(-0.045, -1.1), Pt(0.045, -1.1), Pt(0.045, -0.2), Pt(0.12, 0)], closed: true), side(brass, -0.08, 0.16))
        b.fill(.ellipse(Pt(0, -0.55), 0.13, 0.075), side(brass, -0.13, 0.26))
        let far: [(r: Double, pace: Double, off: Double)] = [(0.5, 1.5, 0.6), (0.78, 0.92, 2.4), (1.08, 0.55, 5.2)]
        func place(_ r: Double, _ a: Double) -> Pt { let x = r * cos(a), y = 0.42 * r * sin(a); return sun + Pt(x * 0.985 + y * 0.17, y * 0.985 - x * 0.17) }
        func half(_ from: Double) -> Outline { CabinRooms.all(far.map { f in .smooth((0...12).map { place(f.r, from + .pi * Double($0) / 12) }) }) }
        func planet(_ i: Int, _ front: Bool) {
            let f = far[i], a = t * f.pace + f.off, p = place(f.r, a)
            guard (sin(a) > 0) == front else { return }
            let r = [0.12, 0.165, 0.2][i] * (1 + 0.14 * sin(a)), c = RGBA(["#F28C5A", "#4FA8F0", "#EBC27C"][i])
            // Lit from the sun's side.
            let lit = p + (sun - p).unit * (r * 0.5)
            let ring = b.at(p, angle: -0.35)
            func band(_ from: Double) { ring.stroke(.smooth((0...8).map { let q = from + .pi * Double($0) / 8; return Pt(r * 1.75 * cos(q), r * 0.5 * sin(q)) }), RGBA("#FFE9BE"), 0.045) }
            if i == 2 { band(.pi) }
            b.fill(.circle(p, r), .radial([Stop(c.lighter(0.5), 0), Stop(c, 0.5), Stop(c.darker(0.6), 1)], center: lit, radius: r * 1.6))
            if i == 1 {
                b.fill(.smooth([p + Pt(-0.07, -0.05), p + Pt(0.02, -0.08), p + Pt(0.04, 0), p + Pt(-0.03, 0.05)], closed: true), RGBA("#7FD08A", 0.9))
                b.fill(.circle(p + Pt(0.27 * cos(t * 3), 0.12 * sin(t * 3)), 0.04), RGBA("#EDEFF5"))
            }
            if i == 2 { band(0) }
        }
        b.stroke(half(.pi), brass.darker(0.35), 0.026)
        for i in 0..<3 { planet(i, false) }
        b.light(sun, 0.85, RGBA("#FFC04D", 0.5 + 0.05 * sin(t * 2.2)))
        b.fill(star(sun, 0.33, 0.78, points: 12, turn: t * 0.2), RGBA("#FFB02E"))
        b.fill(.circle(sun, 0.25), .radial([Stop(RGBA("#FFFBE0"), 0), Stop(RGBA("#FFD54A"), 0.6), Stop(RGBA("#F08A1E"), 1)], center: sun + Pt(-0.06, -0.07), radius: 0.33))
        b.stroke(half(0), brass.lighter(0.25), 0.03)
        for i in 0..<3 { planet(i, true) }
    }

    // MARK: Potions

    private static func flask(_ b: Brush, _ t: Double) {
        let goo = RGBA("#8E5BE8"), glass = RGBA("#DDF6FF")
        foot(b, steel)
        b.light(Pt(0, -0.6), 0.95, goo.alpha(0.4 + 0.06 * sin(t * 2)))
        b.fill(.ellipse(Pt(0, -0.1), 0.62, 0.1), side(steel, -0.62, 1.24))
        let body = Outline.smooth([Pt(-0.15, -1.45), Pt(-0.15, -1.05), Pt(-0.36, -0.7), Pt(-0.62, -0.28), Pt(-0.54, -0.1), Pt(0, -0.07), Pt(0.54, -0.1), Pt(0.62, -0.28), Pt(0.36, -0.7), Pt(0.15, -1.05), Pt(0.15, -1.45)], closed: true)
        b.fill(body, .linear([Stop(glass.alpha(0.42), 0), Stop(glass.alpha(0.14), 0.5), Stop(glass.alpha(0.32), 1)], from: Pt(-0.6, 0), to: Pt(0.6, 0)))
        // What's in it, and it's awake.
        let s = 0.025 * sin(t * 2.4)
        b.fill(.smooth([Pt(-0.355, -0.64 + s), Pt(-0.18, -0.67 - s), Pt(0.12, -0.63 + s), Pt(0.355, -0.64 - s), Pt(0.57, -0.28), Pt(0.5, -0.14), Pt(0, -0.11), Pt(-0.5, -0.14), Pt(-0.57, -0.28)], closed: true), .linear([Stop(RGBA("#F59AF0"), 0), Stop(goo, 0.5), Stop(goo.darker(0.45), 1)], from: Pt(0, -0.66), to: Pt(0, -0.1)))
        var bubbles: [Outline] = [], shines: [Outline] = []
        for i in 0..<9 {
            let k = Double(i), q = (t * 0.33 + k * 0.37).truncatingRemainder(dividingBy: 1), high = i % 3 == 0 ? 1.75 : 0.62
            let y = -0.16 - (high - 0.16) * q, room = y > -1.0 ? 0.42 + 0.44 * max(-0.7, y + 0.3) : 0.09
            let p = Pt(sin(k * 2.7) * room + 0.03 * sin(t * 3 + k), y), r = (0.03 + 0.012 * Double(i % 4)) * (q > 0.9 ? (1 - q) * 10 : 1)
            bubbles.append(.circle(p, r)); shines.append(.circle(p + Pt(-r * 0.3, -r * 0.3), r * 0.3))
        }
        b.fill(CabinRooms.all(bubbles), RGBA("#FFD6FB", 0.75)); b.fill(CabinRooms.all(shines), .white)
        let peep = (t / 5.5).truncatingRemainder(dividingBy: 1), open = peep > 0.95 ? 0.12 : 1.0, look = 0.028 * sin(t * 0.8)
        b.fill(CabinRooms.all([.ellipse(Pt(-0.13, -0.38), 0.095, 0.105 * open), .ellipse(Pt(0.13, -0.38), 0.095, 0.105 * open)]), .white)
        if open > 0.5 { b.fill(CabinRooms.all([.circle(Pt(-0.12 + look, -0.37), 0.05), .circle(Pt(0.14 + look, -0.37), 0.05)]), RGBA("#2A1548")) }
        b.stroke(.smooth([Pt(-0.05, -0.23), Pt(0, -0.205), Pt(0.05, -0.23)]), RGBA("#2A1548"), 0.028)
        b.stroke(body, glass.alpha(0.8), 0.035)
        b.stroke(.smooth([Pt(-0.08, -1.36), Pt(-0.08, -1.04), Pt(-0.27, -0.7), Pt(-0.46, -0.36)]), RGBA.white.alpha(0.75), 0.045)
        // Measured out, once.
        b.stroke(CabinRooms.lines([(Pt(0.25, -0.6), Pt(0.35, -0.6)), (Pt(0.32, -0.48), Pt(0.42, -0.48)), (Pt(0.39, -0.36), Pt(0.49, -0.36))]), RGBA.white.alpha(0.8), 0.026)
        b.fill(.box(-0.23, -1.55, 0.46, 0.11, 0.05), .linear([Stop(.white, 0), Stop(glass.darker(0.25), 1)], from: Pt(0, -1.55), to: Pt(0, -1.44)))
    }

    // MARK: Life

    private static func helix(_ b: Brush, _ t: Double) {
        foot(b, RGBA("#4E9A6E"))
        let tall = 1.75, spin = t * 0.8, wide = 0.34
        func at(_ v: Double, _ s: Double) -> (Pt, Double) { let a = v * 8.2 + spin + (s > 0 ? 0 : .pi); return (Pt(wide * sin(a) * (0.72 + 0.28 * sin(.pi * v)), -0.1 - tall * v), cos(a)) }
        // The steps, two halves each: A with T, C with G.
        let inks = ["#FF6F6F", "#FFD05A", "#5FC8FF", "#8EE07A"].map { RGBA($0) }
        var steps: [[(Pt, Pt)]] = [[], [], [], []]
        for i in 0..<13 {
            let v = 0.04 + 0.92 * Double(i) / 12, p = at(v, 1).0, q = at(v, -1).0, m = (p + q) * 0.5, k = [0, 2, 1, 3, 2, 0][i % 6], pair = [1, 0, 3, 2][k]
            steps[k].append((p, m)); steps[pair].append((m, q))
        }
        func strands(front: Bool) {
            for s in [1.0, -1] {
                let n = 56
                var o = Outline()
                for i in 0..<n {
                    let p = at(Double(i) / Double(n), s), q = at(Double(i + 1) / Double(n), s)
                    if (p.1 + q.1 > 0) == front { o.steps += [.move(p.0), .line(q.0)] }
                }
                let c = RGBA(s > 0 ? "#FF8A5C" : "#3FD0B8").darker(front ? 0 : 0.42)
                b.stroke(o, c.darker(0.4), front ? 0.135 : 0.1); b.stroke(o, c, front ? 0.095 : 0.07)
                if front { b.at(Pt(-0.018, -0.012)).stroke(o, c.lighter(0.6).alpha(0.8), 0.025) }
            }
        }
        strands(front: false)
        for i in 0..<4 { b.stroke(CabinRooms.lines(steps[i]), inks[i], 0.062) }
        strands(front: true)
        // What it's the instructions for.
        let n = b.at(Pt(0.02 * sin(t * 1.1), -2.06 + 0.025 * sin(t * 1.9)), scale: 0.17)
        n.stroke(.circle(Pt(0, -1.3), 0.14), RGBA("#C7D6E6"), 0.1)
        n.fill(.box(-0.35, -1.18, 0.7, 0.4, 0.1), RGBA("#C9871F")); n.fill(CabinRooms.all([.box(-1.45, -0.18, 0.5, 0.36, 0.1), .box(0.95, -0.18, 0.5, 0.36, 0.1)]), RGBA("#C9871F"))
        n.fill(.circle(.zero, 1), .radial([Stop(RGBA("#FFE79A"), 0), Stop(RGBA("#FFC02E"), 0.5), Stop(RGBA("#9A5A10"), 1)], center: Pt(-0.35, -0.4), radius: 1.5))
        n.fill(.circle(.zero, 0.52), RGBA("#FFF6D0")); n.stroke(.circle(.zero, 0.54), RGBA("#5C6C80"), 0.16)
    }

    // MARK: Maps

    /// Roughly right, as (east, north) in degrees.
    private static let lands: [[(Double, Double)]] = [
        [(-15, 20), (-5, 35), (12, 36), (30, 31), (42, 12), (51, 11), (40, -5), (35, -22), (20, -34), (13, -18), (9, 3), (-8, 5)],
        [(-78, 8), (-60, 10), (-36, -6), (-42, -22), (-58, -36), (-70, -53), (-74, -30), (-81, -5)],
        [(-165, 65), (-125, 70), (-85, 68), (-58, 52), (-80, 30), (-97, 20), (-84, 10), (-105, 20), (-122, 38), (-130, 55)],
        [(-9, 38), (0, 50), (10, 60), (30, 70), (70, 72), (85, 50), (88, 22), (78, 8), (70, 22), (56, 26), (48, 30), (35, 38), (15, 40)],
        [(68, 72), (110, 74), (170, 66), (142, 52), (122, 38), (118, 22), (105, 10), (98, 18), (86, 22), (80, 50)],
        [(114, -22), (132, -12), (143, -12), (153, -27), (142, -38), (116, -34)],
        [(-50, 62), (-22, 70), (-35, 83), (-60, 78)], [(130, 32), (142, 44), (141, 36)], [(-6, 50), (1, 52), (-4, 58)], [(47, -14), (50, -16), (45, -25)],
    ]

    private static func globe(_ b: Brush, _ t: Double) {
        let c = Pt(0, -0.98), r = 0.68, sea = RGBA("#2F86D6"), spin = t * 0.45 + 0.4
        foot(b, brass)
        b.fill(.smooth([Pt(-0.17, 0), Pt(-0.05, -0.1), Pt(-0.07, -0.24), Pt(0.07, -0.24), Pt(0.05, -0.1), Pt(0.17, 0)], closed: true), side(brass, -0.17, 0.34))
        // It leans, as the real one does.
        let n = b.at(c, angle: 0.41)
        n.fill(CabinRooms.all([.circle(Pt(0, -0.79), 0.055), .circle(Pt(0, 0.79), 0.055)]), brass.lighter(0.3))
        n.fill(.circle(.zero, r), sea)
        /// Where it is, and whether it's round the back.
        func spot(_ e: Double, _ north: Double) -> (Pt, Double) { let a = e * .pi / 180 + spin, l = north * .pi / 180; return (Pt(cos(l) * sin(a), -sin(l)), cos(l) * cos(a)) }
        var rings: [Outline] = []
        for y in [-0.5, 0, 0.5] { rings.append(.smooth([Pt(-r * (1 - y * y).squareRoot(), y * r), Pt(r * (1 - y * y).squareRoot(), y * r)])) }
        for i in 0..<6 {
            let line = (0...8).map { spot(Double(i) * 60, -80 + 20 * Double($0)) }
            if line[4].1 > 0 { rings.append(.smooth(line.map { $0.0 * r })) }
        }
        n.stroke(CabinRooms.all(rings), RGBA.white.alpha(0.2), 0.016)
        for (i, land) in lands.enumerated() {
            let pts = land.map { spot($0.0, $0.1) }
            guard pts.contains(where: { $0.1 > 0.05 }) else { continue }
            // Whatever's gone over the edge stops at the edge.
            n.fill(.polygon(pts.map { ($0.1 >= 0 ? $0.0 : $0.0.unit) * (r * 0.995) }), RGBA(["#6CBF5E", "#4FAE62", "#8CC265", "#A6C765", "#7DBB5B", "#E0B45C", "#F4FAFF", "#6CBF5E", "#6CBF5E", "#6CBF5E"][i]))
        }
        n.fill(CabinRooms.all([.ellipse(Pt(0, -r * 0.955), 0.19, 0.035), .ellipse(Pt(0, r * 0.945), 0.22, 0.04)]), RGBA("#F4FAFF"))
        // You, somewhere in the Atlantic.
        let you = spot(-32, 14)
        if you.1 > 0.15 { let p = you.0 * r; n.stroke(CabinRooms.lines([(p, p + Pt(0, -0.2))]), RGBA("#FFF6E6"), 0.028); n.fill(.polygon([p + Pt(0, -0.24), p + Pt(0.17, -0.17), p + Pt(0, -0.1)]), RGBA("#F0403A")) }
        b.fill(.circle(c, r), .radial([Stop(RGBA.white.alpha(0.5), 0), Stop(RGBA.white.alpha(0), 0.35), Stop(RGBA("#04102A", 0.12), 0.6), Stop(RGBA("#04102A", 0.72), 1)], center: c + Pt(-0.26, -0.3), radius: 1.12))
        n.stroke(.arc(.zero, 0.79, -.pi / 2, .pi / 2), brass.darker(0.45), 0.1); n.stroke(.arc(.zero, 0.79, -.pi / 2, .pi / 2), brass.lighter(0.15), 0.06)
    }

    // MARK: Ages

    private static func column(_ b: Brush, _ t: Double) {
        let stone = RGBA("#E6DCC6"), dark = RGBA("#8D8068")
        // The bit that's come off, lying beside it.
        b.fill(.smooth([Pt(-0.98, 0.44), Pt(-0.94, 0.02), Pt(-0.66, -0.12), Pt(-0.44, 0.06), Pt(-0.42, 0.4)], closed: true), .linear([Stop(stone.lighter(0.2), 0), Stop(stone.darker(0.5), 1)], from: Pt(-0.9, -0.1), to: Pt(-0.4, 0.3)))
        b.stroke(CabinRooms.lines([(Pt(-0.82, 0.02), Pt(-0.84, 0.3)), (Pt(-0.68, -0.04), Pt(-0.69, 0.3)), (Pt(-0.55, 0.02), Pt(-0.54, 0.3))]), dark.alpha(0.6), 0.035)
        let across = side(stone, -0.52, 1.04)
        b.fill(.box(-0.54, -0.12, 1.08, 0.5, 0.04), across)
        b.fill(.box(-0.47, -0.28, 0.94, 0.17, 0.08), across)
        // Broken off on the slant.
        func w(_ y: Double) -> Double { 0.36 + 0.04 * (y + 1.6) / 1.4 }
        let top: [Pt] = [Pt(-0.36, -1.66), Pt(-0.24, -1.58), Pt(-0.13, -1.66), Pt(0.0, -1.46), Pt(0.12, -1.5), Pt(0.22, -1.32), Pt(0.36, -1.28)]
        b.fill(.polygon(top.map { $0 + Pt(0, -0.1) + Pt($0.x * -0.12, 0) } + top.reversed()), stone.lighter(0.35))
        b.fill(.polygon(top + [Pt(w(-0.26), -0.26), Pt(-w(-0.26), -0.26)]), side(stone, -0.4, 0.8))
        let flutes: [(Double, Double)] = [(-0.29, -1.52), (-0.18, -1.52), (-0.05, -1.47), (0.09, -1.4), (0.2, -1.22), (0.3, -1.18)]
        b.stroke(CabinRooms.lines(flutes.map { (Pt($0.0, $0.1), Pt($0.0 * 1.1, -0.36)) }), dark.alpha(0.65), 0.045)
        b.stroke(CabinRooms.lines(flutes.map { (Pt($0.0 + 0.033, $0.1), Pt($0.0 * 1.1 + 0.033, -0.36)) }), RGBA.white.alpha(0.45), 0.016)
        b.stroke(Outline([.move(Pt(0.37, -0.95)), .line(Pt(0.22, -0.88)), .line(Pt(0.16, -0.76)), .line(Pt(0.03, -0.72)), .line(Pt(-0.02, -0.58))]), RGBA("#5E533F"), 0.028)
        // A vine that's taken two thousand years to get this far.
        let vine: [Pt] = [Pt(-0.44, -0.12), Pt(-0.24, -0.4), Pt(0.12, -0.52), Pt(0.36, -0.72), Pt(0.3, -0.98)]
        b.stroke(.smooth(vine), RGBA("#3C7A4A"), 0.04)
        var leaves: [Outline] = []
        for (i, p) in vine.enumerated() {
            for s in [-1.0, 1] { let a = Double(i) * 1.1 + s * 1.2 + 0.08 * sin(t * 1.2 + Double(i)), d = Pt.polar(a, 0.17), e = Pt.polar(a + .pi / 2, 0.05); leaves.append(.smooth([p, p + d * 0.5 + e, p + d, p + d * 0.5 - e], closed: true)) }
        }
        b.fill(CabinRooms.all(leaves), RGBA("#67B36A"))
        // It lives here now. It waves.
        let s = Pt(0.12, -1.56), wave = 0.09 * sin(t * 2.4)
        starfish(b, s, 0.34, -.pi / 2 + 0.2 + wave, RGBA("#FF7F50"))
        let near = s + Pt(0, 0.0)
        b.fill(CabinRooms.all([.ellipse(near + Pt(-0.055, -0.03), 0.028, 0.038), .ellipse(near + Pt(0.055, -0.03), 0.028, 0.038)]), RGBA("#3A1710"))
        b.stroke(.smooth([near + Pt(-0.045, 0.04), near + Pt(0, 0.075), near + Pt(0.045, 0.04)]), RGBA("#3A1710"), 0.022)
    }

    // MARK: Signals

    private static func dish(_ b: Brush, _ t: Double) {
        let white = RGBA("#EAF0F6"), dark = RGBA("#56657A")
        foot(b, steel)
        b.fill(.polygon([Pt(-0.2, 0), Pt(-0.08, -0.75), Pt(0.08, -0.75), Pt(0.2, 0)]), side(steel, -0.2, 0.4))
        b.stroke(CabinRooms.lines([(Pt(-0.16, -0.12), Pt(0.12, -0.4)), (Pt(0.16, -0.12), Pt(-0.12, -0.4)), (Pt(-0.11, -0.45), Pt(0.09, -0.68))]), dark.darker(0.35), 0.035)
        // It looks slowly from one side to the other, always a bit upwards.
        let a = 0.25 + 0.75 * sin(t * 0.42), lift = 0.5 + 0.1 * sin(t * 0.27)
        let way = Pt(sin(a) * cos(lift), -sin(lift)), facing = cos(a) * cos(lift), c = Pt(0, -1.02) + way * 0.1, r = 0.78
        b.fill(.circle(Pt(0, -0.8), 0.15), side(dark, -0.15, 0.3))
        let n = b.at(c, angle: atan2(way.y, way.x)), thin = max(0.2, facing)
        // Seen square on it's a circle: the more it looks away, the thinner it gets.
        n.fill(.ellipse(Pt(-0.12 * (1.15 - facing), 0), r * (thin + 0.1), r), .linear([Stop(dark, 0), Stop(dark.darker(0.5), 1)], from: Pt(0, r), to: Pt(0, -r)))
        b.fill(oval(c, way, r * thin, r), .radial([Stop(white.darker(0.42), 0), Stop(white.darker(0.12), 0.45), Stop(white.lighter(0.6), 0.85), Stop(white, 1)], center: c + Pt(-0.16, -0.24) + way * -0.2, radius: 1.12))
        n.stroke(CabinRooms.all([0.34, 0.66].map { k in .ellipse(Pt(-0.1 * (1 - k), 0), r * thin * k, r * k) }), dark.alpha(0.3), 0.018)
        n.stroke(CabinRooms.lines((0..<6).map { i -> (Pt, Pt) in let q = Double(i) * .pi / 3 + 0.3; return (Pt(-0.08, 0), Pt(r * thin * cos(q), r * sin(q)) * 0.98) }), dark.alpha(0.22), 0.016)
        n.stroke(.ellipse(.zero, r * thin, r), white.lighter(0.5), 0.045)
        // Three legs out to the bit that listens.
        let ear = c + way * 0.72, u = way.unit, v = Pt(-u.y, u.x)
        let angles: [Double] = [0.4, 2.5, 4.6]
        let legs = angles.map { q -> (Pt, Pt) in
            let x = u * (r * thin * 0.9 * cos(q)), y = v * (r * 0.9 * sin(q))
            return (c + x + y, ear)
        }
        b.stroke(CabinRooms.lines(legs), dark.darker(0.1), 0.032)
        for i in 0..<2 {
            let q = (t / 2.8 + Double(i) / 2).truncatingRemainder(dividingBy: 1), far = 0.62 - 0.48 * q, dir = atan2(way.y, way.x)
            b.stroke(.arc(ear, far, dir - 0.5, dir + 0.5), RGBA("#8CF5E4", 0.75 * sin(.pi * q)), 0.035, glow: true)
        }
        b.fill(.circle(ear, 0.085), .radial([Stop(RGBA("#FFD9D2"), 0), Stop(RGBA("#F0503F"), 0.5), Stop(RGBA("#8E231C"), 1)], center: ear + Pt(-0.03, -0.03), radius: 0.12))
        b.light(ear, 0.3, RGBA("#FF6A5C", 0.35 + 0.35 * sin(t * 2.6)))
    }

    /// An ellipse turned so that its first radius lies along `way`.
    private static func oval(_ c: Pt, _ way: Pt, _ rx: Double, _ ry: Double) -> Outline {
        let u = way.unit, v = Pt(-u.y, u.x)
        let edge: [Pt] = (0..<16).map { i -> Pt in
            let a = Double(i) * .pi / 8, p = u * (rx * cos(a)), q = v * (ry * sin(a))
            return c + p + q
        }
        return .smooth(edge, closed: true)
    }

    // MARK: In the window

    /// The same as `dressed`: one ink, round a head 0.135 by 0.15.
    static func seaDressed(_ b: Brush, _ ink: RGBA, _ key: String, _ t: Double) {
        let bowl = Outline.smooth([Pt(-0.17, -0.06), Pt(-0.15, -0.17), Pt(0, -0.24), Pt(0.15, -0.17), Pt(0.17, -0.06), Pt(0, -0.05)], closed: true)
        switch key {
        case "quillcap":
            b.fill(.smooth([Pt(-0.16, -0.08), Pt(-0.23, -0.16), Pt(-0.13, -0.24), Pt(0.04, -0.25), Pt(0.17, -0.18), Pt(0.16, -0.08), Pt(0, -0.06)], closed: true), ink)
            b.fill(.smooth([Pt(0.13, -0.08), Pt(0.12, -0.2), Pt(0.17, -0.33), Pt(0.29, -0.42), Pt(0.27, -0.28), Pt(0.2, -0.16)], closed: true), ink)
            b.stroke(CabinRooms.lines([(Pt(0.15, -0.14), Pt(0.12, -0.03))]), ink, 0.016)
        case "paperhat": b.fill(CabinRooms.all([.polygon([Pt(-0.17, -0.12), Pt(0, -0.38), Pt(0.17, -0.12)]), .polygon([Pt(-0.27, -0.09), Pt(-0.2, -0.17), Pt(0.2, -0.17), Pt(0.27, -0.09), Pt(0, -0.05)])]), ink)
        case "pagri":
            b.fill(.smooth([Pt(-0.17, -0.05), Pt(-0.215, -0.15), Pt(-0.16, -0.26), Pt(0, -0.31), Pt(0.16, -0.26), Pt(0.215, -0.15), Pt(0.17, -0.05), Pt(0, -0.1)], closed: true), ink)
            b.stroke(.smooth([Pt(0.16, -0.06), Pt(0.21, 0.04), Pt(0.2 + 0.01 * sin(t * 1.3), 0.19)]), ink, 0.055)
            b.stroke(CabinRooms.all([.smooth([Pt(-0.19, -0.12), Pt(0, -0.155), Pt(0.18, -0.22)]), .smooth([Pt(0.19, -0.12), Pt(0.03, -0.15)])]), RGBA("#FFDFA0", 0.55), 0.011)
        case "cubehat":
            b.fill(.polygon([Pt(-0.17, -0.31), Pt(-0.03, -0.36), Pt(0.17, -0.31), Pt(0.17, -0.12), Pt(0.03, -0.07), Pt(-0.17, -0.12)]), ink)
            b.stroke(CabinRooms.lines([(Pt(-0.17, -0.31), Pt(0.03, -0.27)), (Pt(0.03, -0.27), Pt(0.17, -0.31)), (Pt(0.03, -0.27), Pt(0.03, -0.07)), (Pt(-0.17, -0.215), Pt(0.03, -0.17)), (Pt(0.03, -0.17), Pt(0.17, -0.215)), (Pt(-0.075, -0.29), Pt(-0.075, -0.095))]), RGBA("#FFDFA0", 0.6), 0.011)
        case "atomhat":
            b.fill(bowl, ink); b.fill(.circle(Pt(0, -0.305), 0.032), ink)
            for i in 0..<3 { b.at(Pt(0, -0.305), angle: Double(i) * .pi / 3 + 0.26).stroke(.ellipse(.zero, 0.105, 0.036), ink, 0.012) }
        case "labgoggles":
            b.stroke(CabinRooms.lines([(Pt(-0.02, -0.14), Pt(-0.05, -0.23)), (Pt(0.02, -0.14), Pt(0.02, -0.25)), (Pt(0.05, -0.14), Pt(0.09, -0.22))]), ink, 0.022)
            b.fill(.box(-0.165, -0.165, 0.33, 0.115, 0.05), ink)
            b.fill(CabinRooms.all([.ellipse(Pt(-0.075, -0.107), 0.057, 0.036), .ellipse(Pt(0.075, -0.107), 0.057, 0.036)]), RGBA("#FFDFA0", 0.75))
        case "mushroomcap":
            b.fill(.smooth([Pt(-0.27, -0.07), Pt(-0.22, -0.2), Pt(0, -0.33), Pt(0.22, -0.2), Pt(0.27, -0.07), Pt(0, -0.05)], closed: true), ink)
            b.fill(CabinRooms.all([.ellipse(Pt(-0.13, -0.15), 0.036, 0.032), .ellipse(Pt(0.03, -0.21), 0.044, 0.036), .ellipse(Pt(0.16, -0.13), 0.028, 0.026)]), RGBA("#FFDFA0", 0.75))
        case "explorerhat":
            b.fill(.smooth([Pt(-0.31, -0.17), Pt(-0.2, -0.13), Pt(0, -0.12), Pt(0.2, -0.13), Pt(0.31, -0.15), Pt(0.18, -0.06), Pt(0, -0.04), Pt(-0.18, -0.06)], closed: true), ink)
            b.fill(.smooth([Pt(-0.14, -0.1), Pt(-0.12, -0.25), Pt(-0.06, -0.285), Pt(0, -0.26), Pt(0.06, -0.285), Pt(0.12, -0.25), Pt(0.14, -0.1)], closed: true), ink)
            b.stroke(CabinRooms.lines([(Pt(-0.13, -0.135), Pt(0.13, -0.135))]), RGBA("#FFDFA0", 0.55), 0.013)
        case "crestedhelm":
            b.fill(bowl, ink)
            // The crest from the side, with light between the bristles.
            let mid = Pt(-0.01, -0.08), from = Double.pi * 0.98, each = Double.pi * 0.76 / 9
            func rim(_ i: Int, _ r: Double) -> Pt { mid + Pt.polar(from + each * Double(i), r) }
            let outer: [Pt] = (0...9).map { rim($0, 0.315) }, inner: [Pt] = (0...9).reversed().map { rim($0, 0.16) }
            b.fill(.polygon(outer + inner), ink)
            b.stroke(CabinRooms.lines((1..<9).map { i -> (Pt, Pt) in (rim(i, 0.235), rim(i, 0.31)) }), RGBA("#FFDFA0", 0.6), 0.01)
            b.stroke(.arc(mid, 0.195, from, from + each * 9), RGBA("#FFDFA0", 0.8), 0.014)
            b.fill(CabinRooms.all([.polygon([Pt(-0.16, -0.08), Pt(-0.08, -0.08), Pt(-0.09, 0.1), Pt(-0.13, 0.08)]), .polygon([Pt(0.16, -0.08), Pt(0.08, -0.08), Pt(0.09, 0.1), Pt(0.13, 0.08)])]), ink)
            b.stroke(.smooth([Pt(-0.15, -0.105), Pt(0, -0.085), Pt(0.15, -0.105)]), RGBA("#FFDFA0", 0.55), 0.012)
        case "antennahat":
            b.fill(bowl, ink)
            b.stroke(CabinRooms.lines([(Pt(-0.02, -0.22), Pt(-0.15, -0.345)), (Pt(0.02, -0.22), Pt(0.15, -0.345))]), ink, 0.018)
            b.fill(CabinRooms.all([.circle(Pt(-0.15, -0.345), 0.026), .circle(Pt(0.15, -0.345), 0.026)]), ink)
            b.fill(CabinRooms.all((0..<4).map { i -> Outline in let h = 0.02 + 0.017 * Double(i); return .box(-0.062 + 0.034 * Double(i), -0.09 - h, 0.022, h, 0.004) }), RGBA("#FFDFA0", 0.75))
        default: break
        }
    }
}
