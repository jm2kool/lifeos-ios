import Foundation

extension GadgetArt {
    private typealias R = CabinRooms

    /// What stands on the top deck, and the beanbag on yours.
    static func upper(_ b: Brush, _ key: String, _ t: Double, _ on: Double, _ times: Int, _ s: CabinDecks.Scene) {
        switch key {
        case "periscoper": periscope(b, t, on)
        case "kelp": kelp(b, t, on)
        case "orrery": orrery(b, t, on)
        case "shop": shop(b, t, on, s)
        case "gumball": gumball(b, t, on, times)
        case "mirror": mirror(b, t, on)
        case "rail": rail(b, t, on)
        case "camera": camera(b, t, on, s.calm)
        case "rocker": rocker(b, t, on)
        case "arcade": arcade(b, t, on, times)
        case "beanbag": beanbag(b, t, on)
        default: break
        }
    }

    // MARK: Garden

    private static func periscope(_ b: Brush, _ t: Double, _ on: Double) {
        let brass = R.brass, a = on > 0 ? sin(on * 6) * 0.7 : 0.16 * sin(t * 0.3)
        // It goes up through the glass, and comes down a hand's width to meet you.
        let y = 14 * min(1, on * 4)
        R.shadow(b, .zero, 26, 5)
        b.fill(R.box(-24, -10, 48, 10, 4), R.down(R.iron, -10, 10, light: 0.25))
        b.fill(R.box(-6, -140, 12, 132, 3), R.across(R.iron, -6, 12))
        b.fill(R.box(-11, -656, 22, 486 + y, 3), R.across(brass.darker(0.12), -11, 22))
        b.fill(R.all([-440.0, -320, -220].map { R.box(-15, $0 + y, 30, 11, 3) }), R.across(brass.lighter(0.1), -15, 30))
        let h = b.at(Pt(0, -166 + y))
        h.fill(R.box(-19, -26, 38, 66, 10), R.across(R.iron.darker(0.1), -19, 38))
        h.fill(R.rivets([Pt(-12, 34), Pt(12, 34), Pt(-12, -20), Pt(12, -20)], 2), brass)
        // Handles, folding with the turn of it.
        let c = cos(a), v = sin(a), left = Pt(-40 * c + 8 * v, 22 - 5 * v), right = Pt(40 * c + 8 * v, 22 + 5 * v), mid = Pt(0, 22)
        h.stroke(R.lines([(Pt(-15, 22), left), (Pt(15, 22), right)]), brass, 6)
        h.stroke(R.lines([(mid + (left - mid) * 0.62, left), (mid + (right - mid) * 0.62, right)]), RGBA("#7A3222"), 10)
        // The eyepiece, with a bit of sea in it.
        let e = Pt(6 * sin(a), 4)
        h.fill(.circle(e, 15), brass.darker(0.3)); h.stroke(.circle(e, 13.5), brass.lighter(0.3), 1.6); h.fill(.circle(e, 11), RGBA("#0C2A3C"))
        h.fill(.circle(e + Pt(-1, -1), 8), RGBA("#5FD0E8", 0.55 + 0.45 * on)); h.fill(.ellipse(e + Pt(-3.5, -4), 3, 2), RGBA.white.alpha(0.8))
        h.light(e, 26 + 50 * on, RGBA("#7FE3FF", 0.3 + 0.5 * on))
    }

    private static func kelp(_ b: Brush, _ t: Double, _ on: Double) {
        // Tickled, it wriggles.
        let w = t + sin(t * 17) * 0.5 * on
        R.shadow(b, Pt(2, 1), 60, 8)
        for (n, x, h, c) in [(0, -30.0, 150.0, CabinUpper.leaf), (1, 30, 116, RGBA("#A8A64A")), (2, 2, 74, RGBA("#C2616B"))] {
            var o: [Outline] = [], ribs: [Outline] = [], beads: [Outline] = []
            for k in 0..<5 {
                let d = Double(k) - 2, tall = h * (0.72 + 0.07 * Double((k * 3 + n) % 5)), lean = d * 15 + 22 * on * sin(t * 9 + d)
                let p = Pt(x + d * 4.5, -30)
                o.append(CabinUpper.frond(p, tall, lean, w + Double(n), 13))
                if k % 2 == 0 {
                    ribs.append(.smooth([p, p + Pt(lean * 0.25, -tall * 0.5), p + Pt(lean * 0.72, -tall * 0.84)]))
                    beads.append(.ellipse(p + Pt(lean * 0.4 + d * 3 + 6, -tall * 0.62), 4, 5.5))
                }
            }
            b.fill(R.all(o), .linear([Stop(c.lighter(0.28 + 0.2 * on), 0), Stop(c, 0.45), Stop(c.darker(0.55), 1)], from: Pt(0, -h - 20), to: Pt(0, -24)))
            b.stroke(R.all(ribs), c.lighter(0.45).alpha(0.4), 1.4)
            b.fill(R.all(beads), RGBA("#FFE2A0", 0.85))
        }
        CabinUpper.pot(b, Pt(-30, 0), 54, 36, RGBA("#C06A45")); CabinUpper.pot(b, Pt(30, 2), 48, 32, RGBA("#4E7F92")); CabinUpper.pot(b, Pt(2, 6), 34, 26, RGBA("#E5D7B4"))
        // The middle pot has a face. It's shy, until you say hello.
        let ink = RGBA("#3A2215")
        if on > 0.2 { b.stroke(R.all([.arc(Pt(-3, -10), 2.6, .pi, 2 * .pi), .arc(Pt(7, -10), 2.6, .pi, 2 * .pi)]), ink, 1.6) } else { b.fill(R.rivets([Pt(-3, -11), Pt(7, -11)], 1.9), ink) }
        b.stroke(.arc(Pt(2, -9), 3 + on, 0.2, .pi - 0.2), ink, 1.5)
    }

    private static func orrery(_ b: Brush, _ t: Double, _ on: Double) {
        // It winds down gently, by owing itself fewer and fewer turns.
        let turn = t * 0.35 - on * on * 9, brass = R.brass, live = min(1, on * 3)
        if live > 0 {
            // The sky it throws round the room.
            let stars = (0..<34).map { i -> Outline in
                let a = Double(i) * 2.399 + turn * 0.12, r = 60 + 230 * (Double(i) / 34).squareRoot()
                return .circle(Pt(cos(a) * r, sin(a) * r * 0.8 + 10), 1.4 + 1.6 * abs(sin(t * 2 + Double(i))))
            }
            b.fill(R.all(stars), RGBA("#DCEBFF", 0.85 * live), glow: true)
            b.light(.zero, 280, RGBA("#6E8BFF", 0.32 * live))
        }
        b.stroke(.smooth([Pt(30, -62), Pt(26, -84), Pt(10, -96), Pt(0, -88), Pt(0, -70)]), R.iron.darker(0.35), 5)
        b.fill(R.box(25, -72, 8, 26, 3), R.iron)
        b.stroke(R.lines([(Pt(0, -74), Pt(0, -8))]), brass.darker(0.2), 3)
        let orbits: [(Double, Double, Double, RGBA)] = [(14, 1.9, 3.2, RGBA("#FF9F7A")), (23, 1.15, 4.6, RGBA("#7FD6FF")), (33, 0.62, 6, RGBA("#E9C27A"))]
        b.stroke(R.all(orbits.map { .ellipse(.zero, $0.0, $0.0 * 0.42) }), brass, 1.8)
        for far in [true, false] {
            for (r, v, size, c) in orbits {
                let a = turn * v * 2 + r, p = Pt(cos(a) * r, sin(a) * r * 0.42)
                guard (p.y < 0) == far else { continue }
                b.fill(.circle(p, size), ThingArt.ball(c, p, size))
                if size > 5 { b.stroke(.ellipse(p, size * 1.7, size * 0.5), RGBA("#FFE9BE"), 1.3) }
            }
            if far {
                b.light(.zero, 46 + 30 * live, RGBA("#FFD27A", 0.6))
                b.fill(.circle(.zero, 9), .radial([Stop(RGBA("#FFFBE6"), 0), Stop(RGBA("#FFC24D"), 1)], center: Pt(-2, -2), radius: 11))
            }
        }
        b.fill(.polygon([Pt(-4, 17), Pt(4, 17), Pt(0, 32)]), brass)
    }

    // MARK: Shop

    private static func shop(_ b: Brush, _ t: Double, _ on: Double, _ s: CabinDecks.Scene) {
        let look = s.deck == CabinDecks.top ? (s.you + Pt(-1010, -770 + 656)).unit : Pt(0, 0.4)
        R.shadow(b, Pt(0, 3), 128, 9)
        pinch(b.at(Pt(0, -84)), t, on, look)
        // The counter: planks, a brass rail, and a rope of shells along the front.
        let c = CabinUpper.teak
        b.fill(R.box(-108, -84, 216, 84, 6), R.down(c, -84, 84, light: 0.12, dark: 0.5))
        b.stroke(R.lines((1..<9).map { let x = -108 + Double($0) * 24; return (Pt(x, -72), Pt(x, -4)) }), RGBA.black.alpha(0.26), 1.7)
        b.fill(R.box(-116, -96, 232, 15, 5), R.down(c.lighter(0.22), -96, 15, light: 0.3, dark: 0.4))
        b.fill(R.box(-108, -81, 216, 7, 0), RGBA.black.alpha(0.24))
        var ropes: [Outline] = [], shells: [Outline] = []
        for k in 0..<3 {
            func at(_ q: Double) -> Pt { Pt(-102 + 68 * (Double(k) + q), -66 + 104 * q * (1 - q)) }
            ropes.append(.smooth((0...6).map { at(Double($0) / 6) }))
            for q in [0.25, 0.5, 0.75] { let p = at(q) + Pt(0, 4); shells.append(.smooth([p + Pt(-6, 5), p + Pt(-5, -2), p + Pt(0, -5), p + Pt(5, -2), p + Pt(6, 5), p + Pt(0, 7)], closed: true)) }
        }
        b.stroke(R.all(ropes), RGBA("#E7D3A8"), 1.8); b.fill(R.all(shells), RGBA("#FFC7A8"))
        b.stroke(R.lines([(Pt(-100, -10), Pt(100, -10))]), R.brass, 4)
        // The till, a jar of something pink, and the bell.
        b.fill(R.box(62, -128, 42, 32, 5), R.down(RGBA("#4E8C84"), -128, 32, light: 0.2)); b.fill(R.box(68, -146, 30, 21, 4), R.down(R.brass, -146, 21, light: 0.3))
        WareArt.sandDollar(b.at(Pt(83, -136), scale: 8), t)
        b.fill(R.rivets((0..<8).map { Pt(70 + Double($0 % 4) * 8.6, $0 < 4 ? -117 : -107) }, 2.7), RGBA("#FFF0D2"))
        b.fill(R.box(-106, -132, 30, 36, 8), RGBA("#CFF1FF", 0.25))
        b.fill(R.rivets([Pt(-99, -101), Pt(-91, -101), Pt(-83, -101), Pt(-95, -108), Pt(-87, -109), Pt(-99, -115), Pt(-91, -116)], 4.2), RGBA("#FF9CB0"))
        b.stroke(R.box(-106, -132, 30, 36, 8), RGBA("#E6F7FF", 0.6), 1.4); b.fill(R.box(-108, -138, 34, 8, 3), R.brass)
        let ring = max(0, on - 0.55) / 0.45, bell = b.at(Pt(42, -97), angle: 0.16 * sin(t * 40) * ring)
        bell.fill(Outline([.move(Pt(-10, 0)), .curve(Pt(-10, -14), Pt(10, -14), Pt(10, 0)), .close]), R.across(R.brass.lighter(0.15), -10, 20)); bell.fill(.circle(Pt(0, -12), 2.4), R.brass)
        if ring > 0 { b.stroke(R.all([.arc(Pt(42, -104), 18, .pi * 1.1, .pi * 1.4), .arc(Pt(42, -104), 18, .pi * 1.6, .pi * 1.9)]), RGBA("#FFE9B0", ring), 2.4) }
    }

    /// Pinch. A hermit crab, in a shell with a chimney. Has never once been rushed. (0, 0) is the top of the counter.
    private static func pinch(_ b: Brush, _ t: Double, _ on: Double, _ look: Pt) {
        let red = RGBA("#E9684A"), dark = red.darker(0.35), up = min(1, on * 5), breath = sin(t * 1.6), hop = abs(sin(t * 9)) * 6 * up
        let b = b.at(Pt(-4, -20 - hop + breath * 0.8), scale: 1.12)
        // The shell: whorls, and a little lit window where someone's knocked one through.
        let shell = RGBA("#E3B778")
        b.fill(R.box(46, -100, 11, 34, 2), R.across(R.brass, 46, 11)); b.fill(R.box(43, -104, 17, 6, 2), R.brass.darker(0.2))
        R.steam(b, Pt(52, -108), t * 0.8, 0.42)
        b.fill(.smooth([Pt(4, 22), Pt(4, -56), Pt(24, -82), Pt(50, -78), Pt(66, -50), Pt(62, 22)], closed: true), .radial([Stop(shell.lighter(0.42), 0), Stop(shell, 0.5), Stop(shell.darker(0.5), 1)], center: Pt(24, -62), radius: 76))
        b.stroke(R.all([.smooth([Pt(10, -52), Pt(32, -60), Pt(52, -54), Pt(63, -40)]), .smooth([Pt(8, -26), Pt(32, -33), Pt(54, -27), Pt(66, -14)]), .smooth([Pt(22, -76), Pt(36, -71), Pt(48, -74)])]), RGBA("#A3643A"), 3.2)
        let w = Pt(40, -44)
        b.light(w, 26, RGBA("#FFD27A", 0.6)); b.fill(.circle(w, 9), RGBA("#7A4A2E")); b.fill(.circle(w, 6.4), RGBA("#FFE09A"))
        b.stroke(R.lines([(w + Pt(0, -6), w + Pt(0, 6)), (w + Pt(-6, 0), w + Pt(6, 0))]), RGBA("#7A4A2E"), 1.5)
        // Eyes on stalks, one always a little late.
        let eyes = [Pt(-24, -56 + 2 * sin(t * 1.3)), Pt(2, -60 + 2 * sin(t * 1.3 + 1))]
        let stalks = R.all(eyes.enumerated().map { i, e in let foot = Pt(i == 0 ? -16 : -4, -28); return .smooth([foot, (e + foot) * 0.5 + Pt(-1, 0), e]) })
        b.stroke(stalks, dark, 5.5); b.stroke(stalks, red, 3)
        // Face
        b.fill(.smooth([Pt(-34, 24), Pt(-39, 0), Pt(-36, -22), Pt(-20, -37), Pt(4, -36), Pt(18, -22), Pt(21, 0), Pt(17, 24)], closed: true), .radial([Stop(red.lighter(0.36), 0), Stop(red, 0.5), Stop(dark, 1)], center: Pt(-16, -26), radius: 44))
        b.fill(R.all([.ellipse(Pt(-29, -4), 5, 3), .ellipse(Pt(12, -4), 5, 3)]), RGBA("#FFB08A", 0.8))
        if up > 0.1 { b.fill(.smooth([Pt(-16, -9), Pt(-8, -7), Pt(0, -9), Pt(-3, 2), Pt(-13, 2)], closed: true), RGBA("#6B2018")) } else { b.stroke(.smooth([Pt(-15, -8), Pt(-8, -4), Pt(-1, -8)]), RGBA("#6B2018"), 2.2) }
        let shut = (t * 0.27).truncatingRemainder(dividingBy: 1) > 0.965
        b.fill(R.rivets(eyes, 10), shut ? red : RGBA("#F7FBFC"))
        if shut { b.stroke(R.all(eyes.map { .smooth([$0 + Pt(-7, 1), $0 + Pt(0, 4), $0 + Pt(7, 1)]) }), dark, 1.8) } else {
            b.stroke(R.rivets(eyes, 10), dark.alpha(0.5), 1)
            let p = eyes.map { $0 + look * 4.4 }
            b.fill(R.rivets(p, 5), RGBA("#1B1210")); b.fill(R.rivets(p.map { $0 + Pt(-1.6, -1.9) }, 1.7), .white)
        }
        // A green visor, for the paperwork.
        b.fill(Outline([.move(Pt(-37, -24)), .curve(Pt(-22, -34), Pt(4, -34), Pt(19, -24)), .line(Pt(26, -17)), .curve(Pt(8, -25), Pt(-26, -25), Pt(-44, -17)), .close]), RGBA("#3FC98A", 0.85))
        b.stroke(.smooth([Pt(-37, -25), Pt(-9, -32), Pt(19, -25)]), RGBA("#24523F"), 4.5)
        b.stroke(.smooth([Pt(-36, -19.5), Pt(-9, -23.5), Pt(18, -19.5)]), RGBA("#D8FFE9", 0.8), 1.4)
        // The small claw keeps the paperwork down. The big one waves.
        let lift = Pt(-52, 8 - 48 * up)
        for (c, w) in [(dark, 10.0), (red, 6.5)] { b.stroke(.smooth([Pt(-32, 8), Pt(-46, 10 - 14 * up), lift]), c, w) }
        claw(b.at(lift, scale: 0.95, angle: -0.35 + 0.3 * up + up * 0.45 * sin(t * 11)), red, 0.3 + 0.12 * sin(t * 1.9) + 0.35 * up * abs(sin(t * 11)))
        claw(b.at(Pt(16, 16), scale: 0.62, angle: 0.9 + 0.05 * breath, flip: false), red, 0.25 + 0.1 * breath)
    }

    private static func claw(_ b: Brush, _ c: RGBA, _ open: Double) {
        let p = Paint.radial([Stop(c.lighter(0.4), 0), Stop(c, 0.55), Stop(c.darker(0.4), 1)], center: Pt(-4, -18), radius: 34)
        b.at(Pt(6, -12), angle: open).fill(.smooth([Pt(-5, 4), Pt(8, -2), Pt(11, -14), Pt(3, -24), Pt(1, -12), Pt(-5, -5)], closed: true), p)
        b.fill(.smooth([Pt(-7, 4), Pt(-15, -8), Pt(-13, -24), Pt(-1, -33), Pt(1, -28), Pt(-3, -17), Pt(5, -9), Pt(8, 2)], closed: true), p)
        b.stroke(.smooth([Pt(-11, -10), Pt(-10, -20), Pt(-5, -27)]), RGBA.white.alpha(0.4), 2)
    }

    private static func gumball(_ b: Brush, _ t: Double, _ on: Double, _ times: Int) {
        let red = RGBA("#C8452F"), ink = ["#FFB04D", "#6FF2CF", "#FF7A9C", "#8FD3FF", "#FFE58A", "#C38BFF"].map { RGBA($0) }
        R.shadow(b, Pt(0, 1), 30, 6)
        let m = b.at(Pt(sin(t * 38) * 1.6 * max(0, on - 0.7) / 0.3, 0))
        m.fill(.smooth([Pt(-24, 0), Pt(-16, -8), Pt(-9, -44), Pt(9, -44), Pt(16, -8), Pt(24, 0)], closed: true), R.across(red, -24, 48))
        m.fill(.polygon([Pt(-20, -44), Pt(20, -44), Pt(24, -84), Pt(-24, -84)]), R.across(red.lighter(0.05), -24, 48))
        m.fill(R.box(-9, -62, 18, 13, 3), RGBA("#1A0D07")); m.fill(R.box(-11, -50, 22, 5, 2), R.brass)
        let k = m.at(Pt(0, -73), angle: min(1, on * 3) * 2 * .pi)
        k.fill(.circle(.zero, 7.5), R.brass.lighter(0.1)); k.fill(R.box(-8.5, -2, 17, 4, 2), R.brass.darker(0.4))
        // The globe, full of other people's futures.
        let g = Pt(0, -112)
        m.fill(.circle(g, 32), RGBA("#173646", 0.85))
        var s = Seed(9), balls: [[Outline]] = Array(repeating: [], count: 6)
        for i in 0..<24 {
            let y = s.range(-6...25), w = (900 - y * y).squareRoot() - 6, x = s.range(-1...1) * w, hop = max(0, on - 0.45) * 22 * abs(sin(t * 13 + Double(i)))
            balls[i % 6].append(.circle(g + Pt(x, y - hop), 5.4))
        }
        for (i, o) in balls.enumerated() { m.fill(R.all(o), .linear([Stop(ink[i].lighter(0.25), 0), Stop(ink[i].darker(0.25), 1)], from: g + Pt(0, -10), to: g + Pt(0, 32))) }
        m.stroke(.circle(g, 32), RGBA("#DDF4FF", 0.6), 1.8)
        m.stroke(.arc(g, 25, .pi * 1.08, .pi * 1.42), RGBA.white.alpha(0.7), 4)
        m.fill(R.box(-14, -152, 28, 9, 4), R.across(red, -14, 28)); m.fill(.circle(Pt(0, -154), 4), R.brass)
        b.light(g, 60, RGBA("#FFDFA0", 0.2 + 0.4 * on))
        // Out it comes. A ball rolls down and opens, with a slip of paper in it.
        guard on > 0.02 else { return }
        let q = min(1, (1 - on) / 0.3), fade = min(1, on * 6), p = Pt(26 * q, -52 + 46 * q * q - 12 * abs(sin(q * .pi * 2)) * (1 - q)), c = ink[times % 6]
        if q >= 1 {
            let open = 0.01 + min(1, (0.7 - on) / 0.15)
            b.light(p + Pt(0, -16), 40, RGBA("#FFE9B0", 0.6 * fade))
            let n = b.at(p + Pt(0, -8 - 18 * open), angle: 0.08 * sin(t * 3), strength: fade)
            n.fill(R.box(-18 * open, -8, 36 * open, 16, 2), RGBA("#FFF6DC"))
            n.fill(R.all((0..<3).map { R.box(-13 * open, -5 + Double($0) * 4, (26 - Double($0 % 2) * 7) * open, 1.5, 0) }), RGBA("#8A6A4A"))
        }
        b.fill(.circle(p, 6), c.lighter(0.15).alpha(fade)); b.fill(.circle(p + Pt(-2, -2), 1.8), RGBA.white.alpha(0.8 * fade))
    }

    // MARK: Dressing room

    private static func mirror(_ b: Brush, _ t: Double, _ on: Double) {
        let c = Pt(0, -132), rx = 52.0, ry = 108.0, brass = R.brass, wood = CabinUpper.teak
        R.shadow(b, Pt(0, 1), 62, 8)
        b.stroke(R.all([-1.0, 1].map { k in .smooth([Pt(60 * k, -126), Pt(64 * k, -60), Pt(56 * k, -14), Pt(68 * k, 0)]) }), wood.darker(0.25), 8)
        b.stroke(R.lines([(Pt(-56, -14), Pt(56, -14))]), wood.darker(0.15), 7)
        b.fill(.ellipse(c + Pt(2, 4), rx + 11, ry + 11), RGBA.black.alpha(0.35))
        b.fill(.ellipse(c, rx + 10, ry + 10), .linear([Stop(brass.lighter(0.45), 0), Stop(brass, 0.4), Stop(brass.darker(0.55), 1)], from: c + Pt(-40, -ry), to: c + Pt(40, ry)))
        b.fill(R.rivets([Pt(-62, -128), Pt(62, -128)], 6), brass.lighter(0.15))
        b.fill(.ellipse(c, rx + 2, ry + 2), brass.darker(0.6))
        // The room behind you, a bit dimmer and a bit kinder.
        b.fill(.ellipse(c, rx, ry), .linear([Stop(RGBA("#2F626C"), 0), Stop(RGBA("#6FA3A6"), 0.45), Stop(RGBA("#8A6350"), 0.82), Stop(RGBA("#4A3026"), 1)], from: c + Pt(0, -ry), to: c + Pt(0, ry)))
        b.light(c + Pt(0, -10), 90, RGBA("#FFE2B0", 0.2 + 0.4 * on))
        let slide = 5 * sin(t * 0.5)
        for (x, w) in [(-22.0, 9.0), (-4, 4)] { b.stroke(R.lines([(c + Pt(x - 16, 46 - slide), c + Pt(x + 26, -58 - slide))]), RGBA.white.alpha(0.16 + 0.25 * on), w) }
        // A shell on top, and a scarf over the corner.
        let top = c + Pt(0, -ry - 8)
        b.fill(.smooth([top + Pt(-17, 6), top + Pt(-15, -8), top + Pt(0, -17), top + Pt(15, -8), top + Pt(17, 6), top + Pt(0, 9)], closed: true), .radial([Stop(RGBA("#FFE7D2"), 0), Stop(RGBA("#F0A98A"), 1)], center: top + Pt(-4, -8), radius: 24))
        b.stroke(R.lines([-0.95, -0.48, 0, 0.48, 0.95].map { (top + Pt(0, 7), top + Pt(sin($0) * 16, 3 - cos($0) * 17)) }), RGBA("#B9694E", 0.8), 1.5)
        b.fill(.smooth([Pt(28, -228), Pt(46, -218), Pt(66, -170), Pt(68 + 2 * sin(t), -112), Pt(56, -106), Pt(54, -160), Pt(40, -200)], closed: true), .linear([Stop(RGBA("#F0A24A"), 0), Stop(RGBA("#B8562F"), 1)], from: Pt(30, -220), to: Pt(68, -110)))
        for i in 0..<5 {
            let a = Double(i) * 1.35 + 0.4, k = max(ThingArt.wink(t, 5, Double(i) * 0.2), on * abs(sin(t * 5 + Double(i))))
            if k > 0.02 { ThingArt.glint(b, c + Pt(cos(a) * (rx + 4), sin(a) * (ry - 4)), 9 + 9 * on, k) }
        }
    }

    private static func rail(_ b: Brush, _ t: Double, _ on: Double) {
        let brass = R.brass, y = -168.0
        R.shadow(b, Pt(0, 1), 72, 7)
        b.stroke(R.lines([(Pt(-66, y), Pt(-66, -6)), (Pt(66, y), Pt(66, -6)), (Pt(-82, -5), Pt(-50, -5)), (Pt(50, -5), Pt(82, -5)), (Pt(-66, -20), Pt(66, -20))]), brass.darker(0.32), 6)
        b.fill(R.box(-72, y - 4, 144, 7, 3), R.down(brass, y - 4, 7, light: 0.4))
        b.fill(R.rivets([Pt(-73, y), Pt(73, y)], 6), brass.lighter(0.2)); b.fill(R.rivets([Pt(-78, -2), Pt(-54, -2), Pt(54, -2), Pt(78, -2)], 3.4), RGBA("#1B1512"))
        // Touch it and a wave goes along.
        let clothes: [(Double, RGBA, Double)] = [(-48, RGBA("#4E6FA8"), 88), (-24, RGBA("#F0C24A"), 104), (2, RGBA("#C8524A"), 80), (26, RGBA("#5BA68C"), 112), (50, RGBA("#8A6BB0"), 90)]
        for (i, (x, c, h)) in clothes.enumerated() {
            let n = b.at(Pt(x, y), angle: 0.03 * sin(t * 0.9 + Double(i)) + 0.36 * on * on * sin(t * 7 - Double(i) * 0.9))
            n.stroke(.smooth([Pt(-4, 2), Pt(0, -7), Pt(5, -1), Pt(0, 9), Pt(0, 15)]), RGBA("#D8E2E6"), 2)
            n.fill(.smooth([Pt(-6, 14), Pt(-19, 21), Pt(-24, 56), Pt(-17, 58), Pt(-15, 40), Pt(-17, 14 + h), Pt(0, 17 + h), Pt(17, 14 + h), Pt(15, 40), Pt(17, 58), Pt(24, 56), Pt(19, 21), Pt(6, 14), Pt(0, 18)], closed: true),
                   .linear([Stop(c.darker(0.42), 0), Stop(c.lighter(0.16), 0.4), Stop(c, 0.62), Stop(c.darker(0.4), 1)], from: Pt(-22, 0), to: Pt(22, 0)))
            switch i {
            case 0, 3: n.stroke(R.lines(stride(from: 46.0, to: 8 + h, by: 13).map { (Pt(-14, $0), Pt(14, $0)) }), RGBA("#FFF0D2", 0.85), 3.4)
            case 1: n.stroke(R.lines([(Pt(0, 20), Pt(0, 14 + h))]), RGBA("#A87A1E"), 1.5); n.fill(R.rivets([Pt(4, 36), Pt(4, 54), Pt(4, 72)], 2.6), RGBA("#7A3F26"))
            case 2: n.fill(.smooth([Pt(0, 38), Pt(-7, 31), Pt(-8, 40), Pt(0, 50), Pt(8, 40), Pt(7, 31)], closed: true), RGBA("#FFF0D2"))
            default: n.fill(R.rivets([Pt(-7, 38), Pt(6, 48), Pt(-5, 62), Pt(8, 76), Pt(-8, 86)], 2.2), RGBA("#FFE9A8"))
            }
        }
        // Shoes, left the way shoes are.
        for (x, c) in [(-34.0, RGBA("#7A3F26")), (-12, RGBA("#7A3F26")), (30, RGBA("#D9AE42"))] { b.at(Pt(x, 0), flip: x > 0).fill(.smooth([Pt(-10, 0), Pt(-9, -13), Pt(0, -13), Pt(3, -7), Pt(13, -4), Pt(14, 0)], closed: true), c) }
    }

    private static func camera(_ b: Brush, _ t: Double, _ on: Double, _ calm: Bool) {
        let wood = RGBA("#9A6A40"), red = RGBA("#8E2F2B")
        R.shadow(b, Pt(0, 1), 40, 7)
        b.stroke(R.lines([(Pt(0, -104), Pt(4, -4))]), wood.darker(0.45), 5)
        b.stroke(R.lines([(Pt(-4, -106), Pt(-32, 0)), (Pt(4, -106), Pt(34, 0))]), wood, 6)
        b.stroke(R.lines([(Pt(-18, -52), Pt(20, -52))]), R.brass, 2.4)
        b.fill(R.box(-34, -114, 66, 9, 3), R.down(R.brass, -114, 9, light: 0.3))
        // It looks towards the rug, and breathes on its bellows.
        let puff = 1.5 * sin(t * 1.4) + 6 * max(0, on - 0.8) * 5
        b.fill(R.box(-2, -166, 34, 52, 5), R.down(wood, -166, 52, light: 0.2))
        b.fill(R.all((0..<4).map { R.box(-10 - Double($0) * (7 + puff * 0.2), -160 + Double($0) * 2.4, 9, 40 - Double($0) * 4.8, 2) }), R.down(red, -160, 40, light: 0.25))
        let l = Pt(-36 - puff * 0.7, -140)
        b.fill(R.box(l.x - 4, l.y - 17, 9, 34, 3), R.down(wood.lighter(0.1), l.y - 17, 34)); b.fill(R.box(l.x - 13, l.y - 10, 11, 20, 3), R.down(R.brass, l.y - 10, 20, light: 0.35))
        b.fill(.ellipse(l + Pt(-13, 0), 4, 9), RGBA("#0D2230")); b.fill(.ellipse(l + Pt(-14, -3), 1.6, 3), RGBA("#BFEFFF"))
        b.fill(.smooth([Pt(28, -170), Pt(10, -172), Pt(24, -130), Pt(36, -96), Pt(46, -106), Pt(42, -150)], closed: true), RGBA("#2A2733"))
        // The flash, on its own arm.
        let f = Pt(-14, -190)
        b.stroke(R.lines([(Pt(4, -164), Pt(-6, -186))]), R.brass, 3)
        b.fill(.circle(f, 15), R.across(RGBA("#C9D6DC"), f.x - 15, 30)); b.fill(.circle(f, 6), RGBA("#FFF6DC"))
        if on > 0 {
            let bang = max(0, sin(min(1, (1 - on) / 0.12) * .pi)) * (calm ? 0.25 : 1), after = max(0, on - 0.6) / 0.4
            b.light(f, 80 + 440 * bang, RGBA("#FFFBEA", min(1, 0.35 * after + bang)))
            if bang > 0.02 { ThingArt.glint(b, f, 90 * bang, bang) }
        }
        // And the picture, sliding out and shaking itself dry.
        if on > 0.02, on < 0.85 {
            let q = min(1, (0.85 - on) / 0.2), n = b.at(Pt(18, -112 + 14 * q), angle: 0.1 * sin(t * 8) * q, strength: min(1, on * 6))
            n.fill(R.box(-16, 0, 32, 37, 2), RGBA("#FFFBEF")); n.fill(R.box(-13, 3, 26, 24, 1), RGBA("#1D424B").mix(RGBA("#5FA0A2"), q))
            n.fill(.circle(Pt(0, 13), 5), RGBA("#D99A6C", q)); n.fill(.smooth([Pt(-9, 27), Pt(-7, 20), Pt(7, 20), Pt(9, 27)], closed: true), RGBA("#EDAA45", q)); n.stroke(.arc(Pt(0, 12), 6, .pi, 2 * .pi), RGBA("#FFF0D2", q), 2)
        }
    }

    // MARK: Bought

    private static func rocker(_ b: Brush, _ t: Double, _ on: Double) {
        let c = RGBA("#F0956A"), cream = RGBA("#FFE9C8"), wood = RGBA("#5E9C9A"), gold = RGBA("#FFC46B"), red = RGBA("#A33F4B")
        R.shadow(b, Pt(0, 1), 54, 8)
        let n = b.at(.zero, angle: on > 0 ? 0.1 * sin(t * 5) * min(1, on * 4) : 0.012 * sin(t * 1.2))
        n.stroke(R.lines([(Pt(-14, -30), Pt(-22, -5)), (Pt(14, -30), Pt(22, -5))]), wood.darker(0.15), 6)
        n.stroke(.smooth([Pt(-54, -14), Pt(-30, -4), Pt(0, 0), Pt(30, -4), Pt(54, -14)]), wood.darker(0.35), 9); n.stroke(.smooth([Pt(-54, -16), Pt(-30, -6), Pt(0, -2), Pt(30, -6), Pt(54, -16)]), wood.lighter(0.12), 4)
        // Tail, curled up behind.
        n.stroke(.smooth([Pt(-16, -36), Pt(-36, -29), Pt(-49, -38), Pt(-47, -53), Pt(-35, -55), Pt(-32, -45), Pt(-39, -42)]), c.darker(0.18), 9)
        n.fill(.smooth([Pt(-12, -54), Pt(-30, -78 + 3 * sin(t * 3)), Pt(-36, -62), Pt(-28, -52), Pt(-14, -44)], closed: true), gold.alpha(0.9))
        n.fill(.smooth([Pt(-24, -48), Pt(-6, -54), Pt(12, -62), Pt(20, -84), Pt(20, -102), Pt(30, -116), Pt(44, -114), Pt(50, -104), Pt(66, -100), Pt(68, -92), Pt(50, -90), Pt(42, -84), Pt(42, -62), Pt(32, -38), Pt(10, -26), Pt(-14, -28)], closed: true),
               .radial([Stop(c.lighter(0.36), 0), Stop(c, 0.5), Stop(c.darker(0.4), 1)], center: Pt(12, -78), radius: 72))
        n.fill(.smooth([Pt(34, -84), Pt(39, -62), Pt(30, -42), Pt(12, -30), Pt(20, -50), Pt(28, -66)], closed: true), cream)
        n.stroke(R.all([.smooth([Pt(29, -70), Pt(37, -68)]), .smooth([Pt(26, -58), Pt(36, -55)]), .smooth([Pt(20, -46), Pt(30, -43)])]), c.darker(0.2), 1.8)
        let frill = [Pt(22, -108), Pt(17, -96), Pt(16, -82)].map { p -> Outline in .smooth([p + Pt(4, 8), p + Pt(-8, -2), p + Pt(6, -6)], closed: true) }
        n.fill(R.all(frill), gold)
        n.fill(.circle(Pt(40, -103), 4.6), RGBA("#2A150C")); n.fill(.circle(Pt(38.6, -104.8), 1.6), .white); n.fill(.ellipse(Pt(46, -95), 4, 2.4), RGBA("#F0634A", 0.6))
        // Saddle and handles.
        n.fill(.smooth([Pt(-26, -50), Pt(-10, -54), Pt(12, -62), Pt(14, -52), Pt(-6, -40), Pt(-24, -40)], closed: true), R.down(red, -62, 24, light: 0.25))
        n.stroke(R.lines([(Pt(18, -84), Pt(4, -88))]), R.brass, 5); n.fill(.circle(Pt(3, -88), 4.5), red)
    }

    private static func arcade(_ b: Brush, _ t: Double, _ on: Double, _ times: Int) {
        let c = RGBA("#5A3F9C"), pink = RGBA("#FF7AB8"), live = min(1, on * 5)
        R.shadow(b, Pt(0, 1), 38, 6)
        b.fill(.polygon([Pt(-30, 0), Pt(-30, -140), Pt(-25, -148), Pt(25, -148), Pt(30, -140), Pt(30, 0)]), R.across(c, -30, 60))
        // The top of it, lit, with a crab where the name should be.
        b.fill(R.box(-26, -144, 52, 20, 4), .linear([Stop(pink.lighter(0.4), 0), Stop(pink, 1)], from: Pt(0, -144), to: Pt(0, -124)))
        b.light(Pt(0, -134), 54, pink.alpha(0.34 + 0.3 * live * abs(sin(t * 6))))
        crab(b.at(Pt(0, -134)), RGBA("#7A1F4A"), t)
        b.fill(R.box(-25, -120, 50, 46, 4), RGBA("#120A22"))
        let g = b.at(Pt(0, -97))
        g.fill(R.box(-21, -19, 42, 38, 5), .radial([Stop(RGBA("#123B5A"), 0), Stop(RGBA("#050B1C"), 1)], center: .zero, radius: 32))
        if live > 0, on < 0.18 {
            // Game over. The crab takes a bow.
            crab(g.at(.zero, scale: 1.6), Int(t * 5) % 2 == 0 ? RGBA("#FFE58A") : pink, t * 2)
        } else {
            // Rows of crabs, marching, and a small sub underneath giving it a go.
            let v = live > 0 ? 3.0 : 1, step = Double(Int(t * 2 * v) % 6 - 3) * 1.2
            var rows: [Outline] = []
            for r in 0..<2 {
                for i in 0..<4 where live == 0 || (i * 3 + r * 5 + times) % 8 < Int(2 + on * 9) {
                    let p = Pt(-12 + Double(i) * 8 + step, -10 + Double(r) * 8)
                    rows += [R.box(p.x - 2.5, p.y - 2, 5, 3.6, 1), R.box(p.x - 3.5, p.y - 4, 1.6, 3, 0), R.box(p.x + 1.9, p.y - 4, 1.6, 3, 0)]
                }
            }
            g.fill(R.all(rows), RGBA("#6FF2CF"))
            let x = 13 * sin(t * 1.3 * v), q = (t * 1.1 * v).truncatingRemainder(dividingBy: 1)
            g.fill(R.all([R.box(x - 4, 12, 8, 4, 1.5), R.box(x - 1, 9.5, 2, 3, 0)]), RGBA("#FFC46B"))
            g.fill(R.box(x - 0.7, 8 - 24 * q, 1.4, 4, 0), RGBA.white.alpha(0.9))
        }
        g.fill(R.all((0..<6).map { R.box(-21, -17 + Double($0) * 6.4, 42, 1, 0) }), RGBA.black.alpha(0.2))
        g.stroke(.smooth([Pt(-17, -6), Pt(-16, -14), Pt(-7, -16)]), RGBA.white.alpha(0.35), 2.4)
        b.light(Pt(0, -96), 70, RGBA("#6FC7FF", 0.26 + 0.3 * live))
        // Stick and buttons.
        let lean = 7 * live * sin(t * 10)
        b.fill(.polygon([Pt(-29, -72), Pt(29, -72), Pt(35, -58), Pt(-35, -58)]), R.down(c.lighter(0.18), -72, 14)); b.fill(R.box(-35, -59, 70, 7, 2), c.darker(0.3))
        b.stroke(R.lines([(Pt(-15, -65), Pt(-15 + lean, -79))]), RGBA("#D8E2E6"), 2.6); b.fill(.circle(Pt(-15 + lean, -80), 4.4), RGBA("#FF5A4A"))
        for (i, h) in ["#FFE58A", "#6FF2CF", "#FF7AB8"].enumerated() { b.fill(.ellipse(Pt(4 + Double(i) * 9, -65), 3.4, 2.4), RGBA(h).lighter(Int(t * 9) % 3 == i ? 0.6 * live : 0)) }
        b.fill(R.box(-11, -42, 22, 26, 3), c.darker(0.45)); b.fill(R.all([R.box(-6, -36, 3, 9, 1), R.box(3, -36, 3, 9, 1)]), RGBA("#FFC46B"))
        b.fill(R.all([-1.0, 1].map { k in .smooth([Pt(29 * k, -30), Pt(20 * k, -44), Pt(22 * k, -20), Pt(29 * k, -8)], closed: true) }), pink.alpha(0.7))
    }

    private static func crab(_ b: Brush, _ c: RGBA, _ t: Double) {
        let up = 1.4 * sin(t * 4)
        b.fill(.ellipse(Pt(0, 1), 7, 4.4), c)
        b.fill(R.all([.circle(Pt(-10, -3 + up), 2.8), .circle(Pt(10, -3 - up), 2.8), .circle(Pt(-2.6, -5), 1.5), .circle(Pt(2.6, -5), 1.5)]), c)
        b.stroke(R.lines([(Pt(-6, 0), Pt(-10, -2 + up)), (Pt(6, 0), Pt(10, -2 - up)), (Pt(-5, 4), Pt(-8, 7)), (Pt(5, 4), Pt(8, 7)), (Pt(-2, 5), Pt(-3, 8)), (Pt(2, 5), Pt(3, 8))]), c, 1.4)
    }

    private static func beanbag(_ b: Brush, _ t: Double, _ on: Double) {
        // Squashed when somebody's in it, and slow to forgive.
        let c = RGBA("#5E7FC0"), k = min(1, on * 4), w = 48 + 9 * k + 1.2 * sin(t * 9) * k, h = 56 - 14 * k, dent = 5 + 5 * k
        R.shadow(b, Pt(0, 1), w + 10, 9)
        b.fill(.smooth([Pt(-w * 0.8, 3), Pt(-w, -12), Pt(-w * 0.78, -h * 0.72), Pt(-w * 0.38, -h), Pt(0, -h + dent), Pt(w * 0.36, -h * 0.94), Pt(w * 0.78, -h * 0.6), Pt(w, -11), Pt(w * 0.78, 3), Pt(0, 6)], closed: true),
               .radial([Stop(c.lighter(0.38), 0), Stop(c, 0.5), Stop(c.darker(0.5), 1)], center: Pt(-w * 0.3, -h * 0.75), radius: 88))
        b.stroke(R.all([.smooth([Pt(0, -h + dent), Pt(-w * 0.28, -h * 0.45), Pt(-w * 0.36, 3)]), .smooth([Pt(0, -h + dent), Pt(w * 0.32, -h * 0.4), Pt(w * 0.42, 3)])]), c.darker(0.4), 1.8)
        b.fill(.ellipse(Pt(0, -h + dent), w * 0.26, 4), c.darker(0.32))
        // Little fish, sewn on by hand.
        for (x, y, f) in [(-w * 0.62, -20.0, false), (w * 0.02, -14, true), (w * 0.62, -22, false)] {
            let n = b.at(Pt(x, y), flip: f); n.fill(R.all([.ellipse(.zero, 7, 4), .polygon([Pt(-5, 0), Pt(-12, -4.5), Pt(-12, 4.5)])]), RGBA("#FFE2A8")); n.fill(.circle(Pt(3.4, -1), 1), c.darker(0.6))
        }
    }
}
