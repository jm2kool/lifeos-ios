import Foundation

/// Everyone without a bone in their body.
extension NativeArt {
    static func blueRinged(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(0, -0.08 + 0.03 * sin(t * 1.3)))
        var arms: [[Pt]] = []
        for i in 0..<8 {
            let k = Double(i) - 3.5
            arms.append(trail(8) { q in
                let x = k * (0.13 + 0.25 * q) + 0.1 * sin(t * 1.5 - q * 3 + k) * q
                let lift = 0.34 * q * q * abs(k) / 3.5
                let curl = q > 0.7 ? (q - 0.7) * (k < 0 ? 0.7 : -0.7) : 0
                return Pt(x + curl, 0.2 + (0.98 - abs(k) * 0.06) * q - lift)
            })
        }
        let shape: (Double) -> Double = { 0.25 * (1 - $0) + 0.05 }
        glass(b, CabinRooms.all([0, 2, 5, 7].map { .ribbon(arms[$0], width: shape) }), c.darker(0.2), center: Pt(0, 0.2), radius: 1.4, rim: 0.018)
        glass(b, CabinRooms.all([1, 3, 4, 6].map { .ribbon(arms[$0], width: shape) }), c, center: Pt(0, 0.2), radius: 1.4, rim: 0.018)
        glass(b, .smooth([Pt(-0.42, 0.3), Pt(-0.5, 0.02), Pt(-0.58, -0.34), Pt(-0.46, -0.78), Pt(0, -1.02), Pt(0.46, -0.78), Pt(0.58, -0.34), Pt(0.5, 0.02), Pt(0.42, 0.3), Pt(0, 0.42)], closed: true), c, center: Pt(-0.1, -0.6), radius: 1.3)
        // the rings light up in waves when it means it
        let head: [(Pt, Double)] = [(Pt(-0.28, -0.6), 0.12), (Pt(0.08, -0.76), 0.12), (Pt(0.35, -0.5), 0.11), (Pt(0.02, -0.4), 0.13), (Pt(-0.4, -0.26), 0.08), (Pt(0.44, -0.22), 0.075)]
        var rings = head
        for i in 0..<8 { rings.append((arms[i][i % 2 == 0 ? 2 : 3], 0.07)); rings.append((arms[i][i % 2 == 0 ? 4 : 5], 0.045)) }
        let pulse = 0.5 + 0.5 * sin(t * 3)
        b.fill(CabinRooms.all(rings.map { .circle($0.0, $0.1 * 1.35) }), RGBA("#6B3A12", 0.6))
        for wave in 0..<2 {
            let part = rings.enumerated().filter { $0.offset % 2 == wave }.map(\.element), k = wave == 0 ? pulse : 1 - pulse
            b.stroke(CabinRooms.all(part.map { .circle($0.0, $0.1) }), RGBA("#1F7BFF", 0.35 + 0.5 * k), 0.09, glow: true)
            b.stroke(CabinRooms.all(part.map { .circle($0.0, $0.1) }), RGBA("#35B6FF").lighter(0.5 * k), 0.042)
        }
        for s in [-1.0, 1.0] { eye(b, Pt(s * 0.24, -0.04), 0.13) }
        b.stroke(.smooth([Pt(-0.08, 0.16), Pt(0, 0.2), Pt(0.08, 0.16)]), ink.alpha(0.6), 0.025)
    }

    static func cuttlefish(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(-0.08, 0), angle: 0.04 * sin(t * 0.9))
        let body = Body(ribs: [(-1.12, -0.04, 0.08), (-0.98, -0.22, 0.2), (-0.65, -0.4, 0.33), (-0.2, -0.46, 0.36), (0.15, -0.4, 0.3), (0.32, -0.26, 0.24)])
        // the skirt ripples from front to back
        var hem: [Pt] = []
        for i in 0...16 { let q = Double(i) / 16; let p = body.at(0.22 - q * 1.34, 0); hem.append(p + Pt(-0.06, -0.12 - 0.055 * sin(t * 4 + q * 20)) * min(1, q * 5)) }
        for i in 0...16 { let q = Double(i) / 16; let p = body.at(-1.12 + q * 1.34, 1); hem.append(p + Pt(-0.06, 0.13 + 0.055 * sin(t * 4 - q * 20)) * min(1, (1 - q) * 5)) }
        glass(b, .smooth(hem, closed: true), c.lighter(0.35), center: Pt(-0.4, 0), radius: 1.1, solid: 0.5)
        // arms held together in front, two of them raised
        var back: [Outline] = [], front: [Outline] = []
        for i in 0..<7 {
            let k = Double(i) - 3
            let p = trail(6) { q in
                let y = 0.03 + k * 0.05 + k * 0.05 * q + 0.24 * q * q + 0.05 * sin(t * 1.8 - q * 3 + k) * q
                return Pt(0.6 + (0.62 - abs(k) * 0.05) * q, i == 0 ? y - 0.75 * q * q : i == 1 ? y - 0.45 * q * q : y)
            }
            let arm = Outline.ribbon(p, width: { 0.13 * (1 - $0) + 0.03 })
            if i % 2 == 0 { front.append(arm) } else { back.append(arm) }
        }
        glass(b, CabinRooms.all(back), c.darker(0.25), center: Pt(0.6, 0), radius: 0.9, rim: 0.015)
        glass(b, CabinRooms.all(front), c, center: Pt(0.6, 0), radius: 0.9, rim: 0.015)
        glass(b, .smooth([Pt(0.22, -0.24), Pt(0.48, -0.3), Pt(0.74, -0.18), Pt(0.82, 0.06), Pt(0.68, 0.22), Pt(0.4, 0.27), Pt(0.2, 0.2)], closed: true), c, center: Pt(0.5, -0.15), radius: 0.8)
        glass(b, body.outline, c, center: Pt(-0.3, -0.35), radius: 1.2)
        // its skin is a screen
        let hues: [RGBA] = [RGBA("#FF6FB5"), RGBA("#6FE8FF"), RGBA("#FFD06B"), RGBA("#8B6BFF")]
        let run = t * 0.22
        for i in 0..<6 {
            let q = (Double(i) / 6 + run).truncatingRemainder(dividingBy: 1), n = Int((run + Double(i) / 6).rounded(.down)) * 6 - i
            let hue = hues[((n % 4) + 4) % 4], fade = min(1, min(q, 1 - q) * 6)
            b.fill(body.bar(0.2 - q * 1.18, 0.11, 0.04, 0.94, lean: -0.05 + 0.04 * sin(t + q * 6), tip: 0.7), hue.alpha(0.75 * fade))
        }
        dots(b, body.along(-0.9, 0.15, 0.08, n: 6), 0.022, c, 0.7)
        // that W-shaped pupil
        let e = Pt(0.52, -0.04)
        b.fill(.ellipse(e, 0.14, 0.13), RGBA("#FFF3D0"))
        b.stroke(.smooth([e + Pt(-0.09, -0.03), e + Pt(-0.055, 0.045), e + Pt(0, -0.005), e + Pt(0.055, 0.045), e + Pt(0.09, -0.03)]), ink, 0.045)
        b.fill(.circle(e + Pt(-0.05, -0.07), 0.024), .white)
    }

    static func blueDragon(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(-0.02, 0), angle: 0.05 * sin(t * 0.8))
        let spine = trail(10) { q in Pt(0.92 - q * 2.2, 0.07 * sin(t * 1.4 - q * 4.5) * (0.3 + q)) }
        // three pairs of fans, biggest at the front
        let fans: [(Int, Double, Int, Double)] = [(2, 0.66, 9, 0.3), (5, 0.5, 7, 0.2), (7, 0.32, 5, 0.12)]
        var fingers: [Outline] = [], stubs: [Outline] = []
        for (n, f) in fans.enumerated() {
            for s in [-1.0, 1.0] {
                let palm = spine[f.0] + Pt(0, s * (0.12 + f.3))
                stubs.append(petal(spine[f.0], s * .pi / 2, 0.2 + f.3, 0.26 - Double(n) * 0.05))
                for i in 0..<f.2 {
                    let q = Double(i) / Double(f.2 - 1), a = -0.45 + 2.5 * q + 0.09 * sin(t * 1.7 + Double(i) * 0.6 + Double(n))
                    fingers.append(petal(palm, s * a, f.1 * (0.68 + 0.32 * sin(q * .pi)), 0.1, belly: 0.45))
                }
            }
        }
        let deep = c.mix(RGBA("#1E4BFF"), 0.5)
        b.fill(CabinRooms.all(fingers), .radial([Stop(c.lighter(0.65), 0), Stop(c, 0.4), Stop(deep, 0.8), Stop(deep.lighter(0.3), 1)], center: Pt(0.1, 0), radius: 1.25))
        b.stroke(CabinRooms.all(fingers), c.lighter(0.55).alpha(0.55), 0.016, glow: true)
        glass(b, CabinRooms.all(stubs), c, center: Pt(0.1, 0), radius: 1, rim: 0.015)
        glass(b, .ribbon(spine, width: { q in q < 0.12 ? 0.3 : 0.4 * (1 - q) + 0.02 }), c.lighter(0.15), center: Pt(0.4, -0.1), radius: 1.7)
        // silver back with a dark blue line down each side
        let silver = spine.dropLast(2).map { $0 }
        b.stroke(.ribbon(silver, width: { 0.22 * (1 - $0 * 0.75) }), RGBA("#1A3FC4", 0.9), 0.04)
        b.fill(.ribbon(silver, width: { 0.17 * (1 - $0 * 0.75) }), RGBA("#EAF6FF", 0.8))
        // blunt little head with horns
        let head = spine[0]
        b.stroke(CabinRooms.lines([(head + Pt(0.02, -0.1), head + Pt(0.14, -0.23)), (head + Pt(0.02, 0.1), head + Pt(0.14, 0.23))]), c.lighter(0.4), 0.05)
        glass(b, .ellipse(head + Pt(0.02, 0), 0.17, 0.16), c.lighter(0.2), center: head, radius: 0.3)
        for s in [-1.0, 1.0] { eye(b, head + Pt(0.06, 0.075 * s), 0.055) }
        dots(b, [2, 3, 4, 5, 6].map { spine[$0] }, 0.024, c, 0.6 + 0.4 * sin(t * 2.2))
    }

    static func sunflowerStar(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(.zero, angle: 0.08 * sin(t * 0.3)), n = 20
        // one outline for all the arms, each tip wandering on its own
        func arm(_ i: Int) -> (angle: Double, long: Double) {
            let q = Double(i)
            return (q / Double(n) * 2 * .pi, 1.22 + 0.09 * sin(q * 2.7) + 0.03 * sin(t * 1.3 + q))
        }
        func lean(_ i: Int) -> Double { 0.09 * sin(t * 0.9 + Double(i) * 1.1) }
        var under: [Pt] = [], rim: [Pt] = [], mids: [Pt] = [], tips: [Pt] = [], lines: [Outline] = []
        for i in 0..<n {
            let a = arm(i), l = lean(i), half = Double.pi / Double(n)
            rim += [.polar(a.angle - half, 0.52), .polar(a.angle - half * 0.62 + l * 0.4, 0.82), .polar(a.angle - half * 0.3 + l, a.long * 0.96)]
            rim += [.polar(a.angle + half * 0.3 + l, a.long * 0.96), .polar(a.angle + half * 0.62 + l * 0.4, 0.82)]
            under += [.polar(a.angle, 0.6), .polar(a.angle + half * 0.7, 0.8), .polar(a.angle + half * 0.85 - l, a.long * 0.8), .polar(a.angle + half * 1.15 - l, a.long * 0.8), .polar(a.angle + half * 1.3, 0.8)]
            tips.append(.polar(a.angle + l, a.long * 0.9))
            mids += [.polar(a.angle + l * 0.3, 0.68), .polar(a.angle + l * 0.6, 0.88)]
            lines.append(.smooth([.polar(a.angle, 0.3), .polar(a.angle + l * 0.4, 0.74), .polar(a.angle + l, a.long * 0.88)]))
        }
        let plum = RGBA("#B04A9A")
        b.fill(.smooth(under, closed: true), plum.alpha(0.55))
        glass(b, .smooth(rim, closed: true), c, center: .zero, radius: 1.35)
        b.stroke(CabinRooms.all(lines), c.lighter(0.45).alpha(0.7), 0.035)
        dots(b, mids, 0.026, RGBA("#FFE0A0"), 0.75)
        dots(b, tips, 0.03, plum.lighter(0.3), 0.7 + 0.3 * sin(t * 2))
        // a soft bumpy middle
        b.fill(.circle(.zero, 0.5), .radial([Stop(c.lighter(0.35), 0), Stop(c.darker(0.1), 0.6), Stop(plum.alpha(0.5), 1)], center: Pt(-0.08, -0.1), radius: 0.52))
        var bumps: [Pt] = [.zero]
        for i in 0..<18 { let q = Double(i); bumps.append(.polar(q * 2.4, 0.1 * (q + 1).squareRoot())) }
        dots(b, bumps, 0.024, c, 0.5)
    }

    static func immortalJelly(_ b: Brush, _ c: RGBA, _ t: Double) {
        let pulse = sin(t * 1.8), w = 0.72 + 0.06 * pulse, h = 1.0 - 0.06 * pulse, b = b.at(Pt(0, 0.05), angle: 0.05 * sin(t * 0.7))
        // a fringe of fine threads, nearly a hundred when it's grown
        var threads: [Outline] = [], beads: [Pt] = []
        for i in 0..<22 {
            let k = (Double(i) - 10.5) / 10.5, long = 0.72 + 0.16 * sin(Double(i) * 2.3)
            let p = trail(6) { q in Pt(k * w * (0.96 + 0.5 * q * (1 - 0.35 * q)) + 0.07 * sin(t * 1.6 - q * 3.4 + Double(i)) * q, 0.24 + 0.07 * (1 - k * k) + long * q * (1 - 0.3 * k * k)) }
            threads.append(.smooth(p)); beads.append(p[0])
        }
        b.stroke(CabinRooms.all(threads), .linear([Stop(c.lighter(0.55), 0), Stop(c.lighter(0.3).alpha(0.25), 1)], from: Pt(0, 0.2), to: Pt(0, 1.15)), 0.024, glow: true)
        // clear thimble of a bell
        let half: [Pt] = [Pt(-w, 0.24), Pt(-w * 1.02, -0.16 * h), Pt(-w * 0.86, -0.62 * h), Pt(-w * 0.5, -0.92 * h)]
        let hem: [Pt] = [Pt(w * 0.55, 0.32), Pt(0, 0.36), Pt(-w * 0.55, 0.32)]
        let bell = Outline.smooth(half + [Pt(0, -1.02 * h)] + half.reversed().map { Pt(-$0.x, $0.y) } + hem, closed: true)
        b.fill(bell, .radial([Stop(RGBA("#E8F6FF", 0.42), 0), Stop(c.alpha(0.24), 0.55), Stop(c.lighter(0.3).alpha(0.4), 1)], center: Pt(-0.15, -0.5), radius: 1.15))
        b.stroke(bell, RGBA("#F4FBFF", 0.75), 0.035, glow: true)
        b.stroke(.smooth([Pt(-w * 0.8, -0.1), Pt(-w * 0.72, -0.5 * h), Pt(-w * 0.42, -0.8 * h)]), .white.alpha(0.6), 0.045)
        // the red stomach, a cross with round ends
        let red = RGBA("#FF3B3F"), m = Pt(0, -0.32 * h)
        b.light(m, 0.75, red.alpha(0.55 + 0.15 * pulse))
        let j = b.at(m, angle: 0.0, squash: 0.72)
        var lobes: [Outline] = [.circle(.zero, 0.17)]
        for i in 0..<4 { lobes.append(petal(.zero, 0.62 + Double(i) * .pi / 2, 0.47, 0.3, belly: 0.72)) }
        j.fill(CabinRooms.all(lobes), .radial([Stop(RGBA("#FFB37A"), 0), Stop(red, 0.45), Stop(RGBA("#D11E4A"), 1)], center: .zero, radius: 0.48))
        dots(j, (0..<4).map { .polar(0.62 + Double($0) * .pi / 2, 0.33) }, 0.04, RGBA("#FF9A7A"), 0.6)
        // red eyespots where each thread starts
        dots(b, beads, 0.026, RGBA("#FF6A5A"), 0.7 + 0.3 * sin(t * 2.4))
    }
}
