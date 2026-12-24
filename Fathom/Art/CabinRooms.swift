import Foundation

/// The rooms of the sub, side by side: cockpit, living room, gallery and hold. Measured in points on a phone 852 high, so the
/// cabin is as tall as the screen and a good deal wider.
enum CabinRooms {
    static let width = 2560.0, high = 852.0
    /// Where the wall meets the floor, and the walkable part of the floor in front of it.
    static let skirting = 640.0, near = 742.0
    static let ceiling = 112.0

    struct Room { var x: Double, w: Double, wall: [RGBA] }
    static let rooms = [
        Room(x: 0, w: 520, wall: [RGBA("#1B2F40"), RGBA("#33546A"), RGBA("#1C3041")]),
        Room(x: 520, w: 720, wall: [RGBA("#22383D"), RGBA("#4C6F6A"), RGBA("#2B4545")]),
        Room(x: 1240, w: 720, wall: [RGBA("#2B1D2C"), RGBA("#663F4E"), RGBA("#3A2430")]),
        Room(x: 1960, w: 600, wall: [RGBA("#141B20"), RGBA("#2F3B3F"), RGBA("#171E22")]),
    ]

    /// Round holes in the wall, with the sea in them.
    struct Port { var c: Pt, r: Double, rim: RGBA }
    static let ports = [Port(c: Pt(214, 352), r: 150, rim: brass), Port(c: Pt(742, 318), r: 56, rim: brass), Port(c: Pt(1184, 330), r: 40, rim: brass), Port(c: Pt(2396, 318), r: 44, rim: iron)]

    /// Lamps that hang from the ceiling, and how strong each one is.
    static let lamps: [(at: Pt, k: Double)] = [(Pt(438, 196), 0.75), (Pt(640, 190), 0.55), (Pt(1010, 196), 1), (Pt(1464, 190), 1), (Pt(1800, 190), 0.95), (Pt(2170, 214), 0.8)]

    static let brass = RGBA("#D9A653"), iron = RGBA("#5E6E78"), wood = RGBA("#7A4A2E"), dark = RGBA("#0B0E12")

    // MARK: Tools

    /// Many small shapes in one go.
    static func all(_ o: [Outline]) -> Outline { Outline(o.flatMap(\.steps)) }
    static func lines(_ l: [(Pt, Pt)]) -> Outline { Outline(l.flatMap { [.move($0.0), .line($0.1)] }) }
    static func down(_ c: RGBA, _ y: Double, _ h: Double, light: Double = 0.18, dark: Double = 0.4) -> Paint {
        .linear([Stop(c.lighter(light), 0), Stop(c, 0.35), Stop(c.darker(dark), 1)], from: Pt(0, y), to: Pt(0, y + h))
    }
    static func across(_ c: RGBA, _ x: Double, _ w: Double) -> Paint {
        .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.25), 0.3), Stop(c, 0.55), Stop(c.darker(0.55), 1)], from: Pt(x, 0), to: Pt(x + w, 0))
    }
    static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double = 4) -> Outline { .box(x, y, w, h, r) }
    static func rivets(_ p: [Pt], _ r: Double = 2.4) -> Outline { all(p.map { .circle($0, r) }) }
    /// Round the other way, so it's cut out of whatever it's part of.
    private static func hole(_ c: Pt, _ r: Double) -> Outline {
        let k = 0.5522847498 * r
        return Outline([.move(Pt(c.x + r, c.y)), .curve(Pt(c.x + r, c.y - k), Pt(c.x + k, c.y - r), Pt(c.x, c.y - r)), .curve(Pt(c.x - k, c.y - r), Pt(c.x - r, c.y - k), Pt(c.x - r, c.y)),
                        .curve(Pt(c.x - r, c.y + k), Pt(c.x - k, c.y + r), Pt(c.x, c.y + r)), .curve(Pt(c.x + k, c.y + r), Pt(c.x + r, c.y + k), Pt(c.x + r, c.y)), .close])
    }
    static func shadow(_ b: Brush, _ c: Pt, _ rx: Double, _ ry: Double, _ k: Double = 0.5) {
        b.at(c, squash: 1).fill(.ellipse(.zero, rx, ry), .flat(RGBA.black.alpha(k * 0.45)))
        b.fill(.ellipse(c, rx * 0.72, ry * 0.7), RGBA.black.alpha(k * 0.5))
    }

    // MARK: Drawing

    /// Everything that's always there. `from` and `to` are the part you can see.
    static func draw(_ b: Brush, from: Double, to: Double, _ t: Double) {
        for (i, r) in rooms.enumerated() where r.x < to && r.x + r.w > from { room(b, i, r, t) }
        for x in [520.0, 1240, 1960] where x > from - 140 && x < to + 140 { bulkhead(b, x) }
        for p in ports where p.c.x + p.r + 30 > from && p.c.x - p.r - 30 < to { port(b, p) }
        for l in lamps where l.at.x > from - 200 && l.at.x < to + 200 { lamp(b, l.at, l.k, t) }
        if from < 520 { cockpit(b, t) }
        if from < 1240, to > 520 { living(b, t) }
        if from < 1960, to > 1240 { gallery(b, t) }
        if to > 1960 { hold(b, t) }
        ends(b, from, to)
    }

    private static func room(_ b: Brush, _ i: Int, _ r: Room, _ t: Double) {
        // wall
        var o = box(r.x, 60, r.w, skirting - 60, 0)
        for p in ports where p.c.x > r.x && p.c.x < r.x + r.w { o.steps += hole(p.c, p.r).steps }
        b.fill(o, .linear([Stop(r.wall[0], 0), Stop(r.wall[1], 0.42), Stop(r.wall[2], 1)], from: Pt(0, 60), to: Pt(0, skirting)))
        // plates, with a lit edge and a shaded one
        let step = r.w / (r.w / 180).rounded(), ends = [skirting - 10, 160.0]
        var seams: [(Pt, Pt)] = [], studs: [Pt] = []
        for k in stride(from: r.x + step / 2, to: r.x + r.w - 20, by: step) where !ports.contains(where: { abs($0.c.x - k) < $0.r + 26 }) {
            seams.append((Pt(k, 160), Pt(k, ends[0])))
            for y in stride(from: 182.0, to: 460, by: 34) { studs += [Pt(k - 7, y), Pt(k + 7, y)] }
        }
        b.stroke(lines(seams), RGBA.black.alpha(0.3), 2.2)
        b.stroke(lines(seams.map { ($0.0 + Pt(1.8, 0), $0.1 + Pt(1.8, 0)) }), RGBA.white.alpha(0.07), 1.2)
        b.fill(rivets(studs.map { $0 + Pt(0.6, 0.9) }), RGBA.black.alpha(0.35))
        b.fill(rivets(studs, 2), r.wall[1].lighter(0.3).alpha(0.75))
        // The lower wall is panelled where people live, and plain steel where they don't.
        if i == 1 || i == 2 { wainscot(b, r, i == 1 ? wood : RGBA("#5A3226")) }
        floor(b, i, r)
        // The ceiling, and the ribs that hold the sea out.
        b.fill(box(r.x, 0, r.w, ceiling + 6, 0), .linear([Stop(RGBA("#07090C"), 0), Stop(RGBA("#141A20"), 0.6), Stop(r.wall[0].darker(0.25), 1)], from: Pt(0, 0), to: Pt(0, ceiling + 6)))
        for (y, w, c) in [(74.0, 11.0, RGBA("#7C4A2B")), (92, 7, RGBA("#3F5058")), (105, 5, RGBA("#8A6A35"))] {
            b.stroke(lines([(Pt(r.x, y), Pt(r.x + r.w, y))]), c.darker(0.45), w)
            b.stroke(lines([(Pt(r.x, y - w * 0.22), Pt(r.x + r.w, y - w * 0.22))]), c.lighter(0.12).alpha(0.8), w * 0.32)
        }
        let clips = stride(from: r.x + 60, to: r.x + r.w - 30, by: 120)
        b.fill(all(clips.map { box($0, 64, 12, 48, 3) }), RGBA("#222B32"))
        b.fill(all(clips.map { box($0 + 1.5, 65, 2.5, 46, 1) }), RGBA("#56666F"))
    }

    private static func wainscot(_ b: Brush, _ r: Room, _ c: RGBA) {
        b.fill(box(r.x, 486, r.w, skirting - 486, 0), down(c, 486, 154, light: 0.06, dark: 0.5))
        let boards = stride(from: r.x + 18, to: r.x + r.w, by: 36)
        b.stroke(lines(boards.map { (Pt($0, 502), Pt($0, 624)) }), RGBA.black.alpha(0.28), 1.8)
        b.stroke(lines(boards.map { (Pt($0 + 1.6, 502), Pt($0 + 1.6, 624)) }), RGBA("#FFD9A0", 0.1), 1)
        b.fill(box(r.x, 480, r.w, 12, 0), down(c.lighter(0.18), 480, 12))
        b.fill(box(r.x, 492, r.w, 5, 0), RGBA.black.alpha(0.25))
        b.fill(box(r.x, 624, r.w, 16, 0), down(c.darker(0.1), 624, 16))
    }

    private static func floor(_ b: Brush, _ i: Int, _ r: Room) {
        let steel = i == 0 || i == 3, c = steel ? RGBA(i == 0 ? "#40525C" : "#343D41") : RGBA(i == 1 ? "#8A5532" : "#6E3D2A")
        b.fill(box(r.x, skirting, r.w, 130, 0), .linear([Stop(c.darker(0.55), 0), Stop(c.darker(0.18), 0.3), Stop(c, 0.72), Stop(c.darker(0.2), 1)], from: Pt(0, skirting), to: Pt(0, 770)))
        let rows = [654.0, 672, 695, 723]
        b.stroke(lines(rows.map { (Pt(r.x, $0), Pt(r.x + r.w, $0)) }), RGBA.black.alpha(0.32), 1.6)
        b.stroke(lines(rows.map { (Pt(r.x, $0 + 1.6), Pt(r.x + r.w, $0 + 1.6)) }), RGBA.white.alpha(steel ? 0.08 : 0.06), 1.1)
        var ends: [(Pt, Pt)] = [], pegs: [Pt] = []
        for (n, y) in rows.enumerated() {
            let low = n < 3 ? rows[n + 1] : 768
            for x in stride(from: r.x + 40 + Double(n * 83 % 130), to: r.x + r.w, by: 210) {
                ends.append((Pt(x, y + 1), Pt(x + Double(n) * 0.6, low - 1)))
                pegs += [Pt(x - 7, (y + low) / 2), Pt(x + 8, (y + low) / 2)]
            }
        }
        b.stroke(lines(ends), RGBA.black.alpha(0.28), 1.5)
        b.fill(rivets(pegs, steel ? 2 : 1.4), steel ? RGBA("#8FA3AD", 0.4) : RGBA.black.alpha(0.3))
        // The cut edge of the deck, and what's under it.
        b.fill(box(r.x, 768, r.w, 84, 0), .linear([Stop(RGBA("#1A1512"), 0), Stop(RGBA("#0B0A0B"), 0.4), Stop(RGBA("#050506"), 1)], from: Pt(0, 768), to: Pt(0, high)))
        for (y, w, c) in [(806.0, 15.0, RGBA("#5A3A26")), (832, 9, RGBA("#2C3B43"))] {
            b.stroke(lines([(Pt(r.x, y), Pt(r.x + r.w, y))]), c.darker(0.5), w)
            b.stroke(lines([(Pt(r.x, y - w * 0.25), Pt(r.x + r.w, y - w * 0.25))]), c.alpha(0.8), w * 0.26)
        }
        b.fill(box(r.x, 764, r.w, 14, 0), down(steel ? RGBA("#5C6D76") : RGBA("#8E5C38"), 764, 14, light: 0.25, dark: 0.6))
        b.fill(rivets(stride(from: r.x + 20, to: r.x + r.w, by: 40).map { Pt($0, 771) }, 1.9), RGBA("#FFE2B0", 0.4))
    }

    /// A steel rib between two rooms, spreading out where it meets the roof.
    private static func bulkhead(_ b: Brush, _ x: Double) {
        let c = RGBA("#3C4B55")
        b.fill(box(x - 46, 112, 92, skirting - 112, 0), .linear([Stop(RGBA.black.alpha(0), 0), Stop(RGBA.black.alpha(0.42), 0.3), Stop(RGBA.black.alpha(0.42), 0.7), Stop(RGBA.black.alpha(0), 1)], from: Pt(x - 46, 0), to: Pt(x + 46, 0)))
        let o = Outline([.move(Pt(x - 118, 100)), .curve(Pt(x - 50, 112), Pt(x - 24, 170), Pt(x - 20, 262)), .line(Pt(x - 20, 648)), .line(Pt(x + 20, 648)), .line(Pt(x + 20, 262)),
                         .curve(Pt(x + 24, 170), Pt(x + 50, 112), Pt(x + 118, 100)), .close])
        b.fill(o, .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.12), 0.42), Stop(c.lighter(0.28), 0.5), Stop(c, 0.6), Stop(c.darker(0.6), 1)], from: Pt(x - 40, 0), to: Pt(x + 40, 0)))
        b.stroke(Outline([.move(Pt(x - 112, 104)), .curve(Pt(x - 48, 116), Pt(x - 22, 172), Pt(x - 18, 262)), .line(Pt(x - 18, 646))]), RGBA("#FFDFA8", 0.3), 1.6)
        b.stroke(Outline([.move(Pt(x + 112, 104)), .curve(Pt(x + 48, 116), Pt(x + 22, 172), Pt(x + 18, 262)), .line(Pt(x + 18, 646))]), RGBA("#FFDFA8", 0.22), 1.4)
        let at = stride(from: 210.0, to: 640, by: 44).map { Pt(x, $0) }
        b.fill(rivets(at.map { $0 + Pt(0.8, 1.2) }, 3.6), RGBA.black.alpha(0.4))
        b.fill(rivets(at, 3), RGBA("#B9C8CF", 0.8))
        // The sill you step over.
        b.fill(.polygon([Pt(x - 15, 648), Pt(x + 15, 648), Pt(x + 27, 766), Pt(x - 27, 766)]), .linear([Stop(c.darker(0.62), 0), Stop(c.darker(0.36), 0.5), Stop(c.darker(0.16), 1)], from: Pt(0, 648), to: Pt(0, 766)))
        b.stroke(lines([(Pt(x - 15, 650), Pt(x - 26, 764)), (Pt(x + 15, 650), Pt(x + 26, 764))]), RGBA("#FFDFA8", 0.16), 1.4)
        let nails: [Pt] = [(668.0, 11.0), (692, 13), (722, 15), (750, 17)].flatMap { n in [Pt(x - n.1, n.0), Pt(x + n.1, n.0)] }
        b.fill(rivets(nails, 1.8), RGBA("#B9C8CF", 0.35))
        b.fill(box(x - 27, 636, 54, 14, 4), down(c, 636, 14, light: 0.3, dark: 0.6))
    }

    static func port(_ b: Brush, _ p: Port) {
        let w = p.r > 100 ? 26.0 : 13, c = p.rim
        // The glass: dark round the edge, and two streaks of lamplight.
        b.fill(.circle(p.c, p.r), .radial([Stop(RGBA.black.alpha(0), 0), Stop(RGBA.black.alpha(0), 0.7), Stop(RGBA.black.alpha(0.5), 1)], center: p.c, radius: p.r))
        b.stroke(.arc(p.c, p.r * 0.86, .pi * 1.1, .pi * 1.42), RGBA.white.alpha(0.28), p.r * 0.05)
        b.stroke(.arc(p.c, p.r * 0.86, .pi * 1.48, .pi * 1.55), RGBA.white.alpha(0.22), p.r * 0.05)
        b.stroke(.circle(p.c + Pt(2, 5), p.r + w * 0.5), RGBA.black.alpha(0.4), w + 5)
        b.stroke(.circle(p.c, p.r + w * 0.5), .linear([Stop(c.lighter(0.42), 0), Stop(c, 0.4), Stop(c.darker(0.55), 1)], from: p.c + Pt(-p.r * 0.5, -p.r), to: p.c + Pt(p.r * 0.5, p.r)), w)
        b.stroke(.circle(p.c, p.r + 1.5), c.darker(0.62), 3)
        b.stroke(.arc(p.c, p.r + w * 0.82, .pi * 1.05, .pi * 1.7), RGBA("#FFF3D0", 0.7), 1.8)
        let n = p.r > 100 ? 16 : 8, each: Double = 2 * Double.pi / Double(n), out: Double = p.r + w * 0.52
        let at: [Pt] = (0..<n).map { i in p.c + Pt.polar((Double(i) + 0.5) * each, out) }
        b.fill(rivets(at.map { $0 + Pt(0.7, 1.4) }, w * 0.17), RGBA.black.alpha(0.45))
        b.fill(rivets(at, w * 0.14), c.lighter(0.55))
    }

    private static func lamp(_ b: Brush, _ p: Pt, _ k: Double, _ t: Double) {
        let flick = 0.96 + 0.04 * sin(t * 6.1 + p.x) * sin(t * 1.7 + p.x)
        let glow = k * flick
        b.stroke(lines([(Pt(p.x, 108), Pt(p.x, p.y - 22))]), RGBA("#12161A"), 3)
        // Light down the wall, then the shade over it.
        b.fill(.polygon([p + Pt(-20, 6), p + Pt(20, 6), Pt(p.x + 172, 640), Pt(p.x - 172, 640)]), .linear([Stop(RGBA.lamp.alpha(0.2 * glow), 0), Stop(RGBA.lamp.alpha(0.07 * glow), 0.5), Stop(RGBA.lamp.alpha(0), 1)], from: p, to: Pt(p.x, 640)), glow: true)
        b.light(p + Pt(0, 40), 270, RGBA("#FFB65A", 0.42 * glow))
        b.fill(.smooth([p + Pt(-31, 6), p + Pt(-25, -8), p + Pt(-9, -22), p + Pt(9, -22), p + Pt(25, -8), p + Pt(31, 6)], closed: true), .linear([Stop(brass.darker(0.45), 0), Stop(brass.lighter(0.25), 0.35), Stop(brass.darker(0.55), 1)], from: p + Pt(-31, 0), to: p + Pt(31, 0)))
        b.fill(.ellipse(p + Pt(0, 6), 28, 5), RGBA("#FFF0C8"))
        b.light(p + Pt(0, 8), 64, RGBA("#FFDFA0", 0.75 * glow))
        b.fill(.ellipse(Pt(p.x, 706), 170, 34), .radial([Stop(RGBA.lamp.alpha(0.2 * glow), 0), Stop(RGBA.lamp.alpha(0.08 * glow), 0.6), Stop(RGBA.lamp.alpha(0), 1)], center: Pt(p.x, 706), radius: 170), glow: true)
    }

    /// The hull closing in at either end.
    private static func ends(_ b: Brush, _ from: Double, _ to: Double) {
        let c = [Stop(RGBA("#05070A"), 0), Stop(RGBA("#1B242C"), 0.7), Stop(RGBA("#4A5B66"), 1)]
        if from < 120 {
            b.fill(Outline([.move(Pt(-60, 0)), .line(Pt(120, 0)), .curve(Pt(30, 130), Pt(14, 250), Pt(14, 420)), .curve(Pt(14, 600), Pt(30, 720), Pt(90, 852)), .line(Pt(-60, 852)), .close]), .linear(c, from: Pt(-20, 0), to: Pt(60, 0)))
        }
        if to > width - 120 {
            b.fill(Outline([.move(Pt(width + 60, 0)), .line(Pt(width - 120, 0)), .curve(Pt(width - 30, 130), Pt(width - 14, 250), Pt(width - 14, 420)), .curve(Pt(width - 14, 600), Pt(width - 30, 720), Pt(width - 90, 852)), .line(Pt(width + 60, 852)), .close]),
                   .linear(c, from: Pt(width + 20, 0), to: Pt(width - 60, 0)))
        }
    }

    // MARK: Cockpit

    private static func dial(_ b: Brush, _ c: Pt, _ r: Double, _ needle: Double) {
        b.fill(.circle(c + Pt(0, 1.5), r + 3), RGBA.black.alpha(0.4))
        b.fill(.circle(c, r + 2.5), down(brass, c.y - r, r * 2, light: 0.35, dark: 0.5))
        b.fill(.circle(c, r), .radial([Stop(RGBA("#FFF6DC"), 0), Stop(RGBA("#E9CF98"), 1)], center: c + Pt(-r * 0.3, -r * 0.3), radius: r * 1.5))
        b.stroke(lines((0...6).map { i in let a = .pi * (0.8 + 1.4 * Double(i) / 6); return (c + .polar(a, r * 0.72), c + .polar(a, r * 0.9)) }), RGBA("#4A2D1A"), 1)
        b.stroke(lines([(c, c + .polar(.pi * (0.8 + 1.4 * needle), r * 0.75))]), RGBA("#C33B2C"), 1.7)
        b.fill(.circle(c, r * 0.13), RGBA("#3A2215"))
    }

    private static func cockpit(_ b: Brush, _ t: Double) {
        // The sonar, on its own arm.
        let s = Pt(446, 330)
        b.stroke(Outline([.move(Pt(446, 372)), .line(Pt(446, 648))]), across(RGBA("#4B5D68"), 441, 10), 9)
        b.fill(box(s.x - 44, s.y - 44, 88, 88, 20), down(RGBA("#4B5D68"), s.y - 44, 88, light: 0.2, dark: 0.55))
        b.fill(.circle(s, 34), .radial([Stop(RGBA("#0E4A41"), 0), Stop(RGBA("#04211F"), 1)], center: s, radius: 34))
        b.stroke(all([.circle(s, 11), .circle(s, 22), .circle(s, 33)]), RGBA("#6FF2CF", 0.35), 1)
        let turn = t * 0.9
        for i in 0..<5 { b.stroke(lines([(s, s + .polar(turn - Double(i) * 0.09, 32))]), RGBA("#8CFFDD", 0.7 - Double(i) * 0.14), 2, glow: true) }
        for (a, r) in [(0.7, 17.0), (2.9, 25), (4.6, 12)] {
            let ago = (turn - a).truncatingRemainder(dividingBy: 2 * .pi) / (2 * .pi)
            b.fill(.circle(s + .polar(a, r), 2.4), RGBA("#C9FFEE", max(0, 0.95 - ago * 1.3)), glow: true)
        }
        b.light(s, 74, RGBA("#4BE8C0", 0.28))
        // The desk.
        shadow(b, Pt(214, 654), 190, 14)
        b.fill(box(44, 548, 342, 100, 10), down(RGBA("#5B3A28"), 548, 100, light: 0.04, dark: 0.6))
        b.stroke(all([box(58, 570, 92, 66, 5), box(280, 570, 92, 66, 5)]), RGBA.black.alpha(0.35), 2)
        b.fill(box(160, 572, 110, 78, 6), RGBA("#0D0B0C"))
        b.fill(.polygon([Pt(62, 512), Pt(368, 512), Pt(396, 556), Pt(34, 556)]), .linear([Stop(RGBA("#6E8490"), 0), Stop(RGBA("#3A4B56"), 1)], from: Pt(0, 512), to: Pt(0, 556)))
        b.fill(box(30, 553, 370, 13, 6), down(brass, 553, 13, light: 0.3, dark: 0.5))
        dial(b, Pt(104, 533), 14, 0.5 + 0.12 * sin(t * 0.7)); dial(b, Pt(144, 533), 14, 0.3 + 0.05 * sin(t * 1.9)); dial(b, Pt(184, 533), 14, 0.72 + 0.08 * sin(t * 0.43))
        for (i, h) in ["#FFB04D", "#6FF2CF", "#FF6B57", "#FFB04D", "#8FD3FF"].enumerated() {
            let p = Pt(218 + Double(i) * 17, 526), on = 0.55 + 0.45 * sin(t * (0.8 + Double(i) * 0.37) + Double(i) * 2)
            b.light(p, 13, RGBA(h, 0.75 * on)); b.fill(.circle(p, 4), RGBA(h).mix(.black, 0.4 * (1 - on)))
        }
        b.fill(all((0..<5).map { box(213 + Double($0) * 17, 538, 10, 7, 2) }), RGBA("#E8D5AE"))
        for (i, a) in [-0.35, 0.2, -0.1].enumerated() {
            let p = Pt(316 + Double(i) * 20, 544), top = p + Pt(sin(a) * 30, -30)
            b.stroke(lines([(p, top)]), RGBA("#C9D6DC"), 3.4)
            b.fill(.circle(top, 6), .radial([Stop(RGBA("#FF9A7C"), 0), Stop(RGBA("#B4382A"), 1)], center: top + Pt(-2, -2), radius: 8))
        }
        // Speaking tubes, for shouting down.
        for (x, h) in [(74.0, 470.0), (96, 482)] {
            b.stroke(.smooth([Pt(x - 26, 230), Pt(x - 28, 390), Pt(x - 8, 440), Pt(x, h)]), across(brass, x - 30, 10), 7)
            b.fill(.ellipse(Pt(x, h + 3), 11, 7), brass.darker(0.45)); b.stroke(.ellipse(Pt(x, h + 3), 11, 7), brass.lighter(0.3), 2)
        }
    }

    /// The captain's chair, back half. It's yours, so that's settled.
    static let helm = Pt(296, 690), chair = Pt(880, 684)

    static func pilotSeat(_ b: Brush) {
        let p = helm, red = RGBA("#A8452F")
        shadow(b, p + Pt(0, 4), 42, 9)
        b.fill(box(p.x - 5, p.y - 34, 10, 32, 3), across(iron, p.x - 5, 10))
        b.fill(.ellipse(p + Pt(0, 0), 28, 6), down(iron, p.y - 6, 12))
        b.fill(.smooth([p + Pt(-40, -104), p + Pt(-22, -112), p + Pt(-14, -98), p + Pt(-16, -44), p + Pt(-36, -38), p + Pt(-44, -60)], closed: true), .linear([Stop(red.darker(0.45), 0), Stop(red.lighter(0.1), 1)], from: p + Pt(-44, 0), to: p + Pt(-14, 0)))
        b.fill(box(p.x - 38, p.y - 46, 72, 16, 8), down(red, p.y - 46, 16, light: 0.22, dark: 0.5))
        b.fill(rivets([p + Pt(-30, -92), p + Pt(-32, -74), p + Pt(-31, -56)], 1.8), brass.lighter(0.3))
    }

    // MARK: Living room

    private static let spines: [(Double, Double, RGBA)] = {
        var s = Seed(8), out: [(Double, Double, RGBA)] = []
        for _ in 0..<44 { out.append((s.range(7...13), s.range(34...52), RGBA(s.pick(["#B5523B", "#D9A653", "#4E8C84", "#3E5E86", "#E7D3A8", "#7A4B6B", "#6B8F4E", "#C77B4A"])))) }
        return out
    }()

    /// A row of books standing on `y`, from one x to another.
    private static func books(_ b: Brush, _ x0: Double, _ x1: Double, _ y: Double, _ n: Int, tall: Double = 1) {
        var x = x0, i = n
        var bands: [Outline] = []
        while x < x1 - 8 {
            let s = spines[i % spines.count], h = s.1 * tall
            b.fill(box(x, y - h, s.0 - 1, h, 1.5), across(s.2.darker(0.12), x - 1, s.0 + 1))
            bands.append(box(x + 0.6, y - h + 7, s.0 - 2.2, 2.4, 0.5))
            x += s.0; i += 1
        }
        b.fill(all(bands), RGBA("#FFE6B0", 0.6))
    }

    private static func living(_ b: Brush, _ t: Double) {
        stove(b, Pt(596, 648), t)
        // The sill the cat likes.
        b.fill(box(668, 402, 148, 11, 4), down(wood.lighter(0.12), 402, 11, light: 0.25, dark: 0.45))
        let left: [Pt] = [Pt(688, 413), Pt(700, 413), Pt(688, 432)], right: [Pt] = [Pt(796, 413), Pt(784, 413), Pt(796, 432)]
        b.fill(all([.polygon(left), .polygon(right)]), wood.darker(0.35))
        b.fill(box(670, 413, 144, 5, 1), RGBA.black.alpha(0.25))
        // Two small pictures: a mountain nobody's seen for a while, and a boat.
        picture(b, box(858, 292, 62, 46, 3), Pt(858, 292), 62, 46) { b in
            b.fill(box(0, 0, 62, 46, 0), .linear([Stop(RGBA("#F6B98A"), 0), Stop(RGBA("#F7DDA8"), 1)], from: .zero, to: Pt(0, 46)))
            b.fill(.polygon([Pt(0, 46), Pt(18, 16), Pt(30, 32), Pt(42, 12), Pt(62, 46)]), RGBA("#5E6E93"))
            b.fill(.circle(Pt(50, 11), 5), RGBA("#FFF4D0"))
        }
        picture(b, box(934, 318, 38, 48, 3), Pt(934, 318), 38, 48) { b in
            b.fill(box(0, 0, 38, 48, 0), RGBA("#9CCBD0"))
            b.fill(.polygon([Pt(19, 9), Pt(19, 30), Pt(31, 30)]), RGBA("#FFF6E0")); b.fill(.polygon([Pt(17, 13), Pt(17, 30), Pt(8, 30)]), RGBA("#F1D9B0"))
            b.fill(.polygon([Pt(6, 32), Pt(33, 32), Pt(28, 39), Pt(11, 39)]), RGBA("#B5523B")); b.fill(box(0, 38, 38, 10, 0), RGBA("#3F7F93"))
        }
        bookcase(b)
        cupboard(b)
        armchair(b)
        // The side table, for the mug.
        let s = Pt(958, 672)
        shadow(b, s + Pt(0, 3), 30, 7)
        b.stroke(lines([(s + Pt(0, -58), s + Pt(0, -8)), (s + Pt(0, -14), s + Pt(-18, 0)), (s + Pt(0, -14), s + Pt(18, 0))]), wood.darker(0.35), 5)
        b.fill(.ellipse(s + Pt(0, -58), 32, 8), wood.darker(0.4)); b.fill(.ellipse(s + Pt(0, -61), 32, 8), .radial([Stop(wood.lighter(0.3), 0), Stop(wood, 1)], center: s + Pt(-8, -64), radius: 34))
    }

    private static func picture(_ b: Brush, _ o: Outline, _ at: Pt, _ w: Double, _ h: Double, _ inside: (Brush) -> Void) {
        b.fill(box(at.x - 3, at.y - 1, w + 9, h + 9, 4), RGBA.black.alpha(0.3))
        b.fill(box(at.x - 5, at.y - 5, w + 10, h + 10, 4), down(brass.darker(0.2), at.y - 5, h + 10, light: 0.25, dark: 0.45))
        inside(b.at(at))
        b.fill(o, .linear([Stop(RGBA.white.alpha(0.16), 0), Stop(RGBA.white.alpha(0), 0.5)], from: at, to: at + Pt(w, h)))
    }

    private static func stove(_ b: Brush, _ p: Pt, _ t: Double) {
        let c = RGBA("#2B2F36"), fire = 0.8 + 0.12 * sin(t * 5.3) + 0.08 * sin(t * 8.9)
        b.stroke(Outline([.move(p + Pt(-18, -100)), .line(p + Pt(-18, -410)), .curve(p + Pt(-18, -440), p + Pt(-20, -450), p + Pt(-20, -540))]), across(c.lighter(0.12), p.x - 27, 18), 16)
        b.fill(all([box(p.x - 28, p.y - 268, 20, 9, 2), box(p.x - 28, p.y - 388, 20, 9, 2)]), c.lighter(0.25))
        shadow(b, p + Pt(0, 4), 58, 11)
        b.fill(all([box(p.x - 40, p.y - 12, 10, 14, 2), box(p.x + 30, p.y - 12, 10, 14, 2)]), c.darker(0.3))
        b.fill(box(p.x - 46, p.y - 98, 92, 88, 12), down(c, p.y - 98, 88, light: 0.2, dark: 0.45))
        b.fill(box(p.x - 52, p.y - 105, 104, 12, 5), down(c.lighter(0.12), p.y - 105, 12, light: 0.25, dark: 0.4))
        b.fill(box(p.x - 28, p.y - 78, 56, 42, 10), RGBA("#160704"))
        b.fill(box(p.x - 25, p.y - 75, 50, 36, 8), .radial([Stop(RGBA("#FFE28A"), 0), Stop(RGBA("#FF9A3C"), 0.45), Stop(RGBA("#8E2A10"), 1)], center: p + Pt(0, -44), radius: 38 * fire))
        for i in 0..<3 {
            let x = (Double(i) - 1) * 13, h = 15 + 8 * sin(t * (4 + Double(i)) + Double(i) * 2)
            b.fill(.smooth([p + Pt(x - 7, -40), p + Pt(x - 5, -48), p + Pt(x + 2 * sin(t * 6 + x), -44 - h), p + Pt(x + 6, -48), p + Pt(x + 7, -40)], closed: true), RGBA("#FFE9A0", 0.85))
        }
        b.stroke(lines([(p + Pt(-9, -76), p + Pt(-9, -38)), (p + Pt(9, -76), p + Pt(9, -38))]), c.darker(0.2), 3)
        b.light(p + Pt(0, -52), 130, RGBA("#FF8A3C", 0.42 * fire))
        b.fill(.ellipse(p + Pt(0, 14), 90, 14), .radial([Stop(RGBA("#FF8A3C", 0.3 * fire), 0), Stop(RGBA("#FF8A3C", 0), 1)], center: p + Pt(0, 14), radius: 90), glow: true)
        // The kettle's on.
        let k = p + Pt(16, -106), e = RGBA("#3F8F8A")
        b.stroke(.arc(k + Pt(0, -18), 14, .pi * 1.05, .pi * 1.95), RGBA("#3A2215"), 3.4)
        b.fill(.smooth([k + Pt(16, -14), k + Pt(29, -24), k + Pt(27, -28), k + Pt(12, -20)], closed: true), e.darker(0.15))
        b.fill(.smooth([k + Pt(-19, 0), k + Pt(-18, -14), k + Pt(-8, -23), k + Pt(8, -23), k + Pt(18, -14), k + Pt(19, 0)], closed: true), .radial([Stop(e.lighter(0.4), 0), Stop(e, 0.5), Stop(e.darker(0.45), 1)], center: k + Pt(-6, -16), radius: 30))
        b.fill(.circle(k + Pt(0, -25), 3), brass.lighter(0.2))
        steam(b, k + Pt(30, -30), t)
    }

    static func steam(_ b: Brush, _ p: Pt, _ t: Double, _ size: Double = 1) {
        for i in 0..<4 {
            let q = (t * 0.32 + Double(i) / 4).truncatingRemainder(dividingBy: 1)
            b.fill(.circle(p + Pt((8 * q + 6 * sin(q * 6 + t * 0.8)) * size, -58 * q * size), (3 + 9 * q) * size), RGBA("#F4EEE2", 0.2 * sin(.pi * q)))
        }
    }

    private static func bookcase(_ b: Brush) {
        let x = 1026.0, w = 112.0, top = 372.0
        shadow(b, Pt(x + w / 2, 646), 70, 9)
        b.fill(box(x, top, w, 274, 5), down(wood, top, 274, light: 0.12, dark: 0.4))
        b.fill(all([box(x + 8, top + 10, w - 16, 60, 2), box(x + 8, top + 80, w - 16, 62, 2), box(x + 8, top + 152, w - 16, 50, 2)]), RGBA("#26130C"))
        books(b, x + 10, x + 74, top + 70, 0); books(b, x + 10, x + 100, top + 142, 9); books(b, x + 46, x + 102, top + 202, 21, tall: 0.86)
        // A globe of sea glass and a sleeping shell, so it isn't all homework.
        b.fill(.circle(Pt(x + 90, top + 58), 11), .radial([Stop(RGBA("#D7FFF2"), 0), Stop(RGBA("#5FB7A6"), 0.6), Stop(RGBA("#1E5F58"), 1)], center: Pt(x + 86, top + 54), radius: 14))
        b.fill(.smooth([Pt(x + 14, top + 202), Pt(x + 18, top + 184), Pt(x + 30, top + 178), Pt(x + 40, top + 190), Pt(x + 40, top + 202)], closed: true), RGBA("#F1C7A4"))
        b.fill(box(x + 8, top + 212, w - 16, 52, 3), down(wood.darker(0.08), top + 212, 52, light: 0.1, dark: 0.3))
        b.fill(rivets([Pt(x + 50, top + 238), Pt(x + 62, top + 238)], 2.6), brass.lighter(0.2))
        b.stroke(lines([(Pt(x + 56, top + 214), Pt(x + 56, top + 262))]), RGBA.black.alpha(0.4), 1.6)
        b.fill(box(x - 5, top - 6, w + 10, 10, 3), down(wood.lighter(0.15), top - 6, 10, light: 0.25))
    }

    /// Where the gramophone goes, one day.
    private static func cupboard(_ b: Brush) {
        shadow(b, Pt(1184, 646), 44, 8)
        b.fill(box(1152, 556, 64, 90, 4), down(RGBA("#6E4432"), 556, 90, light: 0.12, dark: 0.45))
        b.fill(box(1147, 550, 74, 9, 3), down(RGBA("#8A5A40"), 550, 9, light: 0.25))
        b.stroke(box(1160, 568, 48, 68, 4), RGBA.black.alpha(0.3), 1.8)
        b.fill(.circle(Pt(1202, 602), 2.8), brass.lighter(0.25))
    }

    private static let cloth = RGBA("#2F7A78")

    private static func armchair(_ b: Brush) {
        let p = chair
        shadow(b, p + Pt(0, 4), 66, 12)
        b.fill(all([box(p.x - 46, p.y - 10, 9, 14, 3), box(p.x + 38, p.y - 10, 9, 14, 3)]), wood.darker(0.4))
        b.fill(.smooth([p + Pt(-46, -20), p + Pt(-52, -88), p + Pt(-42, -124), p + Pt(-10, -134), p + Pt(26, -126), p + Pt(38, -92), p + Pt(38, -20)], closed: true),
               .radial([Stop(cloth.lighter(0.22), 0), Stop(cloth, 0.5), Stop(cloth.darker(0.45), 1)], center: p + Pt(-6, -104), radius: 96))
        b.fill(rivets([p + Pt(-22, -96), p + Pt(4, -100), p + Pt(-9, -76), p + Pt(16, -78), p + Pt(-32, -74)], 2.2), cloth.darker(0.4))
        b.fill(box(p.x - 46, p.y - 48, 92, 40, 12), down(cloth, p.y - 48, 40, light: 0.1, dark: 0.45))
        b.fill(.smooth([p + Pt(-56, -8), p + Pt(-60, -52), p + Pt(-52, -66), p + Pt(-38, -60), p + Pt(-36, -8)], closed: true), .linear([Stop(cloth.lighter(0.14), 0), Stop(cloth.darker(0.4), 1)], from: p + Pt(0, -64), to: p + Pt(0, -6)))
    }

    /// The arm of the chair that's in front of whoever is sitting in it.
    static func armrest(_ b: Brush) {
        let p = chair
        b.fill(.smooth([p + Pt(38, -6), p + Pt(36, -50), p + Pt(46, -66), p + Pt(60, -58), p + Pt(62, -8)], closed: true), .linear([Stop(cloth.lighter(0.24), 0), Stop(cloth.darker(0.3), 1)], from: p + Pt(0, -64), to: p + Pt(0, -6)))
        b.stroke(.smooth([p + Pt(40, -54), p + Pt(47, -62), p + Pt(57, -55)]), cloth.lighter(0.5).alpha(0.6), 1.8)
    }

    // MARK: Gallery

    /// Where the nth treasure stands: four shelves of four, lit from above.
    static func treasureSpot(_ i: Int) -> Pt { Pt(1352 + Double(i % 4) * 76, 331 + Double(i / 4) * 76) }
    static let treasureScale = 23.0
    /// And the nth keepsake.
    static func keepsakeSpot(_ i: Int) -> Pt { Pt(1706 + Double(i % 4) * 58, 318 + Double(i / 4) * 68) }
    static let keepsakeScale = 20.0
    static let keepsakeRoom = 12
    /// Where the jars hang, the best places first.
    static let hooks = [Pt(1702, 200), Pt(1648, 234), Pt(1876, 214), Pt(1392, 190), Pt(1336, 218)]

    private static func gallery(_ b: Brush, _ t: Double) {
        let x = 1304.0, w = 324.0, top = 278.0, c = RGBA("#8A5230")
        shadow(b, Pt(x + w / 2, 648), 176, 10)
        b.fill(box(x, top, w, 368, 8), down(c, top, 368, light: 0.1, dark: 0.45))
        b.fill(box(x - 9, top - 12, w + 18, 18, 6), down(c.lighter(0.12), top - 12, 18, light: 0.3))
        b.fill(.smooth([Pt(x + 70, top - 10), Pt(x + 110, top - 28), Pt(x + w / 2, top - 36), Pt(x + w - 110, top - 28), Pt(x + w - 70, top - 10)], closed: true), down(c, top - 36, 26, light: 0.25))
        b.stroke(.arc(Pt(x + w / 2, top - 14), 11, .pi, 2 * .pi), brass.lighter(0.2), 2.4)
        for r in 0..<4 {
            let y = top + 14 + Double(r) * 76
            b.fill(box(x + 12, y, w - 24, 64, 4), .linear([Stop(RGBA("#5B3520"), 0), Stop(RGBA("#2A1510"), 1)], from: Pt(0, y), to: Pt(0, y + 64)))
            for i in 0..<4 { let p = Pt(1352 + Double(i) * 76, y + 2); b.light(p, 48, RGBA("#FFC97A", 0.4)); b.fill(box(p.x - 8, y, 16, 3.4, 1.5), RGBA("#FFF1CC")) }
            b.fill(box(x + 8, y + 62, w - 16, 9, 2), down(c.lighter(0.1), y + 62, 9, light: 0.35))
        }
        b.fill(box(x + 12, 598, w - 24, 40, 4), down(c.darker(0.08), 598, 40, light: 0.12, dark: 0.35))
        // Driftwood shelves for what came up from the wrecks.
        for r in 0..<3 {
            let y = 338.0 + Double(r) * 68, wood = RGBA("#A98C6D")
            b.fill(.smooth([Pt(1676, y + 6), Pt(1674, y), Pt(1740, y - 1), Pt(1820, y + 1), Pt(1912, y - 1), Pt(1914, y + 7), Pt(1830, y + 10), Pt(1750, y + 8)], closed: true), down(wood, y - 1, 10, light: 0.25, dark: 0.5))
            b.fill(box(1682, y + 10, 226, 4, 2), RGBA.black.alpha(0.22))
        }
        for x in [1684.0, 1905] { b.stroke(lines([(Pt(x, 262), Pt(x, 480))]), RGBA("#D8C39B", 0.75), 2.2) }
    }

    // MARK: Hold

    private static func hold(_ b: Brush, _ t: Double) {
        // Pipes, and a leak nobody has got round to.
        for (x, w, c) in [(2482.0, 20.0, RGBA("#7C4A2B")), (2512, 13, RGBA("#4C6570")), (1998, 14, RGBA("#4C6570"))] {
            b.fill(box(x - w / 2, 100, w, 548, 2), across(c, x - w / 2, w))
            b.fill(all([box(x - w / 2 - 4, 250, w + 8, 12, 3), box(x - w / 2 - 4, 520, w + 8, 12, 3)]), down(c.lighter(0.1), 250, 280, light: 0.2))
        }
        b.stroke(.smooth([Pt(2482, 420), Pt(2440, 424), Pt(2300, 424), Pt(2288, 440), Pt(2288, 520)]), RGBA("#3E535D").darker(0.2), 12)
        b.stroke(.smooth([Pt(2482, 417), Pt(2440, 421), Pt(2300, 421)]), RGBA("#8FB0BE", 0.5), 3)
        let v = Pt(2482, 372)
        b.stroke(.circle(v, 19), RGBA("#C0452F"), 6); b.stroke(lines([(v + Pt(-17, 0), v + Pt(17, 0)), (v + Pt(0, -17), v + Pt(0, 17))]), RGBA("#C0452F").darker(0.2), 4.5)
        b.stroke(.arc(v, 20, .pi * 1.1, .pi * 1.6), RGBA("#FF9C80", 0.8), 2); b.fill(.circle(v, 5), brass)
        steam(b, Pt(2292, 520), t * 0.8, 0.8)
        let q = (t * 0.45).truncatingRemainder(dividingBy: 1)
        b.fill(.ellipse(Pt(2288, 528 + 118 * q * q), 1.8, 2.8), RGBA("#BFE9FF", 0.8))
        b.fill(.ellipse(Pt(2288, 652), 20, 4), RGBA("#7FB4C8", 0.35)); b.stroke(.ellipse(Pt(2288, 652), 5 + 18 * q, 1.5 + 3 * q), RGBA("#BFE9FF", 0.5 * (1 - q)), 1.1)
        // Shelving at the back with tins on it.
        b.fill(all([box(2040, 330, 6, 316, 1), box(2224, 330, 6, 316, 1)]), RGBA("#20282D"))
        for y in [388.0, 468] {
            b.fill(box(2034, y, 202, 8, 2), down(RGBA("#55666F"), y, 8, light: 0.2))
            for (i, h) in ["#B5523B", "#D9A653", "#4E8C84", "#8FA6B0", "#C77B4A"].enumerated() {
                let x = 2050 + Double(i) * 34 + (y > 400 ? 6 : 0), tall = 22 + Double((i * 7 + Int(y)) % 11)
                b.fill(box(x, y - tall, 22, tall, 3), across(RGBA(h).darker(0.3), x, 22)); b.fill(box(x, y - tall * 0.7, 22, tall * 0.35, 0), RGBA("#EAD9B4", 0.55))
            }
        }
    }
}
