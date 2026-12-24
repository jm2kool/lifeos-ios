import Foundation

/// A pen that stops at the surface: whatever you draw below it stays under the water, out of sight.
struct Dip: Pen {
    var pen: any Pen
    /// Where the surface is, in the pen's own points.
    var y: Double

    private func dry(_ o: Outline) -> Outline? {
        var wet = true
        func up(_ p: Pt) -> Pt { if p.y < y { wet = false }; return Pt(p.x, min(p.y, y)) }
        let steps = o.steps.map { s -> Outline.Step in
            switch s {
            case .move(let p): .move(up(p))
            case .line(let p): .line(up(p))
            case .curve(let p, let q, let r): .curve(up(p), up(q), up(r))
            case .close: .close
            }
        }
        return wet ? nil : Outline(steps)
    }
    func fill(_ o: Outline, _ p: Paint, glow: Bool) { if let o = dry(o) { pen.fill(o, p, glow: glow) } }
    func stroke(_ o: Outline, _ p: Paint, width: Double, glow: Bool) { if let o = dry(o) { pen.stroke(o, p, width: width, glow: glow) } }
}

extension Brush {
    /// The same brush, but nothing it draws shows below `y`.
    func above(_ y: Double) -> Brush { var n = self; n.pen = Dip(pen: pen, y: point(Pt(0, y)).y); return n }
}

/// The ones that belong to the sea: the octopus, the empty suit, and whatever comes up.
extension GadgetArt {
    fileprivate typealias R = CabinRooms
    fileprivate typealias L = CabinLower

    // MARK: The octopus

    static func octopus(_ b: Brush, _ t: Double, _ age: Double, _ k: Double, look: Pt) {
        let brass = R.brass, l = -48.0, w = 104.0, top = -150.0, h = top - l
        let skin = RGBA("#E8775F").mix(RGBA("#F2B544"), k), deep = skin.darker(0.42)
        R.shadow(b, Pt(0, 3), 62, 9)
        // Its table.
        b.fill(R.all([R.box(-46, -40, 9, 42, 2), R.box(37, -40, 9, 42, 2)]), R.down(RGBA("#6B4030"), -40, 42))
        b.fill(R.box(-58, l, 116, 12, 4), R.down(RGBA("#8A5238"), l, 12, light: 0.3))
        b.fill(R.box(-w / 2, top, w, -h, 9), .linear([Stop(RGBA("#4CC3DA", 0.9), 0), Stop(RGBA("#175A78"), 1)], from: Pt(0, top), to: Pt(0, l)))
        b.light(Pt(0, -104), 62, RGBA("#8FF0FF", 0.4))
        b.fill(.smooth([Pt(-46, l), Pt(-46, l - 8), Pt(-20, l - 12), Pt(16, l - 7), Pt(46, l - 10), Pt(46, l)], closed: true), RGBA("#E3CB97"))
        // A tiny castle, which is a teacup.
        let cup = Pt(35, l - 9)
        b.fill(.smooth([cup + Pt(-9, -14), cup + Pt(9, -14), cup + Pt(7, -2), cup + Pt(0, 1), cup + Pt(-7, -2)], closed: true), R.down(RGBA("#F7EFDD"), cup.y - 14, 15)); b.stroke(.arc(cup + Pt(10, -8), 4, -1.4, 1.4), RGBA("#F7EFDD"), 2)
        b.fill(R.rivets((0..<5).map { i in let q = (t * 0.22 + Double(i) * 0.2).truncatingRemainder(dividingBy: 1); return Pt(-38 + 5 * sin(q * 8 + Double(i)), l - 14 - 76 * q) }, 2.2), RGBA("#DDFBFF", 0.6))
        // Arms curl about at the bottom; when it's pleased, four of them come out over the top.
        let up = L.ease(k * 1.3), c = Pt(-2 + 2 * sin(t * 0.7), l - 40 - 10 * up + 1.8 * sin(t * 1.1))
        for i in 0..<8 {
            let f = Double(i) - 3.5, side = f < 0 ? -1.0 : 1, out = abs(f), curl = sin(t * 0.9 + Double(i) * 1.4)
            let low = [c + Pt(f * 4.4, 12), c + Pt(f * 8.5, 24 + 2 * curl), c + Pt(f * 11.4, 30 + 3 * curl), c + Pt(f * 12.6 + side * 3, 25 - 5 * curl)]
            var p = low
            if out > 1.2, out < 3.4 {
                let wave = 13 * sin(age * 6.2 + Double(i) * 0.9)
                let high = [c + Pt(f * 5, 9), Pt(side * (30 + out * 3), -120), Pt(side * (32 + out * 7) + wave * 0.3, -164 - out * 5), Pt(side * (30 + out * 14) + wave, -186 - out * 4)]
                p = zip(low, high).map { $0 + ($1 - $0) * up }
            }
            b.fill(.ribbon(p, width: { 9.5 - 6.2 * $0 }), .linear([Stop(skin, 0), Stop(out > 2 ? skin.darker(0.16) : skin.darker(0.05), 1)], from: p[0], to: p[3]))
            if out > 1.2 { b.fill(R.rivets([p[1] + (p[2] - p[1]) * 0.3, p[1] + (p[2] - p[1]) * 0.75, p[2] + (p[3] - p[2]) * 0.4], 1.5), RGBA("#FFE1CF", 0.85)) }
        }
        // Its head.
        let puff = 1 + 0.025 * sin(t * 1.6)
        b.fill(.smooth([c + Pt(-19, 14), c + Pt(-22, -2), c + Pt(-26 * puff, -24), c + Pt(-14, -45 * puff), c + Pt(2, -50 * puff), c + Pt(18, -44 * puff), c + Pt(27 * puff, -23), c + Pt(22, -2), c + Pt(19, 14), c + Pt(0, 18)], closed: true), .radial([Stop(skin.lighter(0.4), 0), Stop(skin, 0.5), Stop(deep, 1)], center: c + Pt(-9, -34), radius: 58))
        b.fill(R.rivets([c + Pt(12, -36), c + Pt(18, -28), c + Pt(9, -28), c + Pt(-17, -18)], 2.6), skin.lighter(0.32).alpha(0.8))
        // Eyes, on you.
        let to = look - (c + Pt(0, -4)), d = to.length > 0 ? to.unit * min(3.4, to.length * 0.05) : .zero
        let shut = (t * 0.23).truncatingRemainder(dividingBy: 1) > 0.965
        for q in [-1.0, 1] {
            let e = c + Pt(q * 10, -5)
            if shut { b.stroke(.arc(e + Pt(0, -2), 6, 0.3, .pi - 0.3), deep, 2.4); continue }
            b.fill(.circle(e, 7.8), RGBA("#FFF9EC")); b.fill(R.box(e.x + d.x - 4.6, e.y + d.y - 2.9, 9.2, 5.8, 2.6), RGBA("#231320")); b.fill(.circle(e + d + Pt(-2, -2), 1.5), RGBA.white)
        }
        b.fill(R.all([.ellipse(c + Pt(-17, 4), 4, 2.4), .ellipse(c + Pt(17, 4), 4, 2.4)]), RGBA("#FF9C9C", 0.6))
        if k > 0.3 { b.fill(.smooth([c + Pt(-5, 5), c + Pt(5, 5), c + Pt(0, 11)], closed: true), RGBA("#6B2230")) } else { b.stroke(.smooth([c + Pt(-4, 6), c + Pt(0, 8.5), c + Pt(4, 6)]), RGBA("#6B2230"), 1.8) }
        // The glass, and a lid that's never on for long.
        b.fill(.polygon([Pt(-42, top + 4), Pt(-30, top + 4), Pt(-38, l - 4), Pt(-46, l - 4)]), RGBA.white.alpha(0.15))
        b.stroke(R.box(-w / 2, top, w, -h, 9), RGBA("#D9F8FF", 0.6), 2.4)
        b.fill(R.all([R.box(-55, top - 2, 7, -h + 4, 2), R.box(48, top - 2, 7, -h + 4, 2)]), R.down(brass, top, -h, light: 0.3))
        let lid = b.at(Pt(-40, top - 3), angle: -0.03 - 0.95 * up)
        lid.fill(R.box(-14, -8, 108, 9, 4), R.down(brass, -8, 9, light: 0.4)); lid.fill(R.box(32, -14, 16, 7, 3), brass.darker(0.2))
        if up > 0 { b.fill(R.rivets((0..<8).map { i in let q = (age * 1.4 + L.dice(Double(i))).truncatingRemainder(dividingBy: 1); return Pt(-30 + 70 * L.dice(Double(i) + 4) + 30 * (L.dice(Double(i) + 8) - 0.5) * q, top - 44 * q * (1.5 - q) + 40 * q * q) }, 2.3), RGBA("#C9F6FF", 0.8 * up)) }
    }

    // MARK: The old diving suit

    static func suit(_ b: Brush, _ t: Double, _ age: Double, _ k: Double, _ turn: Int) {
        let cloth = RGBA("#B58A57"), brass = R.brass, dark = cloth.darker(0.5)
        // Hung on its stand. Knock on it and it rings.
        let ring = turn == 1 ? 0.045 * k * sin(age * 22) * exp(-age) : 0.02 * k * sin(age * 5)
        R.shadow(b, Pt(0, 3), 46, 8)
        b.fill(R.box(-3, -190, 6, 190, 2), RGBA("#3A2A20"))
        let n = b.at(.zero, angle: 0.006 * sin(t * 0.8) + ring)
        for q in [-1.0, 1] {
            n.fill(.smooth([Pt(q * 3, -84), Pt(q * 31, -88), Pt(q * 30, -44), Pt(q * 28, -14), Pt(q * 9, -14), Pt(q * 7, -46)], closed: true), R.down(cloth, -88, 76, light: 0.1, dark: 0.45))
            n.stroke(.smooth([Pt(q * 9, -38), Pt(q * 18, -34), Pt(q * 28, -39)]), dark.alpha(0.6), 1.8)
            n.fill(.smooth([Pt(q * 5, 0), Pt(q * 5, -15), Pt(q * 29, -17), Pt(q * 39, -7), Pt(q * 39, 0)], closed: true), R.down(RGBA("#6E5B4C"), -16, 16, light: 0.35)); n.fill(R.box(q > 0 ? 5 : -39, -3, 34, 5, 2), brass.darker(0.25))
        }
        // The arm that stays put, and the one that doesn't.
        n.fill(.ribbon([Pt(-29, -136), Pt(-43, -112), Pt(-45, -88), Pt(-40, -70)], width: { 21 - 5 * $0 }), R.down(cloth.darker(0.1), -140, 72, dark: 0.35))
        n.fill(.ellipse(Pt(-39, -62), 8.5, 10), RGBA("#5E4636"))
        let up = turn == 0 ? L.ease(k * 1.4) : 0, wag = 0.4 * sin(age * 8) * up
        let elbow = Pt(44, -112) + (Pt(56, -138) - Pt(44, -112)) * up, hand = Pt(40, -68) + (Pt(62 + 26 * wag, -186) - Pt(40, -68)) * up
        // The body.
        n.fill(.smooth([Pt(-33, -140), Pt(0, -148), Pt(33, -140), Pt(35, -108), Pt(32, -80), Pt(0, -74), Pt(-32, -80), Pt(-35, -108)], closed: true), .linear([Stop(cloth.lighter(0.16), 0), Stop(cloth, 0.45), Stop(cloth.darker(0.42), 1)], from: Pt(-28, -140), to: Pt(30, -78)))
        n.stroke(R.all([.smooth([Pt(-22, -118), Pt(-14, -106), Pt(-18, -92)]), .smooth([Pt(24, -122), Pt(18, -104), Pt(22, -94)])]), dark.alpha(0.45), 1.8)
        n.fill(R.box(-34, -90, 68, 9, 3), RGBA("#4A3226")); n.fill(R.box(-8, -92, 16, 13, 3), brass)
        n.fill(.smooth([Pt(-11, -126), Pt(0, -129), Pt(11, -126), Pt(9, -108), Pt(0, -101), Pt(-9, -108)], closed: true), R.down(RGBA("#8E9BA2"), -128, 27, light: 0.35))
        n.fill(.ribbon([Pt(29, -136), elbow, elbow + (hand - elbow) * 0.6, hand], width: { 21 - 5 * $0 }), .linear([Stop(cloth.lighter(0.1), 0), Stop(cloth.darker(0.2), 1)], from: Pt(29, -136), to: hand))
        let aim = hand + (hand - elbow).unit * 8
        n.fill(.circle(aim, 9.5), RGBA("#6B5040")); n.stroke(.circle(hand, 8.5), brass.darker(0.1), 3)
        if up > 0.4 { for f in [-0.6, 0, 0.6] { let d = Pt.polar(-.pi / 2 + f + wag, 1); n.stroke(R.lines([(aim + d * 5, aim + d * 16)]), RGBA("#6B5040"), 6.5) } }
        // The collar and the helmet, with a hinge that's seen better days.
        n.fill(.smooth([Pt(-38, -138), Pt(-25, -153), Pt(0, -157), Pt(25, -153), Pt(38, -138), Pt(0, -129)], closed: true), R.down(brass, -157, 28, light: 0.35, dark: 0.45))
        n.fill(R.rivets([-28.0, -10, 10, 28].map { Pt($0, -139 + abs($0) * -0.06) }, 2.6), RGBA("#FFF0CC"))
        let h = Pt(0, -181), copper = L.copper.lighter(0.12)
        n.fill(.circle(h, 33), .radial([Stop(copper.lighter(0.6), 0), Stop(copper, 0.5), Stop(copper.darker(0.55), 1)], center: h + Pt(-12, -14), radius: 52))
        for q in [-1.0, 1] { n.fill(.ellipse(h + Pt(q * 31, 0), 6, 12), R.down(brass, h.y - 12, 24, light: 0.3)); n.fill(.ellipse(h + Pt(q * 33, 0), 3, 7), RGBA("#0D1C26")) }
        n.fill(R.box(-7, -219, 14, 8, 3), brass)
        let lit = turn == 2 ? k : 0.25 * k
        n.fill(.circle(h + Pt(0, 2), 21), R.down(brass, h.y - 19, 42, light: 0.4, dark: 0.5))
        n.fill(.circle(h + Pt(0, 2), 16.5), .radial([Stop(RGBA("#24485A").mix(RGBA("#F0B45A"), lit * 0.6), 0), Stop(RGBA("#08141C"), 1)], center: h + Pt(0, 8), radius: 22))
        // Whoever lives in there.
        let peek = turn == 2 && k > 0 ? L.ease(k * 1.3) : (t * 0.09).truncatingRemainder(dividingBy: 1) > 0.8 ? 1.0 : 0
        if peek > 0 {
            let blink = (t * 0.6).truncatingRemainder(dividingBy: 1) > 0.9 ? 0.2 : 1, y = h.y + 5 + 8 * (1 - peek)
            n.fill(R.all([.ellipse(Pt(-5, y), 3.4, 3.4 * blink), .ellipse(Pt(5, y), 3.4, 3.4 * blink)]), RGBA("#FFF4C9", peek)); n.fill(R.all([.circle(Pt(-4.4, y + 0.4), 1.6 * blink), .circle(Pt(5.6, y + 0.4), 1.6 * blink)]), RGBA("#101820", peek))
        }
        n.stroke(R.lines([(h + Pt(-16, 2), h + Pt(16, 2)), (h + Pt(0, -14), h + Pt(0, 18))]), brass.darker(0.12), 2.4)
        n.stroke(.arc(h + Pt(0, 2), 13, .pi * 1.08, .pi * 1.42), RGBA.white.alpha(0.7), 2.4)
        n.fill(R.rivets((0..<8).map { h + Pt(0, 2) + .polar(Double($0) * .pi / 4 + 0.39, 18.8) }, 1.5), RGBA("#FFF0CC"))
        if turn == 1, k > 0 {
            for i in 0..<3 { let q = (age * 0.9 - Double(i) * 0.24); if q > 0, q < 1 { for s in [0.0, .pi] { b.stroke(.arc(h, 42 + 30 * q, s - 0.55, s + 0.55), RGBA("#FFE2A0", 0.7 * (1 - q)), 3) } } }
        }
    }

    // MARK: The moon pool

    static func moonPool(_ b: Brush, _ t: Double, _ age: Double, _ who: Int?) {
        // A little to the right of where you stand, so you're beside it and not in it.
        let b = b.at(Pt(30, 0)), rx = 73.0, ry = 20.0, blue = RGBA("#2FB4DA")
        b.fill(.ellipse(Pt(0, 6), rx + 18, ry + 12), RGBA.black.alpha(0.4))
        b.fill(.ellipse(Pt(0, 4), rx + 13, ry + 8), R.brass.darker(0.55))
        b.fill(.ellipse(.zero, rx + 13, ry + 8), .linear([Stop(R.brass.darker(0.25), 0), Stop(R.brass.lighter(0.3), 0.3), Stop(R.brass.darker(0.1), 1)], from: Pt(-rx, -ry), to: Pt(rx, ry)))
        b.fill(R.rivets((0..<22).map { let a = Double($0) * 2 * .pi / 22; return Pt((rx + 7) * cos(a), (ry + 4.2) * sin(a)) }, 2), RGBA("#FFF0CC", 0.9))
        b.fill(.ellipse(.zero, rx, ry), .radial([Stop(RGBA("#C8FBFF"), 0), Stop(blue.lighter(0.2), 0.35), Stop(RGBA("#0E5478"), 1)], center: Pt(0, 6), radius: rx))
        b.stroke(.ellipse(Pt(0, 1), rx - 2, ry - 1.5), RGBA("#083448", 0.55), 4)
        // Rings, always spreading.
        for i in 0..<3 { let q = (t * 0.16 + Double(i) / 3).truncatingRemainder(dividingBy: 1); b.stroke(.ellipse(Pt(8, 1), rx * 0.86 * q, ry * 0.8 * q), RGBA("#E4FDFF", 0.5 * (1 - q)), 1.6) }
        b.stroke(R.all((0..<5).map { i in let f = Double(i), x = -50 + f * 20, y = -10 + 5 * f.truncatingRemainder(dividingBy: 2) * 2 + 3 * sin(t * 0.8 + f); return .smooth([Pt(x, y), Pt(x + 9, y - 2.5), Pt(x + 20, y)]) }), RGBA("#F0FFFF", 0.6), 2)
        b.light(Pt(0, -10), 100, RGBA("#6FE0FF", 0.28))
        guard let who else { return }
        // Up, a look round, and away again.
        let rise = L.ease((age - 0.35) / 0.55) * (1 - L.ease((age - 4.9) / 0.6)), over = rise + 0.12 * sin(min(1, max(0, (age - 0.35) / 0.9)) * .pi), bob = 2.5 * sin(age * 2.6)
        let line = 8.0, wet = b.above(line)
        if rise > 0 {
            b.fill(.ellipse(Pt(0, line), 44, 9), RGBA("#0A3C56", 0.5 * rise))
            switch who {
            case 0: seal(wet.at(Pt(0, line + 110 * (1 - over) + bob)), age)
            case 1: turtle(wet.at(Pt(0, line + 92 * (1 - over) + bob)), age)
            case 2: wave(b.at(Pt(0, line)), age, over)
            default: penguin(wet.at(Pt(0, line + 112 * (1 - over) + bob)), age)
            }
            b.stroke(.ellipse(Pt(0, line), 46 + 3 * sin(age * 4), 9), RGBA("#EFFFFF", 0.85 * rise), 3.2)
            b.stroke(.ellipse(Pt(0, line + 1), 58 + 3 * sin(age * 3), 12), RGBA("#EFFFFF", 0.4 * rise), 1.8)
        }
        splash(b, age - 0.35, 1); splash(b, age - 5.05, 0.7)
    }

    /// Drops thrown up from (0, 8), `q` seconds in.
    static func splash(_ b: Brush, _ q: Double, _ size: Double) {
        guard q > 0, q < 1.1 else { return }
        let drops = (0..<22).compactMap { i -> Outline? in
            let f = Double(i), out = (L.dice(f + 3) - 0.5) * 210 * size, up = (130 + 150 * L.dice(f)) * size, y = 8 - up * q + 260 * q * q
            return y > 14 ? nil : .circle(Pt(out * q, y), (2 + 3.4 * L.dice(f + 7)) * (1.1 - q * 0.6))
        }
        b.fill(R.all(drops), RGBA("#D6FAFF", 0.9))
        for i in 0..<9 where q < 0.45 {
            let f = Double(i) - 4, h = (58 - abs(f) * 8) * size * sin(.pi * q / 0.45), x = f * 13 * size
            b.fill(.smooth([Pt(x - 7, 10), Pt(x + f * 2, 8 - h), Pt(x + 7, 10)], closed: true), RGBA("#BFF3FF", 0.6))
        }
    }

    private static func face(_ b: Brush, _ gap: Double, _ y: Double, _ r: Double, _ age: Double) {
        let x = 1.2 * sin(age * 1.1), blink = (age * 0.45).truncatingRemainder(dividingBy: 1) > 0.94 ? 0.15 : 1
        b.fill(R.all([-1.0, 1].map { .ellipse(Pt($0 * gap + x, y), r, r * blink) }), RGBA("#10161C"))
        if blink == 1 { b.fill(R.rivets([-1.0, 1].map { Pt($0 * gap + x - r * 0.35, y - r * 0.4) }, r * 0.36), RGBA.white) }
    }

    private static func seal(_ b: Brush, _ age: Double) {
        let c = RGBA("#7F93A3"), n = b.at(.zero, angle: 0.06 * sin(age * 2))
        for q in [-1.0, 1] { let up = 10 * abs(sin(age * 5)); n.fill(.smooth([Pt(q * 28, -30), Pt(q * 48, -36 - up), Pt(q * 60, -28 - up), Pt(q * 46, -16), Pt(q * 28, -12)], closed: true), c.darker(0.25)) }
        n.fill(.smooth([Pt(-36, 30), Pt(-34, -20), Pt(-27, -50), Pt(-28, -74), Pt(-16, -93), Pt(0, -98), Pt(16, -93), Pt(28, -74), Pt(27, -50), Pt(34, -20), Pt(36, 30)], closed: true), .radial([Stop(c.lighter(0.35), 0), Stop(c, 0.5), Stop(c.darker(0.4), 1)], center: Pt(-10, -80), radius: 100))
        n.fill(.smooth([Pt(-20, 30), Pt(-19, -20), Pt(0, -40), Pt(19, -20), Pt(20, 30)], closed: true), c.lighter(0.42).alpha(0.75))
        n.fill(R.rivets([Pt(18, -86), Pt(11, -90), Pt(-22, -44), Pt(24, -40)], 2.4), c.darker(0.3).alpha(0.6))
        n.fill(R.all([.ellipse(Pt(-7, -60), 10, 8), .ellipse(Pt(7, -60), 10, 8)]), c.lighter(0.6))
        n.stroke(R.all([-1.0, 1].flatMap { q in [0.0, 1, 2].map { .smooth([Pt(q * 12, -60 + $0 * 2), Pt(q * 24, -62 + $0 * 4), Pt(q * 33, -60 + $0 * 6)]) } }), RGBA("#F4FAFF", 0.8), 1.2)
        n.fill(.smooth([Pt(-6, -69), Pt(6, -69), Pt(0, -63)], closed: true), RGBA("#20262C")); n.stroke(.smooth([Pt(-6, -56), Pt(0, -59), Pt(6, -56)]), RGBA("#20262C"), 1.6)
        face(n, 14, -76, 5.4, age)
    }

    private static func turtle(_ b: Brush, _ age: Double) {
        let c = RGBA("#8DB26A"), shell = RGBA("#6E5A35")
        b.fill(.smooth([Pt(-50, 30), Pt(-48, -14), Pt(-30, -42), Pt(0, -50), Pt(30, -42), Pt(48, -14), Pt(50, 30)], closed: true), .radial([Stop(shell.lighter(0.35), 0), Stop(shell, 0.5), Stop(shell.darker(0.4), 1)], center: Pt(-14, -36), radius: 74))
        b.stroke(R.all([.polygon([Pt(-14, -44), Pt(14, -44), Pt(21, -24), Pt(0, -8), Pt(-21, -24)]), R.lines([(Pt(-21, -24), Pt(-46, -18)), (Pt(21, -24), Pt(46, -18)), (Pt(-14, -44), Pt(-20, -47)), (Pt(14, -44), Pt(20, -47))])]), shell.darker(0.5), 2.4)
        let wave = 12 * max(0, sin(age * 4.4))
        for q in [-1.0, 1] { let up = q > 0 ? wave : 0; b.fill(.smooth([Pt(q * 30, 0), Pt(q * 52, -16 - up), Pt(q * 72, -18 - up * 1.6), Pt(q * 62, 4), Pt(q * 40, 14)], closed: true), R.down(c, -30, 40)) }
        let n = b.at(Pt(0, -18), angle: 0.07 * sin(age * 1.4))
        n.fill(.smooth([Pt(-13, 30), Pt(-12, -8), Pt(-22, -30), Pt(-17, -50), Pt(0, -57), Pt(17, -50), Pt(22, -30), Pt(12, -8), Pt(13, 30)], closed: true), .radial([Stop(c.lighter(0.4), 0), Stop(c, 0.55), Stop(c.darker(0.35), 1)], center: Pt(-6, -44), radius: 62))
        n.stroke(R.all([.smooth([Pt(-10, -2), Pt(0, 1), Pt(10, -2)]), .smooth([Pt(-11, 7), Pt(0, 10), Pt(11, 7)])]), c.darker(0.3), 1.6)
        // It has seen a lot, and has the eyebrows for it.
        n.stroke(R.all([.smooth([Pt(-17, -44), Pt(-11, -47), Pt(-5, -44)]), .smooth([Pt(5, -44), Pt(11, -47), Pt(17, -44)])]), RGBA("#F4F1E2"), 3.4)
        n.stroke(.smooth([Pt(-9, -23), Pt(0, -19), Pt(9, -23)]), RGBA("#3C4B24"), 2)
        face(n, 11, -35, 4.4, age)
    }

    private static func wave(_ b: Brush, _ age: Double, _ k: Double) {
        let h = 88 * k, lean = 8 * sin(age * 2.2), sea = RGBA("#3DBFE2")
        b.fill(.smooth([Pt(-42, 5), Pt(-30, -h * 0.5), Pt(-14 + lean, -h * 0.92), Pt(12 + lean, -h * 1.06), Pt(36 + lean, -h * 0.86), Pt(39 + lean, -h * 0.6), Pt(26 + lean, -h * 0.52), Pt(17 + lean, -h * 0.66), Pt(12 + lean * 0.5, -h * 0.4), Pt(24, -h * 0.14), Pt(43, 5), Pt(0, 11)], closed: true), .linear([Stop(sea.lighter(0.55), 0), Stop(sea, 0.45), Stop(RGBA("#14688C"), 1)], from: Pt(0, -h), to: Pt(0, 6)))
        b.stroke(.smooth([Pt(-24, -h * 0.3), Pt(-10 + lean * 0.6, -h * 0.7), Pt(8 + lean, -h * 0.88)]), RGBA("#E8FDFF", 0.6), 3)
        b.fill(R.rivets([Pt(-8, -h * 0.98), Pt(6, -h * 1.08), Pt(21, -h * 1.02), Pt(34, -h * 0.88), Pt(39, -h * 0.7), Pt(31, -h * 0.56)].map { $0 + Pt(lean, 0) }, 6.5 * k), RGBA("#F4FEFF"))
        // Showing off, and knows it.
        let n = b.at(Pt(-6 + lean * 0.6, -h * 0.56)); face(n, 8, 0, 3.8 * k, age); n.stroke(.smooth([Pt(-5, 8), Pt(0, 11), Pt(6, 7)]), RGBA("#10384A"), 2.2)
    }

    private static func penguin(_ b: Brush, _ age: Double) {
        let c = RGBA("#2A3644"), n = b.at(.zero, angle: 0.09 * sin(age * 2.6)), flap = 9 * abs(sin(age * 6))
        for q in [-1.0, 1] { n.fill(.smooth([Pt(q * 27, -50), Pt(q * 42, -34 - flap), Pt(q * 50, -14 - flap * 1.6), Pt(q * 38, -14), Pt(q * 28, -20)], closed: true), c.darker(0.2)) }
        n.fill(.smooth([Pt(-34, 30), Pt(-34, -18), Pt(-26, -56), Pt(-24, -82), Pt(-12, -98), Pt(0, -101), Pt(12, -98), Pt(24, -82), Pt(26, -56), Pt(34, -18), Pt(34, 30)], closed: true), .radial([Stop(c.lighter(0.35), 0), Stop(c, 0.45), Stop(c.darker(0.5), 1)], center: Pt(-10, -86), radius: 100))
        n.fill(.smooth([Pt(-24, 30), Pt(-23, -14), Pt(-13, -46), Pt(0, -52), Pt(13, -46), Pt(23, -14), Pt(24, 30)], closed: true), R.down(RGBA("#FAF6EA"), -52, 80, light: 0.1, dark: 0.2))
        n.fill(R.all([.ellipse(Pt(-9, -76), 10.5, 11.5), .ellipse(Pt(9, -76), 10.5, 11.5), .ellipse(Pt(0, -68), 13, 9)]), RGBA("#FAF6EA"))
        n.fill(.smooth([Pt(-6, -70), Pt(0, -74), Pt(6, -70), Pt(0, -62)], closed: true), RGBA("#F2A33A"))
        // Dressed for something. It isn't sure what.
        n.fill(R.all([.polygon([Pt(0, -47), Pt(-14, -55), Pt(-14, -39)]), .polygon([Pt(0, -47), Pt(14, -55), Pt(14, -39)])]), RGBA("#D9473F")); n.fill(.circle(Pt(0, -47), 3.8), RGBA("#A92E2A"))
        n.fill(R.rivets([Pt(0, -32), Pt(0, -18)], 2.4), RGBA("#2A3644"))
        let hat = n.at(Pt(4, -97), angle: 0.16)
        hat.fill(R.box(-13, -24, 26, 25, 3), R.across(RGBA("#1B222C"), -13, 26)); hat.fill(R.box(-13, -8, 26, 6, 0), RGBA("#D9473F")); hat.fill(.ellipse(Pt(0, 1), 21, 4.5), RGBA("#1B222C"))
        face(n, 9, -78, 4, age)
    }

    // MARK: The crane

    static func crane(_ b: Brush, _ t: Double, _ age: Double, _ what: Int?) {
        let yellow = RGBA("#E3A336"), iron = R.iron, tip = Pt(-112, -276), sea = 50.0
        // Down, a rummage, up with it, a good look, and back it goes.
        var y = -150 + 3 * sin(t * 0.9), holds = false
        if what != nil {
            let down = L.ease(age / 1.1), up = L.ease((age - 1.7) / 1.3), back = L.ease((age - 4.9) / 0.6)
            y = -150 + 214 * down - 190 * up - 24 * L.ease((age - 5.5) / 0.4)
            y += 5 * sin(age * 9) * down * (1 - up); holds = age > 1.6 && back < 1
        }
        let sway = (what == nil ? 3 * sin(t * 0.8) : 9 * sin(age * 2.6) * L.ease((age - 1.7) / 1) * (1 - 0.6 * L.ease((age - 3) / 3))), hook = Pt(tip.x + sway, y)
        let wet = b.above(sea)
        R.shadow(b, Pt(0, 4), 42, 8)
        // The mast.
        b.fill(R.box(-9, -300, 18, 296, 3), R.across(yellow, -9, 18))
        b.stroke(R.lines((0..<9).flatMap { i -> [(Pt, Pt)] in let y = -40 - Double(i) * 27; return [(Pt(-7, y), Pt(7, y - 13)), (Pt(7, y - 13), Pt(-7, y - 27))] }), yellow.darker(0.5).alpha(0.6), 2.2)
        b.fill(R.box(-30, -16, 60, 18, 4), R.down(iron, -16, 18, light: 0.3)); b.fill(R.rivets([-22.0, -8, 8, 22].map { Pt($0, -7) }, 2.6), RGBA("#C9D6DC"))
        // The arm.
        b.stroke(R.lines([(Pt(0, -304), tip + Pt(8, -6))]), RGBA("#1A2127"), 2.4)
        b.fill(.polygon([Pt(6, -270), Pt(6, -250), tip + Pt(0, 6), tip + Pt(0, -6)]), R.down(yellow, -284, 34, light: 0.3))
        b.stroke(R.lines([(Pt(-2, -205), Pt(-52, -262))]), yellow.darker(0.3), 6)
        b.fill(.polygon([Pt(-34, -272), Pt(-26, -271.5), Pt(-34, -256), Pt(-42, -257)]), RGBA("#22272C")); b.fill(.polygon([Pt(-64, -274), Pt(-56, -273.5), Pt(-64, -260), Pt(-72, -261)]), RGBA("#22272C"))
        b.fill(.circle(Pt(0, -304), 6), R.brass)
        // Rope, wheel and winch.
        wet.stroke(R.lines([(tip, hook)]), RGBA("#0F1418"), 3.4); wet.stroke(R.lines([(tip, hook)]), RGBA("#C9A66B"), 1.8)
        b.fill(.circle(tip, 9), iron.lighter(0.25)); b.stroke(.circle(tip, 6), iron.darker(0.4), 2)
        let a = (hook.y + 150) * 0.12, w = Pt(0, -112)
        b.fill(.circle(w + Pt(1, 3), 21), RGBA.black.alpha(0.3)); b.fill(.circle(w, 20), R.down(iron, w.y - 20, 40, light: 0.35)); b.stroke(R.all([6.0, 10, 14].map { .circle(w, $0) }), RGBA("#C9A66B"), 2.6)
        b.stroke(R.lines([(w, w + .polar(a, 24))]), RGBA("#C9D6DC"), 5); b.fill(.circle(w + .polar(a, 24), 6), RGBA("#D9573F")); b.fill(.circle(w, 4), R.brass)
        // What's on the end of it.
        let n = wet.at(hook, angle: -sway * 0.02)
        if holds, let what {
            let m = n.at(Pt(0, 18), angle: 0.12 * sin(age * 3))
            switch what { case 0: boot(m, RGBA("#8A5A3A"), 1); case 1: teapot(m, age); case 2: boot(m, RGBA("#4E7F6A"), 0.68); default: sign(m) }
            if age > 1.8, age < 4.6 { wet.fill(R.rivets((0..<9).map { i in let q = (age * 1.3 + L.dice(Double(i))).truncatingRemainder(dividingBy: 1); return hook + Pt((L.dice(Double(i) + 2) - 0.5) * 40, 66 + 130 * q * q) }, 2.2), RGBA("#C9F6FF", 0.85)) }
        }
        n.fill(R.box(-7, -8, 14, 12, 3), RGBA("#D9573F"))
        n.stroke(.smooth([Pt(0, 4), Pt(0, 12), Pt(7, 18), Pt(2, 26), Pt(-7, 22), Pt(-8, 17)]), RGBA("#C9D6DC"), 4)
        if what != nil { let s = b.at(Pt(tip.x, sea - 12)); splash(s, age - 0.95, 0.4); splash(s, age - 2.1, 0.5); splash(s, age - 5.25, 0.55) }
    }

    private static func boot(_ b: Brush, _ c: RGBA, _ k: Double) {
        let n = b.at(.zero, scale: k * 1.1)
        n.fill(.smooth([Pt(-14, 2), Pt(13, 2), Pt(12, 34), Pt(24, 42), Pt(36, 48), Pt(36, 59), Pt(-13, 59), Pt(-15, 34)], closed: true), .linear([Stop(c.lighter(0.3), 0), Stop(c, 0.4), Stop(c.darker(0.4), 1)], from: Pt(-14, 0), to: Pt(26, 58)))
        n.fill(R.box(-16, 56, 54, 7, 3), c.darker(0.6)); n.fill(R.box(-17, -1, 33, 10, 4), c.lighter(0.25))
        n.stroke(R.lines((0..<3).map { (Pt(3, 18 + Double($0) * 8), Pt(14, 20 + Double($0) * 8)) }), RGBA("#F3E6C8"), 2.2)
        n.fill(.circle(Pt(24, 50), 3.4), RGBA("#7FD1A0"))
        n.stroke(.smooth([Pt(-12, 6), Pt(-20, 20), Pt(-15, 34), Pt(-21, 46)]), RGBA("#4FA36B"), 4)
    }

    private static func teapot(_ b: Brush, _ age: Double) {
        let c = RGBA("#5FA8C4")
        b.stroke(.smooth([Pt(-12, 18), Pt(-7, 3), Pt(0, 0), Pt(7, 3), Pt(12, 18)]), R.brass, 4)
        b.stroke(.smooth([Pt(20, 38), Pt(30, 34), Pt(34, 22), Pt(41, 18)]), c.darker(0.1), 8)
        b.fill(.smooth([Pt(-15, 20), Pt(0, 16), Pt(15, 20), Pt(26, 38), Pt(17, 56), Pt(-17, 56), Pt(-26, 38)], closed: true), .radial([Stop(c.lighter(0.6), 0), Stop(c, 0.5), Stop(c.darker(0.4), 1)], center: Pt(-9, 28), radius: 38))
        b.fill(R.rivets([Pt(-9, 40), Pt(2, 36), Pt(12, 42), Pt(-2, 48)], 3), RGBA("#FFF6E4", 0.9)); b.fill(.ellipse(Pt(0, 19), 14, 4), c.darker(0.2)); b.fill(.circle(Pt(0, 14), 3.6), R.brass)
        for i in 0..<3 { let q = (age * 0.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1); b.fill(.circle(Pt(43 + 6 * sin(q * 6), 12 - 30 * q), 3 + 6 * q), RGBA("#FBF7EE", 0.55 * (1 - q))) }
    }

    /// No fishing. It's a bit late for that.
    private static func sign(_ b: Brush) {
        b.fill(R.box(-3.5, 40, 7, 46, 1), R.across(RGBA("#8A5A3A"), -3.5, 7))
        b.fill(.circle(Pt(0, 28), 27), RGBA("#FAF6EA"))
        b.fill(.smooth([Pt(-16, 28), Pt(-3, 19), Pt(9, 28), Pt(18, 20), Pt(18, 36), Pt(9, 28), Pt(-3, 37)], closed: true), RGBA("#33506A")); b.fill(.circle(Pt(-9, 26), 1.8), RGBA("#FAF6EA"))
        b.stroke(.circle(Pt(0, 28), 25), RGBA("#D9473F"), 5.5); b.stroke(R.lines([(Pt(-17, 11), Pt(17, 45))]), RGBA("#D9473F"), 5.5)
        b.stroke(.smooth([Pt(-3, 62), Pt(6, 68), Pt(-4, 74), Pt(5, 80)]), RGBA("#4FA36B"), 3.4)
    }
}
