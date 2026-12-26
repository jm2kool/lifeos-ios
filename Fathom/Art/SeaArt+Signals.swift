import Foundation

/// Computer science: a skyline of servers far off, and one part of the machine at a time. The fish are made of squares.
extension SeaArt {
    static func signals(_ b: Brush, _ p: Place) {
        let s = Shoal(b, p), wires = Wires(s: s)
        s.back(every: 640, far: 0.8, from: 560, up: 230, down: 60) { wires.skyline($0.at(.zero, strength: 0.55), $1) }
        s.mark { b, i in
            switch SeaStage.turn(i, 4) {
            case 0: wires.dish(b)
            case 1: wires.monitor(b, i)
            case 2: wires.reef(b, i)
            default: wires.chip(b, i)
            }
        }
        s.lone { wires.swimmer($0, $1) }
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
