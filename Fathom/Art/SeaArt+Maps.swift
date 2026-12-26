import Foundation

/// Geography: hills drawn the way a map draws them, and a lighthouse, a globe, an arch or a volcano.
extension SeaArt {
    static func maps(_ b: Brush, _ p: Place) {
        let s = Shoal(b, p), chart = Chart(s: s)
        s.back(every: 640, far: 0.8, from: 500, up: 150, down: 60) { chart.mounts($0.at(.zero, strength: 0.55), $1) }
        s.mark { b, i in
            switch SeaStage.turn(i, 4) {
            case 0: chart.lighthouse(b)
            case 1: chart.globe(b)
            case 2: chart.arch(b)
            default: chart.volcano(b, i)
            }
        }
        s.lone { chart.flotsam($0, $1) }
    }

    private struct Chart {
        let s: Shoal
        let lava = RGBA("#FF6A3A"), paper = RGBA("#F3E3BC"), sea = RGBA("#59D6E8"), brass = RGBA("#D9A653")

        /// Hills far off, drawn the way a map draws them: ring inside ring.
        func mounts(_ b: Brush, _ i: Int) {
            var rings: [Outline] = [], bold: [Outline] = [], hills: [Outline] = []
            for j in 0..<3 {
                let r = SeaArt.any(i * 3 + j, 11), x = 40 + Double(j) * 156 + (r - 0.5) * 40, h = 84 + r * 56 - (j == 1 ? 40 : 0), w = 84 + r * 26
                func ridge(_ k: Double) -> [Pt] {
                    let y = -h * k, half = w * pow(1 - k, 0.72)
                    return [Pt(x - half, y + 3), Pt(x - half * 0.5, y + 12 * (1 - k) + 3), Pt(x + half * 0.4, y + 15 * (1 - k) + 3), Pt(x + half, y - 2), Pt(x + half * 0.5, y - 9 * (1 - k)), Pt(x - half * 0.4, y - 7 * (1 - k))]
                }
                hills.append(.smooth([Pt(x - w, 6), Pt(x - w * 0.5, -h * 0.5), Pt(x - w * 0.12, -h), Pt(x + w * 0.16, -h * 0.96), Pt(x + w * 0.5, -h * 0.52), Pt(x + w, 6), Pt(x, 26)], closed: true))
                for n in 0..<7 { if n % 3 == 0 { bold.append(.smooth(ridge(Double(n) / 7.4), closed: true)) } else { rings.append(.smooth(ridge(Double(n) / 7.4), closed: true)) } }
            }
            b.fill(Shoal.all(hills), .linear([Stop(s.ink.lighter(0.1).alpha(0.24), 0), Stop(s.ink.darker(0.6).alpha(0.12), 1)], from: Pt(0, -130), to: Pt(0, 20)))
            b.stroke(Shoal.all(rings), s.ink.lighter(0.4).alpha(0.2), 0.9)
            b.stroke(Shoal.all(bold), s.ink.lighter(0.5).alpha(0.34), 1.5)
        }

        func volcano(_ b: Brush, _ i: Int) {
            let c = s.solid(RGBA("#4B4048"), 0.25), beat = 0.85 + 0.15 * s.wave(1.3, Double(i)), top = Pt(66, -120)
            for (off, w) in [(-7.0, 20.0), (8.0, 15.0)] {
                let plume: [Pt] = (0...7).map { (j: Int) -> Pt in let k = Double(j) / 7; return top + Pt(off + sin(s.t * 0.4 - k * 4.4 + off) * 12 * k * s.swing + k * 12, -k * 136) }
                b.fill(.ribbon(plume) { w * (0.6 + 2 * $0) }, .linear([Stop(lava.alpha(0.6), 0), Stop(RGBA("#8C7F88", 0.4), 0.3), Stop(RGBA("#8C7F88", 0), 1)], from: top, to: top + Pt(0, -134)))
            }
            b.light(top, 96, s.shine(lava, 0.6 * beat))
            let cone = Outline.smooth([Pt(-60, 96), Pt(0, 6), Pt(32, -62), Pt(47, -112), Pt(52, -120), Pt(80, -120), Pt(86, -110), Pt(104, -56), Pt(140, 14), Pt(186, 96), Pt(120, 140), Pt(0, 140)], closed: true)
            b.fill(cone, .linear([Stop(c.lighter(0.16), 0), Stop(c.darker(0.1), 0.5), Stop(c.darker(0.4).alpha(0), 1)], from: top, to: Pt(66, 132)))
            b.fill(.smooth([Pt(52, -120), Pt(47, -112), Pt(32, -62), Pt(0, 6), Pt(-60, 96), Pt(20, 130), Pt(44, 20), Pt(58, -60)], closed: true), .linear([Stop(RGBA(0, 0, 0, 0.42), 0), Stop(RGBA(0, 0, 0, 0), 1)], from: top, to: Pt(40, 120)))
            b.stroke(Shoal.all((0..<5).map { j in let f = Double(j) / 4 - 0.5; return .smooth([Pt(66 + f * 26, -112), Pt(66 + f * 74, -46), Pt(66 + f * 130 + 4, 20), Pt(66 + f * 196, 96)]) }), c.darker(0.55).alpha(0.7), 3)
            let runs = Shoal.all([.smooth([Pt(60, -117), Pt(56, -84), Pt(66, -52), Pt(54, -18), Pt(62, 22), Pt(46, 60)]), .smooth([Pt(74, -117), Pt(84, -80), Pt(80, -50), Pt(98, -14), Pt(102, 30)]), .smooth([Pt(66, -52), Pt(76, -20), Pt(74, 6)])])
            b.stroke(runs, lava.alpha(0.42 * beat), 12, glow: true)
            b.stroke(runs, lava, 5)
            b.stroke(runs, RGBA("#FFE08A", 0.95), 1.9)
            b.fill(.ellipse(Pt(66, -119), 15, 4.4), RGBA("#FFD27A"))
            b.fill(s.bubbles(9, x: 66, wide: 54, from: -118, to: -196, speed: 0.2, size: 2.8, salt: 14), lava.lighter(0.4), glow: true)
        }

        /// A schoolroom globe, sunk but still turning.
        func globe(_ b: Brush) {
            s.ledge(b, 122, RGBA("#8A6A50"))
            let o = Pt(58, -84), r = 44.0, metal = s.solid(brass, 0.1)
            b.fill(.smooth([Pt(34, 0), Pt(40, -9), Pt(54, -14), Pt(54, -32), Pt(62, -32), Pt(62, -14), Pt(76, -9), Pt(82, 0)], closed: true), CabinRooms.across(metal, 34, 48))
            b.light(o, 92, s.shine(sea, 0.4))
            b.fill(.circle(o, r), .radial([Stop(sea.lighter(0.55), 0), Stop(sea.darker(0.25), 0.5), Stop(sea.darker(0.8), 1)], center: o + Pt(14, -18), radius: r * 1.5))
            // The land goes round: each lump slides across and narrows at the rim.
            var land: [Outline] = []
            for (n, q) in [Pt(0.08, -0.38), Pt(0.24, 0.3), Pt(0.46, -0.1), Pt(0.6, 0.46), Pt(0.72, -0.5), Pt(0.88, 0.12)].enumerated() {
                let a = (Shoal.part(q.x + s.t * 0.016) - 0.5) * 2 * .pi
                guard abs(a) < 1.5 else { continue }
                let high = (1 - q.y * q.y).squareRoot(), at = o + Pt(sin(a) * r * 0.93 * high, q.y * r), w = 23 * cos(a), h = 17.0
                land.append(.smooth([Pt(-0.9, -0.5), Pt(-0.2, -1), Pt(0.7, -0.7), Pt(0.5, -0.1), Pt(1, 0.4), Pt(0.2, 1.1), Pt(-0.1, 0.3), Pt(-0.8, 0.2)].enumerated().map { at + Pt($0.element.x * w, $0.element.y * h * (n % 2 == 0 ? 1 : -1)) }, closed: true))
            }
            b.fill(Shoal.all(land), RGBA("#7FCB7A").mix(s.ink, 0.25))
            b.stroke(Shoal.all([.ellipse(o, r * 0.42, r), .ellipse(o, r * 0.8, r), .arc(o + Pt(0, -r * 1.1), r * 1.32, 0.92, .pi - 0.92), .arc(o + Pt(0, -r * 2.6), r * 2.62, 1.2, .pi - 1.2), .arc(o + Pt(0, -r * 1.6), r * 2.08, 1.18, .pi - 1.18)]), RGBA(1, 1, 1, 0.3), 1)
            let ring = b.at(o, angle: 0.41)
            ring.stroke(.arc(.zero, r + 7, -.pi / 2, .pi / 2), metal.lighter(0.3), 6)
            ring.stroke(.arc(.zero, r + 8.5, -.pi / 2 + 0.2, 0.9), RGBA(1, 1, 1, 0.65), 1.3)
            ring.fill(Shoal.all([.circle(Pt(0, -r - 6), 5.5), .circle(Pt(0, r + 6), 5.5)]), metal.lighter(0.5))
            b.stroke(.arc(o, r - 5, -1.2, -0.3), RGBA(1, 1, 1, 0.55), 2.4)
        }

        /// It went down with its lamp still lit, and the beam still sweeps.
        func lighthouse(_ b: Brush) {
            s.ledge(b, 104, RGBA("#8A6A50"))
            let lamp = Pt(48, -147), turn = 0.16 + s.wave(0.35, 0) * 0.24, far = lamp + .polar(turn, 250), across = Pt(-sin(turn), cos(turn)) * 46
            b.fill(.polygon([lamp + Pt(0, -4), far - across, far + across, lamp + Pt(0, 4)]), .linear([Stop(RGBA.lamp.lighter(0.4).alpha(0.4), 0), Stop(RGBA.lamp.alpha(0.12), 0.45), Stop(RGBA.lamp.alpha(0), 1)], from: lamp, to: far), glow: true)
            b.light(lamp, 64, s.shine(RGBA.lamp, 0.7))
            func at(_ y: Double) -> Double { 13 + (y + 132) * 0.085 }
            let white = s.solid(RGBA("#E9E2D2"), 0.1), red = s.solid(RGBA("#D8483E"), 0.15)
            b.fill(.polygon([Pt(48 - at(-132), -132), Pt(48 + at(-132), -132), Pt(48 + at(0), 0), Pt(48 - at(0), 0)]), CabinRooms.across(white, 24, 48))
            b.fill(Shoal.all([-110.0, -66, -22].map { y in .polygon([Pt(48 - at(y - 11), y - 11), Pt(48 + at(y - 11), y - 11), Pt(48 + at(y + 11), y + 11), Pt(48 - at(y + 11), y + 11)]) }), CabinRooms.across(red, 24, 48))
            b.fill(Shoal.all([.box(44, -92, 8, 12, 4), .box(47, -50, 8, 12, 4), .box(42, -20, 13, 20, 6)]), RGBA.lamp.lighter(0.25))
            b.fill(.box(38, -156, 20, 22, 2), RGBA("#FFF3CF"))
            b.stroke(Shoal.lines([(Pt(44, -156), Pt(44, -134)), (Pt(52, -156), Pt(52, -134)), (Pt(30, -141), Pt(66, -141))]), red.darker(0.5), 1.4)
            b.fill(.box(29, -135, 38, 5, 2), red.darker(0.3))
            b.fill(.smooth([Pt(34, -155), Pt(40, -166), Pt(48, -171), Pt(56, -166), Pt(62, -155)], closed: true), red)
            b.stroke(Outline([.move(Pt(48, -170)), .line(Pt(48, -178))]), white, 2)
        }

        /// An arch the water wore through, and the stack it left standing.
        func arch(_ b: Brush) {
            let c = s.solid(RGBA("#C49A6C"), 0.28)
            s.ledge(b, 128, RGBA("#8A6A50"))
            let shape = Outline.smooth([Pt(-12, 4), Pt(-12, -112), Pt(24, -124), Pt(62, -116), Pt(88, -88), Pt(93, -40), Pt(100, 4), Pt(68, 4), Pt(68, -34), Pt(60, -62), Pt(38, -74), Pt(18, -58), Pt(12, -28), Pt(14, 4)], closed: true)
            b.light(Pt(40, -28), 60, s.shine(sea, 0.42))
            b.fill(shape, .linear([Stop(c.darker(0.55), 0), Stop(c.darker(0.05), 0.55), Stop(c.lighter(0.4), 1)], from: Pt(-6, 0), to: Pt(98, -40)))
            b.fill(.smooth([Pt(102, 6), Pt(105, -26), Pt(103, -44), Pt(112, -52), Pt(122, -46), Pt(119, -24), Pt(127, 8)], closed: true), .linear([Stop(c.darker(0.4), 0), Stop(c.lighter(0.35), 1)], from: Pt(106, 0), to: Pt(128, 0)))
            b.stroke(Shoal.all([.smooth([Pt(-10, -96), Pt(26, -106), Pt(60, -99), Pt(80, -80)]), .smooth([Pt(-10, -78), Pt(10, -84)]), .smooth([Pt(70, -64), Pt(89, -58)]), .smooth([Pt(70, -40), Pt(92, -34)]), .smooth([Pt(70, -16), Pt(95, -12)]), .smooth([Pt(-10, -46), Pt(12, -44)]), .smooth([Pt(-10, -20), Pt(12, -18)])]), c.darker(0.6).alpha(0.75), 2.4)
            b.stroke(.smooth([Pt(-10, -112), Pt(24, -124), Pt(62, -116), Pt(88, -88), Pt(93, -40)]), paper.alpha(0.75), 1.5)
        }

        /// A map pin, a folded chart, a compass, or a message in a paper boat.
        func flotsam(_ b: Brush, _ i: Int) {
            let k = ((i % 4) + 4) % 4, q = b.at(.zero, angle: s.wave(0.45, Double(i)) * 0.24)
            switch k {
            case 0:
                let c = lava.mix(s.ink, 0.2)
                q.light(Pt(0, -8), 44, s.shine(c, 0.45))
                q.fill(.smooth([Pt(0, 28), Pt(-7, 12), Pt(-17, -3), Pt(-16, -19), Pt(0, -28), Pt(16, -19), Pt(17, -3), Pt(7, 12)], closed: true), .linear([Stop(c.darker(0.4), 0), Stop(c.lighter(0.35), 1)], from: Pt(-17, 0), to: Pt(17, -8)))
                q.fill(.circle(Pt(0, -10), 7), RGBA("#FFF6E0"))
                b.stroke(.ellipse(Pt(0, 30), 9 + 5 * (0.5 + 0.5 * s.wave(1.6, 0)), 3.4), c.lighter(0.4).alpha(0.7), 1.4)
            case 1:
                let folds: [Outline] = (0..<4).map { j in let x = -30 + Double(j) * 15, z = j % 2 == 0 ? 0.0 : 5.0; return .polygon([Pt(x, -18 + z), Pt(x + 15, -13 - z), Pt(x + 15, 21 - z), Pt(x, 16 + z)]) }
                q.fill(Shoal.all([folds[0], folds[2]]), paper.darker(0.12)); q.fill(Shoal.all([folds[1], folds[3]]), paper.darker(0.34))
                q.stroke(Shoal.all([.smooth([Pt(-27, -4), Pt(-14, -9), Pt(-6, 2), Pt(6, -3), Pt(12, 8), Pt(27, 2)]), .smooth([Pt(-27, 9), Pt(-12, 5), Pt(0, 14)])]), sea.darker(0.4), 1.6)
                q.stroke(Shoal.lines([(Pt(15, -7), Pt(22, 0)), (Pt(22, -7), Pt(15, 0))]), RGBA("#D83A3A"), 2.6)
            case 2:
                q.light(.zero, 40, s.shine(brass, 0.3))
                q.fill(.circle(.zero, 21), .linear([Stop(brass.darker(0.5), 0), Stop(brass.lighter(0.5), 1)], from: Pt(-15, 14), to: Pt(15, -15)))
                q.fill(.circle(.zero, 16.5), paper)
                q.stroke(Shoal.lines((0..<8).map { (n: Int) -> (Pt, Pt) in
                    let a: Double = Double(n) * .pi / 4
                    return (Pt.polar(a, 15), Pt.polar(a, n % 2 == 0 ? 10.5 : 12.5))
                }), RGBA("#5B4327"), 1.4)
                let n = q.at(.zero, angle: 0.6 + s.wave(1.1, 1) * 0.35)
                n.fill(.polygon([Pt(0, -13), Pt(3.4, 0), Pt(-3.4, 0)]), RGBA("#D83A3A")); n.fill(.polygon([Pt(0, 13), Pt(3.4, 0), Pt(-3.4, 0)]), RGBA("#33566E"))
            default:
                q.fill(.polygon([Pt(-6, 3), Pt(2, -25), Pt(12, 3)]), paper.darker(0.3))
                q.fill(.polygon([Pt(2, -25), Pt(12, 3), Pt(4, 3)]), paper)
                q.fill(.polygon([Pt(-30, 0), Pt(0, 6), Pt(-15, 17)]), paper.darker(0.4))
                q.fill(.polygon([Pt(30, 0), Pt(17, 17), Pt(-15, 17), Pt(0, 6)]), paper.darker(0.06))
            }
        }
    }
}
