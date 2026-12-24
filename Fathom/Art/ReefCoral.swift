import Foundation

/// Six kinds of coral, and the bud each one starts as. Every one is grown once from its chapter's id and then only sways,
/// so forty of them cost very little to draw.
final class ReefCoral {
    enum Kind: CaseIterable { case brain, fan, tube, branching, anemone, table }

    let kind: Kind
    /// Far too small for detail.
    let simple: Bool
    private let phase: Double
    private let ink: RGBA
    /// The branches, tubes or arms, as lines from the bottom up.
    private var lines: [[Pt]] = []
    private var widths: [Double] = []
    private var dots: [Pt] = []

    /// How deep the water between you and it is, and the colour that makes it.
    static let water = RGBA("#143A56")

    init(_ id: UUID, color: RGBA, simple: Bool) {
        var s = Seed(id)
        _ = s.next()
        kind = s.pick(Kind.allCases)
        phase = s.range(0...6.28)
        self.simple = simple
        // Neighbours are the same colour, but not quite the same shade.
        ink = Self.turn(color, s.range(-0.05...0.05)).mix(s.unit() < 0.5 ? .white : RGBA("#FFE3C2"), s.range(0...0.1))
        grow(&s)
    }

    /// Round the colour wheel a little.
    private static func turn(_ c: RGBA, _ k: Double) -> RGBA {
        let a = k * 2 * .pi, co = cos(a), si = sin(a), third = (1 - co) / 3, root = si / 3.0.squareRoot()
        func fit(_ v: Double) -> Double { max(0, min(1, v)) }
        return RGBA(fit(c.r * (co + third) + c.g * (third - root) + c.b * (third + root)),
                    fit(c.r * (third + root) + c.g * (co + third) + c.b * (third - root)),
                    fit(c.r * (third - root) + c.g * (third + root) + c.b * (co + third)), c.a)
    }

    // MARK: Growing

    private func grow(_ s: inout Seed) {
        switch kind {
        case .branching:
            // Antlers: a few thick stems that fork twice.
            for i in 0..<3 {
                let lean = (Double(i) - 1) * 0.5 + s.range(-0.1...0.1)
                fork(from: Pt(lean * 0.25, 0.05), angle: lean, long: s.range(0.5...0.64), wide: 0.21, left: simple ? 1 : 2, &s)
            }
        case .fan:
            let ribs = simple ? 5 : 9
            for i in 0..<ribs {
                let k = Double(i) / Double(ribs - 1) * 2 - 1, long = 1.5 - 0.42 * k * k + s.range(-0.06...0.06)
                lines.append((0...4).map { j in
                    let q = Double(j) / 4, a = k * 0.95 * (0.35 + 0.65 * q)
                    return Pt(sin(a) * long * q, -cos(a) * long * q)
                })
                widths.append(0.075)
            }
        case .tube:
            let n = simple ? 4 : 6
            for i in 0..<n {
                let k = Double(i) / Double(n - 1) * 2 - 1, high = 1.25 - 0.5 * abs(k) + s.range(-0.2...0.16)
                lines.append([Pt(k * 0.34, 0.05), Pt(k * 0.48, -high * 0.5), Pt(k * 0.66, -high)])
                widths.append(s.range(0.25...0.33))
            }
            // The short ones stand in front.
            let order = lines.indices.sorted { lines[$0][2].y < lines[$1][2].y }
            lines = order.map { lines[$0] }
            widths = order.map { widths[$0] }
        case .anemone:
            let n = simple ? 9 : 17
            for i in 0..<n {
                let k = Double(i) / Double(n - 1) * 2 - 1, long = s.range(0.62...0.86) * (1 - 0.22 * k * k)
                lines.append((0...3).map { j in
                    let q = Double(j) / 3, a = k * (0.75 + 0.55 * q)
                    return Pt(k * 0.42 + sin(a) * long * q, -0.42 - cos(a) * long * q)
                })
                widths.append(0.15)
            }
        case .brain:
            // The folds: wavy lines round the dome.
            for i in 0..<(simple ? 3 : 5) {
                let r = 0.93 - Double(i) * (simple ? 0.27 : 0.185), wave = s.range(5...8), at = s.range(0...6)
                lines.append((0...14).map { j in
                    let a = .pi + Double(j) / 14 * .pi, w = 1 + 0.07 * sin(a * wave + at)
                    return Pt(cos(a) * r * w * 1.02, sin(a) * r * w * 0.88 - 0.05)
                })
                widths.append(0.05)
            }
        case .table:
            // One plate or two, on a stem.
            let two = s.unit() < 0.7
            dots = [Pt(s.range(-0.12...0.12), -0.98)]
            widths = [s.range(0.92...1.08)]
            if two { dots.insert(Pt(s.unit() < 0.5 ? -0.34 : 0.34, -0.5), at: 0); widths.insert(0.6, at: 0) }
        }
    }

    private func fork(from p: Pt, angle: Double, long: Double, wide: Double, left: Int, _ s: inout Seed) {
        let end = p + Pt(sin(angle), -cos(angle)) * long, bend = Pt(cos(angle), sin(angle)) * s.range(-0.06...0.06)
        lines.append([p, (p + end) * 0.5 + bend, end])
        widths.append(wide)
        guard left > 0 else { return dots.append(end) }
        for k in [-1.0, 1] { fork(from: end, angle: angle * 0.75 + k * s.range(0.3...0.52), long: long * s.range(0.6...0.82), wide: wide * 0.74, left: left - 1, &s) }
    }

    // MARK: Drawing

    /// Drawn standing on (0, 0), about two across and one and a half high. `glow` is the light left in it, `bloom` runs
    /// from 1 to 0 just after it's been gone over, and `sway` is how far through the water's swing we are.
    func draw(_ b: Brush, glow: Double, bloom: Double = 0, far: Double = 0, _ t: Double) {
        let lit = min(1.25, glow + bloom * 0.7)
        // Faint ones keep their colour. They've only got more water in front of them.
        let faint = max(0, 1 - lit)
        let body = ink.mix(Self.water, min(0.82, 0.06 + 0.72 * faint + 0.18 * far))
        let tip = ink.lighter(0.55 * min(1, lit)).mix(Self.water, 0.62 * faint + 0.16 * far)
        let shade = body.mix(RGBA("#04121F"), 0.6)
        b.fill(.ellipse(Pt(0, 0.03), 0.95, 0.13), .fade(RGBA.black.alpha(0.45), center: Pt(0, 0.03), radius: 0.95))
        b.light(Pt(0, -0.62), 1.75, ink.alpha(0.04 + 0.36 * lit * lit))
        let up = Paint.linear([Stop(shade, 0), Stop(body, 0.5), Stop(tip, 1)], from: Pt(0, 0.1), to: Pt(0, -1.4))
        switch kind {
        case .branching: branching(b, up, tip, lit, t)
        case .fan: fan(b, up, tip, body, lit, t)
        case .tube: tubes(b, body, tip, shade, lit, t)
        case .anemone: anemone(b, body, tip, shade, lit, t)
        case .brain: brain(b, body, tip, shade, lit)
        case .table: table(b, body, tip, shade, lit, t)
        }
    }

    /// Everything bends the same way, and more the higher up it is.
    private func bend(_ p: Pt, _ t: Double, _ k: Double) -> Pt { Pt(p.x + sin(t * 0.9 + phase + p.y * 1.1) * k * p.y * p.y, p.y) }

    /// Many small shapes as one, so they cost a single stroke of the pen.
    private func all(_ o: [Outline]) -> Outline { Outline(o.flatMap(\.steps)) }

    private func branching(_ b: Brush, _ up: Paint, _ tip: RGBA, _ lit: Double, _ t: Double) {
        let grown = lines.map { $0.map { bend($0, t, 0.018) } }
        b.fill(all(zip(grown, widths).map { l, w in .ribbon(l) { w * (1 - 0.24 * $0) } }), up)
        b.fill(all(dots.map { .circle(bend($0, t, 0.018), 0.085) }), tip)
        if !simple { b.stroke(all(grown.map { l in .smooth(l.map { $0 + Pt(-0.025, 0) }) }), tip.alpha(0.3), 0.028) }
        if lit > 0.3 { for d in dots.enumerated() where !simple || d.offset % 2 == 0 { b.light(bend(d.element, t, 0.018), 0.3, tip.alpha(0.55 * (lit - 0.2))) } }
    }

    private func fan(_ b: Brush, _ up: Paint, _ tip: RGBA, _ body: RGBA, _ lit: Double, _ t: Double) {
        let ribs = lines.map { $0.map { bend($0, t, 0.06) } }
        let web = Outline.smooth([Pt(-0.05, 0.04)] + ribs.map { $0[4] } + [Pt(0.05, 0.04)], closed: true)
        b.fill(web, .linear([Stop(body.alpha(0.55), 0), Stop(tip.alpha(0.3 + 0.2 * lit), 1)], from: .zero, to: Pt(0, -1.5)))
        // The cross threads, as net curtains go.
        b.stroke(all((1...(simple ? 2 : 4)).map { j in
            simple ? .smooth(ribs.map { $0[j + 1] }) : .smooth(ribs.enumerated().map { i, r in r[j] + Pt(0, i % 2 == 0 ? 0.05 : -0.05) })
        }), tip.alpha(0.4 + 0.25 * lit), 0.028)
        b.fill(all(zip(ribs, widths).map { l, w in .ribbon(l) { w * (1.2 - 0.85 * $0) } }), up)
        b.stroke(.smooth(ribs.map { $0[4] }), tip.alpha(0.55 + 0.4 * lit), 0.055)
        b.fill(.ribbon([Pt(0, 0.08), Pt(0, -0.26)]) { 0.2 - 0.1 * $0 }, up)
        if lit > 0.3, !simple { for i in stride(from: 1, to: ribs.count, by: 2) { b.light(ribs[i][4], 0.24, tip.alpha(0.5 * (lit - 0.2))) } }
    }

    private func tubes(_ b: Brush, _ body: RGBA, _ tip: RGBA, _ shade: RGBA, _ lit: Double, _ t: Double) {
        for (l, w) in zip(lines, widths) {
            let p = l.map { bend($0, t, 0.02) }, top = p[2]
            b.fill(.ribbon(p) { w * (0.78 + 0.32 * $0) }, .linear([Stop(shade, 0), Stop(body, 0.55), Stop(tip, 1)], from: p[0], to: top))
            b.fill(.ellipse(top, w * 0.57, w * 0.27), tip)
            b.fill(.ellipse(top + Pt(0, 0.012), w * 0.4, w * 0.165), shade.mix(tip, 0.25 + 0.5 * max(0, lit - 0.4)))
            if lit > 0.3 { b.light(top + Pt(0, -0.05), w * 1.5, tip.alpha(0.5 * (lit - 0.2))) }
        }
    }

    private func anemone(_ b: Brush, _ body: RGBA, _ tip: RGBA, _ shade: RGBA, _ lit: Double, _ t: Double) {
        let arms = lines.enumerated().map { i, l in
            l.enumerated().map { j, p in p + Pt(sin(t * 1.25 + phase + Double(i) * 0.55 - Double(j) * 0.6), cos(t * 1.1 + Double(i)) * 0.35) * (0.035 * Double(j * j) / 2.2) }
        }
        let up = Paint.linear([Stop(shade, 0), Stop(body, 0.45), Stop(tip, 1)], from: Pt(0, -0.3), to: Pt(0, -1.25))
        // The back half of the arms first, then the foot, then the rest.
        func some(_ odd: Int) -> [[Pt]] { arms.enumerated().filter { $0.offset % 2 == odd }.map(\.element) }
        b.fill(all(some(1).map { .ribbon($0) { 0.13 * (1 - 0.35 * $0) } }), up)
        b.fill(all(some(1).map { .circle($0[3], 0.068) }), tip.mix(body, 0.35))
        b.fill(.smooth([Pt(-0.44, 0.05), Pt(-0.4, -0.22), Pt(-0.52, -0.5), Pt(0, -0.62), Pt(0.52, -0.5), Pt(0.4, -0.22), Pt(0.44, 0.05), Pt(0, 0.09)], closed: true),
               .linear([Stop(body.lighter(0.08), 0), Stop(shade, 1)], from: Pt(-0.2, -0.6), to: Pt(0.25, 0.1)))
        b.fill(all(some(0).map { .ribbon($0) { 0.14 * (1 - 0.35 * $0) } }), up)
        b.fill(all(some(0).map { .circle($0[3], 0.078) }), tip)
        if lit > 0.3 { for a in arms.enumerated() where a.offset % (simple ? 4 : 3) == 0 { b.light(a.element[3], 0.26, tip.alpha(0.55 * (lit - 0.2))) } }
    }

    private func brain(_ b: Brush, _ body: RGBA, _ tip: RGBA, _ shade: RGBA, _ lit: Double) {
        let dome = Outline.smooth([Pt(-0.98, 0.02), Pt(-1.0, -0.36), Pt(-0.66, -0.8), Pt(0, -0.98), Pt(0.66, -0.8), Pt(1.0, -0.36), Pt(0.98, 0.02), Pt(0.5, 0.1), Pt(-0.5, 0.1)], closed: true)
        b.fill(dome, .radial([Stop(tip, 0), Stop(body, 0.45), Stop(shade, 1)], center: Pt(-0.28, -0.72), radius: 1.45))
        b.stroke(all(lines.map { .smooth($0) }), shade.alpha(0.62), 0.085)
        b.stroke(all(lines.map { .smooth($0.map { $0 + Pt(-0.012, -0.045) }) }), tip.alpha(0.22 + 0.6 * lit), 0.035)
        if lit > 0.3 { b.light(Pt(-0.1, -0.6), 0.95, tip.alpha(0.3 * (lit - 0.2))) }
    }

    private func table(_ b: Brush, _ body: RGBA, _ tip: RGBA, _ shade: RGBA, _ lit: Double, _ t: Double) {
        b.fill(.smooth([Pt(-0.2, 0.08), Pt(-0.12, -0.4), Pt(dots.last!.x - 0.32, dots.last!.y + 0.06), Pt(dots.last!.x + 0.32, dots.last!.y + 0.06), Pt(0.12, -0.4), Pt(0.2, 0.08)], closed: true),
               .linear([Stop(shade, 0), Stop(body, 1)], from: Pt(0, 0.1), to: Pt(0, -0.95)))
        for (c, w) in zip(dots, widths) {
            if c.y > -0.8 { b.fill(.ribbon([Pt(0, -0.1), Pt(c.x * 0.6, -0.26), c + Pt(0, 0.06)]) { 0.1 + 0.16 * $0 * $0 }, .linear([Stop(shade, 0), Stop(body, 1)], from: .zero, to: c)) }
            b.fill(.ellipse(c + Pt(0, 0.07), w * 0.96, 0.17), shade)
            b.fill(.ellipse(c, w, 0.165), .radial([Stop(tip, 0), Stop(body, 1)], center: c + Pt(-w * 0.3, -0.06), radius: w * 1.25))
            // A fringe of little fingers round the edge, each with a light in it.
            let n = simple ? 6 : 11
            let ends = (0..<n).map { i -> Pt in
                let k = Double(i) / Double(n - 1) * 2 - 1
                return c + Pt(k * w * 0.9, -0.09 + 0.07 * k * k)
            }
            b.stroke(all(ends.enumerated().map { i, e in Outline([.move(e), .line(e + Pt(sin(t * 1.1 + phase + Double(i)) * 0.018, -0.13 - 0.04 * sin(Double(i) * 2.3 + phase)))]) }), tip, 0.075)
            if lit > 0.3 { b.fill(.ellipse(c + Pt(0, -0.12), w, 0.3), .fade(tip.alpha(0.4 * (lit - 0.2)), center: c + Pt(0, -0.12), radius: w), glow: true) }
        }
    }

    /// Nobody has said how hard this one is, so it hasn't opened.
    static func bud(_ b: Brush, color: RGBA, _ phase: Double, _ t: Double) {
        let pale = color.mix(RGBA("#C9DCE8"), 0.55).mix(water, 0.28), lean = sin(t * 0.8 + phase) * 0.03
        b.fill(.ellipse(Pt(0, 0.02), 0.34, 0.06), .fade(RGBA.black.alpha(0.4), center: Pt(0, 0.02), radius: 0.34))
        for (x, h, r) in [(-0.19, 0.2, 0.085), (0.18, 0.27, 0.095), (0, 0.42, 0.13)] {
            let top = Pt(x * 1.25 + lean * h * 2, -h)
            b.fill(.ribbon([Pt(x * 0.6, 0.04), Pt(x, -h * 0.5), top]) { r * (1.15 + 0.35 * $0) }, .linear([Stop(pale.mix(RGBA("#04121F"), 0.55), 0), Stop(pale, 1)], from: Pt(0, 0.05), to: top))
            b.fill(.circle(top, r * 1.02), .radial([Stop(pale.lighter(0.45), 0), Stop(pale, 1)], center: top + Pt(-r * 0.3, -r * 0.35), radius: r * 1.5))
        }
        b.light(Pt(0, -0.3), 0.6, pale.alpha(0.12))
    }
}
