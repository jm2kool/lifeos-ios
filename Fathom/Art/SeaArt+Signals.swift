import Foundation

/// Computer science: the inside of a machine as big as a mountain range. Light runs down the cliffs, and the fish are made of squares.
extension SeaArt {
    static func signals(_ b: Brush, _ p: Place) {
        let s = Shoal(b, p), wires = Wires(s: s)
        wires.rain()
        s.back(every: 520, far: 0.8, from: 400, up: 230, down: 60) { wires.skyline($0, $1) }
        for left in [true, false] {
            s.side(left: left, every: 620, far: 0.36, from: left ? 480 : 170, up: 230, down: 100) { wires.tower($0, $1) }
        }
        s.adrift(every: 172, far: 0.18, from: 130, salt: 8, reach: 26) { wires.swimmer($0, $1) }
        for left in [true, false] {
            wires.board(left: left)
            s.side(left: left, every: 356, far: 0, from: left ? 240 : 415, up: 150, down: 150) { b, i in
                switch (((left ? i : i + 2) % 4) + 4) % 4 {
                case 0: wires.monitor(b, i)
                case 1: wires.chip(b, i)
                case 2: wires.dish(b)
                default: wires.reef(b, i)
                }
            }
        }
    }

    private struct Wires {
        let s: Shoal
        let copper = RGBA("#F2B45A"), red = RGBA("#FF5F7E"), lime = RGBA("#A6FF6B")
        var plate: RGBA { s.solid(RGBA("#123B38"), 0.22).darker(0.1) }
        var metal: RGBA { s.solid(RGBA("#4A5668"), 0.18) }

        /// Pictures made of squares: `#` where there is one.
        static func squares(_ rows: [String], _ size: Double, _ mark: Character = "#") -> Outline {
            let wide = Double(rows.first?.count ?? 0), high = Double(rows.count)
            var o: [Outline] = []
            for (y, row) in rows.enumerated() { for (x, c) in row.enumerated() where c == mark {
                let at = Pt((Double(x) - wide / 2) * size, (Double(y) - high / 2) * size)
                o.append(.polygon([at, at + Pt(size * 0.94, 0), at + Pt(size * 0.94, size * 0.94), at + Pt(0, size * 0.94)]))
            } }
            return Shoal.all(o)
        }

        /// Ones and noughts coming down like snow.
        func rain() {
            var dim: [Outline] = [], bright: [Outline] = []
            let cell = 25 * s.u, top = max(-cell, s.p.surface + 20)
            for j in 0..<11 {
                let r = SeaArt.any(j, 12), x = s.W * (0.045 + Double(j) * 0.091), loop = s.H + 560
                let head = Shoal.part(s.t * (0.012 + r * 0.016) + SeaArt.any(j, 13) - s.p.sunk * 0.12 / loop) * loop
                for n in 0..<12 {
                    let row = (head / cell).rounded(.down) - Double(n), y = row * cell
                    guard y > top, y < s.H + cell else { continue }
                    let one = SeaArt.any(Int(row) + j * 97, 14) > 0.5, w = 4.2 * s.u
                    let mark = one ? Outline([.move(Pt(x - w * 0.6, y - w)), .line(Pt(x, y - w * 1.6)), .line(Pt(x, y + w * 1.6))]) : Outline.ellipse(Pt(x, y), w, w * 1.6)
                    if n < 2, abs(x - s.W / 2) > s.W * 0.2 { bright.append(mark) } else if n < 8 { dim.append(mark) }
                }
            }
            s.b.stroke(Shoal.all(dim), s.ink.lighter(0.2).alpha(0.16), 1.5 * s.u)
            s.b.stroke(Shoal.all(bright), s.ink.lighter(0.5).alpha(0.5), 1.7 * s.u)
        }

        /// How far in the board comes at each notch, in whole steps.
        private func reach(_ i: Int, _ salt: Double) -> Double { 40 + (SeaArt.any(i, salt) * 4).rounded(.down) * 11 }

        /// A circuit board cut into a cliff, with light running down its tracks.
        func board(left: Bool) {
            let gap = 74 * s.u, gone = s.p.sunk - max(0, s.p.surface), salt = left ? 3.0 : 9.0, clear = Shoal.ease(-s.p.surface / 70)
            func x(_ v: Double) -> Double { left ? v * s.u : s.W - v * s.u }
            let first = Int((gone / gap).rounded(.down)) - 1, last = Int(((gone + s.H) / gap).rounded(.up)) + 1
            var rim: [Pt] = [], tracks: [Outline] = [], pads: [Outline] = [], fingers: [Outline] = [], holes: [Outline] = [], runs: [Outline] = [], heads: [Outline] = [], parts: [Outline] = [], ends: [Outline] = []
            /// Where a track is at a height that goes down with the board: straight, then a jog at 45°.
            func lane(_ n: Int, _ w: Double) -> Double {
                let i = Int((w / gap).rounded(.down)), k = min(1, max(0, (w / gap - Double(i)) * gap / (11 * s.u)))
                func off(_ i: Int) -> Double { SeaArt.any(i, salt + 20) > 0.5 ? 11 : 0 }
                return 5 + Double(n) * 8.5 + off(i - 1) + (off(i) - off(i - 1)) * k
            }
            let start = clear == 1 ? -9_999 : s.p.surface + 22 * s.u
            for i in first...last {
                let y = Double(i) * gap - gone
                guard y + gap > start else { continue }
                let y0 = max(y, start), y1 = y + gap, w = reach(i, salt), z = reach(i + 1, salt)
                rim.append(Pt(x(w), y0)); rim.append(Pt(x(w), max(y0, y1 - 8 * s.u))); rim.append(Pt(x(z), y1))
                guard y > start else { continue }
                if w > 60 {
                    // gold fingers along the edge that sticks out
                    for j in 0..<6 { let at = y + (8 + Double(j) * 9) * s.u; fingers.append(.polygon([Pt(x(w - 11), at), Pt(x(w - 1), at), Pt(x(w - 1), at + 5 * s.u), Pt(x(w - 11), at + 5 * s.u)])) }
                    holes.append(.circle(Pt(x(w - 19), y + 14 * s.u), 2.6 * s.u))
                    let c = Pt(x(w - 23), y + 40 * s.u)
                    parts.append(.polygon([c + Pt(-5, -9) * s.u, c + Pt(5, -9) * s.u, c + Pt(5, 9) * s.u, c + Pt(-5, 9) * s.u]))
                    ends.append(.polygon([c + Pt(-5, -9) * s.u, c + Pt(5, -9) * s.u, c + Pt(5, -6) * s.u, c + Pt(-5, -6) * s.u])); ends.append(.polygon([c + Pt(-5, 6) * s.u, c + Pt(5, 6) * s.u, c + Pt(5, 9) * s.u, c + Pt(-5, 9) * s.u]))
                }
                let n = ((i % 4) + 4) % 4, from = Pt(x(lane(n, Double(i) * gap + 24 * s.u)), y + 24 * s.u), to = Pt(x(w - 9), y + 24 * s.u + 9)
                tracks.append(Outline([.move(from), .line(Pt(x((lane(n, Double(i) * gap + 24 * s.u) + w) / 2), y + 24 * s.u)), .line(Pt(x((lane(n, Double(i) * gap + 24 * s.u) + w) / 2 + 6), y + 24 * s.u + 9)), .line(to)]))
                pads.append(.circle(to, 3.2 * s.u)); pads.append(.circle(from, 2.8 * s.u))
            }
            guard rim.count > 2 else { return }
            for n in 0..<4 {
                var pts: [Pt] = []
                for i in first...last { for off in [0.0, 11 * s.u] { let w = Double(i) * gap + off; if w - gone > start { pts.append(Pt(x(lane(n, w + 0.001)), w - gone)) } } }
                if let q = pts.first { tracks.append(Outline([.move(q)] + pts.dropFirst().map { .line($0) })) }
                for j in 0..<2 {
                    let w = gone - 60 + Shoal.part(s.t * (0.05 + Double(n) * 0.012) * (n % 2 == 0 ? 1 : -1) + Double(j) * 0.5 + Double(n) * 0.21) * (s.H + 120), dir = n % 2 == 0 ? -1.0 : 1.0
                    guard w - gone > start + 40 else { continue }
                    runs.append(Outline([.move(Pt(x(lane(n, w)), w - gone))] + (1...5).map { .line(Pt(x(lane(n, w + dir * Double($0) * 7)), w - gone + dir * Double($0) * 7)) }))
                    heads.append(.circle(Pt(x(lane(n, w)), w - gone), 3.4 * s.u))
                }
            }
            let b = s.b, c = plate, y0 = rim[0].y
            b.fill(.polygon([Pt(x(-10), y0)] + rim + [Pt(x(-10), s.H + 90)]), .linear([Stop(c.darker(0.55), 0), Stop(c, 0.6), Stop(c.lighter(0.16), 1)], from: Pt(x(0), 0), to: Pt(x(84), 0)))
            b.stroke(Outline([.move(rim[0])] + rim.dropFirst().map { .line($0) }), s.shine(s.ink, 0.22), 6)
            b.stroke(Outline([.move(rim[0])] + rim.dropFirst().map { .line($0) }), s.ink.lighter(0.35).alpha(0.85), 1.5)
            b.stroke(Shoal.all(tracks), s.ink.mix(copper, 0.25).darker(0.3).alpha(0.75), 1.7 * s.u)
            b.fill(Shoal.all(fingers), s.solid(copper, 0.05).lighter(0.1))
            b.fill(Shoal.all(pads), s.solid(copper, 0.05).lighter(0.2))
            b.fill(Shoal.all(holes), RGBA(0, 0, 0, 0.75))
            b.fill(Shoal.all(parts), RGBA("#C9A27C").darker(0.4)); b.fill(Shoal.all(ends), RGBA("#DDE6EE").darker(0.15))
            b.stroke(Shoal.all(runs), s.shine(s.ink, 0.5), 7 * s.u, glow: true)
            b.stroke(Shoal.all(runs), s.ink.lighter(0.6), 2.2 * s.u)
            b.fill(Shoal.all(heads), RGBA.white)
        }

        /// A lead hanging down with a plug on it.
        private func lead(_ b: Brush, _ from: Pt, _ long: Double, _ c: RGBA, _ n: Double) {
            let a = s.wave(0.6, n) * 9, end = from + Pt(a + 6, long)
            let line = Outline.smooth([from, from + Pt(9, long * 0.3), from + Pt(-7 + a * 0.5, long * 0.65), end])
            b.stroke(line, c.darker(0.45), 5.4); b.stroke(line, c.lighter(0.3).alpha(0.8), 1.5)
            let q = b.at(end, angle: -a * 0.02)
            q.fill(Shoal.all([.box(-5, 13, 3, 9, 0.5), .box(2, 13, 3, 9, 0.5)]), copper.lighter(0.3))
            q.fill(.box(-9, -2, 18, 16, 3), .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.25), 1)], from: Pt(-9, 0), to: Pt(9, 0)))
            q.light(Pt(0, 20), 15, s.shine(copper, 0.5))
        }

        /// An old screen, still halfway through a program.
        func monitor(_ b: Brush, _ i: Int) {
            let c = s.solid(RGBA("#CFC6B4"), 0.16)
            lead(b, Pt(24, 14), 84, red, 1); lead(b, Pt(70, 14), 50, s.ink, 3)
            shelf(b, 110)
            b.fill(Shoal.all([.polygon([Pt(30, -2), Pt(38, -14), Pt(66, -14), Pt(74, -2)]), .box(22, -5, 60, 6, 2)]), c.darker(0.45))
            b.light(Pt(56, -58), 118, s.shine(s.ink, 0.46))
            b.fill(.box(-8, -108, 116, 94, 9), .linear([Stop(c.darker(0.5), 0), Stop(c.darker(0.08), 0.5), Stop(c.lighter(0.4), 1)], from: Pt(0, -14), to: Pt(108, -108)))
            b.fill(.box(1, -100, 98, 70, 11), RGBA("#07100F"))
            b.fill(.box(4, -97, 92, 64, 10), .radial([Stop(s.ink.darker(0.35), 0), Stop(s.ink.darker(0.78), 1)], center: Pt(50, -66), radius: 62))
            var white: [(Pt, Pt)] = [], tint: [(Pt, Pt)] = []
            let shown = Int(s.t * 1.2) % 14
            for r in 0..<7 {
                let inset = [0.0, 8, 16, 16, 8, 8, 0][r], y = -89 + Double(r) * 7.6, w = 16 + SeaArt.any(r + i, 21) * 26
                guard r <= shown else { continue }
                tint.append((Pt(13 + inset, y), Pt(13 + inset + w * 0.4, y))); white.append((Pt(18 + inset + w * 0.4, y), Pt(18 + inset + w, y)))
            }
            b.stroke(Shoal.lines(tint), copper, 2.8); b.stroke(Shoal.lines(white), s.ink.lighter(0.65), 2.8)
            if Int(s.t * 1.6) % 2 == 0 { b.fill(.box(13, -42, 6, 5, 0.5), RGBA.white) }
            b.stroke(.smooth([Pt(66, -93), Pt(85, -91), Pt(91, -80)]), RGBA(1, 1, 1, 0.5), 3)
            b.fill(Shoal.all([.circle(Pt(94, -22), 2.8)]), lime.lighter(0.3))
            b.stroke(Shoal.lines((0..<6).map { (Pt(8 + Double($0) * 6, -26), Pt(8 + Double($0) * 6, -19)) }), c.darker(0.65), 2)
        }

        private func shelf(_ b: Brush, _ w: Double) {
            let c = plate.lighter(0.12)
            b.fill(.polygon([Pt(-10, 0), Pt(w, 0), Pt(w, 9), Pt(w - 14, 9), Pt(w - 44, 34), Pt(-10, 34)]), .linear([Stop(c.lighter(0.18), 0), Stop(c.darker(0.7), 1)], from: .zero, to: Pt(0, 34)))
            b.stroke(Outline([.move(Pt(-10, 0)), .line(Pt(w, 0)), .line(Pt(w, 9))]), s.ink.lighter(0.55), 1.7)
            b.fill(Shoal.all((0..<7).map { .box(w - 12 - Double($0) * 9, 2.5, 5.5, 6, 0.5) }), copper)
        }

        /// A processor on its side, as big as a house, thinking hard.
        func chip(_ b: Brush, _ i: Int) {
            let beat = 0.75 + 0.25 * s.wave(1.4, Double(i))
            lead(b, Pt(30, 40), 72, copper, 5)
            var legs: [Outline] = []
            for j in 0..<8 { let v = -96 + Double(j) * 16.4; legs.append(.polygon([Pt(98, v), Pt(110, v), Pt(110, v + 7), Pt(98, v + 5)])) }
            for j in 0..<6 { let v = 2 + Double(j) * 16.4; legs.append(.box(v, -118, 6, 14, 1)); legs.append(.box(v, 36, 6, 14, 1)) }
            b.fill(Shoal.all(legs), .linear([Stop(RGBA("#EDF3F7"), 0), Stop(RGBA("#7D8B99"), 1)], from: Pt(0, -118), to: Pt(0, 50)))
            let c = s.solid(RGBA("#1C222B"), 0.08)
            b.fill(.box(-12, -108, 114, 148, 5), .linear([Stop(c.darker(0.4), 0), Stop(c.lighter(0.2), 1)], from: Pt(0, 40), to: Pt(100, -108)))
            b.stroke(.box(-8, -104, 106, 140, 4), RGBA(1, 1, 1, 0.22), 1.2)
            b.light(Pt(44, -34), 92, s.shine(s.ink, 0.55 * beat))
            b.fill(.box(12, -66, 64, 64, 4), .radial([Stop(s.ink.lighter(0.75), 0), Stop(s.ink, 0.4), Stop(s.ink.darker(0.6), 1)], center: Pt(44, -34), radius: 50))
            var cells: [Outline] = [], hot: [Outline] = []
            for y in 0..<5 { for x in 0..<5 {
                let o = Outline.box(16.5 + Double(x) * 11.4, -61.5 + Double(y) * 11.4, 9.4, 9.4, 1)
                if SeaArt.any(x + y * 5 + Int(s.t * 1.5) * 25 + i, 23) > 0.72 { hot.append(o) } else { cells.append(o) }
            } }
            b.fill(Shoal.all(cells), RGBA(0, 0, 0, 0.42)); b.fill(Shoal.all(hot), RGBA(1, 1, 1, 0.85))
            b.fill(.circle(Pt(86, -92), 4.2), RGBA(0, 0, 0, 0.6))
            b.stroke(Shoal.lines([(Pt(8, -90), Pt(54, -90)), (Pt(8, -81), Pt(36, -81)), (Pt(8, 14), Pt(68, 14)), (Pt(8, 23), Pt(44, 23))]), RGBA(1, 1, 1, 0.34), 3)
        }

        /// Listening for the surface.
        func dish(_ b: Brush) {
            shelf(b, 104)
            let c = s.solid(RGBA("#C8D3DE"), 0.14), turn = -0.5 + s.wave(0.25, 0) * 0.14
            b.stroke(Shoal.lines([(Pt(20, 0), Pt(42, -48)), (Pt(64, 0), Pt(42, -48)), (Pt(28, -18), Pt(56, -18)), (Pt(28, -18), Pt(49, -32))]), metal.lighter(0.3), 4)
            let q = b.at(Pt(42, -66), angle: turn)
            q.fill(.smooth([Pt(8, -60), Pt(-20, -32), Pt(-27, 0), Pt(-20, 32), Pt(8, 60)], closed: true), .linear([Stop(c.darker(0.7), 0), Stop(c.darker(0.2), 1)], from: Pt(-26, 0), to: Pt(10, 0)))
            q.fill(.ellipse(Pt(8, 0), 19, 60), .linear([Stop(c.darker(0.55), 0), Stop(c.lighter(0.45), 1)], from: Pt(0, -58), to: Pt(12, 58)))
            q.stroke(Shoal.all([.ellipse(Pt(6, 0), 12.5, 40), .ellipse(Pt(4, 0), 6.5, 20), Shoal.lines((0..<8).map { let a = Double($0) * .pi / 4; return (Pt(3, 0), Pt(8 + cos(a) * 18, sin(a) * 58)) })]), c.darker(0.6).alpha(0.55), 1.2)
            q.stroke(.ellipse(Pt(8, 0), 19, 60), RGBA(1, 1, 1, 0.7), 1.8)
            q.stroke(Shoal.lines([(Pt(14, -52), Pt(52, 0)), (Pt(14, 52), Pt(52, 0)), (Pt(3, 0), Pt(52, 0))]), c.lighter(0.2), 2.2)
            q.fill(.circle(Pt(52, 0), 5.5), red.lighter(0.2))
            q.light(Pt(52, 0), 30, s.shine(red, 0.7))
            for j in 0..<3 { let k = Shoal.part(s.t * 0.22 + Double(j) / 3); q.stroke(.arc(Pt(52, 0), 10 + k * 74, -0.62, 0.62), s.ink.lighter(0.4).alpha(0.75 * (1 - k) * min(1, k * 6)), 2.6, glow: true) }
            lead(b, Pt(18, 30), 66, s.ink, 7)
        }

        /// Coral that grew square.
        func reef(_ b: Brush, _ i: Int) {
            shelf(b, 116)
            b.light(Pt(48, -40), 100, s.shine(red, 0.3))
            let tree = ["..##......##", "..##..##..##", "#.##..##..##", "#.##.###.##.", "####..####..", "..###..##...", "...######...", "....####....", ".....##.....", ".....##.....", "....####...."]
            let tip = ["..##......##", "......##....", "#..........."]
            func plant(_ rows: [String], _ at: Pt, _ px: Double, _ c: RGBA) {
                let q = b.at(at)
                q.fill(Self.squares(rows, px), .linear([Stop(c.lighter(0.25), 0), Stop(c.darker(0.55), 1)], from: Pt(0, -px * 5.5), to: Pt(0, px * 5.5)))
            }
            plant(tree, Pt(36, -49.5), 9, red.mix(s.ink, 0.12))
            b.at(Pt(36, -85.5)).fill(Self.squares(tip, 9), copper.lighter(0.45))
            plant(["#.#.#", "#.#.#", "#####", ".###.", "..#..", "..#.."], Pt(96, -18), 6, lime.mix(s.ink, 0.3))
            plant([".##.", "####", "#..#", "####"], Pt(76, -12), 6, copper)
            let rise: [Outline] = (0..<6).map { j in let k = Shoal.part(s.t * 0.09 + SeaArt.any(j, 33)), r = (1 - k) * 3.2 * min(1, k * 8); return .box(12 + SeaArt.any(j, 34) * 84 - r, -96 - k * 52 - r, r * 2, r * 2, 0.01) }
            b.fill(Shoal.all(rise), s.ink.lighter(0.5), glow: true)
            lead(b, Pt(40, 34), 58, lime, 9)
        }

        /// A tower of machines, all their little lights going.
        func tower(_ b: Brush, _ i: Int) {
            let q = b.at(.zero, strength: 0.72), c = metal
            q.fill(.polygon([Pt(104, -214), Pt(124, -204), Pt(124, 92), Pt(104, 92)]), c.darker(0.65))
            q.fill(.box(-10, -214, 114, 306, 3), .linear([Stop(c.darker(0.35), 0), Stop(c.darker(0.75), 1)], from: Pt(0, -214), to: Pt(0, 92)))
            var units: [Outline] = [], vents: [(Pt, Pt)] = [], on: [[Outline]] = [[], [], []]
            for r in 0..<12 {
                let y = -206 + Double(r) * 24.6
                units.append(.box(-6, y, 104, 20, 2))
                for v in 0..<4 { vents.append((Pt(52 + Double(v) * 6, y + 5), Pt(52 + Double(v) * 6, y + 15))) }
                for l in 0..<4 where SeaArt.any(r * 4 + l + Int(s.t * (0.7 + Double(l) * 0.35)) * 53 + i * 9, 27) > 0.35 { on[l == 0 ? 1 : l == 3 && r % 4 == 1 ? 2 : 0].append(.box(80 + Double(l % 2) * 9, y + 4 + Double(l / 2) * 8, 5.5, 4, 1)) }
            }
            q.light(Pt(100, -60), 96, s.shine(s.ink, 0.24))
            q.fill(Shoal.all(units), c.darker(0.3)); q.stroke(Shoal.lines(vents), RGBA(0, 0, 0, 0.6), 2.4)
            q.stroke(Shoal.lines((0..<12).map { (Pt(-6, -205.5 + Double($0) * 24.6), Pt(97, -205.5 + Double($0) * 24.6)) }), c.lighter(0.45).alpha(0.6), 1)
            for (n, k) in [s.ink.lighter(0.35), lime, red].enumerated() where !on[n].isEmpty { q.fill(Shoal.all(on[n]), k) }
        }

        /// A city of the same towers, too far off to hear.
        func skyline(_ b: Brush, _ i: Int) {
            var towers: [Outline] = [], lamps: [Outline] = [], masts: [(Pt, Pt)] = []
            for j in 0..<9 {
                let r = SeaArt.any(i * 9 + j, 36), x = -6 + Double(j) * 45, h = 70 + r * 130 - (j > 2 && j < 6 ? 30 : 0), w = 36.0
                towers.append(.polygon([Pt(x, 50), Pt(x, -h), Pt(x + w, -h), Pt(x + w, 50)]))
                if r > 0.55 { masts.append((Pt(x + w / 2, -h), Pt(x + w / 2, -h - 24))); masts.append((Pt(x + w / 2 - 6, -h - 14), Pt(x + w / 2 + 6, -h - 14))) }
                for n in 0..<9 where SeaArt.any(n + j * 9 + i * 81 + Int(s.t * 0.3 + r * 7) * 7, 37) > 0.5 { let at = Pt(x + 6 + Double(n % 3) * 9, -h + 10 + Double(n / 3) * 15); lamps.append(.polygon([at, at + Pt(5, 0), at + Pt(5, 3), at + Pt(0, 3)])) }
            }
            b.fill(Shoal.all(towers), .linear([Stop(s.ink.alpha(0.22), 0), Stop(s.ink.alpha(0), 1)], from: Pt(0, -190), to: Pt(0, 50)))
            b.stroke(Shoal.lines(masts), s.ink.lighter(0.4).alpha(0.3), 1.4)
            b.fill(Shoal.all(lamps), s.ink.lighter(0.6).alpha(0.4))
        }

        /// Fish, jellies and an octopus, all in squares.
        func swimmer(_ b: Brush, _ i: Int) {
            let k = ((i % 4) + 4) % 4, flap = Int(s.t * 2 + Double(i)) % 2 == 0, c = [copper, red, s.ink.lighter(0.25), lime][k]
            let fish = flap ? ["#...####..", "##.######.", "######o###", "##########", "##.######.", "#...####.."] : ["....####..", "#..######.", "######o###", "##########", "#..######.", "....####.."]
            let jelly = flap ? ["..####..", ".######.", "##o##o##", "########", ".#.##.#.", "#.#..#.#"] : ["..####..", ".######.", "##o##o##", "########", "#..##..#", ".#.##.#."]
            let eight = flap ? ["#......#", ".#....#.", ".######.", "##o##o##", "########", "#.####.#", "#.#..#.#", "...##..."] : ["........", ".#....#.", "#######.", "##o##o##", "########", "..####..", ".#....#.", "#......#"]
            let rows = [fish, jelly, eight, fish][k], px = k == 0 ? 4.6 : k == 3 ? 3.4 : 4.2
            let q = b.at(.zero, flip: i % 3 == 0)
            q.light(.zero, 38, s.shine(c, 0.42))
            q.fill(Self.squares(rows, px), .linear([Stop(c.lighter(0.4), 0), Stop(c.darker(0.25), 1)], from: Pt(0, -14), to: Pt(0, 14)))
            q.fill(Self.squares(rows, px, "o"), RGBA("#08131A"))
        }
    }
}
