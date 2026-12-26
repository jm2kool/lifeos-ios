import Foundation

/// Biology: a forest of kelp from the bottom to the top, with things in it that you'd usually need a microscope for.
extension SeaArt {
    static func life(_ b: Brush, _ p: Place) {
        let s = Shoal(b, p), wood = Forest(s: s)
        wood.distance()
        s.back(every: 980, far: 0.86, from: 420, up: 190, down: 190) { wood.frond($0, $1) }
        s.side(left: true, every: 900, far: 0.4, from: 560, up: 250, down: 250) { b, _ in wood.helix(b.at(Pt(82, 0), angle: 0.1)) }
        s.side(left: false, every: 900, far: 0.4, from: 90, up: 250, down: 250) { b, _ in wood.helix(b.at(Pt(82, 0), angle: 0.1)) }
        for left in [true, false] {
            wood.strand(left: left, x: 88, far: 0.38, salt: left ? 5 : 8, big: 0.72, k: 0.42)
            wood.strand(left: left, x: 54, far: 0.24, salt: left ? 1 : 3, big: 0.9, k: 0.7)
        }
        s.adrift(every: 214, far: 0.2, from: 150, salt: 4, reach: 34) { wood.cell($0, $1) }
        for left in [true, false] {
            wood.strand(left: left, x: 14, far: 0, salt: left ? 11 : 17, big: 1.25, k: 1)
            s.side(left: left, every: 396, far: 0, from: left ? 330 : 130, up: 150, down: 90) { b, i in
                switch (((left ? i : i + 2) % 4) + 4) % 4 {
                case 0: wood.mushrooms(b, i)
                case 1: wood.anemone(b, i)
                case 2: wood.brain(b, i)
                default: wood.pods(b, i)
                }
            }
        }
    }

    private struct Forest {
        let s: Shoal
        let green = RGBA("#3FA86A"), rose = RGBA("#FF6F9E"), lime = RGBA("#C9FF7A"), rock = RGBA("#3A4A48")

        /// Where a stem is at a height that goes down with it.
        private func sway(_ w: Double, _ salt: Double) -> Double { sin(w * 0.009 + salt) * 13 + s.wave(0.55, w * 0.0085 + salt * 2) * 9 }

        /// One long weed from below the screen to above it, with a blade at every step.
        func strand(left: Bool, x: Double, far: Double, salt: Double, big: Double, k: Double) {
            let gap = 46.0 * big * s.u, gone = (s.p.sunk - max(0, s.p.surface)) * (1 - far), low = Int((gone / gap).rounded(.down)) - 2, high = Int(((gone + s.H) / gap).rounded(.up)) + 2
            var stem: [Pt] = [], blades: [Outline] = [], ribs: [Outline] = [], bulbs: [Outline] = [], shines: [Outline] = []
            let z = big * s.u, clear = Shoal.ease(-s.p.surface / 70), start = clear == 1 ? -999 : max(-90, s.p.surface + 26 * z)
            for i in low...high {
                let w = Double(i) * gap, y = w - gone
                guard y > start else { continue }
                // It thins out as it nears the surface.
                let k = max(clear, min(1, 0.2 + (y - s.p.surface) / 150))
                let inward = x * s.u + sway(w / s.u, salt) * z, at = Pt(left ? inward : s.W - inward, y)
                stem.append(at)
                let out = (i % 2 == 0) == left ? 1.0 : -1.0, r = SeaArt.any(i, salt), long = (46 + r * 24) * z * k
                let turn = (out > 0 ? 0.0 : Double.pi) - out * (0.42 + s.wave(0.7, w * 0.011 + r * 3) * 0.24)
                func leaf(_ a: Double, _ o: Double) -> Pt { at + .polar(turn, a * long) + .polar(turn + .pi / 2, o * long * out) }
                blades.append(.smooth([leaf(0.04, 0), leaf(0.24, -0.12), leaf(0.48, -0.19), leaf(0.74, -0.1), leaf(1, 0.1), leaf(0.8, 0.1), leaf(0.52, 0.09), leaf(0.26, 0.1)], closed: true))
                ribs.append(.smooth([leaf(0.1, 0), leaf(0.45, -0.05), leaf(0.9, 0.05)]))
                ribs.append(Shoal.lines([(leaf(0.3, -0.02), leaf(0.42, -0.13)), (leaf(0.5, -0.03), leaf(0.64, -0.11)), (leaf(0.42, -0.03), leaf(0.52, 0.05))]))
                bulbs.append(.ellipse(leaf(0.06, 0), 4.6 * z, 5.6 * z)); shines.append(.circle(leaf(0.06, 0) + Pt(-1.3, -1.8) * z, 1.6 * z))
            }
            guard stem.count > 1 else { return }
            let c = s.solid(green, 0.34), b = s.b.at(.zero, strength: k)
            let edge = left ? 0.0 : s.W, inner = left ? (x + 60) * s.u : s.W - (x + 60) * s.u
            b.stroke(.smooth(stem), c.darker(0.35), 5 * z)
            b.fill(Shoal.all(blades), .linear([Stop(c.darker(0.62), 0), Stop(c, 0.55), Stop(c.lighter(0.38), 1)], from: Pt(edge, 0), to: Pt(inner, 0)))
            b.stroke(Shoal.all(ribs), c.lighter(0.5).alpha(0.5), 1.1 * z)
            b.fill(Shoal.all(bulbs), s.ink.mix(lime, 0.35))
            b.fill(Shoal.all(shines), RGBA(1, 1, 1, 0.85))
        }

        /// The rest of the forest, thin and pale all the way across.
        func distance() {
            for (n, far) in [0.9, 0.7].enumerated() {
                let gap = 54.0 * s.u, gone = (s.p.sunk - max(0, s.p.surface)) * (1 - far), top = s.p.surface > -40 ? s.p.surface + 30 : -80
                var weed: [Outline] = []
                for j in 0..<(n == 0 ? 7 : 5) {
                    let salt = Double(j) * 3.1 + Double(n) * 20, x = s.W * (n == 0 ? 0.08 + Double(j) * 0.14 : [0.15, 0.26, 0.75, 0.85, 0.97][j]), low = Int((gone / gap).rounded(.down)) - 1, high = Int(((gone + s.H) / gap).rounded(.up)) + 1
                    let line: [Pt] = (low...high).compactMap { i in let w = Double(i) * gap; return w - gone > top ? Pt(x + sway(w / s.u, salt) * 0.8, w - gone) : nil }
                    guard line.count > 2 else { continue }
                    weed.append(.ribbon(line) { _ in 3.4 })
                    for (i, at) in line.enumerated() {
                        let way = (Int(((at.y + gone) / gap).rounded()) + j) % 2 == 0 ? 1.0 : -1.0, long = min(1, 0.3 + Double(i) / 3) * (n == 0 ? 24.0 : 32.0)
                        weed.append(.smooth([at, at + Pt(way * long * 0.5, -long * 0.42), at + Pt(way * long, -long * 0.3), at + Pt(way * long * 0.55, -long * 0.1)], closed: true))
                    }
                }
                let c = green.mix(s.ink, 0.5).lighter(0.15)
                s.b.fill(Shoal.all(weed), c.alpha(n == 0 ? 0.13 : 0.2))
            }
        }

        /// Two strands turning round each other, with their rungs.
        func helix(_ b: Brush) {
            var one: [Pt] = [], two: [Pt] = [], front: [(Pt, Pt)] = [], back: [(Pt, Pt)] = [], knobs: [Outline] = []
            let turn = s.t * 0.42
            for j in 0...40 {
                let y = -230 + Double(j) * 11.5, a = y * 0.034 + turn, x = cos(a) * 27
                one.append(Pt(x, y)); two.append(Pt(-x, y))
                guard j % 2 == 1 else { continue }
                if j % 4 == 1 { front.append((Pt(x, y), .init(0, y))); back.append((Pt(0, y), .init(-x, y))) } else { back.append((Pt(x, y), .init(0, y))); front.append((Pt(0, y), .init(-x, y))) }
                knobs.append(.circle(Pt(x, y), 3 + 1.2 * sin(a))); knobs.append(.circle(Pt(-x, y), 3 - 1.2 * sin(a)))
            }
            b.light(.zero, 150, s.shine(s.ink, 0.13))
            b.stroke(Shoal.lines(front), s.shine(lime, 0.62), 2.6)
            b.stroke(Shoal.lines(back), s.shine(rose, 0.62), 2.6)
            b.stroke(.smooth(two), s.solid(s.ink, 0).lighter(0.1).alpha(0.85), 5)
            b.stroke(.smooth(one), s.ink.lighter(0.35).alpha(0.9), 5)
            b.stroke(.smooth(one.map { $0 + Pt(-1.2, -0.6) }), RGBA(1, 1, 1, 0.6), 1.3)
            b.fill(Shoal.all(knobs), s.ink.lighter(0.65))
        }

        /// A leaf as big as a whale, its veins lit up.
        func frond(_ b: Brush, _ i: Int) {
            let q = b.at(Pt(196, 0), angle: (i % 2 == 0 ? 0.9 : -0.9) + s.wave(0.12, Double(i)) * 0.06)
            let shape = Outline.smooth([Pt(0, -182), Pt(44, -120), Pt(70, -30), Pt(52, 66), Pt(0, 150), Pt(-52, 66), Pt(-70, -30), Pt(-44, -120)], closed: true)
            q.fill(shape, .linear([Stop(s.ink.alpha(0.17), 0), Stop(green.alpha(0.1), 1)], from: Pt(0, -180), to: Pt(0, 150)))
            var veins: [Outline] = [.smooth([Pt(0, -172), Pt(2, 0), Pt(0, 186)])]
            for j in 0..<8 {
                let y = 124 - Double(j) * 34, w = 62 * sin((y + 182) / 332 * .pi)
                for side in [-1.0, 1] { veins.append(.smooth([Pt(0, y), Pt(side * w * 0.55, y - 20), Pt(side * w * 0.95, y - 46)])) }
            }
            q.stroke(Shoal.all(veins), s.ink.lighter(0.5).alpha(0.2), 1.6)
        }

        /// Under each cap the gills glow, and spores come down like snow.
        func mushrooms(_ b: Brush, _ i: Int) {
            s.ledge(b, 112, rock)
            for (x, h, w, c) in [(84.0, 44.0, 25.0, rose), (28.0, 104.0, 50.0, s.ink), (62.0, 68.0, 24.0, lime.mix(s.ink, 0.35))] {
                let lean = s.wave(0.5, x) * 2.4, top = Pt(x + lean, -h)
                b.fill(.smooth([Pt(x - w * 0.2, 2), Pt(x - w * 0.12 + lean * 0.5, -h * 0.5), top + Pt(-w * 0.13, 4), top + Pt(w * 0.13, 4), Pt(x + w * 0.12 + lean * 0.5, -h * 0.5), Pt(x + w * 0.24, 2)], closed: true),
                       .linear([Stop(c.lighter(0.75), 0), Stop(s.solid(c, 0).darker(0.35), 1)], from: top, to: Pt(x, 0)))
                b.light(top + Pt(0, 8), w * 1.5, s.shine(c, 0.5))
                b.fill(.smooth([top + Pt(-w * 0.92, 1), top + Pt(-w * 0.4, 10), top + Pt(w * 0.4, 10), top + Pt(w * 0.92, 1), top + Pt(0, -6)], closed: true), c.lighter(0.72))
                b.stroke(Shoal.lines((-4...4).map { (n: Int) -> (Pt, Pt) in
                    let d = Double(n) * w, low: Double = 9.4 - Double(abs(n)) * 1.1
                    return (top + Pt(d * 0.06, 1), top + Pt(d * 0.19, low))
                }), c.darker(0.3).alpha(0.7), 1.2)
                let crown: [Pt] = [Pt(-0.86, -0.38), Pt(-0.4, -0.74), Pt(0.1, -0.8), Pt(0.68, -0.52)]
                var cap: [Pt] = [top + Pt(-w, 2)]
                cap += crown.map { (p: Pt) -> Pt in top + p * w }
                cap += [top + Pt(w, 2), top + Pt(w * 0.4, -3), top + Pt(-w * 0.4, -3)]
                b.fill(.smooth(cap, closed: true),
                       .radial([Stop(c.lighter(0.55), 0), Stop(c, 0.45), Stop(c.darker(0.62), 1)], center: top + Pt(w * 0.3, -w * 0.55), radius: w * 1.5))
                let spots: [Pt] = [Pt(-0.5, -0.32), Pt(-0.12, -0.58), Pt(0.32, -0.42), Pt(0.05, -0.22), Pt(0.66, -0.2)]
                let dabs: [Outline] = spots.enumerated().map { (n: Int, p: Pt) -> Outline in
                    let wide: Double = w * (0.11 - Double(n) * 0.012)
                    return Outline.ellipse(top + p * w, wide, w * 0.07)
                }
                b.fill(Shoal.all(dabs), RGBA(1, 1, 1, 0.75))
            }
            b.fill(s.bubbles(12, x: 46, wide: 110, from: -96, to: 60, speed: 0.06, size: 1.9, salt: 71), s.ink.lighter(0.6), glow: true)
        }

        func anemone(_ b: Brush, _ i: Int) {
            s.ledge(b, 108, rock)
            let o = Pt(44, -34)
            b.light(o + Pt(0, -30), 92, s.shine(rose, 0.36))
            for row in 0..<2 {
                var arms: [Outline] = [], tips: [Outline] = []
                for j in 0..<(row == 0 ? 11 : 8) {
                    let n = row == 0 ? 10.0 : 7.0, a = -.pi + 0.2 + (.pi - 0.4) * Double(j) / n, long = (row == 0 ? 78.0 : 52.0) * (0.85 + 0.25 * SeaArt.any(j, 82))
                    let bend = s.wave(0.9, Double(j) * 0.7 + Double(row)) * 0.3
                    let from = o + .polar(a, 22) * 0.9, mid = from + .polar(a + bend * 0.5, long * 0.5), tip = mid + .polar(a + bend * 1.6 - (a + .pi / 2) * 0.35, long * 0.5)
                    arms.append(.ribbon([from, mid, tip]) { 9.5 - 4 * $0 }); tips.append(.circle(tip, 5))
                }
                let c = row == 0 ? s.solid(rose.mix(s.ink, 0.4), 0) : rose.mix(s.ink, 0.25)
                b.fill(Shoal.all(arms), .radial([Stop(c.darker(0.5), 0), Stop(c, 0.45), Stop(c.lighter(0.4), 1)], center: o, radius: 96))
                b.fill(Shoal.all(tips), lime.lighter(0.35))
            }
            b.fill(.smooth([Pt(12, 0), Pt(20, -22), Pt(14, -42), Pt(44, -50), Pt(74, -42), Pt(68, -22), Pt(78, 0)], closed: true), .linear([Stop(rose.darker(0.7), 0), Stop(rose.mix(s.ink, 0.5), 0.65), Stop(rose.darker(0.4), 1)], from: Pt(12, 0), to: Pt(78, 0)))
            b.stroke(Shoal.all([24.0, 36, 50, 62].map { .smooth([Pt($0 + 2, -42), Pt($0, -22), Pt($0 - 2, -3)]) }), rose.lighter(0.6).alpha(0.5), 1.6)
        }

        /// Coral with folds like a brain, and tube sponges beside it.
        func brain(_ b: Brush, _ i: Int) {
            s.ledge(b, 116, rock)
            let c = s.solid(s.ink, 0).lighter(0.08)
            for (x, h, w) in [(92.0, 58.0, 9.0), (78.0, 88.0, 11.0), (62.0, 70.0, 9.0)] {
                b.fill(.smooth([Pt(x - w * 0.7, 2), Pt(x - w, -h * 0.6), Pt(x - w, -h), Pt(x + w, -h), Pt(x + w, -h * 0.6), Pt(x + w * 0.7, 2)], closed: true), .linear([Stop(lime.mix(green, 0.6).darker(0.6), 0), Stop(lime.mix(green, 0.35), 0.7), Stop(green.darker(0.2), 1)], from: Pt(x - w, 0), to: Pt(x + w, 0)))
                b.fill(.ellipse(Pt(x, -h), w, 4.4), lime.lighter(0.3)); b.fill(.ellipse(Pt(x, -h + 0.6), w * 0.62, 2.6), green.darker(0.75))
            }
            b.fill(s.bubbles(6, x: 78, wide: 26, from: -80, to: -150, speed: 0.14, size: 3, salt: 91), RGBA(1, 1, 1, 0.5), glow: true)
            b.fill(.smooth([Pt(-26, 4), Pt(-22, -46), Pt(14, -74), Pt(52, -56), Pt(70, -18), Pt(62, 3)], closed: true), .radial([Stop(c.lighter(0.55), 0), Stop(c, 0.5), Stop(c.darker(0.7), 1)], center: Pt(32, -46), radius: 82))
            var folds: [Outline] = []
            for j in 0..<6 {
                let r = 14 + Double(j) * 10.5
                folds.append(.smooth((0...9).map { n in let a = -2.75 + Double(n) * 0.29; return Pt(18, -4) + .polar(a, r + (n % 2 == 0 ? 3.4 : -3.4)) }))
            }
            b.stroke(Shoal.all(folds), c.darker(0.65).alpha(0.85), 3.2)
            b.stroke(Shoal.all(folds), s.shine(s.ink.lighter(0.55), 0.75), 1.1)
        }

        /// Seed pods on stalks, ripe and glowing.
        func pods(_ b: Brush, _ i: Int) {
            s.ledge(b, 106, rock)
            var stalks: [Outline] = [], husks: [Outline] = [], seeds: [Outline] = []
            for (j, q) in [Pt(12, -112), Pt(44, -132), Pt(72, -92), Pt(96, -52), Pt(30, -66)].enumerated() {
                let r = 13 + SeaArt.any(j, 101) * 7, at = q + Pt(s.wave(0.6, Double(j) * 1.3) * 5, 0)
                stalks.append(.smooth([Pt(30 + q.x * 0.25, 0), Pt(26 + q.x * 0.36, q.y * 0.5), at + Pt(0, r)]))
                b.light(at, r * 2.6, s.shine(j % 2 == 0 ? s.ink : lime, 0.42))
                husks.append(.smooth([at + Pt(0, -r * 1.5), at + Pt(r, -r * 0.3), at + Pt(r * 0.7, r * 0.8), at + Pt(0, r * 1.15), at + Pt(-r * 0.7, r * 0.8), at + Pt(-r, -r * 0.3)], closed: true))
                for n in 0..<5 { seeds.append(.circle(at + .polar(Double(n) * 1.257 + s.t * 0.2, r * 0.46), r * 0.2)) }
            }
            b.stroke(Shoal.all(stalks), s.solid(green).lighter(0.1), 3.6)
            b.fill(Shoal.all(husks), .linear([Stop(s.ink.lighter(0.5).alpha(0.72), 0), Stop(s.ink.darker(0.35).alpha(0.8), 1)], from: Pt(0, -150), to: Pt(0, -30)))
            b.stroke(Shoal.all(husks), RGBA(1, 1, 1, 0.55), 1.2)
            b.fill(Shoal.all(seeds), lime.lighter(0.5))
        }

        /// A cell, a mitochondrion, one splitting in two, or a slipper animalcule rowing along.
        func cell(_ b: Brush, _ i: Int) {
            let k = ((i % 4) + 4) % 4, f = Double(i), q = b.at(.zero, angle: s.wave(0.2, f) * 0.35 + (k == 1 ? 0.6 : 0))
            let c = k == 1 ? rose : k == 3 ? lime.mix(green, 0.4) : s.ink.lighter(0.1)
            q.light(.zero, 48, s.shine(c, 0.28))
            let skin: Outline
            switch k {
            case 0: skin = .smooth((0..<9).map { j in .polar(Double(j) * .pi * 2 / 9, 27 + s.wave(0.8, Double(j) * 1.9 + f) * 2.2) }, closed: true)
            case 1: skin = .smooth([Pt(-30, 0), Pt(-22, -14), Pt(0, -15), Pt(24, -13), Pt(31, 1), Pt(23, 14), Pt(0, 13), Pt(-22, 14)], closed: true)
            case 2: let n = 9 + s.wave(0.6, f) * 3; skin = .smooth([Pt(-34, 0), Pt(-26, -17), Pt(-12, -18), Pt(0, -n), Pt(12, -18), Pt(26, -17), Pt(34, 0), Pt(26, 17), Pt(12, 18), Pt(0, n), Pt(-12, 18), Pt(-26, 17)], closed: true)
            default: skin = .smooth([Pt(-31, 4), Pt(-20, -10), Pt(4, -13), Pt(27, -9), Pt(33, 1), Pt(20, 11), Pt(0, 9), Pt(-18, 13)], closed: true)
            }
            if k == 3 {
                q.stroke(Shoal.lines((0..<22).map { j in let a = Double(j) * .pi / 11, o = Pt(cos(a) * 31, sin(a) * 11.5); return (o, o + .polar(a + sin(s.t * 3 + Double(j)) * 0.4 * s.swing, 6.5)) }), c.lighter(0.5).alpha(0.7), 1)
            }
            q.fill(skin, .radial([Stop(c.alpha(0.24), 0), Stop(c.alpha(0.42), 0.65), Stop(c.lighter(0.3).alpha(0.75), 1)], center: .zero, radius: 36))
            q.stroke(skin, c.lighter(0.6).alpha(0.9), 1.7)
            if k == 1 {
                q.stroke(.smooth([Pt(-23, 5), Pt(-19, -9), Pt(-13, 8), Pt(-7, -10), Pt(-1, 8), Pt(5, -10), Pt(11, 8), Pt(17, -8), Pt(24, 4)]), RGBA("#FFD9A0", 0.95), 2.6)
                return
            }
            let hearts = k == 2 ? [Pt(-18, 0), Pt(18, 0)] : [Pt(k == 3 ? 4 : -4, -1)], r = k == 0 ? 10.0 : 7.0
            q.fill(Shoal.all(hearts.map { .circle($0, r) }), k == 0 ? rose : rose.mix(s.ink, 0.3))
            q.fill(Shoal.all(hearts.map { .circle($0 + Pt(-r * 0.25, -r * 0.25), r * 0.4) }), RGBA(1, 1, 1, 0.75))
            let bits: [Pt] = k == 0 ? [Pt(13, -11), Pt(14, 9), Pt(-8, 17)] : k == 2 ? [Pt(-20, 11), Pt(21, -11)] : [Pt(-16, 2), Pt(19, 3)]
            q.fill(Shoal.all(bits.map { .ellipse($0, 5.4, 3) }), lime)
            q.stroke(Shoal.lines(bits.flatMap { [($0 + Pt(-2.6, -1.4), $0 + Pt(-1, 1.4)), ($0 + Pt(1, -1.4), $0 + Pt(2.6, 1.4))] }), green.darker(0.4), 1)
        }
    }
}
