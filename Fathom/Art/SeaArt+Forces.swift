import Foundation

/// Orbit Sea: somebody's laboratory, some time after gravity stopped being strict about it.
extension SeaArt {
    private static let copper = RGBA("#E08A52"), steel = RGBA("#C6D2E4"), brass = RGBA("#DDB062"), spark = RGBA("#CDE6FF"), hot = RGBA("#FF6B5C")

    static func forces(_ b: Brush, _ p: Place) {
        let s = SeaStage(b, p), W = s.width
        s.pass(every: 500, far: 0.86, from: 350, up: 260, down: 230) { orbits($0, s, $1) }
        for right in [false, true] {
            s.edge(right: right, every: 640, far: 0.16, from: right ? 560 : 330, up: 330, down: 230) { b, i in
                switch (right, i % 2 == 0) {
                case (false, true): planet(b, s)
                case (false, false): coil(b, s)
                case (true, true): prism(b, s)
                case (true, false): cradle(b.at(Pt(0, -150)), s); magnet(b.at(Pt(34, 70)), s)
                }
            }
        }
        s.pass(every: 300, far: 0.44, from: 120, up: 55, down: 55) { b, i in
            let right = i % 2 == 0, f = Double(i), k = any(i, 1)
            atom(b.at(Pt((right ? W - 56 - 30 * k : 54 + 30 * k) + 9 * sin(s.t * 0.22 + f), 6 * sin(s.t * 0.37 + f)), scale: 0.8 + 0.4 * any(i, 2), angle: f), s, i)
        }
        s.pass(every: 640, far: 0.34, from: 560, up: 110, down: 130) { b, i in pendulum(b.at(Pt(i % 2 == 0 ? 60 : W - 60, 0)), s) }
    }

    /// Half of a tilted ring: the far half goes behind the planet, the near half in front.
    private static func half(_ c: Pt, _ rx: Double, _ ry: Double, near: Bool) -> Outline {
        .smooth((0...12).map { (n: Int) -> Pt in let a = Double(n) * .pi / 12 + (near ? 0 : .pi); return c + Pt(cos(a) * rx, sin(a) * ry) })
    }

    // MARK: Far off

    /// A clockwork sky, and the domes they watch it from.
    private static func orbits(_ b: Brush, _ s: SeaStage, _ i: Int) {
        let W = s.width, side = i % 2 == 0 ? 0.68 : 0.32, m = Pt(W * side, -90), tilt = i % 2 == 0 ? -0.28 : 0.28, q = b.at(m, angle: tilt)
        var rings: [Outline] = [], balls: [Outline] = [], dust: [Outline] = []
        for n in 0..<5 {
            let f = Double(n), rx = 46 + f * 42, a = s.t * (0.22 / (1 + f)) + f * 2.2
            rings.append(.ellipse(.zero, rx, rx * 0.36)); balls.append(.circle(Pt(cos(a) * rx, sin(a) * rx * 0.36), 3.5 + 3 * any(n + 40, 2)))
        }
        for n in 0..<40 { let a = Double(n) * 0.157 + s.t * 0.02, r = 172 + 9 * any(n, 8); dust.append(.circle(Pt(cos(a) * r * 1.12, sin(a) * r * 0.41), 0.9 + any(n, 9))) }
        q.stroke(CabinRooms.all(rings), s.ink.lighter(0.4).alpha(0.2), 1.2)
        q.fill(CabinRooms.all(dust), s.ink.lighter(0.5).alpha(0.24))
        b.light(m, 74, RGBA("#FFD9A0", 0.2 * s.glow)); b.fill(.circle(m, 11), RGBA("#FFE2B0", 0.3))
        q.fill(CabinRooms.all(balls), s.ink.lighter(0.4).alpha(0.42))
        var walls: [Outline] = [], slots: [Outline] = [], tubes: [Outline] = []
        for (x, r, up) in [(0.08, 58.0, 62.0), (0.9, 66, 84), (0.34, 26, 8), (0.63, 30, 16)] {
            let c = Pt(W * x, 60 - up), lean = x < 0.5 ? 1.0 : -1.0
            walls.append(Outline(Outline.arc(c, r, .pi, 2 * .pi).steps + [.line(c + Pt(r, 170)), .line(c + Pt(-r, 170)), .close])); walls.append(.box(c.x - r - 5, c.y - 2, r * 2 + 10, 8, 2))
            let a = -.pi / 2 + lean * 0.5, u = Pt.polar(a, 1), v = Pt(-u.y, u.x)
            tubes.append(.polygon([c + u * r * 0.6 + v * r * 0.13, c + u * r * 1.42 + v * r * 0.17, c + u * r * 1.42 - v * r * 0.17, c + u * r * 0.6 - v * r * 0.13]))
            slots.append(.polygon([c + u * r * 0.2 + v * r * 0.2, c + u * r * 0.97 + v * r * 0.2, c + u * r * 0.97 - v * r * 0.2, c + u * r * 0.2 - v * r * 0.2]))
            for n in 0..<3 where r > 40 { slots.append(.box(c.x - r * 0.6 + Double(n) * r * 0.48, c.y + 26, 9, 12, 2)) }
        }
        b.fill(CabinRooms.all(tubes), s.ghost(0.4, -100, 260))
        b.fill(CabinRooms.all(walls), s.ghost(0.25, -100, 310))
        b.fill(CabinRooms.all(slots), RGBA("#FFD9A0", 0.13 * s.glow), glow: true)
    }

    // MARK: Drifting

    private static func atom(_ b: Brush, _ s: SeaStage, _ i: Int) {
        let c = [s.ink.lighter(0.3), RGBA("#FFB65C"), RGBA("#8CF2C8")][((i % 3) + 3) % 3]
        var rings: [Outline] = [], bits: [Outline] = []
        b.light(.zero, 46, c.alpha(0.35 * s.glow))
        for n in 0..<3 {
            let q = Double(n) * .pi / 3, a = s.t * (1.5 + 0.2 * Double(n)) + Double(n) * 2.1
            rings.append(Outline.ellipse(.zero, 40, 14).placed(.zero, angle: q))
            for k in 0..<4 { let e = a - Double(k) * 0.15, p = Pt(cos(e) * 40, sin(e) * 14); bits.append(.circle(Pt(p.x * cos(q) - p.y * sin(q), p.x * sin(q) + p.y * cos(q)), 4 - Double(k) * 0.8)) }
        }
        b.stroke(CabinRooms.all(rings), s.lit(c).alpha(0.7), 1.5)
        var red: [Outline] = [], blue: [Outline] = []
        for n in 0..<7 { let o = Outline.circle(n == 6 ? .zero : .polar(Double(n) * .pi / 3 + s.t * 0.2, 6.2), 4.6); if n % 2 == 0 { red.append(o) } else { blue.append(o) } }
        b.fill(CabinRooms.all(blue), .radial([Stop(s.lit(spark), 0), Stop(s.lit(s.ink.darker(0.25)), 1)], center: Pt(-3, -4), radius: 16))
        b.fill(CabinRooms.all(red), .radial([Stop(s.lit(RGBA("#FFD0B0")), 0), Stop(s.lit(hot), 1)], center: Pt(-3, -4), radius: 14))
        b.fill(CabinRooms.all(bits), s.lit(c.lighter(0.6)))
    }

    private static func pendulum(_ b: Brush, _ s: SeaStage) {
        let a = 0.42 * sin(s.t * 1.15)
        func bob(_ x: Double) -> Pt { Pt(-sin(x) * 96, cos(x) * 96) }
        b.stroke(.arc(.zero, 114, .pi / 2 - 0.46, .pi / 2 + 0.46), s.wet(brass).alpha(0.7), 1.6)
        b.stroke(CabinRooms.lines((-4...4).map { (n: Int) -> (Pt, Pt) in let u = Pt.polar(.pi / 2 + Double(n) * 0.115, 1); return (u * 114, u * (n % 2 == 0 ? 106 : 110)) }), s.wet(brass), 1.4)
        b.stroke(CabinRooms.lines([(Pt(0, -105), Pt(0, -4))]), .linear([Stop(steel.alpha(0), 0), Stop(s.wet(steel), 1)], from: Pt(0, -105), to: Pt(0, -4)), 1.4)
        // Where it was a moment ago
        for k in 1...2 { b.fill(.circle(bob(0.42 * sin(s.t * 1.15 - Double(k) * 0.24)), 11), s.lit(s.ink.lighter(0.3)).alpha(0.22 / Double(k))) }
        b.stroke(CabinRooms.lines([(.zero, bob(a))]), s.wet(steel), 1.8)
        b.fill(.box(-16, -6, 32, 8, 3), s.wet(brass))
        b.fill(.circle(bob(a), 13), .radial([Stop(s.wet(.white), 0), Stop(s.wet(brass.lighter(0.1)), 0.4), Stop(s.wet(brass.darker(0.65)), 1)], center: bob(a) + Pt(-4, -5), radius: 19))
    }

    // MARK: At the edges

    private static func planet(_ b: Brush, _ s: SeaStage) {
        let c = Pt(16, -80), r = 92.0, body = s.ink, cream = RGBA("#FFE2B8")
        b.light(c, 185, body.alpha(0.42 * s.glow))
        let q = b.at(c, angle: -0.34)
        func ring(_ near: Bool) {
            for (x, w, k, a) in [(122.0, 9.0, 0.35, 0.85), (137, 13, 0.6, 0.95), (155, 5, 0.15, 0.6)] {
                let o = half(.zero, x, x * 0.25, near: near)
                q.stroke(o, .linear([Stop(s.wet(cream.mix(body, k).darker(0.6)), 0), Stop(s.wet(cream.mix(body, k)).alpha(a), 0.6), Stop(s.wet(cream.lighter(0.4)).alpha(a), 1)], from: Pt(-x, 0), to: Pt(x, 0)), w)
            }
        }
        ring(false)
        q.fill(.circle(.zero, r), .radial([Stop(s.wet(body.lighter(0.62)), 0), Stop(s.wet(body.lighter(0.08)), 0.5), Stop(s.wet(body.darker(0.55)), 1)], center: Pt(38, -34), radius: r * 1.7))
        // Weather, going round
        func band(_ a: Double, _ z: Double) -> Outline {
            let x1 = (r * r - a * a).squareRoot(), x2 = (r * r - z * z).squareRoot()
            func line(_ y: Double, _ x: Double, _ f: Double) -> [Pt] { (0...10).map { (n: Int) -> Pt in let g = Double(n) / 5 - 1; return Pt(g * x, y + (1 - g * g) * 14 + (abs(g) < 1 ? 2.4 * sin(g * 9 + f + s.t * 0.25) : 0)) } }
            return .smooth(line(a, x1, a) + line(z, x2, z + 2).reversed(), closed: true)
        }
        q.fill(CabinRooms.all([band(-66, -54), band(-26, -8), band(30, 38)]), s.wet(cream).alpha(0.45))
        q.fill(CabinRooms.all([band(-46, -36), band(8, 20), band(52, 62)]), s.wet(body.darker(0.6)).alpha(0.5))
        q.fill(.ellipse(Pt(44, 24), 17, 9), s.wet(hot).alpha(0.85))
        q.stroke(.ellipse(Pt(44, 24), 21, 12), s.wet(cream).alpha(0.6), 1.8)
        q.fill(.circle(.zero, r), .radial([Stop(RGBA.black.alpha(0), 0), Stop(RGBA.black.alpha(0), 0.62), Stop(RGBA.black.alpha(0.7), 1)], center: Pt(34, -30), radius: r * 1.55))
        q.stroke(.arc(.zero, r - 2, -1.35, 0.7), .linear([Stop(RGBA.white.alpha(0), 0), Stop(RGBA.white.alpha(0.55 * s.glow), 1)], from: Pt(0, -r), to: Pt(r, 0)), 3)
        ring(true)
        // Two moons, still falling
        for (x, z, v, f, m) in [(118.0, 14.0, 0.3, 0.6, steel), (84, 9, -0.42, 2.4, copper)] {
            let a = s.t * v + f, e = Pt(20 + cos(a) * x * 0.8, 92 + sin(a) * 26 + x * 0.2)
            b.stroke(.ellipse(Pt(20, 92 + x * 0.2), x * 0.8, 26), s.wet(s.ink.lighter(0.4)).alpha(0.35), 1.2)
            b.fill(.circle(e, z), .radial([Stop(s.wet(m.lighter(0.5)), 0), Stop(s.wet(m), 0.45), Stop(s.wet(m.darker(0.75)), 1)], center: e + Pt(z * 0.35, -z * 0.4), radius: z * 1.6))
            b.fill(CabinRooms.all([.circle(e + Pt(-z * 0.25, z * 0.2), z * 0.24), .circle(e + Pt(z * 0.3, z * 0.35), z * 0.16), .circle(e + Pt(z * 0.05, -z * 0.45), z * 0.18)]), s.wet(m.darker(0.5)).alpha(0.7))
        }
        // What came off the last one
        var rocks: [Outline] = []
        for n in 0..<9 { let z = 3 + 6 * any(n, 21), q = Pt(-6 + 112 * any(n, 22), 158 + 52 * any(n, 23) + 3 * sin(s.t * 0.5 + Double(n))); rocks.append(.polygon((0..<6).map { (m: Int) -> Pt in q + Pt.polar(Double(m) * .pi / 3 + s.t * 0.1 * (n % 2 == 0 ? 1 : -1), z * (0.7 + 0.5 * any(n * 6 + m, 24))) })) }
        b.fill(CabinRooms.all(rocks), .linear([Stop(s.wet(steel.darker(0.55)), 0), Stop(s.wet(steel.darker(0.1)), 1)], from: Pt(-10, 0), to: Pt(100, 0)))
    }

    /// A glass wedge, taking light to pieces.
    private static func prism(_ b: Brush, _ s: SeaStage) {
        let iron = RGBA("#5E6F8E").mix(s.ink, 0.2)
        // The bench
        b.fill(.smooth([Pt(-20, 64), Pt(96, 64), Pt(70, 92), Pt(30, 126), Pt(-20, 170)], closed: true), .linear([Stop(s.wet(iron.darker(0.4)), 0), Stop(s.dark.alpha(0.15), 1)], from: Pt(0, 60), to: Pt(0, 170)))
        b.fill(CabinRooms.all([.box(-20, 46, 134, 9, 2), .box(-20, 57, 126, 9, 2)]), .linear([Stop(s.wet(steel), 0), Stop(s.wet(iron.darker(0.5)), 1)], from: Pt(0, 46), to: Pt(0, 66)))
        b.stroke(CabinRooms.lines((0..<14).map { (n: Int) -> (Pt, Pt) in let x = -12 + Double(n) * 9; return (Pt(x, 47), Pt(x, n % 5 == 0 ? 54 : 51)) }), s.wet(iron.darker(0.6)), 1.1)
        for x in [12.0, 72] { b.fill(CabinRooms.all([.box(x - 4, -4, 8, 50, 2), .box(x - 11, 38, 22, 12, 3)]), s.side(brass, x - 11, 22)) }
        // The lamp, a lens, and the glass
        let hit = Pt(47, -66), out = Pt(88, -58)
        b.fill(.box(-24, -132, 34, 46, 6), s.side(iron, -24, 34))
        b.fill(.polygon([Pt(6, -124), Pt(16, -128), Pt(16, -90), Pt(6, -94)]), s.wet(brass))
        b.light(Pt(16, -108), 60, RGBA("#FFFFFF", 0.7 * s.glow))
        b.fill(.polygon([Pt(14, -118), Pt(14, -98), hit + Pt(-2, 4), hit + Pt(3, -5)]), .linear([Stop(s.lit(.white), 0), Stop(s.lit(.white).alpha(0.8), 1)], from: Pt(14, 0), to: hit), glow: true)
        // Its colours, going their own ways
        let hues = ["#FF4B4B", "#FF9A3C", "#FFE24F", "#58E37A", "#45C8FF", "#5B78FF", "#B45CFF"], breath = 0.02 * sin(s.t * 0.5)
        for (n, h) in hues.enumerated() {
            let a = 0.62 + Double(n) * 0.105 + breath, z = a + 0.112, c = RGBA(h), p = out + Pt(-Double(n) * 1.2, Double(n) * 2.2)
            b.fill(.polygon([hit, p, p + .polar(a, 250), p + .polar(z, 250), p + Pt(-1.2, 2.2)]), .linear([Stop(c.alpha(0.3 * s.glow), 0), Stop(c.alpha(0.75 * s.glow), 0.18), Stop(c.alpha(0.24 * s.glow), 0.55), Stop(c.alpha(0), 1)], from: hit, to: p + .polar(a, 235)), glow: true)
        }
        let face: [Pt] = [Pt(68, -132), Pt(112, -8), Pt(18, -8)], back = Pt(-13, -9)
        b.fill(.polygon([face[0], face[0] + back, face[2] + back, face[2]]), .linear([Stop(s.lit(spark).alpha(0.5), 0), Stop(s.lit(s.ink).alpha(0.25), 1)], from: face[0], to: face[2]))
        b.fill(.polygon(face), .linear([Stop(s.lit(spark).alpha(0.5), 0), Stop(s.lit(s.ink).alpha(0.12), 0.5), Stop(s.lit(spark).alpha(0.4), 1)], from: Pt(30, -110), to: Pt(100, 0)))
        b.stroke(CabinRooms.all([.polygon(face), CabinRooms.lines([(face[0], face[0] + back), (face[2], face[2] + back), (face[0] + back, face[2] + back)])]), s.lit(spark.lighter(0.4)).alpha(0.9), 2)
        b.stroke(CabinRooms.lines([(Pt(69, -118), Pt(82, -80)), (Pt(85, -72), Pt(88, -64))]), RGBA.white.alpha(0.9 * s.glow), 3)
        b.fill(.box(10, -10, 108, 9, 3), s.side(brass, 10, 108))
        // Weights waiting on their hooks
        b.stroke(CabinRooms.lines([(Pt(-6, 66), Pt(-6, 100)), (Pt(24, 66), Pt(24, 122))]), s.wet(steel), 1.6)
        b.fill(CabinRooms.all([.box(-16, 100, 20, 22, 3), .box(12, 122, 24, 28, 3)]), s.side(brass.darker(0.1), -16, 52))
        // The wire it hangs by
        var spring: [Pt] = []
        for n in 0...44 { let f = Double(n); spring.append(Pt(34 + 9 * sin(f * 1.05), -290 + f * 3.5)) }
        b.stroke(.smooth([Pt(34, -330)] + spring + [Pt(34, -132), Pt(68, -132)]), .linear([Stop(steel.alpha(0), 0), Stop(s.wet(steel), 0.3), Stop(s.wet(steel), 1)], from: Pt(0, -330), to: Pt(0, -132)), 2)
    }

    /// Making its own weather.
    private static func coil(_ b: Brush, _ s: SeaStage) {
        let m = 36.0, iron = RGBA("#46546E").mix(s.ink, 0.25), top = Pt(m, -226)
        b.fill(.smooth([Pt(-20, 40), Pt(98, 40), Pt(74, 76), Pt(30, 120), Pt(-20, 176)], closed: true), .linear([Stop(s.wet(iron.darker(0.4)), 0), Stop(s.dark.alpha(0.15), 1)], from: Pt(0, 40), to: Pt(0, 176)))
        b.fill(CabinRooms.all([.box(-30, 20, 134, 24, 4), .box(-18, 4, 108, 18, 4)]), s.side(iron.lighter(0.12), -30, 134))
        b.stroke(CabinRooms.lines([(Pt(-30, 21), Pt(102, 21)), (Pt(-18, 5), Pt(88, 5))]), s.wet(steel), 1.6)
        b.fill(CabinRooms.all((0..<6).map { .circle(Pt(-8 + Double($0) * 21, 33), 3) }), s.wet(brass))
        // The winding
        b.fill(.box(m - 19, -196, 38, 200, 6), s.side(copper, m - 19, 38))
        var turns: [Outline] = []
        for n in 0..<38 { let y = -192 + Double(n) * 5.1; turns.append(Outline([.move(Pt(m - 19, y)), .curve(Pt(m - 8, y + 4), Pt(m + 8, y + 4), Pt(m + 19, y))])) }
        b.stroke(CabinRooms.all(turns), s.wet(copper.darker(0.6)).alpha(0.75), 1.3)
        // The fat coil round its foot
        var back: [Outline] = [], front: [Outline] = []
        for n in 0..<5 { let y = -4 - Double(n) * 13, x = 34 + Double(n) * 5.5; back.append(half(Pt(m, y), x, 9, near: false)); front.append(half(Pt(m, y), x, 9, near: true)) }
        b.stroke(CabinRooms.all(front), s.wet(copper.darker(0.65)), 8)
        b.stroke(CabinRooms.all(front), s.side(copper.lighter(0.15), m - 58, 116), 5.6)
        b.stroke(CabinRooms.all(front.map { $0.placed(Pt(0, -1.4)) }), s.wet(copper.lighter(0.75)).alpha(0.7), 1.2)
        // Lightning
        b.light(top, 170, s.ink.lighter(0.3).alpha((0.4 + 0.1 * sin(s.t * 7)) * s.glow))
        var bolts: [Outline] = []
        for n in 0..<6 {
            let f = Double(n), a = [-2.5, -1.85, -1.25, -0.72, -0.2, 0.5][n] + 0.16 * sin(s.t * 1.3 + f * 2), long = 62 + 30 * sin(s.t * 2.1 + f * 1.7), from = top + Pt(cos(a) * 46, sin(a) * 15)
            var p: [Pt] = [from]
            for k in 1...6 { let g = Double(k) / 6, off = (1 - g * 0.3) * 9 * sin(s.t * (9 + f) + Double(k * k) * 2.3 + f * 5); p.append(from + .polar(a, long * g) + .polar(a + .pi / 2, off)) }
            bolts.append(Outline([.move(p[0])] + p.dropFirst().map { .line($0) }))
            let fork = p[3]
            bolts.append(Outline([.move(fork), .line(fork + .polar(a + 0.7, long * 0.2)), .line(fork + .polar(a + 0.5, long * 0.42))]))
        }
        b.stroke(CabinRooms.all(bolts), s.lit(s.ink).alpha(0.4), 6, glow: true)
        b.stroke(CabinRooms.all(bolts), s.lit(spark.lighter(0.5)), 1.7)
        b.fill(.ellipse(top, 54, 19), .linear([Stop(s.wet(.white), 0), Stop(s.wet(steel), 0.35), Stop(s.wet(steel.darker(0.7)), 0.75), Stop(s.wet(steel.darker(0.3)), 1)], from: top + Pt(0, -19), to: top + Pt(0, 19)))
        b.fill(.ellipse(top + Pt(0, -6), 27, 6), s.wet(steel.darker(0.45)))
        b.fill(.box(m - 10, -210, 20, 16, 3), s.side(brass, m - 10, 20))
    }

    /// One in, one out, for as long as you like.
    private static func cradle(_ b: Brush, _ s: SeaStage) {
        let beat = sin(s.t * 1.7), wood = RGBA("#5B4A63").mix(s.ink, 0.2), top = -96.0, long = 92.0
        b.stroke(.smooth([Pt(-20, top), Pt(96, top), Pt(108, top + 10), Pt(112, 30)]), s.wet(steel.darker(0.45)), 6)
        b.stroke(.smooth([Pt(-20, top - 1.5), Pt(96, top - 1.5), Pt(109, top + 9), Pt(113, 30)]), s.wet(steel.lighter(0.4)), 1.6)
        b.fill(.box(-20, 28, 146, 17, 5), s.side(wood, -20, 146))
        b.stroke(CabinRooms.lines([(Pt(-20, 30), Pt(122, 30))]), s.wet(wood.lighter(0.6)), 1.5)
        b.fill(.smooth([Pt(-20, 45), Pt(104, 45), Pt(60, 62), Pt(-20, 72)], closed: true), s.wet(wood.darker(0.7)))
        var wires: [(Pt, Pt)] = [], balls: [Pt] = []
        for n in 0..<5 {
            let x = -8 + Double(n) * 21.4, a = n == 4 ? max(0, beat) * 0.46 : n == 0 ? min(0, beat) * 0.46 : 0
            let q = Pt(x + sin(a) * long, top + cos(a) * long)
            wires.append((Pt(x - 6, top), q)); wires.append((Pt(x + 6, top), q)); balls.append(q)
        }
        b.stroke(CabinRooms.lines(wires), s.wet(steel).alpha(0.75), 1)
        for q in balls {
            b.fill(.circle(q, 10.6), .radial([Stop(s.wet(.white), 0), Stop(s.wet(steel), 0.28), Stop(s.wet(s.ink.darker(0.35)), 0.65), Stop(s.wet(steel.darker(0.8)), 1)], center: q + Pt(3, -4), radius: 17))
        }
        b.light(balls[beat > 0 ? 3 : 1], 26, spark.alpha(0.7 * max(0, 1 - abs(beat) * 5) * s.glow))
    }

    /// Pulling, very quietly, on everything.
    private static func magnet(_ b: Brush, _ s: SeaStage) {
        let q = b.at(.zero, angle: -0.14 + 0.03 * sin(s.t * 0.4))
        var field: [Outline] = [], grains: [Outline] = []
        for n in 0..<6 {
            let f = Double(n), w = 30 + f * 15, h = 22 + f * 21
            func at(_ g: Double) -> Pt { Pt(-cos(g) * w * (1 - 0.14 * f * abs(cos(g)) * 0.4), -30 - sin(g) * h) }
            field.append(.smooth((0...12).map { at(Double($0) * .pi / 12) }))
            for k in 0..<3 { let g = (s.t * 0.09 + Double(k) / 3 + f * 0.13).truncatingRemainder(dividingBy: 1); grains.append(.circle(at(g * .pi), 2.4)) }
        }
        q.light(Pt(0, -44), 110, s.ink.alpha(0.32 * s.glow))
        q.stroke(CabinRooms.all(field), s.lit(s.ink.lighter(0.45)).alpha(0.6), 1.5)
        q.fill(CabinRooms.all(grains), s.lit(.white))
        func arm(_ m: Double, _ o: Double) -> Outline { .smooth([Pt(m * 31 + o, -4), Pt(m * 31 + o, 24), Pt(m * 28 + o, 46), Pt(m * 16 + o, 60), Pt(0, 65)]) }
        q.stroke(CabinRooms.all([arm(-1, -5), arm(1, -5)]), s.wet(RGBA("#2A1626")), 25)
        q.stroke(arm(-1, 0), .linear([Stop(s.wet(hot.lighter(0.25)), 0), Stop(s.wet(hot.darker(0.45)), 1)], from: Pt(0, -4), to: Pt(0, 76)), 24)
        q.stroke(arm(1, 0), .linear([Stop(s.wet(s.ink.lighter(0.3)), 0), Stop(s.wet(s.ink.darker(0.5)), 1)], from: Pt(0, -4), to: Pt(0, 76)), 24)
        q.fill(CabinRooms.all([.box(-43, -28, 24, 26, 2), .box(19, -28, 24, 26, 2)]), s.drop(steel.lighter(0.3), -28, 28))
        q.stroke(CabinRooms.all([.smooth([Pt(-37, 2), Pt(-37, 24), Pt(-33, 44)]), .smooth([Pt(25, 2), Pt(25, 24), Pt(22, 40)])]), RGBA.white.alpha(0.6 * s.glow), 3)
    }
}
