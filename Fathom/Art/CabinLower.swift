import Foundation

/// The bottom deck: the engines, the aquarium and the moon pool. See `CabinDecks` for where everything goes.
enum CabinLower {
    typealias R = CabinRooms

    static func draw(_ b: Brush, from: Double, to: Double, _ t: Double, _ s: CabinDecks.Scene) {
        let e = CabinDecks.engines, a = CabinDecks.aquarium, p = CabinDecks.pool
        func sees(_ r: ClosedRange<Double>, _ more: Double = 0) -> Bool { r.lowerBound - more < to && r.upperBound + more > from }
        if sees(CabinDecks.glass.x, 30) { tank(b, from: from, to: to, t, s) }
        if sees(e) { shell(b, e, [RGBA("#23181A"), RGBA("#6A4432"), RGBA("#33211D")], floor: RGBA("#4A4240")); engineRoom(b, t) }
        if sees(a) { shell(b, a, [RGBA("#0F2230"), RGBA("#23495A"), RGBA("#14303F")], floor: RGBA("#3B5563"), hole: true); lounge(b, t, s) }
        if sees(p) { shell(b, p, [RGBA("#0E1F2A"), RGBA("#27505C"), RGBA("#142E38")], floor: RGBA("#3A4F58")); poolRoom(b, t, s) }
        for x in [a.lowerBound, a.upperBound] where x > from - 140 && x < to + 140 { bulkhead(b, x) }
        for l in lamps where l.at.x > from - 200 && l.at.x < to + 200 { lamp(b, l.at, l.k, t) }
        if sees(a) { rug(b); ripples(b, 1200...1860, t, calm: s.calm, RGBA("#8FE9FF", 0.2)) }
        if sees(p) { ripples(b, 1920...2540, t * 0.8, calm: s.calm, RGBA("#7FDCFF", 0.16)) }
        ends(b, from, to)
    }

    /// The disco's lights go over everything, you included.
    static func front(_ b: Brush, from: Double, to: Double, _ t: Double, _ s: CabinDecks.Scene) {
        guard let on = s.on["disco"], from < 1960, to > 1120 else { return }
        let k = fade(on, 0.06, 0.2), colors = ["#FF6FA8", "#FFD15C", "#6FE8FF", "#9D7BFF", "#7DF2A0"].map { RGBA($0) }
        for i in 0..<15 {
            let f = Double(i), turn = t * (s.calm ? 0.25 : 0.8) + f * 2.4, floor = i % 3 == 0
            let x = 1530 + 330 * sin(turn), y = floor ? 706 + 30 * cos(turn) : 390 + 200 * sin(f * 1.7 + t * 0.23)
            guard x > from - 60, x < to + 60 else { continue }
            let c = colors[i % 5], wide = 26 + 9 * abs(cos(turn))
            b.fill(.ellipse(Pt(x, y), wide, floor ? 9 : wide * 0.8), .fade(c.alpha(0.62 * k), center: Pt(x, y), radius: wide), glow: true)
        }
    }

    // MARK: Tools

    /// Comes up quickly after a touch and dies away at the end. `on` runs from 1 down to 0.
    static func fade(_ on: Double, _ up: Double = 0.08, _ down: Double = 0.3) -> Double { ease((1 - on) / up) * ease(on / down) }
    static func ease(_ q: Double) -> Double { let k = max(0, min(1, q)); return k * k * (3 - 2 * k) }
    /// A number between 0 and 1 that's always the same for the same `n`.
    static func dice(_ n: Double) -> Double { let v = sin(n * 127.1 + 3.7) * 43758.5453; return v - v.rounded(.down) }

    // MARK: Walls and floors

    static let lamps: [(at: Pt, k: Double)] = [(Pt(842, 196), 0.95), (Pt(1066, 186), 0.75), (Pt(2070, 196), 0.8), (Pt(2440, 210), 0.55)]

    /// The glass, going round the other way, so it's cut out of the wall.
    private static var pane: Outline {
        let g = CabinDecks.glass, x = g.x.lowerBound, y = g.y.lowerBound, w = g.x.upperBound, h = g.y.upperBound, r = 54.0, k = r * 0.4477
        return Outline([.move(Pt(x + r, y)), .curve(Pt(x + k, y), Pt(x, y + k), Pt(x, y + r)), .line(Pt(x, h - r)), .curve(Pt(x, h - k), Pt(x + k, h), Pt(x + r, h)),
                        .line(Pt(w - r, h)), .curve(Pt(w - k, h), Pt(w, h - k), Pt(w, h - r)), .line(Pt(w, y + r)), .curve(Pt(w, y + k), Pt(w - k, y), Pt(w - r, y)), .close])
    }

    private static func shell(_ b: Brush, _ r: ClosedRange<Double>, _ wall: [RGBA], floor c: RGBA, hole: Bool = false) {
        let x = r.lowerBound, w = r.upperBound - x
        var o = R.box(x, 60, w, 580, 0)
        if hole { o.steps += pane.steps }
        b.fill(o, .linear([Stop(wall[0], 0), Stop(wall[1], 0.45), Stop(wall[2], 1)], from: Pt(0, 60), to: Pt(0, 640)))
        if !hole {
            var seams: [(Pt, Pt)] = [], studs: [Pt] = []
            for k in stride(from: x + 70, to: x + w - 20, by: 140) {
                seams.append((Pt(k, 150), Pt(k, 630)))
                for y in stride(from: 172.0, to: 620, by: 38) { studs += [Pt(k - 7, y), Pt(k + 7, y)] }
            }
            seams += [(Pt(x, 400), Pt(x + w, 400))]
            b.stroke(R.lines(seams), RGBA.black.alpha(0.3), 2.2)
            b.stroke(R.lines(seams.map { ($0.0 + Pt(1.8, 1.4), $0.1 + Pt(1.8, 1.4)) }), RGBA.white.alpha(0.07), 1.2)
            b.fill(R.rivets(studs.map { $0 + Pt(0.6, 0.9) }), RGBA.black.alpha(0.35))
            b.fill(R.rivets(studs, 2), wall[1].lighter(0.3).alpha(0.7))
        }
        b.fill(R.box(x, 626, w, 14, 0), R.down(wall[1].darker(0.2), 626, 14, light: 0.2))
        // floor
        b.fill(R.box(x, 640, w, 130, 0), .linear([Stop(c.darker(0.55), 0), Stop(c.darker(0.18), 0.3), Stop(c, 0.72), Stop(c.darker(0.2), 1)], from: Pt(0, 640), to: Pt(0, 770)))
        let rows = [654.0, 672, 695, 723]
        b.stroke(R.lines(rows.map { (Pt(x, $0), Pt(x + w, $0)) }), RGBA.black.alpha(0.32), 1.6)
        b.stroke(R.lines(rows.map { (Pt(x, $0 + 1.6), Pt(x + w, $0 + 1.6)) }), RGBA.white.alpha(0.08), 1.1)
        var joints: [(Pt, Pt)] = [], pegs: [Pt] = []
        for (n, y) in rows.enumerated() {
            let low = n < 3 ? rows[n + 1] : 768
            for k in stride(from: x + 40 + Double(n * 83 % 130), to: x + w, by: 210) {
                joints.append((Pt(k, y + 1), Pt(k, low - 1)))
                pegs += [Pt(k - 7, (y + low) / 2), Pt(k + 8, (y + low) / 2)]
            }
        }
        b.stroke(R.lines(joints), RGBA.black.alpha(0.28), 1.5)
        b.fill(R.rivets(pegs, 2), RGBA("#8FA3AD", 0.4))
        // The keel, under the last deck there is.
        b.fill(R.box(x, 768, w, 84, 0), .linear([Stop(RGBA("#141A1F"), 0), Stop(RGBA("#080B0F"), 0.4), Stop(RGBA("#030406"), 1)], from: Pt(0, 768), to: Pt(0, 852)))
        for (y, h, k) in [(806.0, 15.0, RGBA("#5A3A26")), (832, 9, RGBA("#2C3B43"))] {
            b.stroke(R.lines([(Pt(x, y), Pt(x + w, y))]), k.darker(0.5), h)
            b.stroke(R.lines([(Pt(x, y - h * 0.25), Pt(x + w, y - h * 0.25))]), k.alpha(0.8), h * 0.26)
        }
        b.fill(R.box(x, 764, w, 14, 0), R.down(RGBA("#5C6D76"), 764, 14, light: 0.25, dark: 0.6))
        b.fill(R.rivets(stride(from: x + 20, to: x + w, by: 40).map { Pt($0, 771) }, 1.9), RGBA("#FFE2B0", 0.4))
        // ceiling
        b.fill(R.box(x, 0, w, 118, 0), .linear([Stop(RGBA("#07090C"), 0), Stop(RGBA("#141A20"), 0.6), Stop(wall[0].darker(0.25), 1)], from: .zero, to: Pt(0, 118)))
        for (y, h, k) in [(74.0, 11.0, RGBA("#7C4A2B")), (92, 7, RGBA("#3F5058")), (105, 5, RGBA("#8A6A35"))] {
            b.stroke(R.lines([(Pt(x, y), Pt(x + w, y))]), k.darker(0.45), h)
            b.stroke(R.lines([(Pt(x, y - h * 0.22), Pt(x + w, y - h * 0.22))]), k.lighter(0.12).alpha(0.8), h * 0.32)
        }
        let clips = stride(from: x + 60, to: x + w - 30, by: 120)
        b.fill(R.all(clips.map { R.box($0, 64, 12, 48, 3) }), RGBA("#222B32"))
        b.fill(R.all(clips.map { R.box($0 + 1.5, 65, 2.5, 46, 1) }), RGBA("#56666F"))
        if hole { frame(b) }
    }

    private static func bulkhead(_ b: Brush, _ x: Double) {
        let c = RGBA("#3C4B55")
        b.fill(R.box(x - 46, 112, 92, 528, 0), .linear([Stop(RGBA.black.alpha(0), 0), Stop(RGBA.black.alpha(0.42), 0.3), Stop(RGBA.black.alpha(0.42), 0.7), Stop(RGBA.black.alpha(0), 1)], from: Pt(x - 46, 0), to: Pt(x + 46, 0)))
        let o = Outline([.move(Pt(x - 100, 100)), .curve(Pt(x - 48, 112), Pt(x - 24, 170), Pt(x - 20, 262)), .line(Pt(x - 20, 648)), .line(Pt(x + 20, 648)), .line(Pt(x + 20, 262)),
                         .curve(Pt(x + 24, 170), Pt(x + 48, 112), Pt(x + 100, 100)), .close])
        b.fill(o, .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.12), 0.42), Stop(c.lighter(0.28), 0.5), Stop(c, 0.6), Stop(c.darker(0.6), 1)], from: Pt(x - 40, 0), to: Pt(x + 40, 0)))
        for s in [-1.0, 1] { b.stroke(Outline([.move(Pt(x + s * 94, 104)), .curve(Pt(x + s * 46, 116), Pt(x + s * 22, 172), Pt(x + s * 18, 262)), .line(Pt(x + s * 18, 646))]), RGBA("#BFE6F5", 0.24), 1.5) }
        let at = stride(from: 210.0, to: 640, by: 44).map { Pt(x, $0) }
        b.fill(R.rivets(at.map { $0 + Pt(0.8, 1.2) }, 3.6), RGBA.black.alpha(0.4))
        b.fill(R.rivets(at, 3), RGBA("#B9C8CF", 0.8))
        b.fill(.polygon([Pt(x - 15, 648), Pt(x + 15, 648), Pt(x + 27, 766), Pt(x - 27, 766)]), .linear([Stop(c.darker(0.62), 0), Stop(c.darker(0.36), 0.5), Stop(c.darker(0.16), 1)], from: Pt(0, 648), to: Pt(0, 766)))
        b.stroke(R.lines([(Pt(x - 15, 650), Pt(x - 26, 764)), (Pt(x + 15, 650), Pt(x + 26, 764))]), RGBA("#FFDFA8", 0.16), 1.4)
        b.fill(R.box(x - 27, 636, 54, 14, 4), R.down(c, 636, 14, light: 0.3, dark: 0.6))
    }

    private static func lamp(_ b: Brush, _ p: Pt, _ k: Double, _ t: Double) {
        let glow = k * (0.96 + 0.04 * sin(t * 6.1 + p.x) * sin(t * 1.7 + p.x)), c = R.brass
        b.stroke(R.lines([(Pt(p.x, 108), Pt(p.x, p.y - 22))]), RGBA("#12161A"), 3)
        b.fill(.polygon([p + Pt(-20, 6), p + Pt(20, 6), Pt(p.x + 160, 640), Pt(p.x - 160, 640)]), .linear([Stop(RGBA.lamp.alpha(0.18 * glow), 0), Stop(RGBA.lamp.alpha(0.06 * glow), 0.5), Stop(RGBA.lamp.alpha(0), 1)], from: p, to: Pt(p.x, 640)), glow: true)
        b.light(p + Pt(0, 40), 250, RGBA("#FFB65A", 0.4 * glow))
        // In a cage, because something down here is always swinging about.
        b.fill(.smooth([p + Pt(-24, 2), p + Pt(-20, -12), p + Pt(-8, -22), p + Pt(8, -22), p + Pt(20, -12), p + Pt(24, 2)], closed: true), .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.2), 0.35), Stop(c.darker(0.55), 1)], from: p + Pt(-24, 0), to: p + Pt(24, 0)))
        b.fill(.ellipse(p + Pt(0, 9), 14, 15), .radial([Stop(RGBA("#FFFBE8"), 0), Stop(RGBA("#FFD589"), 1)], center: p + Pt(0, 7), radius: 16))
        b.light(p + Pt(0, 10), 58, RGBA("#FFDFA0", 0.75 * glow))
        b.stroke(R.all([.arc(p + Pt(0, 2), 22, 0, .pi), .smooth([p + Pt(0, 2), p + Pt(0, 24)]), .smooth([p + Pt(-19, 13), p + Pt(0, 16), p + Pt(19, 13)])]), c.darker(0.25), 2)
        b.fill(.ellipse(Pt(p.x, 706), 160, 32), .radial([Stop(RGBA.lamp.alpha(0.17 * glow), 0), Stop(RGBA.lamp.alpha(0.07 * glow), 0.6), Stop(RGBA.lamp.alpha(0), 1)], center: Pt(p.x, 706), radius: 160), glow: true)
    }

    /// The hull closing in at either end.
    private static func ends(_ b: Brush, _ from: Double, _ to: Double) {
        let l = CabinDecks.spans[CabinDecks.below].lowerBound, r = CabinDecks.spans[CabinDecks.below].upperBound
        let c = [Stop(RGBA("#05070A"), 0), Stop(RGBA("#1B242C"), 0.7), Stop(RGBA("#4A5B66"), 1)]
        if from < l + 120 {
            b.fill(Outline([.move(Pt(l - 420, 0)), .line(Pt(l + 100, 0)), .curve(Pt(l + 30, 130), Pt(l + 14, 250), Pt(l + 14, 400)), .curve(Pt(l + 14, 580), Pt(l + 40, 720), Pt(l + 120, 852)), .line(Pt(l - 420, 852)), .close]), .linear(c, from: Pt(l - 20, 0), to: Pt(l + 60, 0)))
        }
        if to > r - 120 {
            b.fill(Outline([.move(Pt(r + 420, 0)), .line(Pt(r - 100, 0)), .curve(Pt(r - 30, 130), Pt(r - 14, 250), Pt(r - 14, 400)), .curve(Pt(r - 14, 580), Pt(r - 40, 720), Pt(r - 120, 852)), .line(Pt(r + 420, 852)), .close]), .linear(c, from: Pt(r + 20, 0), to: Pt(r - 60, 0)))
        }
    }

    /// Light that has come through moving water.
    static func ripples(_ b: Brush, _ x: ClosedRange<Double>, _ t: Double, calm: Bool, _ c: RGBA) {
        let t = calm ? t * 0.3 : t, wide = x.upperBound - x.lowerBound
        var o: [Outline] = []
        // Short bright scraps that stretch, drift and swap places.
        for i in 0..<44 {
            let f = Double(i), q = dice(f + 21), y = 654 + 106 * q * q, near = 0.55 + 0.8 * q
            let long = (22 + 30 * dice(f + 5)) * near * (0.75 + 0.25 * sin(t * 0.6 + f)), c = Pt(x.lowerBound + 40 + dice(f) * (wide - 80) + 14 * sin(t * 0.23 + f * 2), y)
            let up = 5 * near * sin(t * 0.5 + f * 1.3), tilt = 3 * near * sin(f * 3)
            o.append(.ribbon([c + Pt(-long, tilt), c + Pt(-long * 0.35, up), c + Pt(long * 0.35, up * 0.6), c + Pt(long, -tilt)], width: { 4.4 * near * sin(.pi * $0) + 0.2 }))
        }
        b.fill(R.all(o), c, glow: true)
    }

    static func gauge(_ b: Brush, _ c: Pt, _ r: Double, _ needle: Double) {
        b.fill(.circle(c + Pt(1, 3), r + 5), RGBA.black.alpha(0.4))
        b.fill(.circle(c, r + 4), R.down(R.brass, c.y - r, r * 2, light: 0.35, dark: 0.5))
        b.fill(.circle(c, r), .radial([Stop(RGBA("#FFF6DC"), 0), Stop(RGBA("#E2C48A"), 1)], center: c + Pt(-r * 0.3, -r * 0.3), radius: r * 1.5))
        b.stroke(R.lines((0...8).map { i in let a = .pi * (0.8 + 1.4 * Double(i) / 8); return (c + .polar(a, r * 0.72), c + .polar(a, r * 0.9)) }), RGBA("#4A2D1A"), r * 0.06)
        b.stroke(.arc(c, r * 0.8, .pi * 1.95, .pi * 2.2), RGBA("#D0432F"), r * 0.13)
        b.stroke(R.lines([(c, c + .polar(.pi * (0.8 + 1.4 * needle), r * 0.72))]), RGBA("#B02F22"), r * 0.09)
        b.fill(.circle(c, r * 0.13), RGBA("#3A2215"))
    }
}
