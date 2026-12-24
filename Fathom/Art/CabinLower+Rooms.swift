import Foundation

extension CabinLower {
    static let copper = RGBA("#B5683C")

    static func gear(_ b: Brush, _ c: Pt, _ r: Double, teeth: Int, _ a: Double, _ ink: RGBA) {
        var p: [Pt] = []
        for i in 0..<teeth {
            let w = 2 * .pi / Double(teeth), at = a + Double(i) * w
            p += [c + .polar(at, r * 0.86), c + .polar(at + w * 0.14, r), c + .polar(at + w * 0.42, r), c + .polar(at + w * 0.56, r * 0.86)]
        }
        b.fill(.circle(c + Pt(3, 5), r * 0.94), RGBA.black.alpha(0.35))
        b.fill(.polygon(p), .linear([Stop(ink.lighter(0.3), 0), Stop(ink, 0.45), Stop(ink.darker(0.5), 1)], from: c + Pt(-r * 0.6, -r), to: c + Pt(r * 0.6, r)))
        b.fill(R.all((0..<5).map { .circle(c + .polar(a + Double($0) * 2 * .pi / 5, r * 0.5), r * 0.17) }), RGBA("#1A0F0C", 0.85))
        b.stroke(.circle(c, r * 0.76), ink.lighter(0.4).alpha(0.35), 1.6)
        b.fill(.circle(c, r * 0.16), ink.lighter(0.35))
    }

    // MARK: The engines

    static func engineRoom(_ b: Brush, _ t: Double) {
        // Heat, before anything else.
        b.light(Pt(940, 560), 330, RGBA("#FF8A3C", 0.26 + 0.03 * sin(t * 2.3)))
        // Clockwork on the wall that never quite explains itself.
        gear(b, Pt(1000, 262), 48, teeth: 16, t * 0.25, RGBA("#8C5534"))
        gear(b, Pt(1072, 306), 34, teeth: 11, -t * 0.25 * 16 / 11 + 0.12, RGBA("#A98343"))
        // Copper, from everywhere to everywhere.
        func pipe(_ p: [Pt], _ w: Double, _ c: RGBA) {
            b.stroke(.smooth(p.map { $0 + Pt(3, 5) }), RGBA.black.alpha(0.3), w)
            b.stroke(.smooth(p), c.darker(0.35), w)
            b.stroke(.smooth(p.map { $0 + Pt(-w * 0.12, -w * 0.12) }), c, w * 0.6)
            b.stroke(.smooth(p.map { $0 + Pt(-w * 0.22, -w * 0.22) }), c.lighter(0.5).alpha(0.75), w * 0.14)
        }
        pipe([Pt(796, 110), Pt(796, 300), Pt(796, 500), Pt(796, 640)], 22, copper)
        pipe([Pt(826, 110), Pt(826, 330), Pt(832, 372), Pt(870, 386), Pt(1000, 386), Pt(1120, 386), Pt(1152, 372), Pt(1156, 330), Pt(1156, 110)], 15, copper.lighter(0.08))
        pipe([Pt(1160, 420), Pt(1000, 420), Pt(880, 420), Pt(842, 432), Pt(836, 470), Pt(836, 640)], 9, RGBA("#5E8078"))
        let bands = [Pt(796, 200), Pt(796, 452), Pt(796, 610)]
        b.fill(R.all(bands.map { R.box($0.x - 15, $0.y - 6, 30, 12, 3) }), R.down(R.brass.darker(0.1), 194, 420, light: 0.1, dark: 0.2))
        b.fill(R.rivets(bands.flatMap { [$0 + Pt(-10, 0), $0 + Pt(10, 0)] }, 2), RGBA("#FFE9BE", 0.8))
        for x in [900.0, 1040] { b.fill(R.box(x, 376, 11, 21, 3), R.down(R.brass, 376, 21, light: 0.3)) }
        gauge(b, Pt(884, 250), 25, 0.45 + 0.08 * sin(t * 0.9))
        gauge(b, Pt(884, 326), 18, 0.62 + 0.05 * sin(t * 2.3))
        gauge(b, Pt(936, 326), 18, 0.3 + 0.07 * sin(t * 1.3 + 1))
        // A little valve that breathes out now and then.
        let v = Pt(1156, 226)
        b.stroke(.circle(v, 13), RGBA("#C0452F"), 4.5); b.stroke(R.lines([(v + Pt(-12, 0), v + Pt(12, 0)), (v + Pt(0, -12), v + Pt(0, 12))]), RGBA("#8E3022"), 3); b.fill(.circle(v, 3.6), R.brass)
        let q = (t * 0.13).truncatingRemainder(dividingBy: 1)
        if q < 0.32 { for i in 0..<4 { let k = q / 0.32 - Double(i) * 0.12; if k > 0, k < 1 { b.fill(.circle(Pt(1140 - 52 * k, 270 - 14 * k + Double(i % 2) * 6), 4 + 13 * k), RGBA("#F4EEE2", 0.2 * sin(.pi * k))) } } }
        R.shadow(b, Pt(940, 662), 130, 14)
        // Hot light on the floor.
        b.fill(.ellipse(Pt(940, 690), 170, 30), .radial([Stop(RGBA("#FF9A48", 0.24), 0), Stop(RGBA("#FF9A48", 0), 1)], center: Pt(940, 690), radius: 170), glow: true)
    }

    // MARK: The moon pool

    static func poolRoom(_ b: Brush, _ t: Double, _ s: CabinDecks.Scene) {
        let blue = RGBA("#5FD8FF"), sway = s.calm ? 0.3 : 1
        b.light(Pt(2360, 560), 330, blue.alpha(0.3))
        // Ripples thrown up the wall.
        var waves: [Outline] = []
        for i in 0..<26 {
            let f = Double(i), long = 20 + 26 * dice(f + 3), y = 200 + 420 * dice(f + 12), up = 9 * sin(t * 0.7 * sway + f * 1.7)
            let c = Pt(2190 + 300 * dice(f) + 10 * sin(t * 0.3 * sway + f), y)
            waves.append(.ribbon([c + Pt(-long, 4 * sin(f)), c + Pt(-long * 0.35, up), c + Pt(long * 0.35, up * 0.5), c + Pt(long, -5 * sin(f))], width: { 5 * sin(.pi * $0) + 0.2 }))
        }
        b.fill(R.all(waves), blue.alpha(0.13), glow: true)
        // A porthole, with the outside in it.
        let p = Pt(2330, 268)
        b.fill(.circle(p, 47), .linear([Stop(s.water.0.mix(RGBA("#2C8DB4"), 0.35), 0), Stop(s.water.1, 1)], from: p + Pt(0, -46), to: p + Pt(0, 46)))
        let motes = (0..<6).map { i -> Outline in
            let f = Double(i), q = dice(f) + 1 - (t * 0.03 * sway).truncatingRemainder(dividingBy: 1), y = q.truncatingRemainder(dividingBy: 1)
            return .circle(p + Pt(dice(f + 9) * 60 - 30, y * 60 - 30), 1.2 + dice(f + 4))
        }
        b.fill(R.all(motes), RGBA("#CFF4FF", 0.6), glow: true)
        CabinRooms.port(b, .init(c: p, r: 46, rim: R.brass))
        // Lockers.
        for i in 0..<3 {
            let x = 2122 + Double(i) * 42, c = [RGBA("#3F7C86"), RGBA("#B8763C"), RGBA("#3F7C86")][i]
            b.fill(R.box(x + 2, 446, 42, 196, 4), RGBA.black.alpha(0.25))
            b.fill(R.box(x, 440, 40, 200, 4), R.down(c, 440, 200, light: 0.14, dark: 0.5))
            b.stroke(R.box(x + 4, 446, 32, 186, 3), RGBA.black.alpha(0.28), 1.5)
            b.stroke(R.lines((0..<4).map { (Pt(x + 11, 460 + Double($0) * 7), Pt(x + 29, 460 + Double($0) * 7)) }), RGBA.black.alpha(0.45), 2.2)
            b.fill(R.box(x + 30, 540, 4, 16, 2), R.brass.lighter(0.2))
        }
        // Flippers on top, drying since last spring.
        for (x, a) in [(2142.0, -0.2), (2166, 0.12)] { b.at(Pt(x, 440), angle: a).fill(.smooth([Pt(-7, 0), Pt(-13, -34), Pt(0, -40), Pt(13, -34), Pt(7, 0)], closed: true), R.down(RGBA("#F0B13E"), -40, 40, light: 0.25)) }
        // A life ring and a net on the wall, with floats.
        let r = Pt(2430, 486)
        b.stroke(.circle(r + Pt(2, 4), 25), RGBA.black.alpha(0.3), 14); b.stroke(.circle(r, 25), RGBA("#F3EBDC"), 14)
        for i in 0..<4 { let a = Double(i) * .pi / 2 + .pi / 4; b.stroke(.arc(r, 25, a - 0.3, a + 0.3), RGBA("#D9573F"), 14) }
        b.stroke(.arc(r, 30, .pi * 1.05, .pi * 1.6), RGBA.white.alpha(0.5), 2)
        // Ropes: one hanging in loops from its peg.
        let peg = Pt(2262, 392), rope = RGBA("#C9A66B")
        var coils: [Outline] = []
        for i in 0..<4 { let w = 12 + Double(i) * 3.5; coils.append(.smooth([peg, peg + Pt(-w, 34), peg + Pt(-w * 0.7, 82 + Double(i) * 6), peg + Pt(0, 96 + Double(i) * 6), peg + Pt(w * 0.7, 82 + Double(i) * 6), peg + Pt(w, 34), peg])) }
        b.stroke(R.all(coils), rope.darker(0.5), 6); b.stroke(R.all(coils), rope, 3.6)
        b.fill(R.box(peg.x - 4, peg.y - 9, 8, 14, 3), R.brass)
        // Bunting made of old signal flags.
        let line = (0...8).map { i -> Pt in let q = Double(i) / 8; return Pt(2106 + q * 300, 142 + 100 * q * (1 - q) + sin(t * 0.8 + q * 5) * 1.5 * sway) }
        b.stroke(.smooth(line), rope.darker(0.3), 1.6)
        for i in 1..<8 { let c = ["#D9573F", "#F0C45A", "#4E8C9C", "#F3EBDC"][i % 4]; b.at(line[i], angle: 0.08 * sin(t * 1.3 + Double(i)) * sway).fill(.polygon([Pt(-11, 0), Pt(11, 0), Pt(0, 22)]), R.down(RGBA(c), 0, 22, light: 0.1, dark: 0.35)) }
        // Puddles.
        for (x, y, w) in [(2226.0, 742.0, 40.0), (2462, 744, 32), (2120, 730, 26)] {
            b.fill(.ellipse(Pt(x, y), w, w * 0.16), RGBA("#0F3444", 0.6)); b.stroke(.arc(Pt(x, y + w * 0.8), w * 0.9, .pi * 1.36, .pi * 1.62), RGBA("#A9EDFF", 0.35), 1.4)
        }
        b.fill(.ellipse(Pt(2360, 700), 210, 46), .radial([Stop(blue.alpha(0.34), 0), Stop(blue.alpha(0), 1)], center: Pt(2360, 700), radius: 210), glow: true)
    }
}
