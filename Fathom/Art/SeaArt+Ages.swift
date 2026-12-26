import Foundation

/// History: a city that went under with its lamps lit. Temples and aqueducts behind, and what's left of the statues in front.
extension SeaArt {
    static func ages(_ b: Brush, _ p: Place) {
        let s = Shoal(b, p), city = City(s: s)
        s.back(every: 410, far: 0.8, from: 330, up: 190, down: 60) { b, i in if i % 2 == 0 { city.temple(b, i) } else { city.aqueduct(b, i) } }
        for left in [true, false] {
            s.side(left: left, every: 960, far: 0.36, from: left ? 130 : 640, up: 150, down: 120) { b, _ in city.wreck(b) }
            s.side(left: left, every: 960, far: 0.36, from: left ? 640 : 180, up: 240, down: 90) { b, i in city.colonnade(b, i) }
        }
        s.adrift(every: 226, far: 0.15, from: 210, salt: 3, reach: 34) { city.relic($0, $1) }
        for left in [true, false] {
            s.side(left: left, every: 388, far: 0, from: left ? 300 : 490, up: 262, down: 90) { b, i in
                switch (((left ? i : i + 3) % 5) + 5) % 5 {
                case 0: city.head(b)
                case 1: city.column(b)
                case 2: city.doorway(b)
                case 3: city.ruin(b)
                default: city.lions(b)
                }
            }
        }
    }

    private struct City {
        let s: Shoal
        let gold = RGBA("#FFC46B"), clay = RGBA("#C8643C"), bronze = RGBA("#5FB59A")
        var marble: RGBA { s.solid(RGBA("#D9CFC4"), 0.26) }
        var shade: RGBA { s.solid(RGBA("#6B6270"), 0.3) }

        /// Across a rounded stone, lit from the middle of the screen.
        private func round(_ c: RGBA, _ x: Double, _ w: Double) -> Paint {
            .linear([Stop(c.darker(0.72), 0), Stop(c.darker(0.2), 0.45), Stop(c.lighter(0.4), 0.8), Stop(c.darker(0.12), 1)], from: Pt(x, 0), to: Pt(x + w, 0))
        }

        /// Three steps of cut stone, with a piece of the wall still hanging under them.
        private func steps(_ b: Brush, _ w: Double) {
            let c = shade
            b.fill(.polygon([Pt(-12, 30), Pt(w * 0.8, 30), Pt(w * 0.78, 44), Pt(w * 0.56, 44), Pt(w * 0.56, 60), Pt(w * 0.3, 60), Pt(w * 0.3, 76), Pt(-12, 82)]), .linear([Stop(c.darker(0.35), 0), Stop(c.darker(0.85), 1)], from: Pt(0, 30), to: Pt(0, 82)))
            b.stroke(Shoal.lines([(Pt(-12, 44), Pt(w * 0.56, 44)), (Pt(-12, 60), Pt(w * 0.3, 60)), (Pt(w * 0.22, 30), Pt(w * 0.22, 44)), (Pt(w * 0.58, 30), Pt(w * 0.58, 44)), (Pt(w * 0.4, 44), Pt(w * 0.4, 60)), (Pt(w * 0.12, 60), Pt(w * 0.12, 76))]), RGBA(0, 0, 0, 0.4), 1.4)
            b.fill(Shoal.all([.box(-12, 0, w + 4, 11, 1.5), .box(-12, 11, w + 12, 10, 1.5), .box(-12, 21, w + 20, 10, 1.5)]), .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.1), 0.6), Stop(c.lighter(0.42), 1)], from: Pt(0, 0), to: Pt(w + 6, 0)))
            b.stroke(Shoal.lines([(Pt(-12, 0.6), Pt(w - 9, 0.6)), (Pt(-12, 11.6), Pt(w - 1, 11.6)), (Pt(-12, 21.6), Pt(w + 7, 21.6))]), marble.lighter(0.4).alpha(0.7), 1.2)
            b.stroke(Shoal.lines([(Pt(w * 0.3, 1), Pt(w * 0.3, 11)), (Pt(w * 0.72, 1), Pt(w * 0.72, 11)), (Pt(w * 0.52, 12), Pt(w * 0.52, 21)), (Pt(w * 0.9, 12), Pt(w * 0.9, 21)), (Pt(w * 0.34, 22), Pt(w * 0.34, 31))]), RGBA(0, 0, 0, 0.35), 1.2)
        }

        /// A fluted shaft, wider at the foot.
        private func shaft(_ b: Brush, _ x: Double, _ w: Double, from y0: Double, to y1: Double, crown: [Pt]? = nil) {
            let top = crown ?? [Pt(x - w * 0.42, y1), Pt(x + w * 0.42, y1)]
            b.fill(.polygon([Pt(x - w / 2, y0)] + top + [Pt(x + w / 2, y0)]), round(marble, x - w / 2, w))
            let cut = [-0.36, -0.2, -0.02, 0.16, 0.31]
            let high = y1 + (crown == nil ? 4 : 15)
            b.stroke(Shoal.lines(cut.map { (Pt(x + $0 * w, y0 - 3), Pt(x + $0 * w * 0.85, high)) }), marble.darker(0.62).alpha(0.75), w * 0.065)
            b.stroke(Shoal.lines(cut.map { (Pt(x + ($0 + 0.06) * w, y0 - 3), Pt(x + ($0 + 0.06) * w * 0.85, high)) }), marble.lighter(0.6).alpha(0.5), 1)
        }

        /// Two scrolls and a slab.
        private func capital(_ b: Brush, _ x: Double, _ y: Double, _ w: Double) {
            b.fill(.box(x - w * 0.62, y - 12, w * 1.24, 10, 4), round(marble, x - w * 0.6, w * 1.2))
            let eyes = [Pt(x - w * 0.56, y - 1), Pt(x + w * 0.56, y - 1)], r = w * 0.2
            b.fill(Shoal.all(eyes.map { .circle($0, r) }), marble.lighter(0.15))
            func scroll(_ c: Pt, _ way: Double) -> Outline {
                .smooth((0...12).map { (j: Int) -> Pt in c + .polar(-.pi / 2 + way * Double(j) * 0.72, r * (1 - Double(j) * 0.07)) })
            }
            b.stroke(Shoal.all([scroll(eyes[0], -1), scroll(eyes[1], 1)]), marble.darker(0.6), 1.5)
            b.fill(.box(x - w * 0.7, y - 19, w * 1.4, 8, 1.5), round(marble.lighter(0.1), x - w * 0.7, w * 1.4))
        }

        func column(_ b: Brush) {
            steps(b, 104)
            let x = 46.0, w = 46.0
            shaft(b, x, w, from: -14, to: -204)
            b.fill(Shoal.all([.box(x - 31, -9, 62, 10, 2), .box(x - 27, -16, 54, 8, 4)]), round(marble, x - 31, 62))
            capital(b, x, -204, w)
            b.fill(Shoal.all([.polygon([Pt(-12, -256), Pt(70, -256), Pt(82, -247), Pt(96, -242), Pt(90, -224), Pt(-12, -224)])]), .linear([Stop(marble.darker(0.6), 0), Stop(marble.lighter(0.25), 1)], from: Pt(0, 0), to: Pt(94, 0)))
            // the old key pattern, running along the beam
            let key: [Outline] = (0..<5).map { j in let o = Double(j) * 16 - 4; return Outline([.move(Pt(o, -232)), .line(Pt(o, -248)), .line(Pt(o + 12, -248)), .line(Pt(o + 12, -238)), .line(Pt(o + 6, -238)), .line(Pt(o + 6, -242))]) }
            b.stroke(Shoal.all(key), marble.darker(0.6).alpha(0.8), 1.7)
            weed(b, [Pt(70, -224), Pt(86, -224), Pt(6, -224)])
            jar(b.at(Pt(88, 0), scale: 0.62))
        }

        /// Snapped off, with the rest of it lying about.
        func ruin(_ b: Brush) {
            steps(b, 122)
            shaft(b, 38, 50, from: -12, to: -104, crown: [Pt(16, -92), Pt(24, -118), Pt(31, -104), Pt(40, -126), Pt(48, -98), Pt(60, -108)])
            b.fill(Shoal.all([.box(5, -8, 66, 9, 2), .box(9, -14, 58, 7, 3.5)]), round(marble, 5, 66))
            b.stroke(Outline([.move(Pt(30, -80)), .line(Pt(38, -68)), .line(Pt(34, -56)), .line(Pt(44, -44))]), RGBA(0, 0, 0, 0.55), 1.8)
            let d = b.at(Pt(96, -19), angle: 0.25)
            d.fill(.box(-16, -19, 34, 38, 3), .linear([Stop(marble.lighter(0.3), 0), Stop(marble.darker(0.65), 1)], from: Pt(0, -19), to: Pt(0, 19)))
            d.stroke(Shoal.lines([-11.0, -4, 4, 11].map { (Pt(-14, $0), Pt(12, $0)) }), marble.darker(0.6).alpha(0.7), 2)
            d.fill(.ellipse(Pt(18, 0), 7, 19), marble.lighter(0.25)); d.stroke(.ellipse(Pt(18, 0), 3.6, 11), marble.darker(0.45), 1.3)
            fire(b.at(Pt(36, -122)))
            weed(b, [Pt(20, 31), Pt(66, 31), Pt(104, 31)])
        }

        /// A bowl of light that never went out.
        private func fire(_ b: Brush) {
            let f = 1 + 0.12 * s.wave(3.1, 2)
            b.light(Pt(0, -26), 84, s.shine(gold, 0.6))
            b.fill(.smooth([Pt(-10, -8), Pt(-13, -24), Pt(-4, -34), Pt(1, -56 * f), Pt(7, -34), Pt(13, -22), Pt(10, -8)], closed: true), .linear([Stop(RGBA("#FF8A3A", 0.2), 0), Stop(gold, 0.45), Stop(RGBA("#FFF6D8"), 1)], from: Pt(0, -56), to: Pt(0, -8)), glow: true)
            b.fill(.smooth([Pt(-22, -12), Pt(22, -12), Pt(13, 2), Pt(0, 6), Pt(-13, 2)], closed: true), .linear([Stop(bronze.darker(0.6), 0), Stop(bronze.lighter(0.3), 1)], from: Pt(-20, 0), to: Pt(20, -6)))
        }

        private func weed(_ b: Brush, _ at: [Pt]) {
            var blades: [Outline] = []
            for (i, foot) in at.enumerated() {
                let n = Double(i)
                let line: [Pt] = (0...4).map { (j: Int) -> Pt in
                    let k = Double(j), lean = sin(k * 1.1 + s.t * 0.7 + n * 2) * 1.6 * k * s.swing
                    return foot + Pt(lean, k * (8 + n * 2))
                }
                blades.append(.ribbon(line) { 5 * (1 - $0) + 1 })
            }
            b.fill(Shoal.all(blades), bronze.mix(s.ink, 0.3).darker(0.25))
        }

        /// A giant's face, looking out from the edge. The nose went first.
        func head(_ b: Brush) {
            steps(b, 108)
            b.light(Pt(92, -90), 80, s.shine(gold, 0.26))
            let c = marble
            let face: [Pt] = [Pt(62, 1), Pt(56, -24), Pt(63, -34), Pt(78, -36), Pt(83, -45), Pt(77, -53), Pt(82, -59), Pt(76, -63), Pt(81, -69), Pt(75, -76), Pt(80, -82), Pt(75, -92), Pt(77, -101), Pt(71, -108), Pt(79, -117), Pt(77, -138)]
            let back: [Pt] = [Pt(64, -158), Pt(30, -170), Pt(-12, -156), Pt(-16, -40), Pt(-12, 1)]
            b.fill(.smooth(face + back, closed: true), .linear([Stop(c.darker(0.68), 0), Stop(c.darker(0.16), 0.55), Stop(c.lighter(0.4), 1)], from: Pt(-8, -60), to: Pt(84, -96)))
            b.fill(.polygon([Pt(73, -78), Pt(81, -81), Pt(83, -87), Pt(78, -93), Pt(74, -104), Pt(70, -92)]), c.lighter(0.62))
            // cheek, jaw and the hollow of the eye
            b.fill(.smooth([Pt(74, -108), Pt(52, -112), Pt(44, -100), Pt(56, -92), Pt(72, -95)], closed: true), c.darker(0.55).alpha(0.75))
            b.fill(.smooth([Pt(71, -104), Pt(58, -106), Pt(51, -99), Pt(60, -95), Pt(70, -97)], closed: true), c.lighter(0.35))
            b.stroke(Shoal.all([.smooth([Pt(48, -99), Pt(58, -107), Pt(72, -104)]), .smooth([Pt(42, -112), Pt(56, -119), Pt(77, -114)]), .smooth([Pt(80, -62), Pt(70, -61), Pt(62, -65)]), .smooth([Pt(68, -72), Pt(62, -80), Pt(65, -88)]), .smooth([Pt(60, -34), Pt(40, -44), Pt(30, -66)])]), c.darker(0.7).alpha(0.8), 2)
            b.stroke(Outline([.move(Pt(66, -136)), .line(Pt(56, -126)), .line(Pt(60, -119)), .line(Pt(46, -104)), .line(Pt(48, -86)), .line(Pt(38, -76))]), RGBA(0, 0, 0, 0.6), 1.6)
            // hair in tight curls, under a gold band
            var curls: [Outline] = [], swirls: [Outline] = []
            for row in 0..<4 {
                for j in 0..<6 {
                    let a = -0.62 - Double(j) * 0.36 - Double(row % 2) * 0.16, r = 80.0 - Double(row) * 14, at = Pt(24, -92) + Pt(cos(a) * r * 0.72, sin(a) * r)
                    guard row < 2 || j > 1 else { continue }
                    curls.append(.circle(at, 9)); swirls.append(.arc(at, 4.4, Double(j), Double(j) + 4.4))
                }
            }
            b.fill(Shoal.all(curls), .linear([Stop(c.darker(0.72), 0), Stop(c.lighter(0.12), 1)], from: Pt(-6, -100), to: Pt(74, -150)))
            b.stroke(Shoal.all(swirls), c.lighter(0.45).alpha(0.6), 1.5)
            b.stroke(.smooth([Pt(80, -134), Pt(54, -138), Pt(20, -128), Pt(-12, -108)]), s.solid(gold, 0.1), 7)
            b.stroke(.smooth([Pt(79, -136), Pt(54, -140), Pt(20, -130)]), gold.lighter(0.6), 1.6)
            b.fill(.smooth([Pt(24, -104), Pt(34, -102), Pt(33, -88), Pt(26, -76), Pt(20, -86)], closed: true), c.lighter(0.1)); b.stroke(.smooth([Pt(24, -98), Pt(30, -97), Pt(28, -86), Pt(24, -82)]), c.darker(0.6), 1.8)
            weed(b, [Pt(80, -40), Pt(10, -60)])
        }

        /// An arch with the lights still on inside, and steps up to it.
        func doorway(_ b: Brush) {
            steps(b, 114)
            let c = shade.lighter(0.08), glow = 0.9 + 0.1 * s.wave(1.7, 1)
            b.fill(.polygon([Pt(-12, 0), Pt(-12, -178), Pt(20, -178), Pt(26, -190), Pt(44, -184), Pt(58, -194), Pt(66, -172), Pt(84, -168), Pt(90, -150), Pt(100, -146), Pt(100, 0)]), .linear([Stop(c.darker(0.55), 0), Stop(c.darker(0.1), 0.6), Stop(c.lighter(0.25), 1)], from: Pt(-6, 0), to: Pt(100, 0)))
            var seams: [(Pt, Pt)] = []
            for r in 1..<10 { let y = -Double(r) * 18; seams.append((Pt(-12, y), Pt(98, y))); for j in 0..<4 { let x = Double(j) * 30 + (r % 2 == 0 ? 0 : 15); seams.append((Pt(x, y), Pt(x, y + 18))) } }
            b.stroke(Shoal.lines(Array(seams.dropLast(4))), RGBA(0, 0, 0, 0.28), 1.3)
            let arch: [Pt] = (0...8).map { Pt(46, -92) + .polar(.pi + Double($0) * .pi / 8, 30) }
            b.light(Pt(50, -62), 104, s.shine(gold, 0.55 * glow))
            b.fill(.polygon([Pt(16, 0)] + arch + [Pt(76, 0)]), .radial([Stop(RGBA("#FFF7DC"), 0), Stop(gold, 0.45), Stop(RGBA("#A8481F"), 1)], center: Pt(46, -40), radius: 84))
            // somebody left a jar in the hall
            b.fill(Shoal.all([.box(18, -92, 7, 92, 1), .box(67, -92, 7, 92, 1), .smooth([Pt(40, 0), Pt(36, -14), Pt(43, -24), Pt(42, -30), Pt(50, -30), Pt(49, -24), Pt(56, -14), Pt(52, 0)], closed: true)]), RGBA("#5A2414", 0.75))
            let stones: [Outline] = (0..<9).map { j in let a = .pi + (Double(j) + 0.06) * .pi / 9, z = .pi + (Double(j) + 0.94) * .pi / 9, o = Pt(46, -92); return .polygon([o + .polar(a, 31), o + .polar(a, 45), o + .polar(z, 45), o + .polar(z, 31)]) }
            b.fill(Shoal.all(stones + [.box(6, -92, 11, 92, 1), .box(75, -92, 11, 92, 1)]), round(marble, 2, 90))
            b.fill(.polygon([Pt(18, 0), Pt(75, 0), Pt(128, 74), Pt(44, 74)]), .linear([Stop(gold.alpha(0.42 * glow), 0), Stop(gold.alpha(0), 1)], from: .zero, to: Pt(14, 72)), glow: true)
            weed(b, [Pt(8, -178), Pt(94, -146), Pt(80, -168)])
        }

        /// Ashoka's kind of pillar: lions back to back over a wheel and a lotus hung upside down.
        func lions(_ b: Brush) {
            steps(b, 104)
            let c = s.solid(RGBA("#D8B98C"), 0.2), x = 40.0
            b.fill(.polygon([Pt(18, 0), Pt(22, -84), Pt(58, -84), Pt(62, 0)]), round(c, 18, 44))
            b.light(Pt(x + 10, -140), 82, s.shine(gold, 0.3))
            b.fill(.smooth([Pt(24, -114), Pt(56, -114), Pt(66, -98), Pt(70, -82), Pt(58, -80), Pt(22, -80), Pt(10, -82), Pt(14, -98)], closed: true), round(c, 10, 60))
            b.stroke(Shoal.all([-22.0, -14, -5, 5, 14, 22].map { .smooth([Pt(x + $0 * 0.6, -112), Pt(x + $0 * 0.95, -98), Pt(x + $0 * 1.12, -83)]) }), c.darker(0.6).alpha(0.75), 1.6)
            b.fill(.box(4, -136, 72, 22, 2), round(c.lighter(0.06), 4, 72))
            b.stroke(Shoal.all([.circle(Pt(x + 6, -125), 8.5)]), c.darker(0.7), 2)
            b.stroke(Shoal.lines((0..<12).map { (n: Int) -> (Pt, Pt) in
                let hub = Pt(x + 6, -125), a: Double = Double(n) * .pi / 6 + s.t * 0.1
                return (hub, hub + Pt.polar(a, 8))
            }), c.darker(0.7), 1)
            for flip in [true, false] {
                let q = b.at(Pt(x, -136), flip: flip)
                q.fill(.smooth([Pt(-4, 0), Pt(-6, -44), Pt(10, -62), Pt(30, -46), Pt(33, -20), Pt(31, -7), Pt(41, -4), Pt(41, 0)], closed: true), .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.25), 1)], from: Pt(-4, 0), to: Pt(38, 0)))
                var mane: [Outline] = []
                for r in 0..<3 { for j in 0..<6 { let a = -2.5 + Double(j) * 0.78 + Double(r) * 0.3; mane.append(.ellipse(Pt(17, -58) + .polar(a, 21 - Double(r) * 6), 6.4, 6.4)) } }
                q.fill(Shoal.all(mane), c.darker(0.42))
                q.stroke(Shoal.all(mane), c.lighter(0.2).alpha(0.55), 0.9)
                q.fill(.smooth([Pt(12, -72), Pt(24, -76), Pt(35, -69), Pt(44, -65), Pt(46, -57), Pt(39, -54), Pt(43, -48), Pt(32, -44), Pt(20, -49), Pt(12, -58)], closed: true), .linear([Stop(c.darker(0.2), 0), Stop(c.lighter(0.5), 1)], from: Pt(12, -50), to: Pt(44, -70)))
                q.fill(Shoal.all([.circle(Pt(31, -65), 2.1), .ellipse(Pt(45, -61.5), 2.4, 2), .polygon([Pt(44, -54.5), Pt(34, -53), Pt(42, -50)])]), c.darker(0.85))
                q.stroke(Shoal.lines([(Pt(32, -6), Pt(40, -1)), (Pt(22, -36), Pt(24, -4)), (Pt(28, -38), Pt(29, -8))]), c.darker(0.6).alpha(0.7), 1.4)
            }
            weed(b, [Pt(12, -82), Pt(68, -82)])
            jar(b.at(Pt(86, 0), scale: 0.7))
        }

        /// Black figures on red clay.
        private func jar(_ b: Brush) {
            let c = s.solid(clay, 0.08)
            b.stroke(Shoal.all([.smooth([Pt(-6, -64), Pt(-20, -62), Pt(-17, -44)]), .smooth([Pt(6, -64), Pt(20, -62), Pt(17, -44)])]), c.darker(0.3), 4)
            b.fill(.smooth([Pt(-8, -70), Pt(-6, -56), Pt(-20, -42), Pt(-20, -24), Pt(-7, -4), Pt(-9, 1), Pt(9, 1), Pt(7, -4), Pt(20, -24), Pt(20, -42), Pt(6, -56), Pt(8, -70)], closed: true), round(c, -20, 40))
            b.fill(Shoal.all([.box(-20, -41, 40, 3, 1), .box(-19, -20, 38, 3, 1), .box(-9, -72, 18, 4, 2)]), RGBA("#2A1418", 0.85))
            b.stroke(Shoal.all([.smooth([Pt(-15, -26), Pt(-10, -34), Pt(-5, -26), Pt(0, -34), Pt(5, -26), Pt(10, -34), Pt(15, -26)])]), RGBA("#2A1418", 0.85), 2)
        }

        func colonnade(_ b: Brush, _ i: Int) {
            let q = b.at(.zero, strength: 0.62), c = shade.darker(0.15)
            var solid: [Outline] = [], cuts: [(Pt, Pt)] = []
            for (j, x) in [18.0, 60, 102].enumerated() {
                let h = j == 2 ? 118 + SeaArt.any(i, 7) * 40 : 190
                solid.append(.polygon([Pt(x - 12, 0), Pt(x - 10, -h), Pt(x + 10, -h - (j == 2 ? 14 : 0)), Pt(x + 12, 0)])); solid.append(.box(x - 16, -8, 32, 9, 2))
                if j < 2 { solid.append(.box(x - 16, -199, 32, 10, 2)) }
                for f in [-6.0, -1, 4, 8] { cuts.append((Pt(x + f, -10), Pt(x + f * 0.86, -h + 4))) }
            }
            solid.append(.polygon([Pt(-12, -199), Pt(78, -199), Pt(86, -214), Pt(78, -230), Pt(-12, -230)])); solid.append(.box(-12, 0, 140, 16, 2)); solid.append(.box(-12, 16, 120, 14, 2))
            q.light(Pt(40, -80), 100, s.shine(gold, 0.42))
            q.fill(Shoal.all(solid), .linear([Stop(c.lighter(0.2), 0), Stop(c.darker(0.4), 0.85), Stop(c.darker(0.7), 1)], from: Pt(0, -230), to: Pt(0, 30)))
            q.stroke(Shoal.lines(cuts), RGBA(0, 0, 0, 0.32), 1.8)
            q.stroke(Shoal.lines([(Pt(-12, -199), Pt(78, -199)), (Pt(-12, -230), Pt(78, -230)), (Pt(-12, 0), Pt(128, 0))]), marble.lighter(0.4).alpha(0.6), 1.2)
        }

        /// What's left of a galley: a keel, its ribs, and the curl of the stern.
        func wreck(_ b: Brush) {
            let q = b.at(.zero, angle: -0.12, strength: 0.75), c = s.solid(RGBA("#8A5A3C"), 0.25)
            q.light(Pt(50, -20), 90, s.shine(s.ink, 0.2))
            var near: [Outline] = [], far: [Outline] = []
            for j in 0..<8 {
                let x = -4 + Double(j) * 15, foot = 44 - pow(Double(j) / 7, 3) * 34, h = 92 - Double(j) * 3 - SeaArt.any(j, 41) * 38
                near.append(.smooth([Pt(x, foot), Pt(x + 13, foot - h * 0.35), Pt(x + 11, foot - h * 0.75), Pt(x + 3, foot - h)])); far.append(.smooth([Pt(x + 6, foot - 4), Pt(x + 1, foot - h * 0.4), Pt(x + 3, foot - h * 0.7), Pt(x + 8, foot - h * 0.86)]))
            }
            q.stroke(Shoal.all(far), c.darker(0.55), 4)
            q.stroke(Shoal.all(near), c, 5.4)
            q.stroke(Shoal.all(near), c.lighter(0.5).alpha(0.5), 1.3)
            let keel = Outline.smooth([Pt(-16, 48), Pt(50, 46), Pt(92, 32), Pt(116, -4), Pt(122, -56), Pt(110, -84), Pt(94, -82), Pt(96, -70)])
            q.stroke(keel, c.darker(0.2), 10); q.stroke(keel, c.lighter(0.45).alpha(0.7), 1.8)
            q.stroke(Shoal.all([.smooth([Pt(-16, 8), Pt(40, 8), Pt(108, -14)]), .smooth([Pt(-16, -18), Pt(30, -17), Pt(74, -24)])]), c.darker(0.1), 5)
        }

        /// A temple far away, somebody still at home.
        func temple(_ b: Brush, _ i: Int) {
            let c = s.ink.lighter(0.25)
            var stone: [Outline] = [.polygon([Pt(66, -112), Pt(196, -166), Pt(326, -112)]), .box(60, -110, 272, 12, 1), .box(52, 0, 288, 9, 1), .box(40, 9, 312, 9, 1), .box(28, 18, 336, 10, 1)], doors: [Outline] = []
            for j in 0..<8 { let x = 74 + Double(j) * 34.8; stone.append(.polygon([Pt(x - 7, 0), Pt(x - 6, -98), Pt(x + 6, -98), Pt(x + 7, 0)])); if j < 7, j != 3 { doors.append(.box(x + 12, -64, 11, 64, 5)) } }
            b.light(Pt(196, -40), 150, s.shine(gold, 0.1))
            b.fill(Shoal.all(doors), .linear([Stop(gold.alpha(0.16), 0), Stop(gold.alpha(0.5), 1)], from: Pt(0, -64), to: .zero))
            b.fill(Shoal.all(stone), .linear([Stop(c.alpha(0.26), 0), Stop(c.alpha(0.1), 1)], from: Pt(0, -160), to: Pt(0, 28)))
            b.stroke(Shoal.lines([(Pt(66, -112), Pt(196, -166)), (Pt(196, -166), Pt(326, -112)), (Pt(60, -98), Pt(332, -98)), (Pt(52, 0), Pt(340, 0)), (Pt(40, 9), Pt(352, 9)), (Pt(28, 18), Pt(364, 18))]), c.lighter(0.4).alpha(0.26), 1.2)
        }

        func aqueduct(_ b: Brush, _ i: Int) {
            let c = s.ink.lighter(0.25)
            var gaps: [Outline] = [], lamps: [Outline] = []
            func arch(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Outline { .smooth([Pt(x, y), Pt(x, y - h * 0.6), Pt(x + w * 0.15, y - h * 0.86), Pt(x + w / 2, y - h), Pt(x + w * 0.85, y - h * 0.86), Pt(x + w, y - h * 0.6), Pt(x + w, y)]) }
            for j in 0..<6 { gaps.append(arch(6 + Double(j) * 66, 40, 50, 96)); if SeaArt.any(i * 6 + j, 31) > 0.45 { lamps.append(arch(20 + Double(j) * 66, 40, 22, 46)) } }
            for j in 0..<12 where j != 8 { gaps.append(arch(5 + Double(j) * 33, -72, 23, 44)) }
            b.fill(Shoal.all(lamps), .linear([Stop(gold.alpha(0.14), 0), Stop(gold.alpha(0.42), 1)], from: Pt(0, -8), to: Pt(0, 40)))
            b.stroke(Shoal.all(gaps), c.lighter(0.3).alpha(0.24), 2.2)
            b.fill(Shoal.all([.polygon([Pt(-10, -138), Pt(250, -138), Pt(262, -128), Pt(280, -132), Pt(288, -138), Pt(403, -138), Pt(403, -124), Pt(-10, -124)]), .box(-10, -70, 413, 10, 1)]), c.alpha(0.24))
        }

        /// A jar, a mask, a coin, or a stone seal with a bull cut into it.
        func relic(_ b: Brush, _ i: Int) {
            let k = ((i % 4) + 4) % 4, f = Double(i), q = b.at(.zero, angle: s.wave(0.3, f) * 0.4 + (k == 0 ? 0.7 : 0))
            switch k {
            case 0: jar(q.at(Pt(0, 28), scale: 0.84))
            case 1:
                let c = s.solid(RGBA("#D9C09A"), 0.12)
                q.fill(.box(-25, -25, 50, 50, 5), .linear([Stop(c.darker(0.45), 0), Stop(c.lighter(0.4), 1)], from: Pt(-24, 24), to: Pt(24, -24)))
                q.stroke(.box(-21, -21, 42, 42, 3), c.darker(0.5).alpha(0.7), 1.2)
                let bull: [Pt] = [Pt(-16, -2), Pt(-4, -4), Pt(5, -7), Pt(8, -3), Pt(17, 2), Pt(15, 5), Pt(9, 4), Pt(6, 8), Pt(6, 17), Pt(3, 17), Pt(2, 9), Pt(-9, 9), Pt(-10, 17), Pt(-13, 17), Pt(-15, 7)]
                q.fill(.polygon(bull), c.darker(0.68))
                q.stroke(Shoal.all([.smooth([Pt(8, -3), Pt(13, -7), Pt(12, -11)]), .smooth([Pt(-16, -1), Pt(-19, 6), Pt(-18, 12)]), Shoal.lines([(Pt(-15, -17), Pt(-15, -10)), (Pt(-18, -14), Pt(-12, -14)), (Pt(-6, -17), Pt(-9, -10)), (Pt(-6, -17), Pt(-3, -10)), (Pt(3, -17), Pt(3, -10)), (Pt(6, -17), Pt(6, -10))])]), c.darker(0.68), 1.7)
            case 2:
                let c = s.solid(gold, 0.1)
                q.light(.zero, 42, s.shine(gold, 0.3))
                q.fill(.smooth([Pt(-20, -22), Pt(0, -28), Pt(20, -22), Pt(21, 0), Pt(12, 20), Pt(0, 28), Pt(-12, 20), Pt(-21, 0)], closed: true), .linear([Stop(c.darker(0.4), 0), Stop(c.lighter(0.5), 1)], from: Pt(-20, 0), to: Pt(20, -12)))
                q.fill(Shoal.all([.ellipse(Pt(-9, -6), 5, 3), .ellipse(Pt(9, -6), 5, 3), .smooth([Pt(-8, 10), Pt(0, 13), Pt(8, 10), Pt(4, 18), Pt(-4, 18)], closed: true)]), RGBA("#2A1418"))
                q.stroke(Shoal.all([.smooth([Pt(-15, -12), Pt(-8, -14), Pt(-2, -10), Pt(-2, 4), Pt(3, 4)]), .smooth([Pt(4, -11), Pt(9, -14), Pt(15, -12)]), .smooth([Pt(-16, -20), Pt(0, -24), Pt(16, -20)])]), c.darker(0.6), 1.8)
            default:
                let c = s.solid(gold, 0.15), wide = 0.35 + 0.65 * abs(cos(s.t * 0.4 + f))
                q.light(.zero, 34, s.shine(gold, 0.35))
                q.fill(.ellipse(Pt(2, 1), 17 * wide, 17), c.darker(0.55))
                q.fill(.ellipse(.zero, 17 * wide, 17), .linear([Stop(c.darker(0.2), 0), Stop(c.lighter(0.55), 1)], from: Pt(-14, 12), to: Pt(12, -14)))
                q.stroke(Shoal.all([.ellipse(.zero, 13 * wide, 13), .smooth([Pt(-6 * wide, 8), Pt(-4 * wide, -4), Pt(2 * wide, -9), Pt(5 * wide, -3), Pt(8 * wide, 0), Pt(4 * wide, 3), Pt(5 * wide, 8)])]), c.darker(0.6), 1.5)
            }
        }
    }
}
