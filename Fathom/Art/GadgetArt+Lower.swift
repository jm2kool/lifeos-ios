import Foundation

extension GadgetArt {
    fileprivate typealias R = CabinRooms
    fileprivate typealias L = CabinLower

    /// What stands on the bottom deck.
    static func lower(_ b: Brush, _ key: String, _ t: Double, _ on: Double, _ times: Int, _ s: CabinDecks.Scene) {
        guard let g = Gadget.named(key) else { return }
        /// Seconds since it was touched, and how lively it is.
        let age = (1 - on) * g.long, k = on > 0 ? L.fade(on) : 0, t = s.calm ? t * 0.5 : t
        /// Which of its lines it's on, matching what it says.
        let turn = (max(1, times) - 1) % g.says.count
        switch key {
        case "engine": engine(b, t, age, k)
        case "organ": organ(b, t, age, on > 0)
        case "feeder": feeder(b, t, age, k)
        case "octopus": octopus(b, t, age, k, look: s.you + Pt(0, -96) - g.at)
        case "suit": suit(b, t, age, k, turn)
        case "pool": moonPool(b, t, age, on > 0 ? turn : nil)
        case "crane": crane(b, t, age, on > 0 ? turn : nil)
        case "gearboard": gearboard(b, t)
        case "popcorn": popcorn(b, t, age, k)
        case "trampoline": trampoline(b, age, on > 0, calm: s.calm)
        case "disco": disco(b, t, age, k, cable: s.bought.contains(key) ? 124 : 30)
        default: break
        }
    }

    /// A board on the wall with a hook for each kind of gear, and a bench under it.
    private static func gearboard(_ b: Brush, _ t: Double) {
        let wood = RGBA("#8A5A3A")
        b.light(Pt(0, -190), 130, RGBA("#FFC070", 0.3))
        b.fill(R.box(-50, -258, 106, 132, 6), RGBA.black.alpha(0.28))
        b.fill(R.box(-54, -264, 108, 132, 6), R.down(R.brass.darker(0.12), -264, 132)); b.fill(R.box(-49, -259, 98, 122, 4), R.down(RGBA("#2F5A60"), -259, 122))
        b.fill(R.rivets((0..<28).map { Pt(-40 + Double($0 % 7) * 13.4, -248 + Double($0 / 7) * 33) }, 1.2), RGBA.black.alpha(0.3))
        for (k, x, y, s) in [("tophat", -27.0, -226.0, 17.0), ("airtank", 24, -226, 18), ("rainbowlamp", -27, -168, 17), ("stardust", 24, -168, 17)] {
            b.stroke(R.lines([(Pt(x, y - s - 4), Pt(x, y - s + 2))]), R.brass, 3); WareArt.draw(b.at(Pt(x, y), scale: s), k, t)
        }
        // The bench, with a drawer and a few tools.
        R.shadow(b, Pt(0, 20), 62, 7)
        for x in [-48.0, 40] { b.fill(R.box(x, -84, 9, 104, 2), R.across(wood.darker(0.2), x, 9)) }
        b.fill(R.box(-46, -84, 92, 26, 2), R.down(wood.darker(0.1), -84, 26)); b.stroke(R.box(-22, -79, 44, 16, 2), RGBA.black.alpha(0.35), 1.4); b.fill(.circle(Pt(0, -71), 2.6), R.brass)
        b.fill(R.box(-58, -94, 116, 11, 3), R.down(wood.lighter(0.12), -94, 11))
        b.stroke(R.lines([(Pt(-42, -98), Pt(-18, -98))]), RGBA("#B9C8CF"), 4); b.stroke(.arc(Pt(-46, -98), 5, 0.7, 2 * .pi - 0.7), RGBA("#B9C8CF"), 3.4)
        b.fill(R.box(14, -108, 26, 14, 2), RGBA("#C9503F")); b.stroke(.arc(Pt(27, -108), 7, .pi, 2 * .pi), RGBA("#8E3022"), 2.4)
    }

    // MARK: The engine

    private static func engine(_ b: Brush, _ t: Double, _ age: Double, _ k: Double) {
        // Six extra turns while it's roaring, ending where it would have been anyway.
        let a = t * 1.5 + 12 * .pi * L.ease(age / 6)
        let c = L.copper, brass = R.brass, shake = Pt(sin(t * 47) * 1.6 * k, sin(t * 39) * 1.2 * k)
        R.shadow(b, Pt(0, 4), 112, 13, 0.6)
        b.fill(R.box(-98, -16, 196, 18, 4), R.down(R.iron, -16, 18, light: 0.3))
        b.fill(R.rivets((0..<9).map { Pt(-88 + Double($0) * 22, -7) }, 2.4), RGBA("#C9D6DC", 0.7))
        let n = b.at(shake)
        // The flue, up to the pipes.
        n.fill(R.box(-74, -300, 24, 150, 5), R.across(c.darker(0.1), -74, 24))
        n.fill(R.all([R.box(-78, -262, 32, 9, 3), R.box(-78, -196, 32, 9, 3)]), R.across(brass, -78, 32))
        n.fill(.smooth([Pt(-82, -300), Pt(-78, -312), Pt(-62, -316), Pt(-46, -312), Pt(-42, -300)], closed: true), R.across(brass, -82, 40))
        // Four pistons, all taking turns.
        for i in 0..<4 {
            let x = -26 + Double(i) * 31, up = 15 * sin(a + Double(i) * .pi / 2)
            n.fill(R.box(x - 4, -232 - up, 8, 70 + up, 2), R.across(RGBA("#D6E0E4"), x - 4, 8))
            n.fill(R.box(x - 11, -242 - up, 22, 13, 4), R.across(brass.lighter(0.1), x - 11, 22))
            n.fill(R.box(x - 13, -196, 26, 40, 4), R.across(c.darker(0.12), x - 13, 26))
            n.fill(R.box(x - 15, -200, 30, 8, 3), R.across(brass, x - 15, 30))
        }
        // The belly.
        n.fill(R.box(-90, -164, 180, 150, 34), .linear([Stop(c.lighter(0.42), 0), Stop(c, 0.32), Stop(c.darker(0.3), 0.72), Stop(c.darker(0.62), 1)], from: Pt(-20, -164), to: Pt(20, -14)))
        n.stroke(.smooth([Pt(-66, -153), Pt(0, -157), Pt(66, -153)]), RGBA("#FFE3C4", 0.65), 3)
        for x in [-62.0, 58] {
            n.fill(R.box(x - 5, -163, 10, 148, 2), R.down(brass, -163, 148, light: 0.35, dark: 0.55))
            n.fill(R.rivets((0..<6).map { Pt(x, -150 + Double($0) * 25) }, 2), RGBA("#FFF0CC", 0.8))
        }
        // The fire, behind bars, which is where a grin would go.
        let f = Pt(-10, -74), hot = 0.8 + 0.12 * sin(t * 5) + 0.7 * k
        n.fill(.circle(f + Pt(1, 4), 46), RGBA.black.alpha(0.35))
        n.fill(.circle(f, 45), R.down(R.iron, f.y - 45, 90, light: 0.35, dark: 0.55))
        n.fill(R.rivets((0..<10).map { f + .polar(Double($0) * .pi / 5, 39) }, 2.3), RGBA("#C9D6DC", 0.8))
        n.fill(.circle(f, 33), .radial([Stop(RGBA("#FFE08A"), 0), Stop(RGBA("#FF8A33"), 0.45), Stop(RGBA("#7A1F10"), 1)], center: f + Pt(0, 14), radius: 44))
        for (w, h, ink) in [(25.0, 40.0, "#FF7A2A"), (17, 30, "#FFC04A"), (9, 19, "#FFF3B8")] {
            let q = h * (0.9 + 0.12 * sin(t * 7 + w) + 0.18 * k), lean = 4 * sin(t * 4.1 + w)
            n.fill(.smooth([f + Pt(-w, 23), f + Pt(-w * 0.8, 23 - q * 0.5), f + Pt(-w * 0.3 + lean * 0.4, 23 - q * 0.6), f + Pt(lean, 24 - q), f + Pt(w * 0.5, 23 - q * 0.55), f + Pt(w * 0.9, 23 - q * 0.45), f + Pt(w, 23), f + Pt(0, 28)], closed: true), RGBA(ink))
        }
        n.stroke(R.lines([-20.0, -7, 7, 20].map { x in let h = (32 * 32 - x * x).squareRoot(); return (f + Pt(x, -h), f + Pt(x, h)) }), RGBA("#1B2126"), 4)
        n.light(f, 120 + 60 * k, RGBA("#FF9A48", 0.42 * hot))
        L.gauge(n, Pt(-44, -128), 12, min(1, 0.35 + 0.05 * sin(t * 1.4) + 0.6 * k + 0.04 * k * sin(t * 30)))
        // The big wheel on its side, and the rod that turns it.
        let w = Pt(76, -66)
        n.stroke(R.lines([(Pt(67, -194 - 15 * sin(a + 3 * .pi / 2)), w + .polar(a, 24))]), RGBA("#AEBBC1"), 6)
        n.stroke(.circle(w + Pt(2, 4), 40), RGBA.black.alpha(0.35), 10)
        n.stroke(.circle(w, 40), R.down(RGBA("#B84A34"), w.y - 45, 90, light: 0.3, dark: 0.45), 10)
        n.stroke(R.lines((0..<6).map { (w, w + .polar(a + Double($0) * .pi / 3, 37)) }), RGBA("#97392A"), 5)
        n.stroke(.arc(w, 43, .pi * 1.1, .pi * 1.6), RGBA("#FFC9B0", 0.8), 2)
        n.fill(.circle(w, 10), brass); n.fill(.circle(w + Pt(-2, -3), 4), brass.lighter(0.6))
        n.fill(.circle(w + .polar(a, 24), 5), brass.lighter(0.3))
        if k > 0 {
            // Steam from both ears, and a few sparks.
            for i in 0..<14 {
                let q = (age * 1.1 + L.dice(Double(i))).truncatingRemainder(dividingBy: 1), side = i % 2 == 0 ? -1.0 : 1
                b.fill(.circle(Pt(side * (92 + 62 * q), -150 - 44 * q + 10 * sin(Double(i))), 6 + 19 * q), RGBA("#FBF3E8", 0.34 * k * (1 - q)))
            }
            b.fill(R.rivets((0..<12).map { i in let q = (age * 1.7 + L.dice(Double(i) + 5)).truncatingRemainder(dividingBy: 1); return f + Pt((L.dice(Double(i)) - 0.5) * 150 * q, 22 - 190 * q + 120 * q * q) }, 1.8), RGBA("#FFD27A", k), glow: true)
        }
    }

    // MARK: The steam organ

    private static func organ(_ b: Brush, _ t: Double, _ age: Double, _ playing: Bool) {
        let wood = RGBA("#7A3F2C"), brass = R.brass
        // Its tune: which pipe sounds on each beat.
        let tune = [0, 2, 4, 3, 5, 4, 6, 1, 3, 6], beat = age / 0.42, now = Int(beat), live = playing && now < tune.count
        func sound(_ i: Int) -> Double { live && tune[now] == i ? 1 - (beat - Double(now)) * 0.7 : 0 }
        R.shadow(b, Pt(0, 3), 62, 9)
        for i in 0..<7 {
            let x = -42 + Double(i) * 14, tall = [92.0, 116, 136, 148, 136, 116, 92][i], n = sound(i), h = tall + 9 * n
            b.fill(R.box(x - 6 - n, -98 - h, 12 + 2 * n, h, 5), R.across(brass.lighter(0.05 + 0.3 * n), x - 6, 12))
            b.fill(.ellipse(Pt(x, -98 - h + 2), 6.4 + n * 2, 2.6), RGBA("#2A170E"))
            b.fill(.smooth([Pt(x - 4, -122), Pt(x, -132), Pt(x + 4, -122), Pt(x, -118)], closed: true), RGBA("#2A170E"))
            if n > 0 { b.light(Pt(x, -98 - h), 34, RGBA("#FFE2A0", 0.7 * n)) }
        }
        b.fill(R.box(-52, -150, 104, 9, 3), R.down(brass, -150, 9, light: 0.4))
        b.fill(R.box(-52, -100, 104, 100, 6), R.down(wood, -100, 100, light: 0.2, dark: 0.45))
        b.stroke(R.box(-42, -52, 84, 44, 5), wood.darker(0.45), 2.4); b.stroke(R.box(-40.5, -50, 84, 44, 5), wood.lighter(0.3).alpha(0.4), 1.2)
        // Curly bits.
        for q in [-1.0, 1] { b.stroke(.smooth([Pt(q * 6, -30), Pt(q * 18, -42), Pt(q * 30, -34), Pt(q * 25, -24), Pt(q * 18, -30)]), brass, 2.4) }
        b.fill(.circle(Pt(0, -30), 4), brass.lighter(0.2))
        // Keys, stops and a candle.
        b.fill(R.box(-58, -78, 116, 9, 3), R.down(wood.lighter(0.12), -78, 9))
        for i in 0..<14 { let n = sound(i / 2); b.fill(R.box(-51 + Double(i) * 7.3, -88 + 2.5 * n, 6.6, 11, 1.5), n > 0 ? RGBA("#FFD98A") : RGBA("#F7EFDD")) }
        b.fill(R.all([0, 1, 3, 4, 5, 7, 8, 10, 11, 12].map { R.box(-46.4 + Double($0) * 7.3, -88, 4, 6, 1) }), RGBA("#1E1614"))
        b.fill(R.rivets([-44.0, -32, 32, 44].map { Pt($0, -95) }, 3), RGBA("#F3E6C8"))
        // Steam and notes.
        if playing {
            for i in tune.indices {
                let q = (beat - Double(i)) / 4
                guard q > 0, q < 1 else { continue }
                let x = -42 + Double(tune[i]) * 14, tall = [92.0, 116, 136, 148, 136, 116, 92][tune[i]]
                let p = Pt(x + 16 * sin(q * 5 + Double(i)), -104 - tall - 62 * q)
                b.fill(.circle(p + Pt(-3, 10), 5 + 13 * q), RGBA("#FBF3E8", 0.3 * (1 - q)))
                note(b.at(p, scale: 0.8 + 0.4 * q, angle: 0.25 * sin(q * 8), strength: min(1, (1 - q) * 2)), RGBA(["#FFD98A", "#8FE9FF", "#FF9FB8"][i % 3]))
            }
        } else { R.steam(b, Pt(0, -246), t, 0.8) }
    }

    private static func note(_ b: Brush, _ c: RGBA) {
        b.fill(R.all([.ellipse(Pt(-5, 6), 4.6, 3.6), .ellipse(Pt(6, 4), 4.6, 3.6)]), c)
        b.stroke(R.lines([(Pt(-1, 6), Pt(-1, -9)), (Pt(10, 4), Pt(10, -11)), (Pt(-1, -8), Pt(10, -10))]), c, 2.2)
    }

    // MARK: The fish food

    private static func feeder(_ b: Brush, _ t: Double, _ age: Double, _ k: Double) {
        let brass = R.brass, c = RGBA("#4E8C9C")
        // Up the side of the window, along the top, and in.
        let pipe = Outline([.move(Pt(-20, -40)), .line(Pt(-40, -40)), .curve(Pt(-49, -40), Pt(-54, -45), Pt(-54, -54)), .line(Pt(-54, -517)), .curve(Pt(-54, -527), Pt(-48, -533), Pt(-38, -533)), .line(Pt(282, -533))])
        b.stroke(pipe, RGBA("#0A1A22"), 11); b.stroke(pipe, c.darker(0.15), 8.5); b.stroke(pipe, c.lighter(0.4).alpha(0.7), 2)
        b.fill(R.all([-140.0, -300, -440].map { R.box(-61, $0, 14, 7, 2) }), brass)
        b.fill(R.all([72.0, 172, 272].map { x in .polygon([Pt(x - 6, -535), Pt(x + 6, -535), Pt(x + 13, -516), Pt(x - 13, -516)]) }), R.down(brass, -535, 20, light: 0.35))
        if k > 0 { // A lump of dinner on its way.
            for i in 0..<3 { let q = age * 1.6 - Double(i) * 0.25; if q > 0, q < 1 { b.fill(.circle(Pt(-54, -60 - 460 * q), 6), RGBA("#FFC46B")) } }
        }
        R.shadow(b, Pt(0, 3), 32, 6)
        b.fill(.polygon([Pt(-20, 0), Pt(20, 0), Pt(12, -34), Pt(-12, -34)]), R.down(R.iron, -34, 34, light: 0.3))
        b.fill(R.box(-26, -50, 52, 22, 6), R.down(brass, -50, 22, light: 0.35, dark: 0.5))
        // A jar of flakes, jumping about when it's cranked.
        let jump = 3 * k * abs(sin(age * 15))
        b.fill(R.box(-19, -106, 38, 57, 12), RGBA("#BFEFFF", 0.22))
        let level = -86 + 9 * k
        b.fill(.smooth([Pt(-16, -51), Pt(-17, level - jump), Pt(-6, level - 5 + jump), Pt(6, level - 2 - jump), Pt(17, level + 2), Pt(16, -51)], closed: true), R.down(RGBA("#E8894A"), -90, 40, light: 0.25))
        b.fill(R.rivets((0..<14).map { i in let f = Double(i); return Pt((L.dice(f) - 0.5) * 28, -55 - L.dice(f + 3) * 24 - jump * L.dice(f + 6) * 3) }, 2.1), RGBA("#FFD98A"))
        b.stroke(R.box(-19, -106, 38, 57, 12), RGBA("#E4FAFF", 0.6), 1.8); b.stroke(R.lines([(Pt(-12, -96), Pt(-12, -62))]), RGBA.white.alpha(0.6), 2.6)
        b.fill(R.box(-21, -114, 42, 11, 4), R.down(brass, -114, 11, light: 0.4)); b.fill(.circle(Pt(0, -117), 5), RGBA("#D9573F"))
        // A little fish on the front, so everybody knows.
        b.fill(.smooth([Pt(-9, -39), Pt(-2, -44), Pt(6, -39), Pt(12, -44), Pt(12, -34), Pt(6, -39), Pt(-2, -34)], closed: true), RGBA("#5A3A1C"))
        // The crank.
        let a = -0.7 + 6 * .pi * L.ease(age / 2.4), h = Pt(28, -39)
        b.stroke(R.lines([(h, h + .polar(a, 18))]), RGBA("#C9D6DC"), 5); b.fill(.circle(h, 6), brass.lighter(0.2)); b.fill(.circle(h + .polar(a, 18), 6), RGBA("#D9573F"))
    }

    // MARK: Bought things

    private static func popcorn(_ b: Brush, _ t: Double, _ age: Double, _ k: Double) {
        let red = RGBA("#D24B43"), cream = RGBA("#FFF1D6"), corn = RGBA("#FFF0BE"), brass = R.brass
        R.shadow(b, Pt(0, 4), 52, 8)
        b.stroke(R.lines([(Pt(38, -56), Pt(58, -64))]), brass, 5)
        b.fill(R.box(-40, -58, 80, 42, 5), R.down(red, -58, 42, light: 0.2))
        b.fill(R.all([-28.0, -4, 20].map { R.box($0, -57, 8, 40, 0) }), cream.alpha(0.9))
        b.fill(R.box(-43, -62, 86, 8, 3), R.down(brass, -62, 8, light: 0.4))
        // The glass, and what's in it.
        b.fill(R.box(-35, -118, 70, 57, 2), R.down(RGBA("#5C3A22"), -118, 57, light: 0.2, dark: 0.2)); b.light(Pt(0, -100), 58, RGBA("#FFD27A", 0.65 + 0.3 * k))
        b.fill(.smooth([Pt(-34, -62), Pt(-34, -80), Pt(-20, -88), Pt(-4, -84), Pt(12, -90), Pt(28, -80), Pt(34, -78), Pt(34, -62)], closed: true), corn.darker(0.16))
        var near: [Outline] = [], shade: [Outline] = []
        for i in 0..<26 {
            let f = Double(i), jump = (2 + 22 * k) * max(0, sin(t * (4 + 7 * L.dice(f)) + f * 2)) * (k > 0 ? 1 : 0.4)
            let p = Pt(-29 + 58 * L.dice(f), max(-112, -65 - 19 * L.dice(f + 4) - jump))
            near += [.circle(p, 3.6), .circle(p + Pt(3, -2.4), 2.8), .circle(p + Pt(-2.6, -2.6), 2.6)]; shade.append(.circle(p + Pt(0.6, 1.4), 1.3))
        }
        b.fill(R.all(near), corn); b.fill(R.all(shade), RGBA("#E6A948"))
        // The pan it comes out of.
        b.fill(.smooth([Pt(-14, -114), Pt(14, -114), Pt(11, -100), Pt(-11, -100)], closed: true), R.down(RGBA("#AEBBC1"), -114, 14, light: 0.3))
        b.fill(.polygon([Pt(-29, -116), Pt(-19, -116), Pt(-29, -64), Pt(-33, -64)]), RGBA.white.alpha(0.16))
        b.stroke(R.box(-35, -118, 70, 57, 2), brass, 3.4)
        // Its hat.
        let top = -150.0
        for i in 0..<6 {
            let x0 = -46 + Double(i) * 92 / 6, x1 = x0 + 92 / 6, m = (x0 + x1) / 2
            b.fill(Outline([.move(Pt(x0 * 0.62, top)), .line(Pt(x1 * 0.62, top)), .line(Pt(x1, -122)), .curve(Pt(x1, -112), Pt(x0, -112), Pt(x0, -122)), .close]), R.down(i % 2 == 0 ? red : cream, top, 38, light: 0.18, dark: 0.22))
            b.fill(.circle(Pt(m, -125), 2.2), RGBA(sin(t * 3 + Double(i) * .pi) > 0 || k > 0 && sin(age * 14 + Double(i)) > 0 ? "#FFF6D0" : "#E0A24A"))
        }
        b.fill(R.box(-31, top - 6, 62, 8, 3), R.down(brass, top - 6, 8, light: 0.4)); b.fill(.circle(Pt(0, top - 10), 5), brass.lighter(0.2))
        // Wheels.
        for x in [-22.0, 24] {
            let w = Pt(x, -13)
            b.stroke(.circle(w, 13), RGBA("#2B1A14"), 4.5); b.stroke(R.lines((0..<4).map { let d = Pt.polar(Double($0) * .pi / 4, 12); return (w - d, w + d) }), brass, 1.8); b.fill(.circle(w, 3.6), brass.lighter(0.3))
        }
        // Over the top it goes. This far down, it takes its time landing.
        if k > 0 {
            var flying: [Outline] = [], dots: [Outline] = []
            for i in 0..<24 {
                let f = Double(i), q = (age - 0.15 - 2.4 * L.dice(f)) / 1.9
                guard q > 0, q < 1 else { continue }
                let side = (L.dice(f + 9) - 0.5) * 2, p = Pt(side * (26 + 74 * q), -118 - 190 * q * (1.05 - q) - 26 * L.dice(f + 2) * q + 86 * q * q), a = q * 7 + f, r = 1 - 0.6 * max(0, q - 0.8) * 5
                flying += [.circle(p, 4.2 * r), .circle(p + .polar(a, 3.8), 3.2 * r), .circle(p + .polar(a + 2.1, 3.8), 3.2 * r), .circle(p + .polar(a + 4.2, 3.8), 3 * r)]; dots.append(.circle(p, 1.7 * r))
            }
            b.fill(R.all(flying), corn); b.fill(R.all(dots), RGBA("#E6A948"))
        }
    }

    private static func trampoline(_ b: Brush, _ age: Double, _ on: Bool, calm: Bool) {
        // It gives just as you land, in time with your bouncing.
        let k = on ? min(1, age / 0.3) * min(1, (3.6 - age) / 0.5) : 0
        let land = pow(1 - abs(sin(age * .pi / 0.72)), 3), dip = max(0, k) * land * (calm ? 5 : 11), rim = -15.0
        R.shadow(b, Pt(0, 5), 62, 13, 0.6)
        b.stroke(R.lines([(Pt(-46, rim), Pt(-50, 6)), (Pt(46, rim), Pt(50, 6)), (Pt(-20, rim + 8), Pt(-22, 15)), (Pt(20, rim + 8), Pt(22, 15))]), RGBA("#7D8C95"), 5)
        b.fill(R.rivets([Pt(-50, 7), Pt(50, 7), Pt(-22, 16), Pt(22, 16)], 4), RGBA("#20282E"))
        b.fill(.ellipse(Pt(0, rim), 58, 16), RGBA("#12222B"))
        b.stroke(R.lines((0..<26).map { let a = Double($0) * 2 * .pi / 26; return (Pt(46 * cos(a), rim + 11.5 * sin(a)), Pt(56 * cos(a), rim + 15 * sin(a))) }), RGBA("#C9D6DC", 0.8), 1.5)
        b.fill(.ellipse(Pt(0, rim + dip * 0.3), 46, 11.5), .radial([Stop(RGBA("#16324A").lighter(0.1), 0), Stop(RGBA("#2C6C8F"), 1)], center: Pt(0, rim + dip), radius: 48))
        b.fill(.ellipse(Pt(0, rim + dip), 24, 6), RGBA("#FFD15C", 0.9)); b.fill(.ellipse(Pt(0, rim + dip), 16, 3.8), RGBA("#2C6C8F"))
        b.stroke(.ellipse(Pt(0, rim + 1.5), 58, 16), RGBA("#7A2C28"), 6); b.stroke(.ellipse(Pt(0, rim), 58, 16), RGBA("#E2604F"), 5)
        for i in 0..<6 { let a = Double(i) * .pi / 3 + 0.3; b.fill(.ellipse(Pt(58 * cos(a), rim + 16 * sin(a)), 5, 3), RGBA("#FFF1D6")) }
        if k > 0, land > 0.35 { for q in [-1.0, 1] { b.stroke(.smooth([Pt(q * 68, rim - 4), Pt(q * 75, rim - 12), Pt(q * 76, rim - 22)]), RGBA("#FFF1D6", land * 0.8), 3) } }
    }

    private static func disco(_ b: Brush, _ t: Double, _ age: Double, _ k: Double, cable: Double) {
        let r = 25.0, a = t * 0.4 + 9 * L.ease(age / 9) * (k > 0 ? 1 : 0)
        b.stroke(R.lines([(Pt(0, -cable), Pt(0, -r))]), RGBA("#0C1216"), 3); b.stroke(R.lines([(Pt(-0.8, -cable), Pt(-0.8, -r))]), RGBA("#7D8C95"), 1)
        let colors = ["#FF6FA8", "#FFD15C", "#6FE8FF", "#9D7BFF", "#7DF2A0"].map { RGBA($0) }
        if k > 0 {
            for i in 0..<6 {
                let d = .pi / 2 + 1.25 * sin(a * 1.3 + Double(i) * 1.05), far = Pt.polar(d, 330), side = Pt.polar(d + .pi / 2, 27), c = colors[i % 5]
                b.fill(.polygon([.polar(d + .pi / 2, 3), .polar(d - .pi / 2, 3), far - side, far + side]), .linear([Stop(c.alpha(0.42 * k), 0), Stop(c.alpha(0), 1)], from: .zero, to: far), glow: true)
            }
        }
        b.light(.zero, 58 + 34 * k, RGBA("#CFEFFF", 0.3 + 0.35 * k))
        b.fill(R.box(-6, -r - 7, 12, 9, 3), R.brass)
        b.fill(.circle(.zero, r), .radial([Stop(RGBA("#F4FBFF"), 0), Stop(RGBA("#8FA9BC"), 0.55), Stop(RGBA("#34465A"), 1)], center: Pt(-8, -10), radius: 40))
        // Little mirrors going round.
        var lit: [Outline] = [], dark: [Outline] = [], tint: [[Outline]] = [[], [], [], [], []]
        for row in 0..<7 {
            let v0 = -1.35 + Double(row) * 0.386 + 0.02, v1 = v0 + 0.34
            for i in 0..<14 {
                let u0 = (Double(i) * 2 * .pi / 14 + a).truncatingRemainder(dividingBy: 2 * .pi) - .pi, u1 = u0 + 0.4
                guard u0 > -1.55, u1 < 1.55 else { continue }
                let o = Outline.polygon([Pt(r * sin(u0) * cos(v0), r * sin(v0)), Pt(r * sin(u1) * cos(v0), r * sin(v0)), Pt(r * sin(u1) * cos(v1), r * sin(v1)), Pt(r * sin(u0) * cos(v1), r * sin(v1))])
                let n = (i * 5 + row * 3) % 11
                if n < 2 { lit.append(o) } else if n < 5 { tint[(i + row) % 5].append(o) } else if n < 8 { dark.append(o) }
            }
        }
        b.fill(R.all(dark), RGBA("#2B3E52", 0.45)); b.fill(R.all(lit), RGBA.white.alpha(0.85))
        for (i, o) in tint.enumerated() where !o.isEmpty { b.fill(R.all(o), colors[i].alpha(0.45 + 0.5 * k)) }
        ThingArt.glint(b, Pt(-10, -12), 10 + 6 * k, 0.6 + 0.4 * sin(t * 2.2))
    }
}
