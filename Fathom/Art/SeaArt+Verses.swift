import Foundation

/// Lantern Sea: a palace with every lamp lit, lotuses, and the night the diyas were all set afloat.
extension SeaArt {
    private static let stone = RGBA("#E2A07A"), flame = RGBA("#FFC257"), marigold = RGBA("#FF9A2E"), rani = RGBA("#E8508F"), brass = RGBA("#E9B65A")

    static func verses(_ b: Brush, _ p: Place) {
        let s = SeaStage(b, p), W = s.width
        s.pass(every: 470, far: 0.85, from: 380, up: 240, down: 200) { palace($0, s, $1) }
        for right in [false, true] {
            s.edge(right: right, every: 640, far: 0.16, from: right ? 590 : 340, up: 330, down: 250) { b, i in
                switch (right, i % 2 == 0) {
                case (false, true): jharokha(b, s)
                case (false, false): lampTower(b, s)
                case (true, true): lotuses(b, s)
                case (true, false): paisleys(b, s)
                }
            }
        }
        s.pass(every: 300, far: 0.45, from: 95, up: 70, down: 50) { b, i in
            let right = i % 2 == 0, f = Double(i)
            diya(b.at(Pt((right ? W - 58 - 30 * any(i, 1) : 56 + 30 * any(i, 1)) + 10 * sin(s.t * 0.24 + f), 5 * sin(s.t * 0.6 + f)), scale: 0.85 + 0.3 * any(i, 2), angle: 0.06 * sin(s.t * 0.7 + f)), s, f)
        }
        s.pass(every: 640, far: 0.36, from: 150, up: 110, down: 90) { b, i in
            let right = i % 2 == 0, x = right ? W - 74 : 88.0
            hanging(b.at(Pt(x, 0), angle: 0.05 * sin(s.t * 0.5 + Double(i))), s, ["अ", "क", "ह"][((i % 3) + 3) % 3])
        }
        s.pass(every: 640, far: 0.3, from: 590, up: 60, down: 80) { b, i in
            star(b.at(Pt(i % 2 == 0 ? 44 : W - 44, 6 * sin(s.t * 0.4 + Double(i))), angle: 0.07 * sin(s.t * 0.55)), s)
        }
        petals(s)
    }

    // MARK: Shapes

    /// An arch with a scalloped edge, standing on y = 0 with its middle over 0.
    private static func cusped(_ w: Double, _ h: Double, _ jamb: Double, bulge: Double = 0.42) -> Outline {
        let n = 9
        let pts = (0...n).map { (k: Int) -> Pt in
            let a = Double.pi * Double(k) / Double(n), peak = pow(sin(a), 5) * h * 0.06
            return Pt(-cos(a) * w / 2, -jamb - (h - jamb) * 0.94 * sin(a) - peak)
        }
        var steps: [Outline.Step] = [.move(Pt(-w / 2, 0)), .line(pts[0])]
        for k in 0..<n {
            let d = pts[k + 1] - pts[k], out = Pt(d.y, -d.x) * bulge
            steps.append(.curve(pts[k] + out, pts[k + 1] + out, pts[k + 1]))
        }
        return Outline(steps + [.line(Pt(w / 2, 0)), .close])
    }

    private static func dome(_ w: Double, _ h: Double) -> Outline {
        Outline([.move(Pt(-w * 0.42, 0)), .curve(Pt(-w * 0.66, -h * 0.3), Pt(-w * 0.42, -h * 0.66), Pt(0, -h)), .curve(Pt(w * 0.42, -h * 0.66), Pt(w * 0.66, -h * 0.3), Pt(w * 0.42, 0)), .close])
    }

    private static func petal(_ angle: Double, _ long: Double, _ wide: Double) -> Outline {
        Outline([.move(.zero), .curve(Pt(-wide, -long * 0.3), Pt(-wide * 0.8, -long * 0.75), Pt(0, -long)), .curve(Pt(wide * 0.8, -long * 0.75), Pt(wide, -long * 0.3), .zero), .close]).placed(.zero, angle: angle)
    }

    /// Marigolds on a string.
    private static func garland(_ b: Brush, _ s: SeaStage, _ paths: [[Pt]], _ r: Double) {
        var a: [Outline] = [], c: [Outline] = [], hearts: [Outline] = [], n = 0
        for p in paths { for q in p {
            hearts.append(.circle(q + Pt(r * 0.15, -r * 0.25), r * 0.38))
            let f = Outline.smooth((0..<8).map { (m: Int) -> Pt in q + Pt.polar(Double(m) * .pi / 4, m % 2 == 0 ? r : r * 0.78) }, closed: true); if n % 4 == 3 { c.append(f) } else { a.append(f) }; n += 1 } }
        b.fill(CabinRooms.all(a), s.wet(marigold))
        b.fill(CabinRooms.all(c), s.wet(rani))
        b.fill(CabinRooms.all(hearts), s.wet(RGBA("#FFD98A")))
    }

    private static func tongue(_ at: Pt, _ h: Double, _ lean: Double) -> Outline {
        Outline([.move(at), .curve(at + Pt(-h * 0.42, -h * 0.18), at + Pt(-h * 0.2 + lean * 0.4, -h * 0.62), at + Pt(lean, -h)), .curve(at + Pt(h * 0.2 + lean * 0.4, -h * 0.62), at + Pt(h * 0.42, -h * 0.18), at), .close])
    }

    // MARK: Far off

    private static func palace(_ b: Brush, _ s: SeaStage, _ i: Int) {
        let W = s.width, m = Pt(W / 2, -150)
        // A mandala, turning like a slow moon
        var rings: [Outline] = [.circle(.zero, 58), .circle(.zero, 104)]
        for n in 0..<16 { let a = Double(n) * .pi / 8; rings.append(petal(a, 50, 9)); rings.append(petal(0, 44, 13).placed(.polar(a - .pi / 2, 60), angle: a)) }
        b.at(m, angle: s.t * 0.02 * (i % 2 == 0 ? 1 : -1)).stroke(CabinRooms.all(rings), s.ink.lighter(0.4).alpha(0.13), 1.3)
        var walls: [Outline] = [.box(-10, 0, W + 20, 200, 0)], open: [Outline] = [], tips: [(Pt, Pt)] = []
        for (x, w, up, big) in [(0.06, 74.0, 118.0, 1.0), (0.94, 78, 126, 1), (0.28, 44, 62, 0.7), (0.72, 44, 58, 0.7), (0.5, 56, 34, 0.8)] {
            let c = W * x
            walls.append(.box(c - w / 2, -up, w, up + 4, 2)); walls.append(dome(w * 0.95, w * 0.92).placed(Pt(c, -up)))
            walls.append(.box(c - w / 2 - 5, -up - 3, w + 10, 6, 2)); tips.append((Pt(c, -up - w * 0.8), Pt(c, -up - w * 0.92 - 13)))
            open.append(cusped(w * 0.56, up * 0.62 * big + 12, up * 0.3).placed(Pt(c, -4)))
        }
        for n in 0..<8 { open.append(cusped(W / 13, 74, 36).placed(Pt(W * (Double(n) + 0.5) / 8, 88))) }
        b.fill(CabinRooms.all(walls), s.ghost(0.24, -210, 390))
        b.stroke(CabinRooms.lines(tips), s.ghost(0.4, -240, 300), 1.8)
        b.fill(CabinRooms.all(open), .linear([Stop(flame.alpha(0.26), 0), Stop(flame.alpha(0.03), 1)], from: Pt(0, -80), to: Pt(0, 92)), glow: true)
    }

    private static func petals(_ s: SeaStage) {
        s.pass(every: 260, far: 0.5, from: 30, up: 130, down: 130) { b, i in
            var o: [Outline] = []
            for n in 0..<9 {
                let k = i * 13 + n, f = Double(n), e = any(k, 1) * 0.3, x = (n % 2 == 0 ? e : 1 - e) * s.width
                o.append(petal(any(k, 3) * 6 + 0.4 * sin(s.t * 0.4 + f), 11 + 5 * any(k, 5), 4).placed(Pt(x + 14 * sin(s.t * 0.28 + f), -120 + f * 28 + 6 * sin(s.t * 0.5 + f))))
            }
            b.fill(CabinRooms.all(o), s.wet(i % 2 == 0 ? rani.lighter(0.25) : marigold.lighter(0.2), 0.12))
        }
    }

    // MARK: Drifting

    private static func diya(_ b: Brush, _ s: SeaStage, _ f: Double) {
        let lick = 1 + 0.09 * sin(s.t * 5 + f) + 0.05 * sin(s.t * 8.3 + f * 2), lean = 2 * sin(s.t * 1.7 + f)
        b.light(Pt(0, -20), 78, flame.alpha(0.42 * s.glow))
        var skirt: [Outline] = []
        for n in 0..<7 { skirt.append(petal(-1.75 + Double(n) * 0.583, 37, 10).placed(Pt(0, 9))) }
        b.fill(CabinRooms.all(skirt), .radial([Stop(s.wet(rani.darker(0.3)), 0), Stop(s.wet(rani.lighter(0.3)), 1)], center: Pt(0, 9), radius: 38))
        b.fill(Outline([.move(Pt(-27, -7)), .curve(Pt(-22, 14), Pt(-10, 18), Pt(0, 18)), .curve(Pt(10, 18), Pt(22, 14), Pt(31, -11)), .curve(Pt(16, 0), Pt(-14, 0), Pt(-27, -7)), .close]), .linear([Stop(s.wet(RGBA("#F08A4A")), 0), Stop(s.wet(RGBA("#7E3020")), 1)], from: Pt(0, -8), to: Pt(0, 18)))
        b.fill(CabinRooms.all((-3...3).map { (n: Int) -> Outline in let f = Double(n); return .circle(Pt(f * 6.4, 7.5 - f * f * 0.45), 1.7) }), s.wet(RGBA("#FFE3A3")))
        b.fill(.ellipse(Pt(1, -6), 26, 5), s.lit(RGBA("#FFB55A")))
        b.fill(tongue(Pt(2, -5), 32 * lick, lean), .linear([Stop(s.lit(RGBA("#FF7A2E")), 0), Stop(s.lit(flame), 0.5), Stop(s.lit(RGBA("#FFE9A8")), 1)], from: Pt(2, -5), to: Pt(2, -38)))
        b.fill(tongue(Pt(2, -6), 17 * lick, lean * 0.4), s.lit(RGBA("#FFFBE6")))
    }

    /// A letter for a lantern, on a string of marigolds.
    private static func hanging(_ b: Brush, _ s: SeaStage, _ c: String) {
        b.stroke(CabinRooms.lines([(Pt(0, -108), Pt(0, -26))]), .linear([Stop(brass.alpha(0), 0), Stop(s.wet(brass), 0.6)], from: Pt(0, -108), to: Pt(0, -26)), 1.4)
        garland(b, s, [(0..<5).map { Pt(0, -76 + Double($0) * 10.5) }], 5)
        b.light(Pt(0, 2), 84, flame.alpha(0.34 * s.glow))
        let o = Letterform.shape(c).placed(Pt(0, 32), 0.98)
        b.fill(CabinRooms.all([o.placed(Pt(-3, 3)), o.placed(Pt(-1.5, 1.5))]), s.wet(RGBA("#8A3A1E")))
        b.fill(o, .linear([Stop(s.lit(RGBA("#FFF3C4")), 0), Stop(s.lit(flame), 0.5), Stop(s.lit(marigold), 1)], from: Pt(0, -22), to: Pt(0, 34)))
    }

    /// The paper lantern that goes up at Diwali.
    private static func star(_ b: Brush, _ s: SeaStage) {
        var tails: [Outline] = []
        for n in 0..<7 { let x = -16.5 + Double(n) * 5.5; tails.append(.ribbon((0...4).map { (m: Int) -> Pt in let f = Double(m); return Pt(x + f * 1.6 * sin(s.t * 1.1 - f * 0.8 + Double(n) * 0.3), 24 + f * 12) }) { _ in 4 }) }
        b.fill(CabinRooms.all(tails), .linear([Stop(s.wet(rani), 0), Stop(s.wet(marigold), 0.6), Stop(marigold.alpha(0.1), 1)], from: Pt(0, 24), to: Pt(0, 74)))
        b.light(.zero, 74, rani.mix(flame, 0.5).alpha(0.4 * s.glow))
        let pts = (0..<16).map { (n: Int) -> Pt in .polar(Double(n) * .pi / 8 - .pi / 2, n % 2 == 0 ? 35 : 24) }
        b.fill(.polygon(pts), .radial([Stop(s.lit(RGBA("#FFF1BE")), 0), Stop(s.lit(marigold), 0.5), Stop(s.lit(rani.darker(0.1)), 1)], center: .zero, radius: 36))
        var folds: [(Pt, Pt)] = [], knobs: [Outline] = [.circle(.zero, 5)]
        for n in 0..<16 { folds.append((.zero, pts[n])); folds.append((pts[n], pts[(n + 1) % 16])); if n % 2 == 0 { knobs.append(.circle(pts[n], 2.6)) } }
        b.stroke(CabinRooms.lines(folds), s.wet(brass.lighter(0.3)).alpha(0.8), 1.3)
        b.fill(CabinRooms.all(knobs), s.wet(brass.lighter(0.4)))
    }

    // MARK: At the edges

    /// The window the queen looks out of.
    private static func jharokha(_ edge: Brush, _ s: SeaStage) {
        let b = edge.at(Pt(40, 0)), c = stone.mix(s.ink, 0.22), pale = c.lighter(0.3)
        // Underneath, a lotus carved upside down
        for (n, w) in [(3, 34.0), (2, 62), (1, 92), (0, 118)] {
            let y = 40 + Double(n) * 27, k = 7 - n
            var row: [Outline] = []
            for m in 0..<k { let x = (Double(m) + 0.5) / Double(k) * w - w / 2; row.append(petal(.pi + x * -0.008, 42, w / Double(k) * 0.72).placed(Pt(x, y - 4))) }
            b.fill(CabinRooms.all(row), .linear([Stop(s.wet(c.darker(0.62)), 0), Stop(s.wet(c.darker(0.08 + 0.13 * Double(n))), 1)], from: Pt(0, y), to: Pt(0, y + 38)))
            b.stroke(CabinRooms.all(row), s.wet(brass).alpha(0.45), 1)
        }
        // Domes
        for (x, w, y) in [(-46.0, 30.0, -204.0), (46, 30, -204), (0, 66, -214)] {
            let d = b.at(Pt(x, y))
            d.stroke(CabinRooms.lines([(Pt(0, -w * 0.8), Pt(0, -w * 1.02 - 18))]), s.wet(brass), 2.4)
            d.fill(CabinRooms.all([.circle(Pt(0, -w * 1.02), w * 0.075), .circle(Pt(0, -w * 1.02 - 8), w * 0.05)]), s.wet(brass.lighter(0.3)))
            d.fill(dome(w, w * 0.96), s.side(pale, -w * 0.55, w * 1.1))
            if w > 40 { d.stroke(CabinRooms.all([-0.6, -0.22, 0.22, 0.6].map { (k: Double) -> Outline in Outline([.move(Pt(k * w * 0.42, 0)), .curve(Pt(k * w * 0.72, -w * 0.3), Pt(k * w * 0.44, -w * 0.64), Pt(0, -w * 0.94))]) }), s.wet(c.darker(0.4)).alpha(0.6), 1.3) }
            d.fill(.box(-w * 0.5, -3, w, 7, 2), s.side(brass, -w * 0.5, w))
        }
        var little: [Outline] = [], dark: [Outline] = []
        for x in [-46.0, 46] { little.append(.box(x - 13, -200, 26, 30, 1)); dark.append(cusped(15, 24, 10).placed(Pt(x, -172))) }
        for x in [-18.0, 0, 18] { dark.append(cusped(14, 30, 14).placed(Pt(x, -172))) }
        b.fill(CabinRooms.all(little + [.box(-30, -211, 60, 42, 1)]), s.side(c, -60, 120))
        b.fill(CabinRooms.all(dark), .linear([Stop(s.lit(flame), 0), Stop(s.lit(RGBA("#C2502A")), 1)], from: Pt(0, -200), to: Pt(0, -172)))
        // The room
        b.fill(.box(-56, -168, 112, 200, 2), s.side(c, -56, 112))
        b.fill(cusped(78, 146, 74), s.wet(c.darker(0.5)))
        b.fill(cusped(68, 138, 72), .radial([Stop(s.lit(RGBA("#FFF0BE")), 0), Stop(s.lit(flame), 0.3), Stop(s.lit(RGBA("#C44A2C")), 0.75), Stop(s.lit(RGBA("#5C1836")), 1)], center: Pt(0, -84), radius: 86))
        b.stroke(cusped(68, 138, 72), s.wet(brass.lighter(0.2)), 2)
        b.stroke(CabinRooms.lines([(Pt(0, -132), Pt(0, -98))]), s.wet(RGBA("#5C1836")), 1.5)
        b.fill(.smooth([Pt(-9, -96), Pt(-6, -82), Pt(0, -76), Pt(6, -82), Pt(9, -96), Pt(0, -101)], closed: true), s.lit(RGBA("#FFFBE6")))
        b.light(Pt(4, -86), 120, flame.alpha(0.42 * s.glow))
        // Pillars
        for x in [-48.0, 48] {
            b.fill(CabinRooms.all([.box(x - 5, -150, 10, 124, 3), .box(x - 9, -160, 18, 9, 2), .box(x - 7, -151, 14, 6, 2), .box(x - 8, -36, 16, 12, 3), .ellipse(Pt(x, -92), 7, 9)]), s.side(pale, x - 9, 18))
        }
        // A screen cut from one piece of stone
        b.fill(.box(-58, -34, 116, 62, 3), s.side(c.lighter(0.12), -58, 116))
        var holes: [Outline] = []
        for r in 0..<3 { for n in 0..<9 where r != 1 || n < 8 {
            let q = Pt(-48 + Double(n) * 12 + (r == 1 ? 6 : 0), -20 + Double(r) * 16)
            holes.append(.polygon((0..<8).map { (m: Int) -> Pt in q + Pt.polar(Double(m) * .pi / 4, m % 2 == 0 ? 6.4 : 3.2) }))
        } }
        b.fill(CabinRooms.all(holes), .linear([Stop(s.lit(flame), 0), Stop(s.lit(RGBA("#A03A34")), 1)], from: Pt(0, -28), to: Pt(0, 22)))
        b.fill(CabinRooms.all([.box(-64, -40, 128, 8, 3), .box(-66, 26, 132, 14, 4)]), s.side(pale, -66, 132))
        // The sunshade
        b.fill(Outline([.move(Pt(-52, -176)), .line(Pt(52, -176)), .curve(Pt(58, -166), Pt(70, -158), Pt(82, -154)), .line(Pt(80, -147)), .line(Pt(-80, -147)), .line(Pt(-82, -154)), .curve(Pt(-70, -158), Pt(-58, -166), Pt(-52, -176)), .close]), s.side(pale.lighter(0.1), -80, 160))
        b.stroke(CabinRooms.lines([(Pt(-80, -148), Pt(80, -148))]), s.wet(c.darker(0.5)), 2)
        let sway = 2 * sin(s.t * 0.6)
        var strings: [[Pt]] = []
        for (a, z) in [(-74.0, -26.0), (-26, 26), (26, 74)] { strings.append((0...7).map { (n: Int) -> Pt in let f = Double(n) / 7; return Pt(a + (z - a) * f + sway * sin(f * .pi), -141 + 21 * sin(f * .pi)) }) }
        strings.append((0..<7).map { (n: Int) -> Pt in let f = Double(n); return Pt(76 + sway * f * 0.35, -138 + f * 8) })
        garland(b, s, strings, 4.3)
    }

    /// A tower with nothing to do but hold lamps.
    private static func lampTower(_ edge: Brush, _ s: SeaStage) {
        let b = edge.at(Pt(38, 0)), c = stone.mix(RGBA("#8B6A9E"), 0.4).mix(s.ink, 0.15)
        b.fill(.smooth([Pt(-70, 48), Pt(66, 48), Pt(46, 92), Pt(14, 150), Pt(-20, 200), Pt(-70, 210)], closed: true), .linear([Stop(s.wet(c.darker(0.5)), 0), Stop(s.dark.alpha(0.15), 1)], from: Pt(0, 46), to: Pt(0, 205)))
        b.fill(CabinRooms.all([.box(-64, 32, 132, 20, 3), .box(-50, 14, 104, 20, 3), .box(-36, -4, 76, 20, 3)]), .linear([Stop(s.wet(c.lighter(0.2)), 0), Stop(s.wet(c.darker(0.5)), 1)], from: Pt(0, -4), to: Pt(0, 52)))
        b.stroke(CabinRooms.lines([(Pt(-64, 33), Pt(66, 33)), (Pt(-50, 15), Pt(52, 15)), (Pt(-36, -3), Pt(38, -3))]), s.wet(c.lighter(0.55)), 1.5)
        b.fill(Outline.polygon([Pt(-22, 0), Pt(-12, -276), Pt(12, -276), Pt(22, 0)]), s.side(c, -22, 44))
        var rings: [Outline] = [], arms: [Outline] = [], cups: [Outline] = [], fires: [Outline] = [], hearts: [Outline] = []
        for n in 0..<7 {
            let f = Double(n), y = -18 - f * 39, w = 22 - f * 1.4, reach = 46 - f * 3.6
            rings.append(.box(-w - 4, y, w * 2 + 8, 8, 3)); rings.append(.box(-w - 1, y + 9, w * 2 + 2, 4, 2))
            for (m, k) in [(-1.0, 1.0), (1, 1), (-0.52, 0.5), (0.52, 0.5)] {
                let e = Pt(m * reach, y - 4 + 6 * k), h = (12 + 1.6 * sin(s.t * 5.3 + f * 2 + m * 4)) * (k < 1 ? 0.8 : 1)
                arms.append(.smooth([Pt(m * w * 0.8, y + 4), Pt(m * reach * 0.8, y + 12 * k), e]))
                cups.append(Outline([.move(e + Pt(-8, -3)), .curve(e + Pt(-6, 5), e + Pt(6, 5), e + Pt(8, -3)), .close]))
                fires.append(tongue(e + Pt(0, -2), h, 1.2 * sin(s.t * 2 + f + m))); hearts.append(tongue(e + Pt(0, -2), h * 0.5, 0))
            }
        }
        b.fill(CabinRooms.all(rings), s.side(c.lighter(0.25), -26, 52))
        b.stroke(CabinRooms.all(arms), s.wet(brass.darker(0.1)), 3)
        b.fill(CabinRooms.all(cups), s.wet(brass.lighter(0.1)))
        for y in [-250.0, -140, -30] { b.light(Pt(6, y), 96, flame.alpha(0.34 * s.glow)) }
        b.fill(CabinRooms.all(fires), s.lit(RGBA("#FFA63C")))
        b.fill(CabinRooms.all(hearts), s.lit(RGBA("#FFF6D2")))
        b.fill(dome(36, 34).placed(Pt(0, -276)), s.side(c.lighter(0.3), -18, 36))
        b.fill(CabinRooms.all([.box(-20, -280, 40, 7, 3), .circle(Pt(0, -313), 4), .circle(Pt(0, -321), 2.6)]), s.wet(brass.lighter(0.2)))
        // Its door, with a pointed top
        b.fill(cusped(20, 27, 13).placed(Pt(2, 32)), s.lit(RGBA("#FFC46A")))
        garland(b, s, [(0...10).map { (n: Int) -> Pt in let f = Double(n) / 10; return Pt(-46 + 96 * f, 20 + 15 * sin(f * .pi)) }], 4.4)
    }

    private static func lotus(_ b: Brush, _ s: SeaStage, _ z: Double, open: Double) {
        let pink = rani.mix(s.ink, 0.08)
        func row(_ n: Int, _ spread: Double, _ long: Double, _ wide: Double, _ base: RGBA, _ tip: RGBA) {
            var o: [Outline] = []
            for k in 0..<n { let f = n == 1 ? 0 : Double(k) / Double(n - 1) * 2 - 1; o.append(petal(f * spread * open, z * long * (1 - 0.1 * abs(f)), z * wide)) }
            b.fill(CabinRooms.all(o), .radial([Stop(s.wet(base), 0.1), Stop(s.wet(base.mix(tip, 0.6)), 0.6), Stop(s.wet(tip), 1)], center: .zero, radius: z * long))
            b.stroke(CabinRooms.all(o), s.wet(base.darker(0.35)).alpha(0.55), max(0.9, z * 0.02))
        }
        b.light(Pt(0, -z * 0.45), z * 1.7, pink.lighter(0.2).alpha(0.3 * s.glow))
        row(8, 1.5, 1, 0.2, pink.darker(0.42), pink.lighter(0.05))
        if open > 0.6 {
            b.light(Pt(0, -z * 0.4), z * 0.9, flame.alpha(0.75 * s.glow))
            b.fill(.ellipse(Pt(0, -z * 0.36), z * 0.24, z * 0.17), s.lit(RGBA("#FFE07A")))
        }
        row(6, 1.22, 0.86, 0.23, pink.darker(0.2), pink.lighter(0.45))
        row(5, 1.42, 0.6, 0.22, pink, RGBA("#FFE3EE"))
    }

    private static func lotuses(_ b: Brush, _ s: SeaStage) {
        let sway = 4 * sin(s.t * 0.4), leaf = RGBA("#2FA37C").mix(s.ink, 0.25)
        let heads: [(Pt, Double, Double)] = [(Pt(34 + sway, -150), 78, 1), (Pt(94 + sway * 1.3, -34), 42, 0.42), (Pt(8 + sway * 0.8, 6), 58, 0.95)]
        let pads: [(Pt, Double)] = [(Pt(86 + sway, -98), 40), (Pt(-4, -60 + sway * 0.3), 50), (Pt(76 + sway * 0.6, 54), 52), (Pt(8, 112), 46)]
        var stems: [Outline] = []
        for (n, h) in heads.enumerated() { let f = Double(n); stems.append(.smooth([h.0, Pt(h.0.x * 0.8 + 6, 70), Pt(34 + f * 9, 170), Pt(24 + f * 5, 248)])) }
        for (n, q) in pads.enumerated() { stems.append(.smooth([q.0, Pt(q.0.x * 0.6 + 14, q.0.y + 70), Pt(30 + Double(n) * 4, 246)])) }
        b.stroke(CabinRooms.all(stems), .linear([Stop(s.wet(leaf.lighter(0.15)), 0), Stop(s.wet(leaf.darker(0.4)), 0.6), Stop(leaf.alpha(0), 1)], from: Pt(0, -150), to: Pt(0, 246)), 4.4)
        for (q, r) in pads {
            // A round leaf seen from a little above, with its notch
            let rim = (0...18).map { (n: Int) -> Pt in let a = 0.95 + Double(n) / 18 * 5.75; return q + Pt(cos(a) * r, sin(a) * r * 0.36 + 2 * sin(a * 5)) }
            var veins: [(Pt, Pt)] = []
            for n in stride(from: 1, to: 18, by: 2) { veins.append((q, q + (rim[n] - q) * 0.86)) }
            b.fill(.smooth(rim.map { $0 + Pt(0, 5) } + [q + Pt(0, 7)], closed: true), s.wet(leaf.darker(0.65)))
            b.fill(.smooth(rim + [q + Pt(0, 2)], closed: true), .linear([Stop(s.wet(leaf.darker(0.35)), 0), Stop(s.wet(leaf.lighter(0.22)), 1)], from: q + Pt(-r, 6), to: q + Pt(r, -8)))
            b.stroke(CabinRooms.lines(veins), s.wet(leaf.lighter(0.5)).alpha(0.5), 1.1)
        }
        for (q, z, o) in heads { lotus(b.at(q, angle: 0.03 * sway), s, z, open: o) }
        // Somebody left a lamp on one of the leaves.
        diya(b.at(Pt(84 + sway * 0.6, 40), scale: 0.62), s, 9)
    }

    /// Paisley, the way it would grow if nobody printed it on a shawl.
    private static func paisleys(_ b: Brush, _ s: SeaStage) {
        let drop = Outline.smooth([Pt(0, 48), Pt(-32, 32), Pt(-42, -4), Pt(-26, -40), Pt(6, -64), Pt(36, -70), Pt(50, -56), Pt(38, -50), Pt(22, -40), Pt(24, -20), Pt(38, 4), Pt(30, 34)], closed: true)
        let teal = RGBA("#1FB5A8")
        let all: [(Pt, Double, Double, RGBA)] = [(Pt(24, -178), 1.5, 0.08, s.ink), (Pt(96, -92), 0.74, 0.35, rani), (Pt(-4, -52), 1.0, -0.2, teal), (Pt(76, 6), 0.92, 0.2, marigold), (Pt(16, 64), 0.7, -0.1, rani)]
        var stems: [Outline] = [], curls: [Outline] = []
        for (n, a) in all.enumerated() {
            stems.append(.smooth([a.0 + Pt(0, 44 * a.1), Pt(a.0.x * 0.7 + 10, 130), Pt(24 + Double(n) * 5, 246)]))
            let c = Pt(a.0.x * 0.8 + 26, a.0.y + 96 * a.1)
            curls.append(.smooth((0...10).map { (m: Int) -> Pt in let f = Double(m); return c + Pt.polar(f * 0.62 + Double(n), 15 - f * 1.25) }))
        }
        b.stroke(CabinRooms.all(stems), .linear([Stop(s.wet(brass), 0), Stop(s.wet(brass.darker(0.5)), 0.6), Stop(brass.alpha(0), 1)], from: Pt(0, -140), to: Pt(0, 246)), 5)
        b.stroke(CabinRooms.all(curls), s.wet(brass), 2.4)
        for (n, a) in all.enumerated() {
            let q = b.at(a.0, scale: a.1, angle: a.2 + 0.035 * sin(s.t * 0.5 + Double(n) * 1.4)), c = a.3
            q.fill(drop, .linear([Stop(s.wet(c.darker(0.5)), 0), Stop(s.wet(c), 0.55), Stop(s.wet(c.lighter(0.35)), 1)], from: Pt(-36, 40), to: Pt(34, -60)))
            q.stroke(drop, s.wet(brass.lighter(0.25)), 2.6)
            var beads: [Outline] = []
            for case .curve(_, _, let e) in drop.steps { beads.append(.circle(Pt((e.x + 4) * 0.76 - 4, (e.y + 4) * 0.8 - 2), 3.1)) }
            q.fill(CabinRooms.all(beads), s.lit(RGBA("#FFE9B0")))
            q.fill(drop.placed(Pt(-5, 0), 0.56), s.wet(c.darker(0.62)))
            q.light(Pt(-6, 4), 34, flame.alpha(0.6 * s.glow))
            var flower: [Outline] = []
            for m in 0..<8 { flower.append(petal(Double(m) * .pi / 4, 15, 4.6).placed(Pt(-7, 6))) }
            q.fill(CabinRooms.all(flower), s.lit(n % 2 == 0 ? RGBA("#FFC766") : RGBA("#FFD9E6")))
            q.fill(.circle(Pt(-7, 6), 3.6), s.lit(rani))
        }
    }
}
