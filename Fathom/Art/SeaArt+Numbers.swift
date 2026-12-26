import Foundation

/// A solid with flat faces, turning.
private struct Solid {
    typealias V = SIMD3<Double>
    let corners: [V], faces: [[Int]]

    private static func dot(_ a: V, _ b: V) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }
    private static func unit(_ a: V) -> V { a / dot(a, a).squareRoot() }

    static let twenty: Solid = {
        let f = 1.618033988749895
        var c: [V] = [], faces: [[Int]] = []
        for a in [-1.0, 1] { for b in [-f, f] { c.append(V(0, a, b)); c.append(V(a, b, 0)); c.append(V(b, 0, a)) } }
        func near(_ i: Int, _ j: Int) -> Bool { let d = c[i] - c[j]; return dot(d, d) < 4.1 }
        for i in 0..<12 { for j in (i + 1)..<12 where near(i, j) { for k in (j + 1)..<12 where near(i, k) && near(j, k) { faces.append([i, j, k]) } } }
        return Solid(corners: c.map(unit), faces: faces)
    }()
    static let twelve: Solid = {
        let t = twenty, mids: [V] = t.faces.map { unit(t.corners[$0[0]] + t.corners[$0[1]] + t.corners[$0[2]]) }
        let faces: [[Int]] = t.corners.indices.map { v in
            let n = t.corners[v], round = t.faces.indices.filter { t.faces[$0].contains(v) }
            let e = unit(mids[round[0]] - n * dot(mids[round[0]], n)), g = V(n.y * e.z - n.z * e.y, n.z * e.x - n.x * e.z, n.x * e.y - n.y * e.x)
            return round.sorted { atan2(dot(mids[$0], g), dot(mids[$0], e)) < atan2(dot(mids[$1], g), dot(mids[$1], e)) }
        }
        return Solid(corners: mids, faces: faces)
    }()
    static let cube = Solid(corners: [V(-1, -1, -1), V(1, -1, -1), V(1, 1, -1), V(-1, 1, -1), V(-1, -1, 1), V(1, -1, 1), V(1, 1, 1), V(-1, 1, 1)].map(unit),
                            faces: [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [2, 3, 7, 6], [1, 2, 6, 5], [0, 3, 7, 4]])
    static let eight = Solid(corners: [V(1, 0, 0), V(0, 1, 0), V(-1, 0, 0), V(0, -1, 0), V(0, 0, 1), V(0, 0, -1)],
                             faces: [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [0, 1, 5], [1, 2, 5], [2, 3, 5], [3, 0, 5]])

    /// Each face as it's turned now, and which way it looks.
    func turned(_ r: Double, _ spin: Double, _ tip: Double) -> [(Outline, V)] {
        let cs = cos(spin), ss = sin(spin), ct = cos(tip), st = sin(tip)
        let at: [V] = corners.map { v in let x = v.x * cs + v.z * ss, z = v.z * cs - v.x * ss; return V(x, v.y * ct - z * st, v.y * st + z * ct) }
        return faces.map { f in
            var sum = V.zero
            for i in f { sum += at[i] }
            return (.polygon(f.map { Pt(at[$0].x * r, at[$0].y * r) }), Solid.unit(sum))
        }
    }
}

/// Spiral Sea: everything in it was drawn with a ruler and compass, then left to grow.
extension SeaArt {
    private static let brass = RGBA("#E3B768"), ice = RGBA("#9BE8FF"), plum = RGBA("#8E63E8"), ivory = RGBA("#FFF0D8")

    static func numbers(_ b: Brush, _ p: Place) {
        let s = SeaStage(b, p), W = s.width
        s.pass(every: 460, far: 0.85, from: 360, up: 330, down: 190) { triangles($0, s, $1) }
        s.pass(every: 620, far: 0.55, from: 60, up: 70, down: 80) { b, i in
            let right = i % 2 != 0
            golden(b.at(Pt(right ? W - 62 : 58, 0), angle: (right ? 0.12 : -0.1) + 0.04 * sin(s.t * 0.2), flip: right), s)
        }
        for right in [false, true] {
            s.edge(right: right, every: 640, far: 0.16, from: right ? 540 : 340, up: 330, down: 220) { b, i in
                switch (right, i % 2 == 0) {
                case (false, true): cliff(b, s, 3, 46); tree(b.at(Pt(30, -44)), s)
                case (false, false): crystals(b, s)
                case (true, true): shell(b, s)
                case (true, false):
                    cliff(b, s, 8, 30)
                    Letterform.solid(b, s, "π", at: Pt(46, -28), size: 300, color: s.ink, side: -1, mirror: true, angle: 0.05, deep: 9)
                }
            }
        }
        s.pass(every: 290, far: 0.42, from: 150, up: 50, down: 50) { b, i in
            let right = i % 2 == 0, f = Double(i), k = any(i, 1)
            let kind = [Solid.twenty, .cube, .twelve, .eight][((i % 4) + 4) % 4]
            wire(b.at(Pt((right ? W - 48 - 38 * k : 46 + 38 * k) + 8 * sin(s.t * 0.23 + f), 7 * sin(s.t * 0.4 + f))), s, kind, 25 + 12 * any(i, 2), s.t * 0.42 + f, [ice, ivory, s.ink.lighter(0.4)][((i % 3) + 3) % 3])
        }
        s.pass(every: 640, far: 0.33, from: 790, up: 40, down: 40) { b, i in forever(b.at(Pt(i % 2 == 0 ? W - 66 : 68, 0), angle: 0.12 * sin(s.t * 0.3)), s) }
    }

    // MARK: Far off

    /// Mountains made of triangles made of triangles, a protractor for a moon, and waves that never miss.
    private static func triangles(_ b: Brush, _ s: SeaStage, _ i: Int) {
        let W = s.width, m = Pt(W * 0.5, -100)
        var dial: [Outline] = [.arc(m, 128, .pi, 2 * .pi), .arc(m, 104, .pi, 2 * .pi), .arc(m, 42, .pi, 2 * .pi)], ticks: [(Pt, Pt)] = [(m - Pt(128, 0), m + Pt(128, 0))]
        for n in 0...36 { let a = .pi + Double(n) * .pi / 36, u = Pt.polar(a, 1); ticks.append((m + u * 128, m + u * (n % 6 == 0 ? 104 : n % 3 == 0 ? 113 : 119))); if n % 6 == 0 { ticks.append((m + u * 42, m + u * 96)) } }
        let hand = Pt.polar(.pi * (1.5 + 0.38 * sin(s.t * 0.09 + Double(i))), 124)
        ticks.append((m, m + hand))
        dial.append(CabinRooms.lines(ticks))
        b.stroke(CabinRooms.all(dial), s.ink.lighter(0.4).alpha(0.17), 1.2)
        var small: [Outline] = []
        func split(_ x: Double, _ y: Double, _ w: Double, _ n: Int) {
            let h = w * 0.866
            if n == 0 { small.append(.polygon([Pt(x, y), Pt(x + w, y), Pt(x + w / 2, y - h)])); return }
            split(x, y, w / 2, n - 1); split(x + w / 2, y, w / 2, n - 1); split(x + w / 4, y - h / 2, w / 2, n - 1)
        }
        split(-70, 120, 236, 4); split(W - 160, 130, 250, 4); split(W * 0.5 - 62, 110, 112, 3)
        b.fill(CabinRooms.all(small), s.ghost(0.27, -95, 240))
        var waves: [Outline] = []
        for k in 0..<3 { let f = Double(k); waves.append(.smooth((0...30).map { (n: Int) -> Pt in let x = Double(n) * W / 28 - 10; return Pt(x, 152 + (26 - 7 * f) * sin(x * 0.026 * (1 + f * 0.5) + s.t * 0.35 + f)) })) }
        b.stroke(CabinRooms.all(waves), s.ink.lighter(0.3).alpha(0.2), 1.5)
    }

    // MARK: Drifting

    private static func golden(_ b: Brush, _ s: SeaStage) {
        var x = -55.0, y = -34.0, w = 110.0, h = 68.0, boxes: [Outline] = [], turns: [Outline] = []
        for n in 0..<7 {
            let z = min(w, h)
            switch n % 4 {
            case 0: boxes.append(.box(x, y, z, z, 0)); turns.append(.arc(Pt(x + z, y + z), z, .pi, 1.5 * .pi)); x += z; w -= z
            case 1: boxes.append(.box(x, y, z, z, 0)); turns.append(.arc(Pt(x, y + z), z, -.pi / 2, 0)); y += z; h -= z
            case 2: boxes.append(.box(x + w - z, y, z, z, 0)); turns.append(.arc(Pt(x + w - z, y), z, 0, .pi / 2)); w -= z
            default: boxes.append(.box(x, y + h - z, z, z, 0)); turns.append(.arc(Pt(x + z, y + h - z), z, .pi / 2, .pi)); h -= z
            }
        }
        b.fill(boxes[0], s.lit(s.ink).alpha(0.1)); b.fill(boxes[1], s.lit(plum).alpha(0.16)); b.fill(boxes[2], s.lit(ice).alpha(0.12))
        b.stroke(CabinRooms.all(boxes), s.lit(ivory).alpha(0.45), 1.2)
        b.stroke(CabinRooms.all(turns), s.lit(s.ink).alpha(0.25), 8, glow: true)
        b.stroke(CabinRooms.all(turns), s.lit(s.ink.lighter(0.5)), 2.6)
    }

    private static func wire(_ b: Brush, _ s: SeaStage, _ kind: Solid, _ r: Double, _ spin: Double, _ c: RGBA) {
        var front: [Outline] = [], back: [Outline] = []
        for (o, n) in kind.turned(r, spin, 0.5 + 0.3 * sin(spin * 0.5)) { if n.z > 0 { front.append(o) } else { back.append(o) } }
        b.light(.zero, r * 1.9, c.alpha(0.2 * s.glow))
        b.stroke(CabinRooms.all(back), s.lit(c).alpha(0.32), 1)
        b.fill(CabinRooms.all(front), .linear([Stop(s.lit(c).alpha(0.3), 0), Stop(s.lit(c).alpha(0.05), 1)], from: Pt(-r, -r), to: Pt(r, r)))
        b.stroke(CabinRooms.all(front), s.lit(c.lighter(0.3)).alpha(0.95), 1.7)
    }

    /// Round and round for ever, and it's been counting.
    private static func forever(_ b: Brush, _ s: SeaStage) {
        func at(_ a: Double) -> Pt { let k = 1 + sin(a) * sin(a); return Pt(44 * cos(a) / k, 50 * sin(a) * cos(a) / k) }
        let loop = Outline.smooth((0..<28).map { at(Double($0) * .pi / 14) }, closed: true)
        b.stroke(loop, s.lit(plum).alpha(0.4), 13, glow: true)
        b.stroke(loop, s.lit(plum.lighter(0.25)), 6.5)
        b.stroke(loop, s.lit(ivory), 1.8)
        for n in 0..<2 { let q = at(s.t * 0.8 + Double(n) * .pi); b.light(q, 22, ivory.alpha(0.7 * s.glow)); b.fill(.circle(q, 4.4), s.lit(.white)) }
    }

    // MARK: At the edges

    /// Six-sided stone, grown in rows. Some of them are lit from below.
    private static func cliff(_ b: Brush, _ s: SeaStage, _ seed: Int, _ high: Double) {
        let r = 23.0, c = RGBA("#5B4A78").mix(s.ink, 0.38)
        for row in 0..<5 {
            var body: [Outline] = [], left: [Outline] = [], right: [Outline] = [], tops: [Outline] = [], lamps: [Outline] = []
            for col in 0..<3 {
                let k = seed * 41 + row * 7 + col, x = -20 + Double(col) * r * 3 + (row % 2 == 0 ? 0 : r * 1.5), out = max(0, x) / 100
                guard x < 112 - Double(row) * 7 else { continue }
                let y = Double(row) * r * 0.5 - high * any(k, 1) + 30 * out * out + 8, low = 186 - 105 * out - 34 * any(k, 2)
                let v = (0..<6).map { (n: Int) -> Pt in let a = Double(n) * .pi / 3; return Pt(x + cos(a) * r, y + sin(a) * r * 0.55) }
                func down(_ q: Pt) -> Pt { Pt(q.x, low + (q.y - y)) }
                body.append(.polygon([v[0], v[1], v[2], v[3], down(v[3]), down(v[2]), down(v[1]), down(v[0])]))
                left.append(.polygon([v[2], v[3], down(v[3]), down(v[2])])); right.append(.polygon([v[0], v[1], down(v[1]), down(v[0])]))
                tops.append(.polygon(v))
                if any(k, 5) < 0.4 { lamps.append(.polygon(v.map { Pt(x, y) + ($0 - Pt(x, y)) * 0.62 })) }
            }
            b.fill(CabinRooms.all(body), .linear([Stop(s.wet(c), 0), Stop(s.wet(c.darker(0.5)), 0.4), Stop(s.dark, 0.8), Stop(s.dark.alpha(0.5), 1)], from: Pt(0, -30), to: Pt(0, 190)))
            b.fill(CabinRooms.all(left), .linear([Stop(RGBA.black.alpha(0.5), 0), Stop(RGBA.black.alpha(0.1), 1)], from: Pt(0, -20), to: Pt(0, 170)))
            b.fill(CabinRooms.all(right), .linear([Stop(s.wet(s.ink.lighter(0.2)).alpha(0.75), 0), Stop(s.ink.alpha(0), 1)], from: Pt(0, -30), to: Pt(0, 130)))
            b.fill(CabinRooms.all(tops), s.wet(c.lighter(0.38)))
            b.stroke(CabinRooms.all(tops), s.wet(s.ink.lighter(0.6)), 1.3)
            b.fill(CabinRooms.all(lamps), s.lit(s.ink.lighter(0.45)))
        }
        b.light(Pt(50, 0), 90, s.ink.alpha(0.28 * s.glow))
    }

    /// Every branch is the whole tree again, a bit smaller.
    private static func tree(_ b: Brush, _ s: SeaStage) {
        var rows = [[Outline]](repeating: [], count: 8), tips: [Outline] = []
        func grow(_ p: Pt, _ a: Double, _ long: Double, _ n: Int) {
            let q = p + Pt.polar(a, long), bend = p + Pt.polar(a - 0.09, long * 0.5)
            rows[n].append(.smooth([p, bend, q]))
            if n == 7 { tips.append(.circle(q, 2.5)); return }
            let sway = 0.022 * Double(n) * sin(s.t * 0.7 - Double(n) * 0.5)
            grow(q, a - 0.44 + sway, long * 0.76, n + 1); grow(q, a + 0.36 + sway, long * 0.79, n + 1)
        }
        grow(.zero, -.pi / 2 + 0.05, 72, 0)
        b.light(Pt(14, -170), 130, s.ink.alpha(0.3 * s.glow))
        for (n, r) in rows.enumerated() { let k = Double(n) / 7; b.stroke(CabinRooms.all(r), s.wet(RGBA("#B5508A").mix(s.ink, k).lighter(0.1 + 0.3 * k)), 13 * pow(0.66, Double(n)) + 0.8) }
        b.fill(CabinRooms.all(tips), s.lit(ivory))
    }

    /// The most famous curve there is, with somebody living in it.
    private static func shell(_ b: Brush, _ s: SeaStage) {
        let q = b.at(Pt(18, -70), angle: 0.05 * sin(s.t * 0.3)), c = Pt.zero, grow = 0.19, big = 142.0
        func edge(_ a: Double) -> Pt { c + Pt.polar(0.5 - a, big * exp(-grow * a)) }
        let full = 2 * Double.pi
        q.light(c, 210, s.ink.alpha(0.26 * s.glow))
        var tentacles: [Outline] = []
        for n in 0..<6 { let f = Double(n); tentacles.append(.smooth((0...5).map { (m: Int) -> Pt in let g = Double(m); return Pt(62 + f * 9 - g * 2 + 5 * sin(s.t * 0.9 - g * 0.8 + f) * g / 4, 50 - f * 3 + g * (13 + f * 1.5)) })) }
        q.stroke(CabinRooms.all(tentacles), .linear([Stop(s.wet(ivory), 0), Stop(s.wet(s.ink), 0.6), Stop(s.ink.alpha(0.1), 1)], from: Pt(0, 40), to: Pt(0, 122)), 4.2)
        let coil = Outline.smooth((0...24).map { edge(Double($0) * full / 24) } + [edge(full) + Pt(4, 14), Pt(82, 58)], closed: true)
        q.fill(coil, .radial([Stop(s.wet(ivory), 0), Stop(s.wet(s.ink.lighter(0.35)), 0.38), Stop(s.wet(s.ink.darker(0.12)), 0.72), Stop(s.wet(s.ink.darker(0.62)), 1)], center: Pt(-18, -30), radius: 168))
        // Its rooms, one for each time it grew
        var walls: [Outline] = [], rooms: [Outline] = []
        for n in 0..<17 {
            let a = 1.05 + Double(n) * 0.42, a2 = a + 0.3
            let o = edge(a) * 0.94, i = edge(a + full) * 1.08, o2 = edge(a2) * 0.94, i2 = edge(a2 + full) * 1.08
            walls.append(.smooth([edge(a), edge(a + 0.22 + .pi) * -0.99, edge(a + full)]))
            let m = (o + i) * 0.5 + (edge(a + 0.5) - edge(a)) * 0.24, m2 = (o2 + i2) * 0.5 + (edge(a2 + 0.5) - edge(a2)) * 0.24
            if n % 2 == 0 { rooms.append(.smooth([o, m, i, i2, m2, o2], closed: true)) }
        }
        q.fill(CabinRooms.all(rooms), .radial([Stop(s.lit(RGBA("#FFE7A6")), 0), Stop(s.lit(RGBA("#FF9E58")), 0.55), Stop(s.lit(RGBA("#8A3A5E")), 1)], center: c, radius: 140))
        q.stroke(CabinRooms.all(walls), s.wet(ivory.darker(0.1)), 2.2)
        q.stroke(.smooth((0...34).map { edge(Double($0) * 0.42) }), s.wet(ivory), 4)
        q.stroke(.smooth((2...20).map { edge(Double($0) * 0.2) * 0.965 }), RGBA.white.alpha(0.5 * s.glow), 2.6)
        // Holding on to a lintel of six-sided stone
        cliff(b.at(Pt(0, 116), scale: 0.86), s, 5, 14)
        // The angle of it, written on the outside
        var marks: [(Pt, Pt)] = []
        for n in 0..<30 { let a = Double(n) * 0.14, e = edge(a); marks.append((e * 1.05, e * (n % 5 == 0 ? 1.15 : 1.09))) }
        q.stroke(CabinRooms.lines(marks), s.wet(brass.lighter(0.2)), 1.5)
    }

    /// Five solids and no more, however long you look.
    private static func crystals(_ b: Brush, _ s: SeaStage) {
        // They balance in a protractor
        let m = Pt(26, 2)
        b.fill(Outline(Outline.arc(m, 98, 0, .pi).steps + [.close]), .linear([Stop(s.wet(ice).alpha(0.4), 0), Stop(s.wet(ice).alpha(0.1), 1)], from: Pt(0, 0), to: Pt(0, 98)))
        var ticks: [(Pt, Pt)] = []
        for n in 0...36 { let u = Pt.polar(Double(n) * .pi / 36, 1); ticks.append((m + u * 95, m + u * (n % 6 == 0 ? 74 : n % 3 == 0 ? 82 : 88))) }
        b.stroke(CabinRooms.lines(ticks), s.wet(ivory), 1.3)
        b.stroke(CabinRooms.all([.arc(m, 98, 0, .pi), .arc(m, 58, 0, .pi)]), s.wet(brass), 4)
        b.fill(.box(-76, -6, 204, 12, 4), s.side(brass, -30, 158))
        func solid(_ at: Pt, _ kind: Solid, _ r: Double, _ c: RGBA, _ spin: Double) {
            let q = b.at(at), faces = kind.turned(r, spin, 0.42).filter { $0.1.z > 0 }
            q.light(.zero, r * 1.8, c.alpha(0.32 * s.glow))
            for (o, n) in faces { let k = max(0, 0.5 * n.x - 0.62 * n.y + 0.6 * n.z); q.fill(o, s.wet(c.darker(0.62 * (1 - k)).lighter(0.4 * k * k))) }
            q.stroke(CabinRooms.all(faces.map(\.0)), s.wet(c.lighter(0.65)), 1.8)
        }
        solid(Pt(22, -70), .twelve, 64, s.ink, s.t * 0.2)
        solid(Pt(98, -30), .cube, 27, ice.darker(0.15), -s.t * 0.26)
        solid(Pt(66, -166 + 5 * sin(s.t * 0.5)), .eight, 42, plum, s.t * 0.3)
        solid(Pt(-2, -218 + 5 * sin(s.t * 0.42 + 2)), .twenty, 40, RGBA("#FF7F6B"), -s.t * 0.24)
    }
}
