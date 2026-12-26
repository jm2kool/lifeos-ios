import Foundation

/// The hats that only turn up in one sea each. The same head as the others: a ball of about 0.6 round (0, 0), facing `turn`.
extension CostumeArt {
    private typealias Spot = (p: Pt, k: Double)

    /// A place on a head-shaped thing, `a` round from the front. `k` is how much it faces us, and `dip` how far down the near side comes.
    private static func on(_ a: Double, _ y: Double, _ r: Double, _ turn: Double, dip: Double = 0) -> Spot {
        let k = cos(a + turn)
        return (Pt(r * sin(a + turn), y + dip * k), k)
    }

    /// Anywhere round the head: `x` across it, `z` out in front.
    private static func spun(_ x: Double, _ y: Double, _ z: Double, _ turn: Double, tip: Double) -> Pt {
        let depth = z * cos(turn) - x * sin(turn)
        return Pt(x * cos(turn) + z * sin(turn), y + tip * depth)
    }

    private static func felt(_ c: RGBA, _ at: Pt = Pt(-0.24, -0.8), _ r: Double = 1.05) -> Paint {
        .radial([Stop(c.lighter(0.38), 0), Stop(c, 0.5), Stop(c.darker(0.45), 1)], center: at, radius: r)
    }

    private static func metal(_ c: RGBA, _ r: Double) -> Paint {
        .linear([Stop(c.darker(0.4), 0), Stop(c.lighter(0.5), 0.27), Stop(c, 0.5), Stop(c.darker(0.5), 1)], from: Pt(-r, 0), to: Pt(r, 0))
    }

    /// A strip round the head, nearer us in the middle.
    private static func strip(_ r: Double, _ top: Double, _ low: Double, _ dip: Double) -> Outline {
        func edge(_ y: Double, _ way: Double) -> [Pt] { (0...8).map { i -> Pt in let s = (Double(i) / 4 - 1) * way * .pi / 2; return Pt(r * sin(s), y + dip * cos(s)) } }
        return .smooth(edge(top, 1) + edge(low, -1), closed: true)
    }

    static func seaBehind(_ b: Brush, _ key: String, _ turn: Double, _ t: Double) {
        switch key {
        case "pagri": if cos(tailAt + turn) <= 0 { pagriTail(b, turn, t) }
        case "crestedhelm": if cos(turn) > -0.1 { neckGuard(b, turn) }
        default: break
        }
    }

    static func seaHat(_ b: Brush, _ key: String, _ turn: Double, _ t: Double) {
        switch key {
        case "quillcap": quillcap(b, turn, t)
        case "paperhat": paperhat(b, turn)
        case "pagri": pagri(b, turn, t)
        case "cubehat": cubehat(b, turn, t)
        case "atomhat": atomhat(b, turn, t)
        case "labgoggles": labgoggles(b, turn, t)
        case "mushroomcap": mushroomcap(b, turn, t)
        case "explorerhat": explorerhat(b, turn, t)
        case "crestedhelm": crestedhelm(b, turn, t)
        case "antennahat": antennahat(b, turn, t)
        default: break
        }
    }

    // MARK: Stories

    private static func quillcap(_ b: Brush, _ turn: Double, _ t: Double) {
        let c = RGBA("#6A4BB8"), gold = RGBA("#EFC25A"), slouch = 0.13 * sin(turn - 1.5)
        let q = on(0.95, -0.36, 0.63, turn, dip: 0.07)
        if q.k <= 0 { quill(b, q, t) }
        let edge: [Pt] = [Pt(-0.58, -0.36), Pt(-0.74 + slouch, -0.6), Pt(-0.54 + slouch, -0.88), Pt(slouch, -0.99), Pt(0.54 + slouch, -0.88), Pt(0.74 + slouch, -0.6), Pt(0.58, -0.36), Pt(0, -0.28)]
        b.fill(.smooth(edge, closed: true), felt(c, Pt(-0.3 + slouch, -0.84)))
        // Gathered into the band all the way round.
        var pleats: [Outline] = []
        for i in 0..<14 {
            let a = Double(i) * .pi / 7, p = on(a, -0.4, 0.6, turn, dip: 0.07), m = on(a, -0.6, 0.66, turn, dip: 0.04), n = on(a, -0.78, 0.42, turn, dip: 0.02)
            if p.k > 0.08 { pleats.append(.smooth([p.p, m.p + Pt(slouch * 0.7, 0), n.p + Pt(slouch, 0)])) }
        }
        b.stroke(CabinRooms.all(pleats), c.darker(0.4).alpha(0.55), 0.028)
        b.stroke(.arc(Pt(slouch, -0.52), 0.42, .pi * 1.12, .pi * 1.42), RGBA.white.alpha(0.3), 0.05)
        b.fill(strip(0.63, -0.46, -0.31, 0.08), felt(c.darker(0.4), Pt(-0.3, -0.42), 0.95))
        b.stroke(CabinRooms.all([-0.45, -0.32].map { y in .smooth((0...8).map { i -> Pt in let s = (Double(i) / 4 - 1) * .pi / 2; return Pt(0.63 * sin(s), y + 0.08 * cos(s)) }) }), gold, 0.026)
        if q.k > 0 { quill(b, q, t) }
    }

    /// Tucked in the band, nib down, and never quite wiped.
    private static func quill(_ b: Brush, _ at: Spot, _ t: Double) {
        let n = b.at(at.p, angle: 0.16 + 0.3 * sin(at.p.x) + 0.02 * sin(t * 1.6)), white = RGBA("#FFF9EC"), ink = RGBA("#27327A")
        let vane: [Pt] = [Pt(0, -0.12), Pt(-0.13, -0.26), Pt(-0.17, -0.55), Pt(-0.12, -0.85), Pt(0.06, -1.1), Pt(0.22, -1.17), Pt(0.2, -0.95), Pt(0.17, -0.6), Pt(0.12, -0.3)]
        n.fill(.smooth(vane, closed: true), .linear([Stop(RGBA("#C9BEE6"), 0), Stop(white, 0.45), Stop(RGBA("#D8CDEB"), 1)], from: Pt(-0.18, -0.5), to: Pt(0.2, -0.62)))
        // A split or two, as if it's been used a lot.
        n.stroke(CabinRooms.lines([(Pt(0.17, -0.7), Pt(0.05, -0.6)), (Pt(-0.17, -0.5), Pt(-0.05, -0.39))]), RGBA("#7A68A8"), 0.022)
        var barbs: [(Pt, Pt)] = []
        for i in 0..<7 { let y = -0.3 - 0.11 * Double(i), x = 0.012 * Double(i); barbs.append((Pt(x, y), Pt(x - 0.09, y - 0.09))); barbs.append((Pt(x, y), Pt(x + 0.1, y - 0.09))) }
        n.stroke(CabinRooms.lines(barbs), RGBA("#A79AC8", 0.6), 0.012)
        n.stroke(.smooth([Pt(0.18, -1.1), Pt(0.05, -0.8), Pt(0, -0.35), Pt(-0.01, 0.1)]), RGBA("#C9A46A"), 0.03)
        n.fill(.polygon([Pt(-0.035, 0.06), Pt(0.025, 0.06), Pt(-0.01, 0.2)]), ink)
        let q = (t / 3.2).truncatingRemainder(dividingBy: 1)
        let r = 0.028 * min(1, q * 2.5), fall = max(0, q - 0.5) * 2
        n.fill(.circle(Pt(-0.01, 0.2 + 0.42 * fall * fall), r), ink.lighter(0.15).alpha(1 - fall * fall))
    }

    // MARK: Words

    /// One line each, in a box from (0, 0) to (1, 1).
    private static let letters: [Character: [Pt]] = [
        "N": [Pt(0, 1), Pt(0, 0), Pt(1, 1), Pt(1, 0)], "E": [Pt(1, 0), Pt(0, 0), Pt(0, 0.5), Pt(0.8, 0.5), Pt(0, 0.5), Pt(0, 1), Pt(1, 1)],
        "W": [Pt(0, 0), Pt(0.25, 1), Pt(0.5, 0.3), Pt(0.75, 1), Pt(1, 0)], "S": [Pt(1, 0), Pt(0, 0), Pt(0, 0.5), Pt(1, 0.5), Pt(1, 1), Pt(0, 1)],
        "O": [Pt(0, 0), Pt(1, 0), Pt(1, 1), Pt(0, 1), Pt(0, 0)], "L": [Pt(0, 0), Pt(0, 1), Pt(1, 1)], "D": [Pt(0, 0), Pt(0.7, 0), Pt(1, 0.3), Pt(1, 0.7), Pt(0.7, 1), Pt(0, 1), Pt(0, 0)],
    ]

    private static func paperhat(_ b: Brush, _ turn: Double) {
        let paper = RGBA("#F6F0E0"), ink = RGBA("#3B3A42"), peak = spun(0, -1.24, 0, turn, tip: 0.1)
        let reach: [Double] = [0.92, 0.76, 0.92, 0.76]
        // Four sides, folded: news in front, and what becomes of it behind.
        let says: [(Character, Character)] = [("N", "E"), ("W", "S"), ("O", "L"), ("D", "S")]
        func corner(_ j: Int, _ out: Double) -> Pt {
            let a = Double(j % 4 - 1) * .pi / 2, r = reach[j % 4] * out
            return spun(r * sin(a), j % 2 == 0 ? -0.36 : -0.3, r * cos(a), turn, tip: 0.1)
        }
        func shown(_ j: Int) -> Bool { let p = corner(j, 1), q = corner(j + 1, 1) - p, s = peak - p; return q.x * s.y - q.y * s.x < -0.03 }
        func across(_ p: Pt, _ q: Pt, _ u: Double, _ v: Double) -> Pt { let low = p + (q - p) * u; return low + (peak - low) * v }
        /// Which way each side faces decides how light it is.
        func shade(_ j: Int) -> Double { let x = sin(Double(j) * .pi / 2 - .pi / 4 + turn); return x < 0 ? 0.02 : 0.05 + 0.17 * x }
        for j in 0..<4 where shown(j) {
            let p = corner(j, 1), q = corner(j + 1, 1), c = paper.darker(shade(j))
            b.fill(.polygon([p, q, peak]), .linear([Stop(c.lighter(0.4), 0), Stop(c, 0.6), Stop(c.darker(0.24), 1)], from: peak, to: (p + q) * 0.5))
            var rows: [(Pt, Pt)] = []
            for i in 0..<6 {
                let v = 0.36 + 0.075 * Double(i), full = i == 5 ? 0.5 : 0.86
                rows.append((across(p, q, 0.12, v), across(p, q, 0.46, v)))
                if j != 1 || i > 3 { rows.append((across(p, q, 0.54, v), across(p, q, 0.54 + 0.34 * full, v))) }
            }
            b.stroke(CabinRooms.lines(rows), ink.alpha(0.4), 0.02)
            if j == 1 {
                // The picture's of a fish. It's always of a fish.
                b.fill(.polygon([across(p, q, 0.54, 0.34), across(p, q, 0.92, 0.34), across(p, q, 0.92, 0.6), across(p, q, 0.54, 0.6)]), RGBA("#8F95A3"))
                let f: [Pt] = [across(p, q, 0.6, 0.47), across(p, q, 0.68, 0.53), across(p, q, 0.78, 0.47), across(p, q, 0.88, 0.53), across(p, q, 0.88, 0.41), across(p, q, 0.78, 0.47), across(p, q, 0.68, 0.41)]
                b.fill(.polygon(f), ink)
            }
        }
        for j in 0..<4 where shown(j) {
            let p = corner(j, 1.08), q = corner(j + 1, 1.08), c = paper.darker(shade(j) * 0.8)
            func at(_ u: Double, _ v: Double) -> Pt { across(p, q, u, v) }
            b.fill(.polygon([at(0, 0), at(1, 0), at(1, 0.29), at(0, 0.29)]), .linear([Stop(c.lighter(0.5), 0), Stop(c.darker(0.06), 1)], from: at(0.5, 0.29), to: at(0.5, 0)))
            b.stroke(CabinRooms.lines([(at(0, 0.29), at(1, 0.29))]), ink.alpha(0.35), 0.016)
            let firstHalf = j % 2 == 0
            func word(_ l: Character, _ u: Double) -> Outline {
                let pts = (letters[l] ?? []).map { at(u + $0.x * 0.23, 0.235 - $0.y * 0.17) }
                return pts.isEmpty ? Outline() : Outline([.move(pts[0])] + pts.dropFirst().map { .line($0) })
            }
            b.stroke(CabinRooms.all([word(says[j].0, firstHalf ? 0.34 : 0.07), word(says[j].1, firstHalf ? 0.68 : 0.42)]), ink, 0.05)
            // A crease wherever two sides meet.
            b.stroke(CabinRooms.lines([(at(0, 0), at(0, 0.29)), (at(1, 0), at(1, 0.29))]), ink.alpha(0.18), 0.014)
        }
    }

    // MARK: Verses

    private static let marigold = RGBA("#F59A1B"), crimson = RGBA("#B3263A")
    private static let tailAt = 2.45

    /// The loose end of the cloth, down over one shoulder.
    private static func pagriTail(_ b: Brush, _ turn: Double, _ t: Double) {
        let p = on(tailAt, -0.34, 0.56, turn).p, w = 0.03 * sin(t * 1.3), v = 0.03 * sin(t * 1.3 - 0.9), s = abs(sin(tailAt + turn))
        // Straight behind you, there's none of it to be seen.
        let shown = cos(tailAt + turn) > 0 ? 1 : max(0, min(1, (s - 0.4) / 0.22)), long = 0.2 + 1.0 * shown, end = Pt(p.x * 1.12 + v * 1.6, p.y + long)
        let path: [Pt] = [p, Pt(p.x * 1.08, p.y + long * 0.3), Pt(p.x * 1.12 + w, p.y + long * 0.65), end]
        func wide(_ q: Double) -> Double { 0.17 + 0.15 * q }
        b.fill(.ribbon(path, width: wide), .linear([Stop(marigold.darker(0.42), 0), Stop(marigold, 0.45), Stop(marigold.lighter(0.18), 1)], from: p, to: end))
        b.stroke(CabinRooms.all([-0.045, 0.05].map { x in .smooth([p + Pt(x * 0.5, 0), path[1] + Pt(x, 0), path[2] + Pt(x * 1.2, 0), end + Pt(x * 1.4, -0.12)]) }), marigold.darker(0.38).alpha(0.7), 0.02)
        // The border it was woven with.
        b.stroke(CabinRooms.lines([(end + Pt(-0.135, -0.1), end + Pt(0.135, -0.1))]), crimson, 0.055)
        b.stroke(CabinRooms.lines([(end + Pt(-0.145, -0.035), end + Pt(0.145, -0.035))]), RGBA("#FFE08A"), 0.025)
    }

    private static func pagri(_ b: Brush, _ turn: Double, _ t: Double) {
        let c = marigold
        let dome: [Pt] = [Pt(-0.62, -0.3), Pt(-0.74, -0.56), Pt(-0.62, -0.86), Pt(-0.3, -1.05), Pt(0, -1.09), Pt(0.3, -1.05), Pt(0.62, -0.86), Pt(0.74, -0.56), Pt(0.62, -0.3), Pt(0, -0.34)]
        b.fill(.smooth(dome, closed: true), felt(c, Pt(-0.25, -0.95), 1.15))
        // Each turn of the cloth goes round at a slant, one way and then the other, so they cross over your forehead.
        let turns: [(y: Double, r: Double, slant: Double, h: Double)] = [
            (-1.03, 0.36, 0.03, 0.07), (-0.94, 0.53, -0.05, 0.085), (-0.83, 0.65, 0.07, 0.095), (-0.71, 0.72, -0.085, 0.1), (-0.58, 0.74, 0.095, 0.1), (-0.46, 0.715, -0.09, 0.1), (-0.36, 0.665, 0.07, 0.085),
        ]
        for (i, w) in turns.enumerated() {
            func edge(_ off: Double) -> [Pt] {
                (0...10).map { j -> Pt in
                    let s = (Double(j) / 5 - 1) * .pi / 2, a = s - turn, thin = 0.3 + 0.7 * cos(s).squareRoot()
                    return Pt(w.r * sin(s), w.y + w.slant * sin(a) + 0.045 * cos(s) + off * thin)
                }
            }
            let top = edge(-w.h), low = edge(w.h)
            b.fill(.smooth(top + low.reversed(), closed: true), .linear([Stop(c.lighter(0.42), 0), Stop(c.lighter(0.06), 0.42), Stop(c.darker(0.3), 1)], from: Pt(0, w.y - w.h), to: Pt(0, w.y + w.h * 1.6)))
            b.stroke(.smooth(low), i == turns.count - 1 ? RGBA("#8A3F0C") : RGBA("#A9560C", 0.85), 0.02)
        }
        // Shade down the far side, all in one.
        b.fill(.smooth(dome, closed: true), .radial([Stop(RGBA("#FFF0B8", 0.22), 0), Stop(RGBA("#FFF0B8", 0), 0.4), Stop(RGBA("#6A2406", 0), 0.62), Stop(RGBA("#6A2406", 0.55), 1)], center: Pt(-0.28, -0.86), radius: 1.2))
        if cos(tailAt + turn) > 0 {
            pagriTail(b, turn, t)
            // Where it's tucked in.
            let p = on(tailAt, -0.36, 0.6, turn).p
            b.fill(.ellipse(p, 0.15, 0.085), .linear([Stop(c.lighter(0.3), 0), Stop(c.darker(0.3), 1)], from: p + Pt(0, -0.09), to: p + Pt(0, 0.09)))
        }
    }

    // MARK: Numbers

    private static func cubehat(_ b: Brush, _ turn: Double, _ t: Double) {
        let sides = ["#2F7BE0", "#F2453D", "#31B565", "#FF9A2E"].map { RGBA($0) }, black = RGBA("#191B22"), tip = 0.24
        // The top row starts to turn, thinks about it, and goes back.
        let q = (t / 7).truncatingRemainder(dividingBy: 1), think = q < 0.36 ? sin(q / 0.36 * .pi) : 0
        let facing = turn + 0.52, half = 0.47, each = 2 * half / 3
        /// A layer from `low` up to `top`: the sides you can see, and what's stuck on them.
        func layer(_ spin: Double, _ low: Double, _ top: Double, rows: Int) {
            for j in 0..<4 {
                let a = Double(j) * .pi / 2, k = cos(a + spin)
                guard k > 0.02 else { continue }
                func at(_ u: Double, _ y: Double) -> Pt { spun(half * sin(a) + u * cos(a), y, half * cos(a) - u * sin(a), spin, tip: tip) }
                func tile(_ u0: Double, _ u1: Double, _ y0: Double, _ y1: Double) -> Outline { .polygon([at(u0, y0), at(u1, y0), at(u1, y1), at(u0, y1)]) }
                let dark = sin(a + spin) > 0 ? 0.3 * sin(a + spin) : 0.0, c = sides[j].darker(dark)
                b.fill(tile(-half, half, low, top), black)
                var tiles: [Outline] = []
                for row in 0..<rows { for col in 0..<3 {
                    let u = -half + Double(col) * each, y = top + Double(row) * each
                    tiles.append(tile(u + 0.028, u + each - 0.028, y + 0.028, y + each - 0.028))
                } }
                b.fill(CabinRooms.all(tiles), .linear([Stop(c.lighter(0.35), 0), Stop(c, 0.5), Stop(c.darker(0.18), 1)], from: at(-half, top), to: at(half, low)))
            }
        }
        func lid(_ spin: Double, _ y: Double, _ x0: Double, _ z0: Double, _ x1: Double, _ z1: Double) -> Outline {
            .polygon([spun(x0, y, z0, spin, tip: tip), spun(x1, y, z0, spin, tip: tip), spun(x1, y, z1, spin, tip: tip), spun(x0, y, z1, spin, tip: tip)])
        }
        let low = -0.42, mid = low - 2 * each, top = mid - each, spin = facing + 0.55 * think
        layer(facing, low, mid, rows: 2)
        b.fill(lid(facing, mid, -half, -half, half, half), RGBA("#2A2D37"))
        layer(spin, mid, top, rows: 1)
        b.fill(lid(spin, top, -half, -half, half, half), black)
        // The side that isn't done.
        let white = RGBA("#FBF8F0"), yellow = RGBA("#FFD93B")
        let mix: [(RGBA, [Int])] = [(white, [0, 4, 5, 7]), (yellow, [2, 3]), (sides[1], [1]), (sides[2], [6]), (sides[0], [8])]
        for (c, list) in mix {
            b.fill(CabinRooms.all(list.map { i -> Outline in
                let x = -half + Double(i % 3) * each, z = -half + Double(i / 3) * each
                return lid(spin, top, x + 0.03, z + 0.03, x + each - 0.03, z + each - 0.03)
            }), c)
        }
        let e = spun(half * 0.96, top, half * 0.96, spin, tip: tip), s = spun(half * 0.96, mid + 0.02, half * 0.96, spin, tip: tip)
        b.stroke(CabinRooms.lines([(e, s)]), RGBA.white.alpha(0.35), 0.02)
    }

    // MARK: Forces

    private static func atomhat(_ b: Brush, _ turn: Double, _ t: Double) {
        let c = RGBA("#2D5FA8"), glow = RGBA("#7FE3FF"), n = Pt(0.01 * sin(t * 2), -1.14 + 0.012 * sin(t * 2.6))
        b.fill(.smooth([Pt(-0.6, -0.3), Pt(-0.57, -0.58), Pt(-0.33, -0.82), Pt(0, -0.89), Pt(0.33, -0.82), Pt(0.57, -0.58), Pt(0.6, -0.3), Pt(0, -0.22)], closed: true), felt(c))
        var seams: [Outline] = []
        for i in 0..<6 { let p = on(Double(i) * .pi / 3 + 0.5, -0.4, 0.58, turn, dip: 0.06); if p.k > 0.05 { seams.append(.smooth([p.p, Pt(p.p.x * 0.8, -0.66), Pt(p.p.x * 0.1, -0.88)])) } }
        b.stroke(CabinRooms.all(seams), c.darker(0.4).alpha(0.7), 0.022)
        b.fill(strip(0.63, -0.42, -0.29, 0.08), felt(RGBA("#E8EEF6"), Pt(-0.3, -0.4), 1.2))
        // A plus on one side of the badge, a minus on the other.
        var signs: [(Pt, Pt)] = []
        for i in 0..<8 {
            let p = on(Double(i) * .pi / 4, -0.355, 0.63, turn, dip: 0.08)
            guard p.k > 0.15 else { continue }
            signs.append((p.p + Pt(-0.035 * p.k, 0), p.p + Pt(0.035 * p.k, 0)))
            if i % 2 == 0 { signs.append((p.p + Pt(0, -0.035), p.p + Pt(0, 0.035))) }
        }
        b.stroke(CabinRooms.lines(signs), RGBA("#E2503F"), 0.024)
        // The spring it's held up by.
        let coil = (0...16).map { i -> Pt in let q = Double(i) / 16; return Pt(n.x * q + (i % 2 == 0 ? -0.05 : 0.05), -0.86 + (n.y + 0.94) * q) }
        b.stroke(.smooth(coil), RGBA("#AFC3DA"), 0.026)

        /// Three ways round, each with an electron on it.
        func round(_ i: Int, _ a: Double) -> Spot {
            let lean = Double(i) * .pi / 3 + 0.26, x = 0.5 * cos(a), y = 0.17 * sin(a)
            return (n + Pt(x * cos(lean) - y * sin(lean), x * sin(lean) + y * cos(lean)), sin(a))
        }
        func half(_ from: Double) -> Outline { CabinRooms.all((0..<3).map { i in .smooth((0...9).map { round(i, from + .pi * Double($0) / 9).p }) }) }
        func electrons(front: Bool) {
            for i in 0..<3 {
                let e = round(i, t * (1.9 + 0.25 * Double(i)) * (i == 1 ? -1 : 1) + Double(i) * 2.1 + turn)
                guard (e.k > 0) == front else { continue }
                b.light(e.p, 0.17, glow.alpha(front ? 0.8 : 0.4)); b.fill(.circle(e.p, front ? 0.056 : 0.045), glow.lighter(front ? 0.6 : 0.1))
            }
        }
        b.stroke(half(.pi), glow.darker(0.35).alpha(0.75), 0.02)
        electrons(front: false)
        b.light(n, 0.42, RGBA("#FFB27A", 0.4))
        let places: [Pt] = [Pt(-0.075, -0.05), Pt(0.08, 0.05), Pt(0.02, -0.1), Pt(-0.07, 0.065), Pt(0.09, -0.045), Pt(0.005, 0.02)]
        for (i, p) in places.enumerated() { let q = n + p; b.fill(.circle(q, 0.085), .radial([Stop(RGBA(i % 2 == 0 ? "#FFB09A" : "#E6F0FF"), 0), Stop(RGBA(i % 2 == 0 ? "#E8503F" : "#8FA9CC"), 0.6), Stop(RGBA(i % 2 == 0 ? "#8E231C" : "#4A5F85"), 1)], center: q + Pt(-0.03, -0.035), radius: 0.13)) }
        b.stroke(half(0), glow, 0.024)
        electrons(front: true)
    }

    // MARK: Potions

    private static func labgoggles(_ b: Brush, _ turn: Double, _ t: Double) {
        let rubber = RGBA("#3FAE7C"), band = RGBA("#23303C"), hair = RGBA("#2A1A16")
        // Something went off. It's fine.
        for i in 0..<3 {
            let q = (t / 3.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1), p = Pt(0.08 + 0.09 * sin(q * 5 + Double(i)), -0.9 - 0.52 * q)
            b.fill(.circle(p, 0.05 + 0.1 * q), .radial([Stop(RGBA("#E6CCFF", 0.95 * (1 - q)), 0), Stop(RGBA("#B98AF0", 0.7 * (1 - q)), 0.7), Stop(RGBA("#A874E8", 0), 1)], center: p, radius: 0.05 + 0.1 * q))
        }
        let tufts: [[Pt]] = [[Pt(-0.12, -0.62), Pt(-0.16, -0.72), Pt(-0.22, -0.78)], [Pt(0, -0.64), Pt(0.01, -0.76), Pt(-0.02, -0.86)], [Pt(0.1, -0.63), Pt(0.15, -0.72), Pt(0.23, -0.77)]]
        b.stroke(CabinRooms.all(tufts.map { .smooth($0) }), hair, 0.075)
        b.fill(strip(0.61, -0.44, -0.32, 0.03), .linear([Stop(band.lighter(0.12), 0), Stop(band.lighter(0.3), 0.3), Stop(band.darker(0.4), 1)], from: Pt(-0.6, 0), to: Pt(0.6, 0)))
        // The buckle's behind.
        let z = on(.pi, -0.38, 0.62, turn, dip: 0.03)
        if z.k > 0.15 {
            b.stroke(.box(z.p.x - 0.1 * z.k, z.p.y - 0.085, 0.2 * z.k, 0.17, 0.03 * z.k), RGBA("#D5DEE6"), 0.035)
            b.stroke(CabinRooms.lines([(z.p + Pt(0.02 * z.k, 0), z.p + Pt(0.11 * z.k, 0))]), RGBA("#D5DEE6"), 0.028)
        }
        guard cos(turn) > -0.5 else { return }
        /// Bent round your forehead, and out of sight past the edge.
        func bent(_ list: [(Double, Double)], _ r: Double) -> Outline {
            .smooth(list.map { a, y -> Pt in let s = max(-1.52, min(1.52, a + turn)); return Pt(r * sin(s), y + 0.03 * cos(s)) }, closed: true)
        }
        let shape: [(Double, Double)] = [(-1.0, -0.44), (-0.82, -0.62), (-0.4, -0.7), (0, -0.67), (0.4, -0.7), (0.82, -0.62), (1.0, -0.44), (0.84, -0.26), (0.45, -0.18), (0.16, -0.24), (0, -0.32), (-0.16, -0.24), (-0.45, -0.18), (-0.84, -0.26)]
        b.fill(bent(shape.map { ($0.0 * 1.06, $0.1 + 0.025) }, 0.66), rubber.darker(0.55))
        b.fill(bent(shape, 0.69), .linear([Stop(rubber.lighter(0.4), 0), Stop(rubber, 0.45), Stop(rubber.darker(0.35), 1)], from: Pt(-0.2, -0.72), to: Pt(0.15, -0.18)))
        for s in [-1.0, 1] {
            let e = on(s * 0.46, -0.45, 0.7, turn, dip: 0.03)
            guard e.k > 0.08 else { continue }
            let rx = 0.225 * e.k, hole = Outline.ellipse(e.p, rx, 0.165)
            b.fill(hole, .linear([Stop(RGBA("#E9FCFF"), 0), Stop(RGBA("#7FD6E8"), 0.45), Stop(RGBA("#8C6BD6"), 1)], from: e.p + Pt(-rx, -0.17), to: e.p + Pt(rx, 0.17)))
            b.stroke(hole, rubber.darker(0.6), 0.03)
            b.stroke(CabinRooms.lines([(e.p + Pt(-rx * 0.45, 0.04), e.p + Pt(-rx * 0.05, -0.09)), (e.p + Pt(-rx * 0.1, 0.07), e.p + Pt(rx * 0.22, -0.035))]), RGBA.white.alpha(0.8), 0.032)
        }
        // Vents along the top.
        var vents: [(Pt, Pt)] = []
        for a in [-0.62, -0.48, -0.34, 0.34, 0.48, 0.62] { let p = on(a, -0.665, 0.69, turn, dip: 0.03); if p.k > 0.1 { vents.append((p.p, p.p + Pt(0, 0.025))) } }
        b.stroke(CabinRooms.lines(vents), rubber.darker(0.65), 0.028)
    }

    // MARK: Life

    private static func mushroomcap(_ b: Brush, _ turn: Double, _ t: Double) {
        let red = RGBA("#E23B32"), cream = RGBA("#FFF3DC"), under = Pt(0, -0.31), squish = 1 + 0.008 * sin(t * 1.7)
        b.fill(.ellipse(under, 0.84, 0.15), .linear([Stop(RGBA("#8E6B52"), 0), Stop(RGBA("#F0D9B4"), 1)], from: Pt(0, -0.38), to: Pt(0, -0.17)))
        b.stroke(CabinRooms.lines((0..<44).compactMap { i -> (Pt, Pt)? in
            let s = on(Double(i) * .pi / 22, 0, 1, turn)
            return s.k > 0.1 ? (under + Pt(s.p.x * 0.56, 0.1 * s.k), under + Pt(s.p.x * 0.83, 0.142 * s.k)) : nil
        }), RGBA("#9A7352", 0.75), 0.016)
        /// How wide the cap is at `y`.
        func wide(_ y: Double) -> Double { 0.9 * max(0, 1 - pow((-0.34 - y) / 0.8, 2)).squareRoot() }
        let n = b.at(Pt(0, -0.3), squash: squish).at(Pt(0, 0.3))
        n.fill(.smooth([Pt(-0.9, -0.33), Pt(-0.84, -0.62), Pt(-0.56, -0.95), Pt(0, -1.14), Pt(0.56, -0.95), Pt(0.84, -0.62), Pt(0.9, -0.33), Pt(0.5, -0.26), Pt(0, -0.235), Pt(-0.5, -0.26)], closed: true),
               .radial([Stop(red.lighter(0.42), 0), Stop(red, 0.42), Stop(red.darker(0.5), 1)], center: Pt(-0.3, -0.88), radius: 1.3))
        // Spots, all the way round and one on top.
        let spots: [(Double, Double, Double)] = [(-0.75, -0.52, 0.13), (0.12, -0.66, 0.16), (0.85, -0.48, 0.12), (1.7, -0.68, 0.13), (2.5, -0.47, 0.15), (3.3, -0.7, 0.14), (4.1, -0.5, 0.12), (4.75, -0.72, 0.1), (-0.3, -0.4, 0.07), (0.52, -0.86, 0.07), (1.35, -0.38, 0.065), (3.0, -0.37, 0.06), (3.75, -0.86, 0.07)]
        var dots: [Outline] = [.ellipse(Pt(0.03 * sin(turn), -1.02), 0.16, 0.06)], shades: [Outline] = []
        for s in spots {
            let p = on(s.0, s.1, wide(s.1), turn, dip: 0.05)
            guard p.k > 0.12 else { continue }
            dots.append(.ellipse(p.p, s.2 * p.k, s.2 * 0.86)); shades.append(.ellipse(p.p + Pt(0.012, 0.022), s.2 * p.k, s.2 * 0.86))
        }
        n.fill(CabinRooms.all(shades), red.darker(0.5).alpha(0.7)); n.fill(CabinRooms.all(dots), .radial([Stop(.white, 0), Stop(cream, 0.6), Stop(cream.darker(0.25), 1)], center: Pt(-0.3, -0.88), radius: 1.3))
        n.stroke(.smooth([Pt(-0.72, -0.62), Pt(-0.56, -0.84), Pt(-0.34, -0.98)]), RGBA.white.alpha(0.55), 0.05)
        // Somebody's going round it, and in no hurry.
        let home = on(t * 0.13 + 0.55, -0.83, wide(-0.83), turn, dip: 0.05)
        guard home.k > 0.12 else { return }
        let k = home.k, s = n.at(home.p, angle: 0.5 * home.p.x), body = RGBA("#D9C28C"), long = 0.012 * sin(t * 2.2)
        s.fill(.smooth([Pt(-0.17 * k - long, 0.03), Pt(-0.05 * k, -0.03), Pt(0.1 * k, -0.03), Pt(0.15 * k, -0.12), Pt(0.21 * k, -0.11), Pt(0.2 * k + long, 0.03)], closed: true), body)
        s.stroke(CabinRooms.lines([(Pt(0.16 * k, -0.11), Pt(0.15 * k, -0.19)), (Pt(0.2 * k, -0.1), Pt(0.23 * k, -0.18))]), body, 0.018)
        s.fill(.ellipse(Pt(-0.01 * k, -0.1), 0.115 * k, 0.11), .radial([Stop(RGBA("#FFD98A"), 0), Stop(RGBA("#C9793A"), 0.6), Stop(RGBA("#7A3F1C"), 1)], center: Pt(-0.04 * k, -0.14), radius: 0.17))
        s.stroke(.smooth((0...10).map { i -> Pt in let q = Double(i) / 10; return Pt(-0.01 * k, -0.1) + Pt(cos(q * 9) * 0.085 * k * (1 - q), sin(q * 9) * 0.085 * (1 - q)) }), RGBA("#6B3416"), 0.016)
        s.fill(CabinRooms.all([.circle(Pt(0.15 * k, -0.2), 0.018), .circle(Pt(0.23 * k, -0.19), 0.018)]), RGBA("#2B1A12"))
    }

    // MARK: Maps

    private static func explorerhat(_ b: Brush, _ turn: Double, _ t: Double) {
        let c = RGBA("#B98A50"), dark = RGBA("#5A3820"), brass = RGBA("#EFC25A")
        // The brim's turned up at the sides, one more than the other.
        func brim(_ a: Double, _ r: Double) -> Pt {
            let up = 0.13 * pow(sin(a), 2) + (sin(a) < 0 ? 0.13 * pow(sin(a), 4) : 0)
            return spun(r * sin(a), -0.42 - up * r, r * cos(a), turn, tip: 0.2)
        }
        func ring(_ r: Double) -> [Pt] { (0..<24).map { brim(Double($0) * .pi / 12, r) } }
        b.fill(.smooth(ring(1.0).map { $0 + Pt(0, 0.035) }, closed: true), dark)
        b.fill(.smooth(ring(1.0), closed: true), .radial([Stop(c.lighter(0.3), 0), Stop(c, 0.5), Stop(c.darker(0.38), 1)], center: Pt(-0.4, -0.5), radius: 1.35))
        b.stroke(.smooth(ring(0.92), closed: true), dark.alpha(0.45), 0.014)
        let map = on(-1.15, -0.55, 0.5, turn, dip: 0.08)
        /// A map, rolled up in the band for later.
        func roll() {
            let n = b.at(map.p, angle: -0.25 + 0.3 * sin(-1.15 + turn))
            n.fill(.box(-0.075, -0.46, 0.15, 0.5, 0.03), .linear([Stop(RGBA("#C9B083"), 0), Stop(RGBA("#FFF4D6"), 0.35), Stop(RGBA("#A98D5E"), 1)], from: Pt(-0.075, 0), to: Pt(0.075, 0)))
            n.fill(.ellipse(Pt(0, -0.45), 0.075, 0.03), RGBA("#8A6E44")); n.fill(.ellipse(Pt(0.008, -0.45), 0.04, 0.015), RGBA("#FFF4D6"))
            n.stroke(CabinRooms.lines([(Pt(-0.07, -0.25), Pt(0.07, -0.25))]), RGBA("#C8402F"), 0.035)
        }
        if map.k <= 0 { roll() }
        let dent = 0.05 * sin(turn)
        let crown: [Pt] = [Pt(-0.52, -0.46), Pt(-0.49, -0.72), Pt(-0.41, -0.98), Pt(-0.22, -1.08), Pt(dent, -1.02), Pt(0.22, -1.08), Pt(0.41, -0.98), Pt(0.49, -0.72), Pt(0.52, -0.46), Pt(0, -0.36)]
        b.fill(.smooth(crown, closed: true), felt(c.lighter(0.05), Pt(-0.22, -0.92), 0.95))
        // Pinched where it's always picked up.
        for a in [-0.42, 0.42] {
            let p = on(a, -0.86, 0.42, turn, dip: 0.04)
            if p.k > 0.2 { b.fill(.ellipse(p.p, 0.085 * p.k, 0.13), .radial([Stop(c.darker(0.4).alpha(0.75), 0), Stop(c.darker(0.4).alpha(0), 1)], center: p.p, radius: 0.13)) }
        }
        b.fill(strip(0.525, -0.67, -0.5, 0.09), .linear([Stop(dark.lighter(0.1), 0), Stop(dark.lighter(0.25), 0.3), Stop(dark.darker(0.4), 1)], from: Pt(-0.5, 0), to: Pt(0.5, 0)))
        // A patch behind, from country number seven.
        let p = on(2.75, -0.82, 0.46, turn, dip: 0.03)
        if p.k > 0.2 {
            let s: [Pt] = [Pt(-0.13 * p.k, -0.1), Pt(0.12 * p.k, -0.12), Pt(0.13 * p.k, 0.09), Pt(-0.12 * p.k, 0.11)]
            b.fill(.polygon(s.map { p.p + $0 }), RGBA("#4F8F83"))
            var sewn: [(Pt, Pt)] = []
            for i in 0..<4 { for q in [0.2, 0.5, 0.8] { let m = s[i] + (s[(i + 1) % 4] - s[i]) * q; sewn.append((p.p + m * 0.84, p.p + m * 1.18)) } }
            b.stroke(CabinRooms.lines(sewn), RGBA("#FFF1CF"), 0.018)
        }
        if map.k > 0 { roll(); let e = map.p; b.stroke(CabinRooms.lines([(e + Pt(-0.09 * map.k, 0.0), e + Pt(0.1 * map.k, 0.02))]), dark.lighter(0.1), 0.07) }
        // It points north, or near enough.
        let d = on(0.42, -0.585, 0.54, turn, dip: 0.09)
        if d.k > 0.15 {
            b.fill(.ellipse(d.p, 0.135 * d.k, 0.135), .linear([Stop(brass.lighter(0.4), 0), Stop(brass.darker(0.4), 1)], from: d.p + Pt(-0.1, -0.12), to: d.p + Pt(0.1, 0.12)))
            b.fill(.ellipse(d.p, 0.1 * d.k, 0.1), RGBA("#FFF9EA"))
            let a = -1.1 + 0.35 * sin(t * 1.3) + 0.12 * sin(t * 4.1), v = Pt(cos(a) * d.k, sin(a)) * 0.085, w = Pt(-sin(a) * d.k, cos(a)) * 0.026
            b.fill(.polygon([d.p + v, d.p + w, d.p - w]), RGBA("#D93A2E")); b.fill(.polygon([d.p - v, d.p + w, d.p - w]), RGBA("#33445A"))
        }
    }

    // MARK: Ages

    private static let bronze = RGBA("#D49A45")

    /// The bit that sticks out over your neck.
    private static func neckGuard(_ b: Brush, _ turn: Double) {
        let x = -0.5 * sin(turn), flat = max(0, -cos(turn)), low = 0.1 + 0.05 * flat
        let edge: [Pt] = [Pt(-0.6 + x * 0.1, -0.34), Pt(0.6 + x * 0.1, -0.34), Pt(0.62 + x * 0.55, low - 0.08), Pt(x * 1.25, low + 0.09), Pt(-0.62 + x * 0.55, low - 0.08)]
        b.fill(.smooth(edge, closed: true), .linear([Stop(bronze.darker(flat > 0 ? 0.2 : 0.55), 0), Stop(bronze.darker(flat > 0 ? 0 : 0.4), 0.5), Stop(bronze.darker(0.55), 1)], from: Pt(-0.6, -0.3), to: Pt(0.6, 0.2)))
        if flat > 0.1 { b.stroke(.smooth([Pt(-0.6 + x * 0.5, low - 0.12), Pt(x * 1.2, low + 0.02), Pt(0.6 + x * 0.5, low - 0.12)]), bronze.lighter(0.45), 0.03) }
    }

    /// Bristles in a line from your forehead to the back of your neck: all of it from the side, hardly any from the front.
    private static func crest(_ b: Brush, _ turn: Double, _ t: Double, front: Bool) {
        let red = RGBA("#D9342E").darker(front ? 0 : 0.28), thick = 0.17 * abs(cos(turn))
        func at(_ q: Double, _ r: Double) -> Pt {
            // From straight up, forwards or back.
            let a = (front == (cos(turn) >= 0) ? 1.0 : -1.0) * q * (front == (cos(turn) >= 0) ? 1.05 : 1.5), z = r * sin(a)
            return Pt(z * sin(turn), -0.3 - r * cos(a) + 0.05 * z * cos(turn))
        }
        let puff = 0.012 * sin(t * 1.8)
        let inner = (0...6).map { at(Double($0) / 6, 0.7) }, outer = (0...6).map { i -> Pt in at(Double(i) / 6, 0.98 + puff - 0.1 * pow(Double(i) / 6, 3)) }
        let fan = Outline.smooth(inner + outer.reversed(), closed: true)
        // The rail it stands in.
        b.stroke(.smooth(inner), bronze.darker(front ? 0.3 : 0.5), 0.09 + thick)
        b.stroke(fan, red.darker(0.35), thick + 0.04)
        b.fill(fan, red); b.stroke(fan, red, max(0.02, thick))
        var hairs: [(Pt, Pt)] = []
        for i in 0...13 { let q = Double(i) / 13, w = (i % 2 == 0 ? 0.25 : -0.25) * thick; hairs.append((at(q, 0.73) + Pt(w * 0.6, 0), at(q, 0.95 - 0.1 * q * q * q + (i % 3 == 0 ? 0.03 : 0)) + Pt(w * 1.5, 0))) }
        b.stroke(CabinRooms.lines(hairs), red.lighter(0.32).alpha(0.75), 0.018)
    }

    private static func crestedhelm(_ b: Brush, _ turn: Double, _ t: Double) {
        let c = bronze
        crest(b, turn, t, front: false)
        if cos(turn) <= -0.1 { neckGuard(b, turn) }
        b.fill(.smooth([Pt(-0.64, -0.24), Pt(-0.64, -0.52), Pt(-0.44, -0.82), Pt(0, -0.95), Pt(0.44, -0.82), Pt(0.64, -0.52), Pt(0.64, -0.24), Pt(0, -0.18)], closed: true),
               .radial([Stop(c.lighter(0.7), 0), Stop(c.lighter(0.12), 0.28), Stop(c.darker(0.12), 0.6), Stop(c.darker(0.6), 1)], center: Pt(-0.28, -0.72), radius: 1.12))
        // Cheek pieces, hung in front of your ears.
        for s in [-1.0, 1] {
            let p = on(s * 0.98, -0.24, 0.62, turn), k = p.k
            guard k > 0.1 else { continue }
            let q = p.p, w = 0.15 * max(0.45, k), f = -sin(s * 0.98 + turn) * 0.1 * s * s
            let flap: [Pt] = [q + Pt(-w, 0), q + Pt(w, 0), q + Pt(w * 1.05, 0.24), q + Pt(w * 0.3 + f, 0.5), q + Pt(-w * 0.7 + f, 0.42), q + Pt(-w * 0.8, 0.2)]
            b.fill(.smooth(flap, closed: true), .linear([Stop(c.lighter(0.4), 0), Stop(c, 0.5), Stop(c.darker(0.45), 1)], from: q + Pt(-w, 0), to: q + Pt(w, 0.4)))
            b.stroke(.smooth(flap, closed: true), c.darker(0.45), 0.02)
        }
        // The band over your brow, with a curl beaten into it either side.
        b.fill(strip(0.665, -0.4, -0.25, 0.06), metal(c.lighter(0.1), 0.665))
        b.stroke(CabinRooms.all([-0.4, -0.25].map { y in .smooth((0...8).map { i -> Pt in let s = (Double(i) / 4 - 1) * .pi / 2; return Pt(0.665 * sin(s), y + 0.06 * cos(s)) }) }), c.darker(0.5), 0.02)
        var curls: [Outline] = [], studs: [Outline] = []
        for s in [-1.0, 1] {
            let line = (0...12).map { i -> Spot in let q = Double(i) / 12, r = 0.15 * (1 - 0.75 * q); return on(s * (0.52 + r * 1.6 * cos(q * 8 + 2.6)), -0.56 - r * sin(q * 8 + 2.6), 0.6, turn, dip: 0.05) }
            if line.allSatisfy({ $0.k > 0.05 }) { curls.append(.smooth(line.map(\.p))) }
        }
        for i in 0..<12 { let p = on(Double(i) * .pi / 6 + 0.26, -0.325, 0.665, turn, dip: 0.06); if p.k > 0.1 { studs.append(.ellipse(p.p, 0.026 * p.k + 0.004, 0.028)) } }
        b.stroke(CabinRooms.all(curls), c.darker(0.5).alpha(0.85), 0.028)
        b.fill(CabinRooms.all(studs), c.lighter(0.65))
        // A plaster over the dent. Careful, it said.
        let d = on(2.3, -0.62, 0.57, turn, dip: 0.04)
        if d.k > 0.2 {
            let n = b.at(d.p, angle: 0.5), k = d.k
            n.fill(.box(-0.15 * k, -0.055, 0.3 * k, 0.11, 0.045), RGBA("#F3C9A0")); n.fill(.box(-0.05 * k, -0.045, 0.1 * k, 0.09, 0.01), RGBA("#FBE6CF"))
        }
        crest(b, turn, t, front: true)
    }

    // MARK: Signals

    private static func antennahat(_ b: Brush, _ turn: Double, _ t: Double) {
        let c = RGBA("#3FB8AE"), chrome = RGBA("#D3DEE8"), lamp = RGBA("#FF6A5C"), beat = (t / 2.2).truncatingRemainder(dividingBy: 1)
        // Two aerials, pulled right out.
        let feet = [-1.0, 1].map { spun($0 * 0.08, -0.9, 0, turn, tip: 0.1) }, tips = [-1.0, 1].map { s -> Pt in spun(s * 0.52, -1.52 + 0.012 * sin(t * 2.4 + s), s * 0.14, turn, tip: 0.1) }
        func up(_ i: Int, _ q: Double) -> Pt { feet[i] + (tips[i] - feet[i]) * q }
        for k in [0.0, 0.5] {
            let q = (beat + k).truncatingRemainder(dividingBy: 1), r = 0.1 + 0.24 * q
            b.stroke(CabinRooms.all(tips.map { .circle($0, r) }), RGBA("#8CF5E4", 0.6 * (1 - q)), 0.022, glow: true)
        }
        b.stroke(CabinRooms.lines([(up(0, 0), up(0, 0.45)), (up(1, 0), up(1, 0.45))]), chrome.darker(0.4), 0.062)
        b.stroke(CabinRooms.lines([(up(0, 0), up(0, 0.44)), (up(1, 0), up(1, 0.44))]), chrome.darker(0.05), 0.036)
        b.stroke(CabinRooms.lines([(up(0, 0.45), up(0, 1)), (up(1, 0.45), up(1, 1))]), chrome, 0.026)
        for p in tips { b.light(p, 0.2, lamp.alpha(0.45 + 0.4 * sin(beat * 2 * .pi))); b.fill(.circle(p, 0.06), .radial([Stop(RGBA("#FFD9D2"), 0), Stop(lamp, 0.55), Stop(lamp.darker(0.4), 1)], center: p + Pt(-0.02, -0.02), radius: 0.09)) }
        b.fill(.ellipse(Pt(0, -0.9), 0.17, 0.09), RGBA("#27313D"))
        b.fill(.smooth([Pt(-0.62, -0.3), Pt(-0.59, -0.58), Pt(-0.36, -0.83), Pt(0, -0.91), Pt(0.36, -0.83), Pt(0.59, -0.58), Pt(0.62, -0.3), Pt(0, -0.22)], closed: true),
               .radial([Stop(c.lighter(0.65), 0), Stop(c.lighter(0.08), 0.32), Stop(c.darker(0.15), 0.62), Stop(c.darker(0.6), 1)], center: Pt(-0.26, -0.74), radius: 1.1))
        b.fill(strip(0.65, -0.4, -0.27, 0.07), metal(chrome, 0.65))
        // The holes the sound would come out of, behind.
        var holes: [Outline] = []
        for i in 0..<5 { for y in [-0.68, -0.6, -0.52] { let p = on(.pi + (Double(i) - 2) * 0.16, y, y < -0.65 ? 0.5 : 0.56, turn, dip: 0.04); if p.k > 0.15 { holes.append(.ellipse(p.p, 0.023 * p.k, 0.023)) } } }
        b.fill(CabinRooms.all(holes), c.darker(0.65))
        // Knobs over your ears, for finding the station.
        for s in [-1.0, 1] {
            let p = on(s * 1.25, -0.53, 0.6, turn, dip: 0.04)
            guard p.k > 0.1 else { continue }
            b.fill(.ellipse(p.p, 0.1 * p.k, 0.1), RGBA("#27313D")); b.fill(.ellipse(p.p, 0.07 * p.k, 0.07), chrome)
            let a = s * t * 0.4; b.stroke(CabinRooms.lines([(p.p, p.p + Pt(cos(a) * 0.055 * p.k, sin(a) * 0.055))]), RGBA("#27313D"), 0.02)
        }
        // Four bars. At this depth!
        let m = on(0, -0.6, 0.57, turn, dip: 0.04)
        guard m.k > 0.15 else { return }
        let k = m.k
        b.fill(.box(m.p.x - 0.23 * k, m.p.y - 0.155, 0.46 * k, 0.29, 0.06 * k), chrome.darker(0.1)); b.fill(.box(m.p.x - 0.195 * k, m.p.y - 0.125, 0.39 * k, 0.23, 0.04 * k), RGBA("#0E2A2C"))
        let lit = beat < 0.5 ? Int(beat * 10) : 4
        func bar(_ i: Int) -> Outline { let h = 0.045 + 0.042 * Double(i); return .box(m.p.x + (-0.155 + 0.082 * Double(i)) * k, m.p.y + 0.075 - h, 0.058 * k, h, 0.01 * k) }
        b.fill(CabinRooms.all((0..<4).map(bar)), RGBA("#2A5A52"))
        if lit > 0 { b.fill(CabinRooms.all((0..<min(4, lit)).map(bar)), RGBA("#7DFFB0")) }
    }
}
