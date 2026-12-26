import Foundation

/// Everyone with fins and gills.
extension NativeArt {
    /// Thin lines from the root of a fin to its edge.
    private static func rays(_ p: Pt, _ a0: Double, _ a1: Double, _ r0: Double, _ r1: Double, _ n: Int) -> Outline {
        CabinRooms.lines((0..<n).map { i in
            let a = a0 + (a1 - a0) * Double(i) / Double(n - 1)
            return (p + .polar(a, r0), p + .polar(a, r1))
        })
    }

    static func archerfish(_ b: Brush, _ c: RGBA, _ t: Double) {
        let wag = 0.12 * sin(t * 3.4)
        // spits at something above the water every few seconds
        let lip = Pt(0.98, -0.42), beat = (t * 0.32 + 0.35).truncatingRemainder(dividingBy: 1)
        if beat < 0.65 {
            var jet: [Outline] = []
            for i in 0..<9 {
                let q = beat * 2.6 - Double(i) * 0.075
                if q > 0, q < 1 { jet.append(.circle(lip + Pt(0.5 * q, -1.0 * q + 0.28 * q * q), 0.05 - 0.022 * q)) }
            }
            if !jet.isEmpty {
                b.fill(CabinRooms.all(jet), RGBA("#C8F2FF"))
                b.stroke(CabinRooms.all(jet), RGBA("#6FD8FF", 0.7), 0.05, glow: true)
            }
        }
        let b = b.at(Pt(-0.1, 0.06), angle: -0.3 + 0.03 * sin(t))
        // straight back, deep belly, pointed face
        let body = Body(ribs: [(-0.92, -0.12, 0.1), (-0.72, -0.19, 0.2), (-0.35, -0.38, 0.45), (0.05, -0.4, 0.54), (0.45, -0.3, 0.46), (0.8, -0.16, 0.26), (1.02, -0.06, 0.1), (1.1, 0.0, 0.04)],
                        bend: { x in x < -0.3 ? (x + 0.3) * wag * -0.4 : 0 })
        let tail = body.at(-0.92, 0.5)
        glass(b, .smooth([tail + Pt(0.1, -0.09), tail + Pt(-0.18, -0.28 + wag), tail + Pt(-0.46, -0.36 + wag), tail + Pt(-0.4, wag), tail + Pt(-0.46, 0.36 + wag), tail + Pt(-0.18, 0.28 + wag), tail + Pt(0.1, 0.09)], closed: true), RGBA("#F5E27A"), center: tail, radius: 0.7, solid: 0.75)
        // both fins sit right at the back
        glass(b, .smooth([body.at(0.05, 0.03), Pt(-0.14, -0.72), Pt(-0.4, -0.66), Pt(-0.72, -0.42), body.at(-0.72, 0.05)], closed: true), RGBA("#F5E27A"), center: Pt(-0.3, -0.4), radius: 0.7, solid: 0.7)
        glass(b, .smooth([body.at(-0.1, 0.96), Pt(-0.36, 0.74), Pt(-0.66, 0.56), body.at(-0.74, 0.9)], closed: true), RGBA("#F5E27A"), center: Pt(-0.3, 0.5), radius: 0.7, solid: 0.7)
        glass(b, body.outline, c.lighter(0.3), center: Pt(0.1, -0.15), radius: 1.5, solid: 1)
        // bold black bars from the back down
        let bars: [Outline] = [body.bar(-0.74, 0.12, 0.02, 0.8), body.bar(-0.42, 0.2, 0.02, 0.66, tip: 0.3), body.bar(-0.03, 0.22, 0.02, 0.6, tip: 0.3), body.bar(0.36, 0.2, 0.02, 0.56, tip: 0.3)]
        b.fill(CabinRooms.all(bars), RGBA("#10161A", 0.95))
        b.stroke(body.bar(0.68, 0.06, 0.05, 0.9, lean: 0.02, tip: 1), RGBA("#10161A", 0.65), 0.03)
        eye(b, body.at(0.68, 0.36), 0.125)
        glass(b, petal(Pt(0.3, 0.2), 2.5 + wag * 2, 0.36, 0.18), c.lighter(0.4), solid: 0.6)
        b.stroke(.smooth([Pt(1.08, 0.02), Pt(0.97, 0.1), Pt(0.86, 0.14)]), ink.alpha(0.75), 0.03)
        dots(b, body.along(-0.5, 0.5, 0.82, n: 6), 0.024, c, 0.6 + 0.4 * sin(t * 2.2))
    }

    static func torpedoRay(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(0.22, 0), angle: 0.05 * sin(t * 0.8))
        let wag = sin(t * 2.2) * 0.1, blue = RGBA("#BFF4FF")
        // short thick tail with a paddle
        let tail: [Pt] = [Pt(-0.4, 0), Pt(-0.8, wag * 0.3), Pt(-1.1, wag), Pt(-1.36, wag * 1.8)]
        glass(b, CabinRooms.all([petal(tail[3] + Pt(0.12, 0), .pi - 0.65, 0.34, 0.2), petal(tail[3] + Pt(0.12, 0), .pi + 0.65, 0.34, 0.2)]), c, center: tail[3], radius: 0.5)
        glass(b, both([Pt(-0.42, 0), Pt(-0.4, -0.3), Pt(-0.68, -0.42), Pt(-0.9, -0.24), Pt(-0.88, 0)]), c.darker(0.15), center: Pt(-0.6, 0), radius: 0.7)
        glass(b, .ribbon(tail, width: { 0.3 * (1 - $0) + 0.1 }), c, center: Pt(-0.7, 0), radius: 0.9)
        glass(b, CabinRooms.all([petal(tail[1] + Pt(0.06, 0), .pi, 0.24, 0.12), petal(tail[2] + Pt(0.06, 0), .pi, 0.18, 0.1)]), c.lighter(0.2), rim: 0.015)
        // the disc, breathing at the edges
        var disc: [Pt] = []
        for i in 0..<24 { let a = Double(i) / 24 * 2 * .pi; disc.append(Pt(cos(a) * 0.8, sin(a) * (0.86 + 0.03 * sin(t * 2.4 + cos(a) * 3)))) }
        glass(b, .smooth(disc, closed: true), c, center: Pt(0.15, -0.2), radius: 1.15, rim: 0.045)
        // batteries either side of its head
        let hum = 0.5 + 0.5 * sin(t * 5)
        for s in [-1.0, 1.0] {
            let cell = Outline.smooth([Pt(0.45, 0.32 * s), Pt(0.4, 0.56 * s), Pt(0.08, 0.66 * s), Pt(-0.24, 0.5 * s), Pt(-0.2, 0.34 * s), Pt(0.12, 0.36 * s)], closed: true)
            b.fill(cell, blue.alpha(0.22 + 0.25 * hum), glow: true)
            b.stroke(cell, blue.alpha(0.6), 0.02, glow: true)
        }
        // marbling
        b.fill(CabinRooms.all([Pt(-0.35, 0.1), Pt(-0.1, -0.12), Pt(-0.5, -0.18), Pt(0.05, 0.14), Pt(-0.28, -0.02), Pt(-0.46, 0.3), Pt(0.6, -0.14), Pt(0.62, 0.16)].enumerated().map { .ellipse($0.element, 0.05 + 0.015 * sin(Double($0.offset) * 2), 0.04) }), c.darker(0.6).alpha(0.6))
        // sparks jump off the rim, a new path several times a second
        let tick = (t * 7).rounded(.down)
        var arcs: [Outline] = []
        for i in 0..<5 {
            let q = Double(i), from = q * 1.256 + 0.6 + 0.5 * sin(tick * 1.7 + q * 2.1)
            var bolt: [Pt] = []
            for j in 0...5 {
                let k = Double(j) / 5, jag = 0.075 * sin(tick * 2.9 + q * 4.7 + Double(j) * 2.6)
                bolt.append(.polar(from + 0.62 * k, 0.86 + 0.2 * sin(k * .pi) + jag))
            }
            arcs.append(Outline([.move(bolt[0])] + bolt.dropFirst().map { .line($0) }))
        }
        let flash = 0.55 + 0.45 * sin(tick * 2.3)
        b.stroke(CabinRooms.all(arcs), RGBA("#4FC3FF", 0.45 * flash + 0.15), 0.1, glow: true)
        b.stroke(CabinRooms.all(arcs), RGBA("#F2FDFF", 0.5 + 0.5 * flash), 0.028, glow: true)
        for s in [-1.0, 1.0] { eye(b, Pt(0.42, 0.14 * s), 0.08) }
        b.stroke(.smooth([Pt(0.66, -0.08), Pt(0.7, 0), Pt(0.66, 0.08)]), ink.alpha(0.6), 0.025)
    }

    static func leafySeadragon(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(-0.08, 0.02 + 0.03 * sin(t * 1.1)), angle: 0.05 * sin(t * 0.8))
        let sway = 0.05 * sin(t * 1.2)
        let spine: [Pt] = [Pt(0.72, -0.62), Pt(0.5, -0.56), Pt(0.36, -0.32), Pt(0.26, -0.02), Pt(0.02, 0.2), Pt(-0.28, 0.16), Pt(-0.56, 0.02), Pt(-0.84, 0.04 + sway), Pt(-1.08, 0.24 + sway), Pt(-1.12, 0.52 + sway * 2), Pt(-0.92, 0.66 + sway * 2)]
        // leaves on stalks: where, which way, how big
        let sprigs: [(Pt, Double, Double)] = [(Pt(0.5, -0.66), -1.9, 0.5), (Pt(0.36, -0.36), 2.95, 0.42), (Pt(0.32, 0.0), 0.45, 0.52), (Pt(0.05, 0.08), -1.75, 0.66), (Pt(0.02, 0.3), 1.35, 0.6),
                                              (Pt(-0.32, 0.06), -1.85, 0.62), (Pt(-0.35, 0.24), 1.75, 0.56), (Pt(-0.66, -0.02), -1.95, 0.5), (Pt(-0.7, 0.1), 1.75, 0.42), (Pt(-1.06, 0.2), -2.5, 0.42), (Pt(0.72, -0.5), 1.3, 0.34)]
        var stalks: [Outline] = [], leaves: [Outline] = [], veins: [(Pt, Pt)] = []
        for (i, s) in sprigs.enumerated() {
            let a = s.1 + 0.16 * sin(t * 1.3 + Double(i) * 0.9), size = s.2
            let fork = s.0 + .polar(a, size * 0.5)
            stalks.append(.smooth([s.0, s.0 + .polar(a + 0.25, size * 0.25), fork]))
            for (k, long) in [(-0.95, 0.44), (-0.32, 0.62), (0.3, 0.66), (0.95, 0.42)] {
                leaves.append(petal(fork - .polar(a, size * 0.04), a + k, size * long, size * 0.25, belly: 0.6))
                veins.append((fork, fork + .polar(a + k, size * long * 0.7)))
            }
        }
        let leaf = c.mix(RGBA("#6FCB5A"), 0.45)
        b.stroke(CabinRooms.all(stalks), leaf.lighter(0.15), 0.05)
        glass(b, CabinRooms.all(leaves), leaf, center: .zero, radius: 1.5, rim: 0.016)
        b.stroke(CabinRooms.lines(veins), c.lighter(0.6).alpha(0.6), 0.014)
        // the only fins it swims with are clear, and hum
        b.fill(petal(Pt(-0.42, 0.02), -2.1 + 0.15 * sin(t * 9), 0.26, 0.22), RGBA("#FFFFE0", 0.35), glow: true)
        // long straw of a nose
        glass(b, .ribbon([Pt(0.66, -0.62), Pt(0.95, -0.52), Pt(1.24, -0.4), Pt(1.36, -0.36)], width: { $0 > 0.85 ? 0.13 : 0.15 - 0.05 * $0 }), c, center: Pt(0.8, -0.6), radius: 0.9)
        let wide: [Double] = [0.22, 0.24, 0.2, 0.26, 0.4, 0.36, 0.22, 0.15, 0.11, 0.08, 0.03]
        glass(b, .ribbon(spine, width: { q in let x = q * 10, i = min(9, Int(x)); return wide[i] + (wide[i + 1] - wide[i]) * (x - Double(i)) }), c, center: Pt(0.1, -0.2), radius: 1.5, solid: 1)
        glass(b, .ellipse(Pt(0.62, -0.61), 0.18, 0.15), c, center: Pt(0.6, -0.66), radius: 0.4)
        // bands round its body
        var bands: [Outline] = []
        for i in 2..<8 {
            let d = (spine[i + 1] - spine[i - 1]).unit, side = Pt(-d.y, d.x) * (wide[i] * 0.42)
            bands.append(.smooth([spine[i] - side, spine[i] + d * 0.03, spine[i] + side]))
        }
        b.stroke(CabinRooms.all(bands), RGBA("#C4663A", 0.8), 0.035)
        dots(b, [3, 4, 5, 6].map { (spine[$0] + spine[$0 + 1]) * 0.5 }, 0.026, c, 0.6 + 0.4 * sin(t * 2))
        eye(b, Pt(0.66, -0.63), 0.085)
    }

    static func whaleShark(_ b: Brush, _ c: RGBA, _ t: Double) {
        let wag = sin(t * 1.6)
        let b = b.at(Pt(0.1, 0), angle: 0.03 * sin(t * 0.8))
        let body = Body(ribs: [(-1.1, -0.07, 0.05), (-0.85, -0.13, 0.11), (-0.45, -0.28, 0.25), (0.0, -0.37, 0.36), (0.45, -0.36, 0.37), (0.85, -0.3, 0.3), (1.08, -0.24, 0.22), (1.18, -0.12, 0.1)],
                        bend: { x in let k = max(0, -0.1 - x); return k * k * 0.1 * wag })
        // tail stands upright, longer on top
        let r = body.at(-1.1, 0.5)
        glass(b, .smooth([r + Pt(0.14, -0.06), r + Pt(-0.12, -0.32), r + Pt(-0.4, -0.72), r + Pt(-0.32, -0.28), r + Pt(-0.18, 0.0), r + Pt(-0.27, 0.36), r + Pt(-0.02, 0.17), r + Pt(0.14, 0.05)], closed: true), c, center: r, radius: 0.8)
        glass(b, .smooth([body.at(0.0, 0.05), Pt(-0.2, -0.66), Pt(-0.36, -0.74), Pt(-0.36, -0.44), body.at(-0.42, 0.08)], closed: true), c)
        glass(b, .smooth([body.at(-0.62, 0.1), body.at(-0.76, 0) + Pt(-0.02, -0.17), body.at(-0.84, 0.1)], closed: true), c, rim: 0.02)
        glass(b, .smooth([body.at(-0.5, 0.95), body.at(-0.72, 1) + Pt(0, 0.17), body.at(-0.72, 0.9)], closed: true), c, rim: 0.02)
        glass(b, petal(Pt(0.62, 0.24), 1.5 - 0.1 * wag, 0.5, 0.24), c.darker(0.35))
        glass(b, body.outline, c)
        b.fill(body.patch(-0.8, 1.02, 0.78, 0.98), RGBA("#F0F8FF", 0.5))
        // ridges, and a grid of stars between them
        b.stroke(CabinRooms.all([0.2, 0.42].map { .smooth(body.along(-1.0, 0.55, $0)) }), c.lighter(0.55).alpha(0.55), 0.018)
        var big: [Pt] = [], small: [Pt] = []
        for i in 0..<11 {
            let x = -0.95 + Double(i) * 0.14
            for f in [0.1, 0.31, 0.54] { if x < 0.5 { big.append(body.at(x + (f == 0.31 ? 0.07 : 0), f)) } }
        }
        for i in 0..<16 { let q = Double(i); small.append(body.at(0.62 + 0.4 * (q * 0.618).truncatingRemainder(dividingBy: 1), 0.05 + 0.33 * (q * 0.383).truncatingRemainder(dividingBy: 1))) }
        b.fill(CabinRooms.all(big.map { .circle($0, 0.034) } + small.map { .circle($0, 0.021) }), RGBA("#F6FCFF", 0.95))
        b.fill(CabinRooms.all(big.map { .circle($0, 0.065) }), RGBA("#A8E0FF", 0.18 + 0.1 * sin(t * 2)), glow: true)
        // gills
        b.stroke(CabinRooms.all((0..<4).map { i in let x = 0.36 + Double(i) * 0.075; return .smooth([body.at(x, 0.5), body.at(x - 0.03, 0.62), body.at(x, 0.76)]) }), c.darker(0.75).alpha(0.9), 0.024)
        // a mouth as wide as its whole face
        let gape = 0.085 + 0.025 * sin(t * 1.1), m = Pt(1.09, 0.02)
        let mouth = Outline.smooth([m + Pt(0.1, -gape * 0.9), m + Pt(-0.1, -gape * 0.95), m + Pt(-0.34, -0.01), m + Pt(-0.12, gape * 1.15), m + Pt(0.08, gape)], closed: true)
        b.fill(mouth, ink)
        b.stroke(mouth, c.lighter(0.75), 0.035)
        eye(b, Pt(0.76, -0.09), 0.062)
        glass(b, petal(Pt(0.3, 0.24), 2.25 - 0.12 * wag, 0.7, 0.28), c)
    }

    static func coelacanth(_ b: Brush, _ c: RGBA, _ t: Double) {
        let b = b.at(Pt(0.08, 0), angle: 0.04 * sin(t * 0.8))
        let wag = sin(t * 1.8)
        let body = Body(ribs: [(-1.05, -0.16, 0.16), (-0.8, -0.25, 0.24), (-0.4, -0.39, 0.37), (0.05, -0.46, 0.42), (0.45, -0.42, 0.38), (0.78, -0.28, 0.3), (1.0, -0.1, 0.2), (1.06, 0.03, 0.12)],
                        bend: { x in let k = max(0, -0.2 - x); return k * k * 0.1 * wag })
        /// A fan of fin on a fleshy stalk, almost a leg.
        func limb(_ p: Pt, _ a: Double, _ size: Double, _ col: RGBA) {
            let f = b.at(p, scale: size, angle: a)
            let fan: [Pt] = [Pt(0.34, -0.12), Pt(0.62, -0.32), Pt(0.95, -0.24), Pt(1.06, 0), Pt(0.95, 0.24), Pt(0.62, 0.32), Pt(0.34, 0.12)]
            glass(f, .smooth(fan, closed: true), col.lighter(0.2), center: Pt(0.4, 0), radius: 0.9, solid: 0.65)
            f.stroke(rays(Pt(0.3, 0), -0.4, 0.4, 0.2, 0.62, 5), col.lighter(0.6).alpha(0.7), 0.03)
            glass(f, .smooth([Pt(-0.1, -0.15), Pt(0.3, -0.17), Pt(0.56, 0), Pt(0.3, 0.17), Pt(-0.1, 0.15)], closed: true), col, center: Pt(0.1, -0.05), radius: 0.7)
        }
        // three-lobed tail: big above, big below, and a little tuft between
        let r = body.at(-1.05, 0.5)
        glass(b, petal(r + Pt(0.05, 0), .pi + 0.15 * wag, 0.52, 0.17, belly: 0.75), c.lighter(0.25), center: r - Pt(0.3, 0), radius: 0.5)
        for s in [-1.0, 1.0] {
            let lobe: [Pt] = [r + Pt(0.24, 0.17 * s), r + Pt(0.02, 0.46 * s), r + Pt(-0.26, 0.5 * s), r + Pt(-0.36, 0.3 * s), r + Pt(-0.26, 0.09 * s), r + Pt(0, 0.04 * s)]
            glass(b, .smooth(lobe, closed: true), c, center: r, radius: 0.7, solid: 0.8)
        }
        b.stroke(CabinRooms.all([rays(r + Pt(0.1, -0.06), .pi + 0.35, .pi + 1.3, 0.1, 0.42, 5), rays(r + Pt(0.1, 0.06), .pi - 1.3, .pi - 0.35, 0.1, 0.42, 5)]), c.lighter(0.55).alpha(0.6), 0.018)
        // the sail, then the limbs, each paddling in turn
        let mast = body.at(0.12, 0.05)
        glass(b, .smooth([mast + Pt(0.16, 0.03), mast + Pt(0.1, -0.36), mast + Pt(-0.12, -0.42), mast + Pt(-0.36, -0.26), mast + Pt(-0.24, 0.04)], closed: true), c.lighter(0.1), center: mast, radius: 0.7, solid: 0.7)
        b.stroke(rays(mast + Pt(0, 0.06), -2.5, -1.35, 0.1, 0.4, 5), c.lighter(0.6).alpha(0.7), 0.022)
        limb(body.at(-0.5, 0.1), -2.1 + 0.2 * wag, 0.42, c)
        limb(body.at(-0.58, 0.9), 2.1 - 0.2 * wag, 0.42, c)
        limb(body.at(-0.06, 0.94), 1.95 + 0.25 * sin(t * 1.8 + 1.5), 0.5, c.darker(0.12))
        glass(b, body.outline, c, solid: 1)
        // scales and pale blotches
        var scales: [Outline] = []
        for i in 0..<6 { for f in [0.24, 0.44, 0.64] { let p = body.at(-0.82 + Double(i) * 0.19 + (f == 0.44 ? 0.09 : 0), f); scales.append(.arc(p, 0.075, -1.1, 1.1)) } }
        b.stroke(CabinRooms.all(scales), c.darker(0.65).alpha(0.7), 0.02)
        let blots: [(Double, Double, Double)] = [(-0.7, 0.35, 0.04), (-0.48, 0.62, 0.05), (-0.3, 0.2, 0.045), (-0.1, 0.5, 0.055), (0.12, 0.2, 0.04), (0.18, 0.74, 0.045), (-0.86, 0.6, 0.03), (0.62, 0.16, 0.03), (-0.2, 0.82, 0.035)]
        b.fill(CabinRooms.all(blots.map { .ellipse(body.at($0.0, $0.1), $0.2 * 1.2, $0.2) }), RGBA("#F2F6FF", 0.85))
        // gill cover, big jaw, pale green eye
        b.stroke(CabinRooms.all([.smooth([body.at(0.42, 0.14), body.at(0.32, 0.5), body.at(0.44, 0.86)]), .smooth([body.at(1.04, 0.72), body.at(0.86, 0.72), body.at(0.66, 0.8)])]), ink.alpha(0.75), 0.032)
        b.light(Pt(0.7, -0.08), 0.24, RGBA("#B8FFD0", 0.6))
        eye(b, Pt(0.7, -0.08), 0.1)
        limb(body.at(0.28, 0.72), 1.75 + 0.3 * sin(t * 1.8), 0.6, c)
    }
}
