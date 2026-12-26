import Foundation

/// What the seas of chemistry, biology, geography, history and computing are built with.
struct Shoal {
    let b: Brush, p: SeaArt.Place
    let W: Double, H: Double, t: Double
    /// How big things are: 1 on an ordinary phone.
    let u: Double
    /// How far things sway, and how dark it is out there, from 0 to 1.
    let swing: Double, night: Double

    init(_ brush: Brush, _ place: SeaArt.Place) {
        p = place; b = brush.at(.zero, strength: place.quiet ? 0.64 : 1)
        W = place.size.x; H = place.size.y; t = place.time
        u = min(1.6, max(0.85, place.size.x / 393)); swing = place.quiet ? 0.5 : 1
        night = min(1, max(0, (place.depth - 150) / 1_300))
    }

    var ink: RGBA { p.ink }
    /// Something solid, darker the deeper it stands.
    func solid(_ c: RGBA, _ tint: Double = 0.3) -> RGBA { c.mix(ink, tint).darker(0.12 + 0.36 * night + (p.quiet ? 0.18 : 0)) }
    /// A light of its own, stronger the darker it gets.
    func shine(_ c: RGBA, _ a: Double) -> RGBA { c.alpha(min(1, a * (0.85 + 0.35 * night))) }
    func wave(_ speed: Double, _ off: Double) -> Double { sin(t * speed + off) * swing }
    static func part(_ x: Double) -> Double { x - x.rounded(.down) }
    static func ease(_ x: Double) -> Double { let k = min(1, max(0, x)); return k * k * (3 - 2 * k) }
    static func all(_ o: [Outline]) -> Outline { CabinRooms.all(o) }
    static func lines(_ l: [(Pt, Pt)]) -> Outline { CabinRooms.lines(l) }

    /// Fainter where the words and the sub are.
    func hush(_ at: Pt) -> Double {
        let aside = Self.ease((abs(at.x - W / 2) / W - 0.16) / 0.2), words = 1 - Self.ease((at.y - 290) / 90)
        return (0.34 - 0.16 * words) + (0.66 + 0.16 * words) * aside
    }

    /// How much of something shows when its top is this high: nothing comes out of the water.
    func under(_ top: Double) -> Double { max(Self.ease((top - p.surface - 4) / 60), Self.ease(-p.surface / 40)) }

    /// Things one below the other down one edge. In their own space the edge is x = 0, the middle of the screen is to the right, and
    /// they reach from `up` above their feet to `down` below them.
    func side(left: Bool, every gap: Double, far: Double, from: Double, up: Double, down: Double, _ draw: (Brush, Int) -> Void) {
        SeaArt.passing(p, every: gap * u, far: far, from: from * u + max(0, p.surface) * (1 - far)) { y, i in
            guard y + down * u > 0, y - up * u < H else { return }
            let k = under(y - up * u)
            if k > 0.01 { draw(b.at(Pt(left ? 0 : W, y), scale: u, flip: !left, strength: k), i) }
        }
    }

    /// Small things adrift, now on one side and now on the other.
    func adrift(every gap: Double, far: Double, from: Double, salt: Double, reach: Double = 40, _ draw: (Brush, Int) -> Void) {
        SeaArt.passing(p, every: gap * u, far: far, from: from * u + max(0, p.surface) * (1 - far)) { y, i in
            let r = SeaArt.any(i, salt), x = (i % 2 == 0 ? 0.13 + r * 0.2 : 0.87 - r * 0.2) * W
            let at = Pt(x + wave(0.21, r * 9) * 12, y + wave(0.33, r * 17) * 9)
            guard at.y + reach * u > 0, at.y - reach * u < H else { return }
            let k = under(at.y - reach * u) * hush(at)
            if k > 0.01 { draw(b.at(at, scale: u, strength: k), i) }
        }
    }

    /// Big faint shapes all the way across, far behind everything. x runs from 0 to 393.
    func back(every gap: Double, far: Double, from: Double, up: Double, down: Double, _ draw: (Brush, Int) -> Void) {
        SeaArt.passing(p, every: gap * u, far: far, from: from * u + max(0, p.surface) * (1 - far)) { y, i in
            guard y + down * u > 0, y - up * u < H else { return }
            let k = under(y - up * u)
            if k > 0.01 { draw(b.at(Pt((W - 393 * u) / 2, y), scale: u, strength: k), i) }
        }
    }

    /// A shelf of rock sticking out of the edge, its top at y = 0.
    func ledge(_ b: Brush, _ w: Double, _ c: RGBA) {
        let rock = Outline.smooth([Pt(-14, -3), Pt(w * 0.4, -4), Pt(w * 0.82, -2), Pt(w, 8), Pt(w * 0.86, 22), Pt(w * 0.6, 27), Pt(w * 0.46, 48), Pt(w * 0.2, 56), Pt(-14, 86)], closed: true)
        let stone = solid(c)
        b.fill(rock, .linear([Stop(stone.lighter(0.22), 0), Stop(stone.darker(0.35), 0.35), Stop(stone.darker(0.82), 1)], from: Pt(w * 0.6, -4), to: Pt(w * 0.3, 74)))
        b.fill(Self.all([.polygon([Pt(w * 0.6, 4), Pt(w * 0.9, 8), Pt(w * 0.72, 20)]), .polygon([Pt(w * 0.2, 6), Pt(w * 0.48, 5), Pt(w * 0.36, 30)]), .polygon([Pt(2, 24), Pt(w * 0.2, 30), Pt(w * 0.1, 50)])]), stone.lighter(0.18).alpha(0.4))
        b.stroke(.smooth([Pt(-6, -3), Pt(w * 0.4, -4), Pt(w * 0.82, -2), Pt(w, 8)]), stone.lighter(0.5).alpha(0.75), 1.5)
    }

    /// Bubbles going up from `y0` to `y1`, all in one shape.
    func bubbles(_ n: Int, x: Double, wide: Double, from y0: Double, to y1: Double, speed: Double, size: Double = 2.6, salt: Double) -> Outline {
        Self.all((0..<n).map { j in
            let r = SeaArt.any(j, salt), k = Self.part(t * speed * (0.7 + r * 0.6) + SeaArt.any(j, salt + 3))
            let sway = sin(t * 1.1 + r * 20) * wide * 0.16
            return .circle(Pt(x + (SeaArt.any(j, salt + 7) - 0.5) * wide + sway, y0 + (y1 - y0) * k), size * (0.45 + r * 0.7) * (0.6 + 0.4 * k) * min(1, (1 - k) * 8, k * 8))
        })
    }
}

/// Chemistry: a laboratory grown wild. Glassware as tall as houses bubbles on the rocks, joined up by glass pipe.
extension SeaArt {
    static func potions(_ b: Brush, _ p: Place) {
        let s = Shoal(b, p), lab = Potion(s: s)
        s.back(every: 470, far: 0.78, from: 360, up: 250, down: 40) { lab.skyline($0, $1) }
        for left in [true, false] {
            s.side(left: left, every: 470, far: 0.42, from: left ? 290 : 520, up: 200, down: 90) { b, i in lab.vent(b.at(Pt(56, 0), scale: 0.86, strength: 0.85), i) }
        }
        lab.pipe(left: true); lab.pipe(left: false)
        s.adrift(every: 178, far: 0.25, from: 90, salt: 2) { lab.molecule($0, $1) }
        for left in [true, false] {
            s.side(left: left, every: 372, far: 0, from: left ? 250 : 440, up: 235, down: 90) { b, i in
                let k = ((left ? i : i + 2) % 5 + 5) % 5
                switch k {
                case 0: lab.flask(b, i)
                case 1: lab.tubes(b, i)
                case 2: lab.retort(b, i)
                case 3: lab.still(b, i)
                default: lab.crystals(b, i)
                }
            }
        }
    }

    private struct Potion {
        let s: Shoal
        var brews: [RGBA] { [s.ink.lighter(0.12), RGBA("#B9FF5E"), RGBA("#FF6FC0"), RGBA("#5EE7FF")] }
        func brew(_ i: Int) -> RGBA { brews[((i % 4) + 4) % 4] }
        let rock = RGBA("#3E4060"), steel = RGBA("#8A93AE")

        /// Glass with something glowing in it.
        func glass(_ b: Brush, _ shape: Outline, _ liquid: Outline, _ c: RGBA, middle: Pt, r: Double, shines: [[Pt]]) {
            b.light(middle, r * 2, s.shine(c, 0.42))
            b.fill(shape, .linear([Stop(RGBA(1, 1, 1, 0.1), 0), Stop(c.alpha(0.1), 0.45), Stop(RGBA(1, 1, 1, 0.26), 1)], from: middle - Pt(r, 0), to: middle + Pt(r, 0)))
            b.fill(liquid, .radial([Stop(c.lighter(0.6).alpha(0.98), 0), Stop(c.alpha(0.95), 0.45), Stop(c.darker(0.55).alpha(0.92), 1)], center: middle + Pt(r * 0.1, r * 0.25), radius: r * 1.25))
            b.stroke(shape, .linear([Stop(c.lighter(0.4).alpha(0.4), 0), Stop(RGBA(1, 1, 1, 0.85), 1)], from: middle - Pt(r, 0), to: middle + Pt(r, 0)), 1.7)
            b.stroke(Shoal.all(shines.map { .smooth($0) }), RGBA(1, 1, 1, 0.75), 2.6)
        }

        func flask(_ b: Brush, _ i: Int) {
            let c = brew(i), x = 44.0
            s.ledge(b, 124, rock)
            let shape = Outline.smooth([Pt(x - 17, -196), Pt(x - 14, -190), Pt(x - 14, -132), Pt(x - 34, -84), Pt(x - 62, -20), Pt(x - 54, -5), Pt(x, -3), Pt(x + 54, -5), Pt(x + 62, -20), Pt(x + 34, -84), Pt(x + 14, -132), Pt(x + 14, -190), Pt(x + 17, -196)])
            let tip = s.wave(0.9, 0) * 2
            let liquid = Outline.smooth([Pt(x - 37, -74 + tip), Pt(x - 18, -76), Pt(x + 16, -72), Pt(x + 37, -74 - tip), Pt(x + 58, -21), Pt(x + 50, -8), Pt(x, -6), Pt(x - 50, -8), Pt(x - 58, -21)], closed: true)
            glass(b, shape, liquid, c, middle: Pt(x, -42), r: 58, shines: [[Pt(x + 27, -88), Pt(x + 46, -44), Pt(x + 52, -24)], [Pt(x + 8, -182), Pt(x + 8, -140)]])
            b.fill(s.bubbles(9, x: x, wide: 62, from: -10, to: -74, speed: 0.22, size: 4, salt: 1), RGBA(1, 1, 1, 0.6), glow: true)
            b.fill(s.bubbles(7, x: x, wide: 14, from: -78, to: -232, speed: 0.13, size: 3.6, salt: 4), c.lighter(0.4).alpha(0.75), glow: true)
            b.stroke(Shoal.lines((0..<5).map { (n: Int) -> (Pt, Pt) in
                let k = Double(n), y: Double = -30 - k * 13
                return (Pt(x - 40 + k * 5.4, y), Pt(x - 28 + k * 4.6, y))
            }), RGBA(1, 1, 1, 0.55), 1.4)
            b.stroke(Outline([.move(Pt(x - 18, -196)), .line(Pt(x + 18, -196))]), RGBA(1, 1, 1, 0.75), 3.4)
            gems(b.at(Pt(112, 2), scale: 0.55), brew(i + 1))
        }

        func tubes(_ b: Brush, _ i: Int) {
            s.ledge(b, 112, rock)
            let wood = s.solid(steel), bar = CabinRooms.across(wood, -10, 122)
            var glassy: [Outline] = [], shine: [Outline] = [], fizz: [Outline] = []
            for j in 0..<3 {
                let x = 14.0 + Double(j) * 34, top = -178.0 + Double(j) * 24, level = -58.0 - SeaArt.any(i + j, 5) * 62, c = brew(i + j)
                b.fill(.box(x - 11, level, 22, -14 - level, 10.5), .linear([Stop(c.lighter(0.55), 0), Stop(c, 0.4), Stop(c.darker(0.45), 1)], from: Pt(x, level), to: Pt(x, -14)))
                b.light(Pt(x, level / 2 - 14), 46, s.shine(c, 0.38))
                glassy.append(.box(x - 13, top, 26, -11 - top, 13)); glassy.append(.box(x - 16, top - 3, 32, 6, 3))
                shine.append(Shoal.lines([(Pt(x + 7, top + 14), Pt(x + 7, -30))]))
                fizz.append(s.bubbles(5, x: x, wide: 12, from: -20, to: level, speed: 0.25, size: 2.8, salt: Double(j) + 9))
                fizz.append(s.bubbles(3, x: x, wide: 8, from: top, to: top - 46, speed: 0.12, size: 3, salt: Double(j) + 19))
            }
            b.fill(Shoal.all(glassy), RGBA(1, 1, 1, 0.1))
            b.stroke(Shoal.all(glassy), RGBA(1, 1, 1, 0.55), 1.3)
            b.stroke(Shoal.all(shine), RGBA(1, 1, 1, 0.65), 2.4)
            b.fill(Shoal.all(fizz), RGBA(1, 1, 1, 0.6), glow: true)
            b.fill(Shoal.all([.box(-12, -98, 116, 9, 3), .box(-12, -14, 118, 12, 3), .box(98, -112, 8, 110, 3)]), bar)
            b.stroke(Shoal.lines([(Pt(-8, -97), Pt(102, -97)), (Pt(-8, -13), Pt(104, -13))]), wood.lighter(0.6).alpha(0.7), 1.2)
        }

        /// Heated over a crack in the rock, dripping from its long beak.
        func retort(_ b: Brush, _ i: Int) {
            let c = brew(i), o = Pt(30, -118), r = 46.0
            s.ledge(b, 104, rock)
            let iron = s.solid(steel)
            b.stroke(Shoal.lines([(Pt(4, -72), Pt(-4, -2)), (Pt(56, -72), Pt(64, -2)), (Pt(-6, -72), Pt(66, -72))]), iron, 5)
            let f = 1 + 0.12 * s.wave(5, Double(i))
            b.light(Pt(30, -36), 52, s.shine(RGBA("#FF9A4A"), 0.6))
            b.fill(.smooth([Pt(17, -4), Pt(15, -22), Pt(26, -40 * f), Pt(30, -62 * f), Pt(38, -38 * f), Pt(46, -20), Pt(43, -4)], closed: true), .linear([Stop(RGBA("#FF7B3A", 0.2), 0), Stop(RGBA("#FFB35C", 0.95), 0.5), Stop(RGBA("#FFF3C9"), 1)], from: Pt(30, -64), to: Pt(30, -4)), glow: true)
            let bowl: [Pt] = (0...11).map { o + .polar(-0.5 + Double($0) * 0.445, r) }
            let beak: [Pt] = [Pt(12, -58), Pt(38, -55), Pt(66, -32), Pt(92, 22), Pt(84, 26), Pt(60, -14)].map { $0 + o }
            let shape = Outline.smooth(bowl + beak, closed: true)
            let pool = Outline.smooth([o + Pt(-r + 5, 4), o + Pt(0, 2 + s.wave(1, 1) * 2), o + Pt(r - 5, 4), o + Pt(r * 0.62, r * 0.66), o + Pt(0, r - 4), o + Pt(-r * 0.62, r * 0.66)], closed: true)
            glass(b, shape, pool, c, middle: o + Pt(0, 10), r: 48, shines: [[o + Pt(24, -34), o + Pt(37, -16), o + Pt(39, 4)], [o + Pt(40, -46), o + Pt(62, -28), o + Pt(80, 2)]])
            b.fill(s.bubbles(9, x: o.x, wide: 58, from: o.y + 38, to: o.y + 2, speed: 0.4, size: 4, salt: 31), RGBA(1, 1, 1, 0.65), glow: true)
            let k = Shoal.part(s.t * 0.36), drop = o + Pt(93, 28 + k * k * 130)
            b.fill(.circle(drop, 3.8 * min(1, (1 - k) * 5)), c.lighter(0.4), glow: true)
            b.light(drop, 18 * (1 - k * 0.5), s.shine(c, 0.7 * (1 - k)))
        }

        /// A round flask below, and a glass spiral above it for the steam to climb.
        func still(_ b: Brush, _ i: Int) {
            let c = brew(i), o = Pt(38, -46), r = 43.0
            s.ledge(b, 110, rock)
            var side: [Pt] = [Pt(24, -206), Pt(26, -92)]
            side += (0...10).map { (n: Int) -> Pt in o + Pt.polar(-1.95 - Double(n) * 0.482, r) }
            side += [Pt(50, -92), Pt(52, -206)]
            let shape = Outline.smooth(side)
            let pool = Outline.smooth((0...8).map { o + .polar(0.05 + Double($0) * 3.04 / 8, r - 4) }, closed: true)
            glass(b, shape, pool, c, middle: o + Pt(0, 6), r: 45, shines: [[o + Pt(24, -26), o + Pt(34, -8), o + Pt(35, 8)]])
            b.fill(.box(20, -210, 36, 104, 9), RGBA(1, 1, 1, 0.09))
            let coil: [Pt] = (0...54).map { (j: Int) -> Pt in let a = Double(j) * 0.7; return Pt(38 + 12 * sin(a), -110 - Double(j) * 1.72 + 3.4 * cos(a)) }
            b.stroke(.smooth(coil), c.lighter(0.25).alpha(0.9), 3.6)
            b.stroke(.smooth(coil), RGBA(1, 1, 1, 0.55), 1)
            b.stroke(Shoal.all([.box(20, -210, 36, 104, 9), .box(28, -224, 20, 16, 3)]), RGBA(1, 1, 1, 0.6), 1.4)
            b.light(Pt(38, -160), 58, s.shine(c, 0.32))
            b.fill(s.bubbles(8, x: o.x, wide: 48, from: o.y + 32, to: o.y + 4, speed: 0.3, size: 3.8, salt: 41), RGBA(1, 1, 1, 0.65), glow: true)
            b.fill(s.bubbles(5, x: 38, wide: 10, from: -224, to: -262, speed: 0.2, size: 4, salt: 44), c.lighter(0.5).alpha(0.6), glow: true)
        }

        func crystals(_ b: Brush, _ i: Int) {
            s.ledge(b, 118, rock)
            b.light(Pt(46, -60), 130, s.shine(brew(i), 0.42))
            gems(b.at(Pt(66, 2), scale: 1.05), brew(i + 1))
            gems(b.at(Pt(30, 0), scale: 1.8), brew(i))
            b.fill(Shoal.all((0..<5).map { j in
                let k = 0.5 + 0.5 * sin(s.t * 1.4 + Double(j) * 2.1), at = Pt(6 + SeaArt.any(j, 51) * 92, -20 - SeaArt.any(j, 52) * 110), r = 1.5 + 5.5 * k
                return .polygon([at + Pt(0, -r), at + Pt(r * 0.2, -r * 0.2), at + Pt(r, 0), at + Pt(r * 0.2, r * 0.2), at + Pt(0, r), at + Pt(-r * 0.2, r * 0.2), at + Pt(-r, 0), at + Pt(-r * 0.2, -r * 0.2)])
            }), RGBA(1, 1, 1, 0.85), glow: true)
        }

        /// Five six-sided spikes, light down one face and dark down the other.
        private func gems(_ b: Brush, _ c: RGBA) {
            var light: [Outline] = [], dark: [Outline] = [], edge: [(Pt, Pt)] = []
            let spikes: [(Double, Double, Double, Double)] = [(-22, 34, 7, -0.55), (22, 38, 7, 0.5), (-10, 62, 9, -0.2), (12, 54, 8, 0.2), (0, 78, 10, 0.02)]
            for (x, h, w, lean) in spikes {
                func at(_ px: Double, _ py: Double) -> Pt { Pt(x * 0.5 + px * cos(lean) - py * sin(lean), 4 + px * sin(lean) + py * cos(lean)) }
                dark.append(.polygon([at(-w, 0), at(-w, -h * 0.8), at(0, -h), at(w * 0.2, -h * 0.74), at(w * 0.2, 0)]))
                light.append(.polygon([at(w * 0.2, 0), at(w * 0.2, -h * 0.74), at(0, -h), at(w, -h * 0.82), at(w, 0)]))
                edge.append((at(0, -h), at(w * 0.2, -h * 0.74))); edge.append((at(w * 0.2, -h * 0.74), at(w * 0.2, -4)))
            }
            b.fill(Shoal.all(dark), .linear([Stop(c, 0), Stop(c.darker(0.7), 1)], from: Pt(0, -74), to: Pt(0, 4)))
            b.fill(Shoal.all(light), .linear([Stop(c.lighter(0.75), 0), Stop(c.darker(0.2), 1)], from: Pt(0, -74), to: Pt(0, 4)))
            b.stroke(Shoal.lines(edge), RGBA(1, 1, 1, 0.6), 0.8)
        }

        /// A chimney of rock with hot smoke pouring out.
        func vent(_ b: Brush, _ i: Int) {
            let c = s.solid(rock), hot = RGBA("#FF8A4A").mix(s.ink, 0.35)
            for (x, h, w) in [(-26.0, 84.0, 17.0), (24.0, 62.0, 14.0), (0.0, 128.0, 22.0)] {
                let top = Pt(x, -h)
                let plume: [Pt] = (0...6).map { (j: Int) -> Pt in let k = Double(j) / 6; return top + Pt(sin(s.t * 0.7 - k * 5 + x) * 13 * k * s.swing + k * 6, -k * 92) }
                b.fill(.ribbon(plume) { w * (0.5 + 1.5 * $0) }, .linear([Stop(hot.alpha(0.6), 0), Stop(s.ink.alpha(0.28), 0.4), Stop(s.ink.alpha(0), 1)], from: top, to: top + Pt(0, -90)), glow: true)
                b.fill(.smooth([Pt(x - w * 1.5, 40), Pt(x - w * 0.9, -h * 0.4), Pt(x - w * 0.75, -h * 0.75), Pt(x - w * 0.6, -h), Pt(x + w * 0.6, -h), Pt(x + w * 0.62, -h * 0.72), Pt(x + w * 1.05, -h * 0.4), Pt(x + w * 1.5, 40)], closed: true),
                       .linear([Stop(c.darker(0.6), 0), Stop(c.lighter(0.2), 0.7), Stop(c.darker(0.3), 1)], from: Pt(x - w, 0), to: Pt(x + w * 1.2, 0)))
                b.fill(.ellipse(top, w * 0.6, 4), hot.lighter(0.4))
            }
            b.light(Pt(0, -128), 60, s.shine(hot, 0.5))
        }

        /// Glass pipe down the edge, straight in places and wound up in others, with the brew running through it.
        func pipe(left: Bool) {
            let far = 0.14, gone = s.p.sunk * (1 - far) - max(0, s.p.surface) * (1 - far) + (left ? 0 : 310), top = max(-24, s.p.surface + 16)
            var y = ((gone + top) / 21).rounded(.up) * 21, line: [Pt] = []
            while y < gone + s.H + 30 {
                let k = Shoal.part(y / 420), wound = Shoal.ease((k - 0.42) / 0.05) * (1 - Shoal.ease((k - 0.8) / 0.05)), a = y * 0.299
                let x = 74 + 9 * sin(y * 0.013) + 17 * wound * sin(a)
                line.append(Pt(left ? x * s.u : s.W - x * s.u, y - gone + 8.5 * wound * cos(a)))
                y += wound > 0 || (k > 0.36 && k < 0.88) ? 3 : 21
            }
            guard line.count > 2 else { return }
            let tube = Outline.smooth(line), c = left ? s.ink : brews[1].mix(s.ink, 0.3), b = s.b.at(.zero, strength: 0.72)
            b.stroke(tube, RGBA(1, 1, 1, 0.13), 8.5 * s.u)
            b.stroke(tube, s.shine(c, 0.5), 4 * s.u)
            b.stroke(tube, RGBA(1, 1, 1, 0.4), 1)
            // blobs of light going round it
            var run: [Outline] = []
            let step = line.count / 5
            if step > 6 { for j in 0..<5 { let at = (Shoal.part(s.t * 0.035 + Double(j) / 5)) * Double(line.count - 2), n = Int(at), q = line[n] + (line[n + 1] - line[n]) * (at - Double(n)); run.append(.circle(q, 3.4 * s.u)) } }
            b.fill(Shoal.all(run), c.lighter(0.7), glow: true)
        }

        func molecule(_ b: Brush, _ i: Int) {
            let c = brew(i), white = RGBA("#EEF2FF"), k = ((i % 4) + 4) % 4
            let q = b.at(.zero, angle: s.wave(0.17, Double(i)) * 0.9 + Double(i))
            func ball(_ at: Pt, _ r: Double, _ c: RGBA) { q.fill(.circle(at, r), .radial([Stop(c.lighter(0.75), 0), Stop(c, 0.5), Stop(c.darker(0.6), 1)], center: at + Pt(-r * 0.3, -r * 0.35), radius: r * 1.35)) }
            q.light(.zero, 44, s.shine(c, 0.24))
            if k == 0 || k == 2 {
                // benzene, and two of them joined
                let rings = k == 0 ? [Pt.zero] : [Pt(-14.7, 0), Pt(14.7, 0)], r = k == 0 ? 20.0 : 17.0
                func hex(_ o: Pt, _ r: Double) -> [Pt] { (0..<6).map { (n: Int) -> Pt in o + Pt.polar(Double(n) * .pi / 3 + .pi / 6, r) } }
                q.stroke(Shoal.all(rings.map { .polygon(hex($0, r)) }), c.lighter(0.3), 3)
                q.stroke(Shoal.all(rings.map { .circle($0, r * 0.52) }), c.lighter(0.5).alpha(0.55), 1.5)
                let atoms = rings.flatMap { hex($0, r) }
                q.fill(Shoal.all(atoms.map { .circle($0, 4.8) }), c.darker(0.15))
                q.fill(Shoal.all(atoms.map { .circle($0 + Pt(-1.3, -1.5), 1.9) }), RGBA(1, 1, 1, 0.8))
            } else if k == 1 {
                q.stroke(Shoal.lines([(.zero, Pt(-17, 13)), (.zero, Pt(17, 13))]), white.alpha(0.75), 4)
                ball(Pt(-17, 13), 7, white); ball(Pt(17, 13), 7, white); ball(.zero, 12, c)
            } else {
                let arms: [Pt] = [Pt(0, -23), Pt(-21, 10), Pt(21, 10), Pt(3, 17)]
                q.stroke(Shoal.lines(arms.map { (.zero, $0) }), white.alpha(0.7), 3.6)
                for a in arms.prefix(3) { ball(a, 6.4, white) }
                ball(.zero, 10.5, c); ball(arms[3], 7.2, white)
            }
        }

        /// The rest of the laboratory, far off in the murk.
        func skyline(_ b: Brush, _ i: Int) {
            var glass: [Outline] = [], juice: [Outline] = []
            for j in 0..<6 {
                let r = SeaArt.any(i * 6 + j, 61), x = 18.0 + Double(j) * 71 + r * 14, h = 90 + r * 100 - (j == 2 || j == 3 ? 34 : 0), w = 15 + SeaArt.any(j + i, 62) * 9
                switch (j + i + 60) % 3 {
                case 0:
                    glass.append(.smooth([Pt(x - 6, -h), Pt(x - 6, -h * 0.6), Pt(x - w * 1.7, -6), Pt(x, 0), Pt(x + w * 1.7, -6), Pt(x + 6, -h * 0.6), Pt(x + 6, -h)]))
                    juice.append(.polygon([Pt(x - w * 0.95, -h * 0.3), Pt(x + w * 0.95, -h * 0.3), Pt(x + w * 1.5, -7), Pt(x - w * 1.5, -7)]))
                case 1:
                    glass.append(.box(x - w * 0.7, -h, w * 1.4, h, w * 0.7)); juice.append(.box(x - w * 0.7 + 3, -h * 0.55, w * 1.4 - 6, h * 0.55 - 3, w * 0.7 - 3))
                default:
                    glass.append(.circle(Pt(x, -w * 1.5), w * 1.5)); glass.append(Shoal.lines([(Pt(x - 5, -w * 2.9), Pt(x - 5, -h)), (Pt(x + 5, -w * 2.9), Pt(x + 5, -h))]))
                    juice.append(.smooth((0...8).map { (n: Int) -> Pt in Pt(x, -w * 1.5) + Pt.polar(Double(n) * .pi / 8, w * 1.5 - 3) }, closed: true))
                }
            }
            b.stroke(Shoal.all(glass), s.ink.lighter(0.5).alpha(0.24), 1.3)
            b.fill(Shoal.all(juice), .linear([Stop(s.ink.lighter(0.3).alpha(0.26), 0), Stop(s.ink.alpha(0.1), 1)], from: Pt(0, -90), to: .zero), glow: true)
            b.fill(.smooth([Pt(-10, 2), Pt(70, -5), Pt(160, 3), Pt(250, -4), Pt(330, 3), Pt(403, -4), Pt(403, 40), Pt(-10, 40)], closed: true), .linear([Stop(s.ink.alpha(0.2), 0), Stop(s.ink.alpha(0), 1)], from: .zero, to: Pt(0, 38)))
            b.fill(s.bubbles(12, x: 196, wide: 380, from: -60, to: -250, speed: 0.05, size: 2.6, salt: 66), s.ink.lighter(0.6).alpha(0.3), glow: true)
        }
    }
}
