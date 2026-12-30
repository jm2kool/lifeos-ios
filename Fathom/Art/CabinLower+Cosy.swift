import Foundation

/// What makes the last deck somewhere to stay a while: wood to lean on, small lights, a rug and a few odds and ends.
extension CabinLower {
    /// Boards along the lower half of a wall.
    static func boards(_ b: Brush, _ r: ClosedRange<Double>, _ c: RGBA) {
        let x = r.lowerBound, w = r.upperBound - x
        b.fill(R.box(x, 492, w, 134, 0), R.down(c, 492, 134, light: 0.08, dark: 0.42))
        let at = stride(from: x + 18, to: x + w, by: 34)
        b.stroke(R.lines(at.map { (Pt($0, 502), Pt($0, 624)) }), RGBA.black.alpha(0.26), 1.7)
        b.stroke(R.lines(at.map { (Pt($0 + 1.6, 502), Pt($0 + 1.6, 624)) }), RGBA("#FFD9A0", 0.13), 1)
        b.fill(R.box(x, 482, w, 12, 0), R.down(c.lighter(0.2), 482, 12)); b.fill(R.box(x, 494, w, 5, 0), RGBA.black.alpha(0.24))
        b.fill(R.box(x, 626, w, 14, 0), R.down(c.darker(0.1), 626, 14, light: 0.2))
    }

    /// Small warm bulbs on a wire, from peg to peg.
    static func bulbs(_ b: Brush, _ pegs: [Pt], drop: Double, _ t: Double, calm: Bool) {
        let inks = ["#FFD48A", "#FFB07A", "#FFE6B0", "#FF9E8C"].map { RGBA($0) }, wire = RGBA("#1B1512")
        for (n, (a, z)) in zip(pegs, pegs.dropFirst()).enumerated() {
            func on(_ q: Double) -> Pt { a + (z - a) * q + Pt(0, 4 * drop * q * (1 - q)) }
            b.stroke(.smooth((0...8).map { on(Double($0) / 8) }), wire, 2)
            for i in 1..<6 {
                let p = on(Double(i) / 6) + Pt(0, 7), c = inks[(i + n) % 4], k = calm ? 0.9 : 0.82 + 0.18 * sin(t * 1.4 + Double(i) * 1.9 + Double(n))
                b.light(p, 27, c.alpha(0.5 * k))
                b.fill(.ellipse(p, 4.4, 6), .radial([Stop(RGBA("#FFFDF0"), 0), Stop(c, 1)], center: p, radius: 6))
                b.fill(R.box(p.x - 2, p.y - 8.5, 4, 4, 1), wire)
            }
        }
    }

    /// The wall by the ladder: a chart, a shelf with a light on it, and something growing.
    static func corner(_ b: Brush, _ t: Double, calm: Bool) {
        // The chart, with the way down marked on it.
        let c = Pt(2042, 336)
        b.fill(R.box(c.x - 42, c.y - 50, 88, 104, 4), RGBA.black.alpha(0.3))
        b.fill(R.box(c.x - 45, c.y - 54, 90, 104, 4), R.down(R.wood.lighter(0.1), c.y - 54, 104)); b.fill(R.box(c.x - 38, c.y - 47, 76, 90, 2), .linear([Stop(RGBA("#BFE3DF"), 0), Stop(RGBA("#4A93A6"), 0.55), Stop(RGBA("#1E4C66"), 1)], from: c + Pt(0, -47), to: c + Pt(0, 43)))
        b.fill(Outline([.move(c + Pt(-38, 43)), .line(c + Pt(-38, 4)), .curve(c + Pt(-20, 2), c + Pt(-22, 26), c + Pt(-4, 30)), .curve(c + Pt(10, 34), c + Pt(16, 14), c + Pt(38, 18)), .line(c + Pt(38, 43)), .close]), RGBA("#E3C78E", 0.85))
        b.fill(R.all((0..<7).map { let q = Double($0) / 6; return .circle(c + Pt(-22 + 30 * q, -34 + 58 * q + 5 * sin(q * 7)), 1.7) }), RGBA("#D0432F"))
        b.stroke(R.lines([(c + Pt(6, 22), c + Pt(14, 30)), (c + Pt(14, 22), c + Pt(6, 30))]), RGBA("#D0432F"), 2.6)
        // The shelf over the lockers.
        let y = 372.0
        b.light(Pt(2184, y - 30), 95, RGBA("#FFBE6E", 0.34))
        b.fill(R.box(2126, y + 3, 124, 8, 1), RGBA.black.alpha(0.3)); b.fill(R.box(2122, y, 124, 8, 2), R.down(R.wood.lighter(0.18), y, 8))
        for x in [2136.0, 2226] { b.fill(.polygon([Pt(x, y + 8), Pt(x + 8, y + 8), Pt(x, y + 22)]), R.brass.darker(0.2)) }
        for (i, (h, ink)) in [(26.0, "#B5533C"), (30, "#D9A653"), (24, "#3F7C86"), (28, "#6E6AA8")].enumerated() { b.fill(R.box(2130 + Double(i) * 8, y - h, 7, h, 1), R.across(RGBA(ink), 2130 + Double(i) * 8, 7)) }
        let l = Pt(2184, y)
        b.fill(R.box(l.x - 9, l.y - 28, 18, 28, 4), RGBA("#FFDF9E", 0.55)); b.fill(.ellipse(l + Pt(0, -10 - (calm ? 0 : 0.6 * sin(t * 7))), 3.4, 6.5), RGBA("#FFF6D8")); b.light(l + Pt(0, -12), 34, RGBA("#FFD07A", 0.75))
        b.stroke(R.box(l.x - 9, l.y - 28, 18, 28, 4), R.brass, 2); b.fill(R.box(l.x - 11, l.y - 4, 22, 4, 1), R.brass); b.stroke(.arc(l + Pt(0, -28), 7, .pi, 2 * .pi), R.brass, 2)
        let shell = Pt(2224, y - 10)
        b.fill(.smooth([shell + Pt(-14, 10), shell + Pt(-13, -4), shell + Pt(-5, -13), shell + Pt(5, -13), shell + Pt(13, -4), shell + Pt(14, 10)], closed: true), R.down(RGBA("#FFB9A3"), y - 24, 24)); b.stroke(R.lines([-8.0, -3, 3, 8].map { (shell + Pt($0 * 0.3, 9), shell + Pt($0, -9)) }), RGBA("#D9785F", 0.7), 1.3)
        // A plant that does very well down here.
        let p = Pt(1914, 662)
        R.shadow(b, p, 24, 5)
        b.stroke(R.all((0..<7).map { i in let f = Double(i) - 3, s = calm ? 0 : 2 * sin(t * 0.8 + f); return .smooth([p + Pt(f * 2, -30), p + Pt(f * 6 + s * 0.5, -64 + abs(f) * 5), p + Pt(f * 13 + s, -88 + abs(f) * 15)]) }), RGBA("#3F9A6C"), 6)
        b.stroke(R.all((0..<7).map { i in let f = Double(i) - 3, s = calm ? 0 : 2 * sin(t * 0.8 + f); return .smooth([p + Pt(f * 2, -32), p + Pt(f * 6 + s * 0.5, -65 + abs(f) * 5), p + Pt(f * 13 + s, -88 + abs(f) * 15)]) }), RGBA("#8FE0A8", 0.7), 1.8)
        b.fill(.polygon([p + Pt(-19, -36), p + Pt(19, -36), p + Pt(14, 0), p + Pt(-14, 0)]), R.across(RGBA("#D9785F"), p.x - 19, 38)); b.fill(R.box(p.x - 21, p.y - 40, 42, 9, 2), R.across(RGBA("#E89479"), p.x - 21, 42))
    }

    /// A round rug for wet feet.
    static func mat(_ b: Brush, _ c: Pt) {
        let red = RGBA("#A8483C")
        b.fill(.ellipse(c + Pt(0, 3), 126, 27), RGBA.black.alpha(0.28))
        b.fill(.ellipse(c, 124, 25.5), .linear([Stop(red.darker(0.25), 0), Stop(red.lighter(0.1), 1)], from: c + Pt(0, -25), to: c + Pt(0, 25)))
        for (r, ink, w) in [(0.9, "#F0DDB4", 2.4), (0.72, "#E8B45C", 5.0), (0.46, "#F0DDB4", 2.2)] { b.stroke(.ellipse(c, 124 * r, 25.5 * r), RGBA(ink, 0.88), w) }
        b.fill(.ellipse(c, 30, 6.4), RGBA("#E8B45C", 0.9))
    }
}
