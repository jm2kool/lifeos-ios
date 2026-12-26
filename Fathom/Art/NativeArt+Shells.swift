import Foundation

/// Everyone in armour: shrimps, the horseshoe crab, the turtles and the nautilus.
extension NativeArt {
    static func pistolShrimp(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(-0.12, 0.06), angle: 0.04 * sin(t * 1.2))
        let red = c.mix(RGBA("#FF4E3A"), 0.45)
        let curl = 0.05 * sin(t * 2)
        let spine: [Pt] = [Pt(0.5, 0.0), Pt(0.28, -0.12), Pt(0.02, -0.22), Pt(-0.26, -0.25), Pt(-0.54, -0.17), Pt(-0.78, 0.03), Pt(-0.9, 0.3 + curl), Pt(-0.88, 0.52 + curl)]
        // feelers
        let sway = 0.08 * sin(t * 1.6)
        b.stroke(CabinRooms.all([.smooth([Pt(0.5, -0.08), Pt(0.8, -0.72), Pt(0.3, -1.05 + sway), Pt(-0.5, -0.95 + sway)]), .smooth([Pt(0.52, -0.06), Pt(0.95, -0.85), Pt(0.62, -1.18 - sway), Pt(-0.1, -1.2 - sway)])]), c.lighter(0.4).alpha(0.8), 0.028, glow: true)
        // legs and paddles
        var legs: [Outline] = []
        for i in 0..<4 {
            let x = 0.34 - Double(i) * 0.15, k = 0.05 * sin(t * 4 - Double(i) * 1.3)
            legs.append(.smooth([Pt(x, 0.1), Pt(x + 0.1 + k, 0.36), Pt(x - 0.04 + k, 0.66)]))
        }
        b.stroke(CabinRooms.all(legs), c.lighter(0.15).alpha(0.9), 0.045)
        let paddles: [Outline] = (0..<4).map { i in petal(Pt(-0.18 - Double(i) * 0.15, 0.0 + Double(i) * 0.04), 1.75 + 0.35 * sin(t * 4 - Double(i)), 0.3, 0.11) }
        b.fill(CabinRooms.all(paddles), c.lighter(0.2).alpha(0.7))
        // tail fan
        let end = spine[7]
        glass(b, CabinRooms.all([-0.75, -0.38, 0, 0.38, 0.75].map { petal(end - Pt(0, 0.06), 1.75 + $0, 0.4, 0.17) }), red, center: end, radius: 0.6, rim: 0.02)
        glass(b, .ribbon(spine, width: { 0.24 + 0.32 * sin((0.18 + $0 * 0.82) * .pi) }), c, center: Pt(0, -0.35), radius: 1.2)
        // rings of the tail
        var rings: [Outline] = []
        for i in 2..<7 {
            let d = (spine[i + 1] - spine[i - 1]).unit, side = Pt(-d.y, d.x), w = [0, 0, 0.26, 0.27, 0.24, 0.2, 0.15][i]
            rings.append(.smooth([spine[i] + side * w, spine[i] - d * 0.07, spine[i] - side * w]))
        }
        b.stroke(CabinRooms.all(rings), red.darker(0.25).alpha(0.9), 0.05)
        // the little claw
        b.stroke(.smooth([Pt(0.42, 0.14), Pt(0.62, 0.36), Pt(0.78, 0.38)]), c, 0.07)
        glass(b, CabinRooms.all([petal(Pt(0.74, 0.38), -0.15, 0.24, 0.08), petal(Pt(0.74, 0.4), 0.3, 0.22, 0.07)]), c, rim: 0.015)
        eye(b, Pt(0.52, -0.16), 0.085)
        // and the big one: it cocks, then snaps, and the bubble flashes
        let beat = (t * 0.4).truncatingRemainder(dividingBy: 1)
        let open = beat < 0.75 ? 0.62 * min(1, beat * 3) : 0.04
        b.stroke(.smooth([Pt(0.42, 0.06), Pt(0.6, 0.14), Pt(0.78, 0.0)]), red, 0.15)
        let claw = b.at(Pt(0.72, 0.04), angle: -0.42)
        glass(claw, petal(Pt(0.4, -0.12), -0.15 - open, 0.5, 0.2, belly: 0.4), red.lighter(0.15), center: Pt(0.5, -0.2), radius: 0.7)
        glass(claw, .smooth([Pt(0, 0), Pt(0.1, -0.22), Pt(0.36, -0.27), Pt(0.55, -0.12), Pt(0.88, -0.04), Pt(0.7, 0.13), Pt(0.42, 0.25), Pt(0.12, 0.2)], closed: true), red, center: Pt(0.3, -0.12), radius: 0.75)
        dots(claw, [Pt(0.18, 0.02), Pt(0.3, 0.1), Pt(0.34, -0.06)], 0.026, c, 0.7)
        if beat > 0.75 {
            let q = (beat - 0.75) * 4, p = Pt(0.98, -0.12)
            claw.light(p, 0.55 * (1 - q) + 0.1, RGBA("#FFF6C8", 1 - q))
            claw.stroke(.circle(p, 0.08 + 0.3 * q), RGBA("#C8F4FF", 1 - q), 0.03, glow: true)
        }
    }

    static func mantisShrimp(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(-0.06, 0.02), angle: 0.03 * sin(t * 1.1))
        let red = RGBA("#FF5A3C"), blue = RGBA("#3E8BFF"), gold = RGBA("#FFC94A")
        // feelers
        let sway = 0.06 * sin(t * 1.8)
        b.stroke(CabinRooms.all([.smooth([Pt(0.72, -0.12), Pt(1.05, -0.5), Pt(1.4, -0.62 + sway)]), .smooth([Pt(0.72, -0.1), Pt(1.1, -0.34), Pt(1.5, -0.32 - sway)]), .smooth([Pt(0.7, -0.14), Pt(0.92, -0.65), Pt(1.15, -0.95 + sway)])]), red.lighter(0.3), 0.028, glow: true)
        // legs, red and gold
        var legs: [Outline] = []
        for i in 0..<4 { let x = 0.3 - Double(i) * 0.14, k = 0.05 * sin(t * 4 - Double(i) * 1.4); legs.append(.smooth([Pt(x, 0.15), Pt(x + 0.08 + k, 0.4), Pt(x - 0.03 + k, 0.66)])) }
        b.stroke(CabinRooms.all(legs), gold, 0.04)
        let paddles: [Outline] = (0..<5).map { i in petal(Pt(-0.22 - Double(i) * 0.14, 0.14), 1.8 + 0.35 * sin(t * 4 - Double(i)), 0.3, 0.13) }
        b.fill(CabinRooms.all(paddles), red.alpha(0.85))
        // tail fan, the brightest thing in the sea
        let root = Pt(-0.98, 0.06)
        glass(b, CabinRooms.all([-0.95, -0.5, 0.5, 0.95].map { petal(root, .pi - $0, 0.48, 0.2) }), blue, center: root, radius: 0.55, rim: 0.02)
        glass(b, petal(root + Pt(0.05, 0), .pi, 0.42, 0.34), red, center: root, radius: 0.5, rim: 0.02)
        dots(b, [-0.95, -0.5, 0.5, 0.95].map { root + .polar(.pi - $0, 0.4) }, 0.03, gold)
        // plates, back to front, each its own colour
        let plates: [RGBA] = [red, gold, c, RGBA("#35C9E8"), blue, RGBA("#7D6BFF"), c]
        for i in 0..<7 {
            let q = Double(i), x = -0.86 + q * 0.18, y = 0.06 - 0.13 * sin((q + 1) / 7.5 * .pi) + 0.012 * sin(t * 2 - q)
            let h = 0.19 + 0.012 * q
            glass(b, .smooth([Pt(x - 0.13, y - h * 0.82), Pt(x + 0.05, y - h), Pt(x + 0.15, y - h * 0.6), Pt(x + 0.16, y + h * 0.7), Pt(x + 0.02, y + h), Pt(x - 0.13, y + h * 0.75)], closed: true), plates[i], center: Pt(x + 0.05, y - 0.12), radius: 0.48, rim: 0.022)
        }
        // head shield
        glass(b, .smooth([Pt(0.2, -0.22), Pt(0.42, -0.31), Pt(0.68, -0.2), Pt(0.82, -0.04), Pt(0.7, 0.16), Pt(0.42, 0.26), Pt(0.22, 0.2)], closed: true), c.mix(gold, 0.25), center: Pt(0.45, -0.18), radius: 0.7)
        dots(b, [Pt(0.34, 0.02), Pt(0.46, 0.1), Pt(0.5, -0.08), Pt(0.36, -0.14)], 0.026, red)
        // paddles by its face
        glass(b, petal(Pt(0.68, 0.02), 0.1 + sway, 0.42, 0.2), red, center: Pt(0.8, 0), radius: 0.45, rim: 0.02)
        // clubs, folded. Now and then, faster than you can see, one isn't
        let beat = (t * 0.35).truncatingRemainder(dividingBy: 1)
        let jab = beat > 0.9 ? sin((beat - 0.9) * 10 * .pi) : 0
        for i in 0..<2 {
            let far = i == 0, o = far ? Pt(-0.13, 0.03) : .zero, reach = far ? 0 : jab
            let elbow = o + Pt(0.86 + 0.14 * reach, 0.42 - 0.12 * reach), fist = o + Pt(0.62 + 0.66 * reach, 0.5 - 0.2 * reach)
            b.stroke(.smooth([o + Pt(0.5, 0.14), o + Pt(0.68, 0.34), elbow]), far ? gold.darker(0.35) : gold, 0.1)
            b.stroke(CabinRooms.lines([(elbow, fist)]), far ? gold.darker(0.35) : gold, 0.07)
            glass(b, .ellipse(fist, 0.13, 0.1), far ? red.darker(0.35) : red, center: fist - Pt(0.03, 0.05), radius: 0.2, rim: 0.02)
        }
        // eyes on stalks, each looking where it likes
        b.stroke(CabinRooms.lines([(Pt(0.56, -0.2), Pt(0.54, -0.42)), (Pt(0.72, -0.12), Pt(0.84, -0.34))]), c.lighter(0.2), 0.07)
        for (i, p) in [Pt(0.53, -0.5), Pt(0.88, -0.41)].enumerated() {
            let e = b.at(p, angle: 0.35 * sin(t * 1.3 + Double(i) * 2))
            e.fill(.ellipse(.zero, 0.11, 0.14), .linear([Stop(RGBA("#FFD9F2"), 0), Stop(RGBA("#D58BFF"), 1)], from: Pt(0, -0.14), to: Pt(0, 0.14)))
            e.fill(CabinRooms.all([.ellipse(Pt(0.02, 0), 0.085, 0.03), .circle(Pt(0.04, 0), 0.05)]), ink)
        }
    }

    static func horseshoeCrab(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(0.32, 0), angle: 0.05 * sin(t * 0.7))
        // tail spike
        let wag = 0.12 * sin(t * 0.9)
        let spike: [Pt] = [Pt(-0.5, 0), Pt(-0.85, wag * 0.4), Pt(-1.3, wag), Pt(-1.72, wag * 2)]
        glass(b, .ribbon(spike, width: { 0.13 * (1 - $0) + 0.01 }), c.lighter(0.1), center: Pt(-0.6, 0), radius: 1.4)
        // feet peeping out from under
        var feet: [Outline] = []
        for i in 0..<4 {
            let a = 1.35 + Double(i) * 0.3 + 0.08 * sin(t * 3 - Double(i)), p = Pt.polar(a, 0.89)
            feet.append(CabinRooms.lines([(Pt.polar(a, 0.6), p), (Pt(p.x * 1, -p.y) * 0.6, Pt(p.x, -p.y))]))
        }
        b.stroke(CabinRooms.all(feet), c.lighter(0.1).alpha(0.8), 0.045)
        // the back half, with its row of spines
        let teeth = (0..<5).flatMap { i -> [(Pt, Pt)] in
            let q = Double(i) / 4, p = Pt(-0.12 - 0.42 * q, 0.5 - 0.3 * q), tip = p + Pt(-0.16, 0.1)
            return [(p, tip), (Pt(p.x, -p.y), Pt(tip.x, -tip.y))]
        }
        b.stroke(CabinRooms.lines(teeth), c.lighter(0.35), 0.035)
        glass(b, both([Pt(0.15, 0), Pt(0.1, -0.5), Pt(-0.14, -0.52), Pt(-0.4, -0.36), Pt(-0.62, -0.16), Pt(-0.56, 0)]), c.darker(0.1), center: Pt(-0.2, -0.15), radius: 0.8)
        // the horseshoe
        let shoe: [Pt] = [Pt(0.86, 0), Pt(0.8, -0.36), Pt(0.58, -0.68), Pt(0.24, -0.84), Pt(-0.12, -0.8), Pt(-0.44, -0.6), Pt(-0.18, -0.52), Pt(0.02, -0.36), Pt(0.06, 0)]
        glass(b, both(shoe), c, center: Pt(0.4, -0.25), radius: 1.1)
        let rim: [Pt] = [Pt(-0.22, -0.64), Pt(0.2, -0.72), Pt(0.5, -0.58), Pt(0.7, -0.3), Pt(0.75, 0)]
        b.stroke(.smooth(rim + rim.dropLast().reversed().map { Pt($0.x, -$0.y) }), c.lighter(0.55).alpha(0.5), 0.022)
        // ridges
        let ridge: [Pt] = [Pt(0.02, -0.38), Pt(0.3, -0.42), Pt(0.52, -0.26), Pt(0.58, -0.08)]
        b.stroke(CabinRooms.all([.smooth(ridge), .smooth(ridge.map { Pt($0.x, -$0.y) }), CabinRooms.lines([(Pt(0.1, 0), Pt(0.5, 0)), (Pt(-0.48, 0), Pt(-0.06, 0))])]), c.darker(0.6).alpha(0.85), 0.035)
        dots(b, [Pt(-0.12, -0.24), Pt(-0.27, -0.2), Pt(-0.41, -0.14), Pt(-0.12, 0.24), Pt(-0.27, 0.2), Pt(-0.41, 0.14), Pt(0.2, 0), Pt(0.36, 0)], 0.024, c, 0.6 + 0.4 * sin(t * 2))
        for s in [-1.0, 1.0] { eye(b, Pt(0.32, 0.43 * s), 0.07) }
    }

    /// Heart-shaped and round, seen from above.
    static func oliveRidley(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(-0.04, 0), angle: 0.05 * sin(t * 0.7))
        let row = 0.3 * sin(t * 1.5), skin = c.mix(RGBA("#D9CFA0"), 0.45)
        for s in [-1.0, 1.0] {
            let f = b.at(.zero, squash: 1), a = Pt(0.42, 0.4 * s)
            let arm: [Pt] = [a, Pt(0.6 + row * 0.2, 0.74 * s), Pt(0.42 + row * 0.6, 1.08 * s), Pt(0.02 + row, 1.26 * s)]
            glass(f, .ribbon(arm, width: { 0.12 + 0.24 * sin(min(1, $0 * 1.15) * .pi) * (1 - $0 * 0.3) }), skin, center: a, radius: 1.1)
            glass(f, petal(Pt(-0.52, 0.36 * s), s * (2.5 - row * 0.6), 0.42, 0.24), skin, center: Pt(-0.5, 0.3 * s), radius: 0.7)
        }
        glass(b, petal(Pt(-0.7, 0), .pi, 0.24, 0.1), skin, rim: 0.015)
        // head
        glass(b, both([Pt(1.16, 0), Pt(1.08, -0.15), Pt(0.88, -0.2), Pt(0.6, -0.14), Pt(0.5, 0)]), skin, center: Pt(0.85, -0.08), radius: 0.5)
        for s in [-1.0, 1.0] { eye(b, Pt(0.94, 0.14 * s), 0.07) }
        // the heart
        let shell: [Pt] = [Pt(0.55, 0), Pt(0.62, -0.26), Pt(0.5, -0.55), Pt(0.18, -0.74), Pt(-0.2, -0.7), Pt(-0.55, -0.42), Pt(-0.84, 0)]
        glass(b, both(shell), c, center: Pt(0.1, -0.25), radius: 1.05, rim: 0.045)
        b.stroke(both(shell.map { $0 * 0.86 }), c.lighter(0.55).alpha(0.55), 0.02)
        // plates: a row down the middle and more ribs than any other turtle
        let mid: [Pt] = [Pt(0.47, -0.1), Pt(0.34, -0.19), Pt(0.21, -0.13), Pt(0.08, -0.2), Pt(-0.06, -0.13), Pt(-0.19, -0.18), Pt(-0.33, -0.11), Pt(-0.46, -0.13), Pt(-0.6, -0.04)]
        var seams: [(Pt, Pt)] = []
        for s in [-1.0, 1.0] {
            for i in 0..<8 { seams.append((Pt(mid[i].x, mid[i].y * s), Pt(mid[i + 1].x, mid[i + 1].y * s))) }
            for (i, out) in [(1, Pt(0.42, -0.47)), (3, Pt(0.1, -0.63)), (5, Pt(-0.23, -0.57)), (7, Pt(-0.5, -0.33))] { seams.append((Pt(mid[i].x, mid[i].y * s), Pt(out.x, out.y * s))) }
        }
        for i in [0, 2, 4, 6] { seams.append((mid[i], Pt(mid[i].x, -mid[i].y))) }
        b.stroke(CabinRooms.lines(seams), c.darker(0.75).alpha(0.9), 0.035)
        let lamps: [Pt] = [Pt(0.27, 0), Pt(0.01, 0), Pt(-0.26, 0), Pt(0.24, -0.4), Pt(-0.07, -0.4), Pt(-0.36, -0.28), Pt(0.24, 0.4), Pt(-0.07, 0.4), Pt(-0.36, 0.28)]
        dots(b, lamps, 0.032, c, 0.6 + 0.4 * sin(t * 1.8))
    }

    /// Long and low, seen from the side, rowing.
    static func greenTurtle(_ b: Brush, _ c: RGBA, _ t: Double) {
        let row = sin(t * 1.5)
        let b = b.at(Pt(-0.12, -0.05 + 0.03 * row), angle: -0.1 + 0.04 * sin(t * 0.8))
        let skin = c.mix(RGBA("#E8F2C0"), 0.4), shell = c.mix(RGBA("#8A6A3A"), 0.25)
        // far flippers
        glass(b, .ribbon([Pt(0.5, 0.1), Pt(0.72, -0.22 - row * 0.2), Pt(0.66, -0.6 - row * 0.3), Pt(0.42, -0.95 - row * 0.3)], width: { 0.06 + 0.2 * sin(min(1, $0 * 1.1) * .pi) }), skin.darker(0.35), center: Pt(0.6, 0), radius: 1.1)
        glass(b, petal(Pt(-0.72, 0.12), 2.75 + row * 0.2, 0.5, 0.2), skin.darker(0.2))
        // neck and head
        glass(b, .smooth([Pt(0.6, -0.1), Pt(0.86, -0.18), Pt(1.06, -0.3), Pt(1.28, -0.28), Pt(1.42, -0.12), Pt(1.38, 0.0), Pt(1.16, 0.07), Pt(0.9, 0.16), Pt(0.6, 0.24)], closed: true), skin, center: Pt(1.1, -0.2), radius: 0.9)
        b.fill(CabinRooms.all([.ellipse(Pt(1.02, -0.1), 0.05, 0.04), .ellipse(Pt(1.12, -0.21), 0.04, 0.03), .ellipse(Pt(0.92, 0.0), 0.05, 0.045), .ellipse(Pt(1.06, 0.01), 0.04, 0.03)]), shell.darker(0.45).alpha(0.85))
        eye(b, Pt(1.23, -0.14), 0.08)
        b.stroke(.smooth([Pt(1.4, -0.03), Pt(1.29, 0.0), Pt(1.2, -0.02)]), ink.alpha(0.7), 0.025)
        // pale underside, then the long shell
        glass(b, .smooth([Pt(0.78, 0.12), Pt(0.5, 0.3), Pt(-0.2, 0.34), Pt(-0.8, 0.22), Pt(-1.0, 0.1)], closed: true), RGBA("#F4F0C4"), center: Pt(0, 0.2), radius: 1.4, solid: 0.8)
        let dome = Body(ribs: [(-1.18, 0.1, 0.16), (-0.9, -0.12, 0.23), (-0.5, -0.33, 0.25), (0, -0.44, 0.25), (0.42, -0.38, 0.23), (0.72, -0.18, 0.19), (0.86, 0.04, 0.12)])
        glass(b, dome.outline, shell, center: Pt(0.1, -0.35), radius: 1.3, rim: 0.045)
        // each plate has a sunburst
        var rays: [(Pt, Pt)] = [], seams: [Outline] = [.smooth(dome.along(-1.05, 0.78, 0.76, n: 11))]
        for x in [-0.62, -0.24, 0.16, 0.54] {
            let hub = dome.at(x - 0.02, 0.66)
            for k in -2...2 { let d = Double(k); rays.append((hub + Pt(d * 0.02, 0), dome.at(x + d * 0.068, 0.2 + abs(d) * 0.07))) }
        }
        for x in [-0.82, -0.43, -0.04, 0.35, 0.68] { seams.append(CabinRooms.lines([(dome.at(x, 0.08), dome.at(x, 0.75)), (dome.at(x + 0.1, 0.78), dome.at(x + 0.1, 0.96))])) }
        b.stroke(CabinRooms.lines(rays), RGBA("#F2E39A", 0.6), 0.024, glow: true)
        b.stroke(CabinRooms.all(seams), shell.darker(0.7).alpha(0.9), 0.034)
        // the near flipper does the work
        let arm: [Pt] = [Pt(0.55, 0.14), Pt(0.58 - row * 0.1, 0.46), Pt(0.34 - row * 0.25, 0.82 + row * 0.08), Pt(-0.08 - row * 0.4, 1.08 + row * 0.1)]
        let blade: (Double) -> Double = { 0.1 + 0.26 * sin(min(1, $0 * 1.12) * .pi) }
        glass(b, .ribbon(arm, width: blade), skin, center: Pt(0.55, 0.3), radius: 1.1)
        let scales: [Outline] = [0.3, 0.5, 0.7].map { q in
            let i = min(2, Int(q * 3)), k = q * 3 - Double(i), p = arm[i] + (arm[i + 1] - arm[i]) * k
            return .ellipse(p, 0.06, 0.05)
        }
        b.fill(CabinRooms.all(scales), shell.darker(0.45).alpha(0.75))
        glass(b, petal(Pt(-0.78, 0.2), 2.3 - row * 0.25, 0.46, 0.22), skin)
    }

    static func nautilus(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(-0.18, -0.08 + 0.03 * sin(t * 1.4)), angle: 0.07 * sin(t * 1.4))
        // the shell shrinks by the same share every turn, all the way in
        let first = 0.42, turnK = 0.172
        func edge(_ a: Double) -> Pt { .polar(a, 1.12 * exp(-turnK * (a - first))) }
        let full = 2 * Double.pi
        // arms
        let mouth = (edge(first) + edge(first + full)) * 0.5 + Pt(0.02, 0)
        var back: [Outline] = [], front: [Outline] = []
        for i in 0..<12 {
            let q = Double(i) / 11, a = -0.75 + 1.75 * q, long = 0.52 + 0.1 * sin(Double(i) * 2.1)
            let p = trail(6) { k in
                let bendy = a + 0.45 * k * (q - 0.35) + 0.28 * sin(t * 1.6 - k * 2.6 + Double(i)) * k
                return mouth + Pt(0.06, -0.04) + Pt.polar(bendy, 0.12 + long * k)
            }
            let arm = Outline.ribbon(p, width: { 0.13 * (1 - $0) + 0.05 })
            if i % 2 == 0 { back.append(arm) } else { front.append(arm) }
        }
        let skin = RGBA("#FFE3C4")
        b.fill(CabinRooms.all(back), skin.darker(0.35).mix(RGBA("#C8553A"), 0.3))
        glass(b, CabinRooms.all(front), skin, center: mouth, radius: 0.9, rim: 0.015)
        // head and hood
        glass(b, .smooth([edge(first + full) + Pt(-0.1, -0.12), Pt(0.72, -0.18), Pt(0.96, 0.08), Pt(0.98, 0.36), edge(first) + Pt(-0.06, -0.04), Pt(0.5, 0.36)], closed: true), c.mix(RGBA("#C8553A"), 0.4), center: Pt(0.7, 0), radius: 0.7)
        // shell
        let curl = trail(26) { edge(first + $0 * full) }
        glass(b, .smooth(curl + [Pt(0.44, 0.24)], closed: true), RGBA("#FFF1DE"), center: Pt(0.1, 0.2), radius: 1.35, rim: 0.045)
        // tiger stripes on the back of it
        var stripes: [Outline] = []
        for i in 0..<9 {
            let a = first + 1.75 + Double(i) * 0.5, w = 0.13
            let inner = edge(a + 0.35 + full), outer = edge(a)
            let l = edge(a - w), r = edge(a + w), m = (inner + outer) * 0.5
            let way = Pt.polar(a + .pi / 2, 0.05)
            stripes.append(.smooth([l, outer, r, m + way * 1.5, inner * 1.15, m - way * 0.4], closed: true))
        }
        b.fill(CabinRooms.all(stripes), .radial([Stop(RGBA("#8E2F1C"), 0), Stop(RGBA("#D9582F"), 1)], center: .zero, radius: 0.9))
        // the spiral going in, one wall for each room
        let inward = trail(30) { edge(first + full + $0 * full * 1.35) }
        b.stroke(.smooth(inward), RGBA("#7A3320", 0.9), 0.04)
        dots(b, (0..<6).map { edge(first + 0.5 + Double($0) * 0.22) * 0.8 }, 0.024, c, 0.6 + 0.4 * sin(t * 2))
        eye(b, Pt(0.72, 0.12), 0.12)
    }
}
