import Foundation

/// The top deck: the garden, Pinch's shop and the dressing room. See `CabinDecks` for where everything goes.
enum CabinUpper {
    typealias R = CabinRooms
    static let leaf = RGBA("#4FA37A"), teak = RGBA("#8A5532"), cream = RGBA("#D8C6A6")

    private static let lamps: [(at: Pt, k: Double)] = [(Pt(562, 226), 0.6), (Pt(836, 210), 0.9), (Pt(1186, 210), 0.8), (Pt(1352, 204), 0.6), (Pt(1640, 204), 0.9)]

    /// The rooms and all that's built into them. Gadgets are drawn afterwards by `GadgetArt`.
    static func draw(_ b: Brush, from: Double, to: Double, _ t: Double, _ s: CabinDecks.Scene) {
        func seen(_ a: Double, _ z: Double) -> Bool { a < to && z > from }
        if seen(200, 780) { garden(b, t, s) }
        if seen(760, 1260) { wall(b, 760, 500, [RGBA("#3A1F26"), RGBA("#7A3F3B"), RGBA("#47262A")], R.wood, RGBA("#8A5532")); shop(b, t) }
        if seen(1260, 1820) { wall(b, 1260, 500, [RGBA("#15303A"), RGBA("#2C5F66"), RGBA("#1D424B")], cream, RGBA("#7C5140")); dressing(b, t, s) }
        for x in [760.0, 1260] where seen(x - 130, x + 130) { rib(b, x) }
        for l in lamps where seen(l.at.x - 200, l.at.x + 200) { lamp(b, l.at, l.k, t) }
        hull(b, from, to)
    }

    /// Whatever hangs or stands nearer than you do.
    static func front(_ b: Brush, from: Double, to: Double, _ t: Double, _ s: CabinDecks.Scene) {
        let c = RGBA("#07100E"), sway = s.calm ? 0 : sin(t * 0.7) * 5
        if from < 420 {
            // Leaves right up against you, in the corner of the garden.
            let o = (0..<4).map { i -> Outline in
                let x = 268 + Double(i) * 26, h = 96 - Double(i) * 20
                return .ribbon([Pt(x, 860), Pt(x + 6, 860 - h * 0.6), Pt(x + 20 + sway, 860 - h * 1.1)], width: { 20 * (1 - $0) + 2 })
            }
            b.fill(R.all(o), c)
        }
        // And a loop of cable where the shop ends.
        if to > 1180, from < 1340 { b.stroke(.smooth([Pt(1196, 60), Pt(1230 + sway * 0.4, 122), Pt(1292 + sway * 0.4, 124), Pt(1340, 60)]), c, 7) }
    }

    // MARK: What every room has

    private static func wall(_ b: Brush, _ x: Double, _ w: Double, _ c: [RGBA], _ wood: RGBA, _ boards: RGBA) {
        b.fill(R.box(x, 60, w, 580, 0), .linear([Stop(c[0], 0), Stop(c[1], 0.42), Stop(c[2], 1)], from: Pt(0, 60), to: Pt(0, 640)))
        // Panelling below, and boards underfoot.
        b.fill(R.box(x, 506, w, 134, 0), R.down(wood, 506, 134, light: 0.06, dark: 0.5))
        let panels = stride(from: x + 25, to: x + w, by: 50)
        b.stroke(R.all(panels.map { R.box($0 - 19, 526, 38, 86, 4) }), RGBA.black.alpha(0.24), 1.8)
        b.stroke(R.all(panels.map { R.box($0 - 17.6, 527.6, 38, 86, 4) }), RGBA("#FFE4B8", 0.12), 1)
        b.fill(R.box(x, 500, w, 11, 0), R.down(wood.lighter(0.2), 500, 11))
        b.fill(R.box(x, 511, w, 5, 0), RGBA.black.alpha(0.22))
        b.fill(R.box(x, 624, w, 16, 0), R.down(wood.darker(0.15), 624, 16))
        floor(b, x, w, boards)
        b.fill(R.box(x, 0, w, 118, 0), .linear([Stop(RGBA("#07090C"), 0), Stop(RGBA("#141A20"), 0.6), Stop(c[0].darker(0.25), 1)], from: .zero, to: Pt(0, 118)))
        for (y, h, c) in [(78.0, 9.0, RGBA("#8A6A35")), (96, 12, RGBA("#3F5058"))] { pipe(b, x, w, y, h, c, 0.8) }
        b.fill(R.all(stride(from: x + 60, to: x + w - 30, by: 120).map { R.box($0, 68, 12, 40, 3) }), RGBA("#222B32"))
    }

    private static func pipe(_ b: Brush, _ x: Double, _ w: Double, _ y: Double, _ h: Double, _ c: RGBA, _ k: Double) {
        b.fill(R.box(x, y - h / 2, w, h, 0), c.darker(0.45)); b.fill(R.box(x, y - h * 0.38, w, h * 0.32, 0), c.lighter(0.12).alpha(k))
    }

    private static func floor(_ b: Brush, _ x: Double, _ w: Double, _ c: RGBA) {
        b.fill(R.box(x, 640, w, 130, 0), .linear([Stop(c.darker(0.55), 0), Stop(c.darker(0.18), 0.3), Stop(c, 0.72), Stop(c.darker(0.2), 1)], from: Pt(0, 640), to: Pt(0, 770)))
        let rows = [654.0, 672, 695, 723]
        b.stroke(R.lines(rows.map { (Pt(x, $0), Pt(x + w, $0)) }), RGBA.black.alpha(0.32), 1.6)
        b.stroke(R.lines(rows.map { (Pt(x, $0 + 1.6), Pt(x + w, $0 + 1.6)) }), RGBA.white.alpha(0.06), 1.1)
        var joins: [(Pt, Pt)] = []
        for (n, y) in rows.enumerated() {
            let low = n < 3 ? rows[n + 1] : 768
            for k in stride(from: x + 50 + Double(n * 83 % 130), to: x + w, by: 210) { joins.append((Pt(k, y + 1), Pt(k, low - 1))) }
        }
        b.stroke(R.lines(joins), RGBA.black.alpha(0.28), 1.5)
        // The cut edge of the deck, and what's under it.
        b.fill(R.box(x, 768, w, 84, 0), .linear([Stop(RGBA("#1A1512"), 0), Stop(RGBA("#0B0A0B"), 0.4), Stop(RGBA("#050506"), 1)], from: Pt(0, 768), to: Pt(0, 852)))
        pipe(b, x, w, 806, 13, RGBA("#2C3B43"), 0.6); pipe(b, x, w, 830, 9, RGBA("#5A3A26"), 0.6)
        b.fill(R.box(x, 764, w, 14, 0), R.down(RGBA("#8E5C38"), 764, 14, light: 0.25, dark: 0.6))
        b.fill(R.rivets(stride(from: x + 20, to: x + w, by: 40).map { Pt($0, 771) }, 1.9), RGBA("#FFE2B0", 0.4))
    }

    /// The steel between two rooms.
    private static func rib(_ b: Brush, _ x: Double) {
        let c = RGBA("#3C4B55"), warm = RGBA("#FFDFA8")
        b.fill(R.box(x - 46, 112, 92, 528, 0), .linear([Stop(RGBA.black.alpha(0), 0), Stop(RGBA.black.alpha(0.4), 0.3), Stop(RGBA.black.alpha(0.4), 0.7), Stop(RGBA.black.alpha(0), 1)], from: Pt(x - 46, 0), to: Pt(x + 46, 0)))
        let o = Outline([.move(Pt(x - 118, 100)), .curve(Pt(x - 50, 112), Pt(x - 24, 170), Pt(x - 20, 262)), .line(Pt(x - 20, 648)), .line(Pt(x + 20, 648)), .line(Pt(x + 20, 262)),
                         .curve(Pt(x + 24, 170), Pt(x + 50, 112), Pt(x + 118, 100)), .close])
        b.fill(o, .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.12), 0.42), Stop(c.lighter(0.28), 0.5), Stop(c, 0.6), Stop(c.darker(0.6), 1)], from: Pt(x - 40, 0), to: Pt(x + 40, 0)))
        b.stroke(Outline([.move(Pt(x - 112, 104)), .curve(Pt(x - 48, 116), Pt(x - 22, 172), Pt(x - 18, 262)), .line(Pt(x - 18, 646)),
                          .move(Pt(x + 112, 104)), .curve(Pt(x + 48, 116), Pt(x + 22, 172), Pt(x + 18, 262)), .line(Pt(x + 18, 646))]), warm.alpha(0.26), 1.5)
        let at = stride(from: 210.0, to: 640, by: 44).map { Pt(x, $0) }
        b.fill(R.rivets(at.map { $0 + Pt(0.8, 1.2) }, 3.6), RGBA.black.alpha(0.4))
        b.fill(R.rivets(at, 3), RGBA("#B9C8CF", 0.8))
        b.fill(.polygon([Pt(x - 15, 648), Pt(x + 15, 648), Pt(x + 27, 766), Pt(x - 27, 766)]), .linear([Stop(c.darker(0.62), 0), Stop(c.darker(0.36), 0.5), Stop(c.darker(0.16), 1)], from: Pt(0, 648), to: Pt(0, 766)))
        b.fill(R.box(x - 27, 636, 54, 14, 4), R.down(c, 636, 14, light: 0.3, dark: 0.6))
    }

    /// Glass globes up here, not tin shades.
    private static func lamp(_ b: Brush, _ p: Pt, _ k: Double, _ t: Double) {
        let glow = k * (0.96 + 0.04 * sin(t * 6.1 + p.x) * sin(t * 1.7 + p.x)), lit = RGBA.lamp
        b.stroke(R.lines([(Pt(p.x, p.x < 760 ? 34 : 104), Pt(p.x, p.y - 22))]), RGBA("#12161A"), 3)
        b.fill(.polygon([p + Pt(-20, 6), p + Pt(20, 6), Pt(p.x + 172, 640), Pt(p.x - 172, 640)]), .linear([Stop(lit.alpha(0.2 * glow), 0), Stop(lit.alpha(0.07 * glow), 0.5), Stop(lit.alpha(0), 1)], from: p, to: Pt(p.x, 640)), glow: true)
        b.light(p + Pt(0, 40), 260, RGBA("#FFB65A", 0.4 * glow))
        b.fill(.circle(p + Pt(0, 2), 19), .radial([Stop(RGBA("#FFFBEA"), 0), Stop(RGBA("#FFD98F"), 0.55), Stop(RGBA("#E08E3A"), 1)], center: p + Pt(-3, 0), radius: 22))
        b.stroke(.arc(p + Pt(0, 2), 14, .pi * 1.1, .pi * 1.45), RGBA.white.alpha(0.8), 2.4)
        b.fill(.smooth([p + Pt(-14, -12), p + Pt(-8, -24), p + Pt(8, -24), p + Pt(14, -12)], closed: true), R.across(R.brass, p.x - 14, 28))
        b.light(p, 62, RGBA("#FFDFA0", 0.7 * glow))
        b.fill(.ellipse(Pt(p.x, 706), 160, 32), .radial([Stop(lit.alpha(0.2 * glow), 0), Stop(lit.alpha(0.07 * glow), 0.6), Stop(lit.alpha(0), 1)], center: Pt(p.x, 706), radius: 160), glow: true)
    }

    /// The hull closing in at either end.
    private static func hull(_ b: Brush, _ from: Double, _ to: Double) {
        let c = [Stop(RGBA("#05070A"), 0), Stop(RGBA("#1B242C"), 0.7), Stop(RGBA("#4A5B66"), 1)], span = CabinDecks.spans[CabinDecks.top]
        for (on, x, k) in [(from < span.lowerBound + 130, span.lowerBound, 1.0), (to > span.upperBound - 130, span.upperBound, -1.0)] where on {
            b.fill(Outline([.move(Pt(x - 400 * k, 0)), .line(Pt(x + 120 * k, 0)), .curve(Pt(x + 30 * k, 130), Pt(x + 14 * k, 250), Pt(x + 14 * k, 420)), .curve(Pt(x + 14 * k, 600), Pt(x + 30 * k, 720), Pt(x + 90 * k, 852)), .line(Pt(x - 400 * k, 852)), .close]),
                   .linear(c, from: Pt(x - 20 * k, 0), to: Pt(x + 60 * k, 0)))
        }
    }

    // MARK: Garden

    private static let sprinkles: [(Double, Double, Double)] = { var s = Seed(31); return (0..<30).map { _ in (s.unit(), s.unit(), s.range(0.3...1)) } }()

    /// A blade of something green, waving from its foot.
    static func frond(_ p: Pt, _ h: Double, _ lean: Double, _ t: Double, _ w: Double = 9) -> Outline {
        let pts = (0...5).map { i -> Pt in
            let q = Double(i) / 5
            return p + Pt(lean * q * q + sin(t * 1.1 + q * 3.4 + p.x) * h * 0.07 * q, -h * q)
        }
        return .ribbon(pts, width: { w * (0.55 + 1.1 * $0) * (1 - $0 * $0) + 0.8 })
    }

    static func pot(_ b: Brush, _ p: Pt, _ w: Double, _ h: Double, _ c: RGBA) {
        b.fill(.polygon([p + Pt(-w * 0.42, -h), p + Pt(w * 0.42, -h), p + Pt(w * 0.32, 0), p + Pt(-w * 0.32, 0)]), R.across(c, p.x - w / 2, w))
        b.fill(R.box(p.x - w / 2, p.y - h - 3, w, max(5, h * 0.24), 2), R.across(c.lighter(0.1), p.x - w / 2, w))
    }

    private static func garden(_ b: Brush, _ t: Double, _ s: CabinDecks.Scene) {
        let day = max(0, 1 - s.depth / 700) * (0.3 + 0.7 * s.daylight)
        // The sea, all the way over.
        b.fill(R.box(260, 0, 500, 500, 0), .linear([Stop(s.water.0.lighter(0.1 + 0.1 * day), 0), Stop(s.water.0, 0.45), Stop(s.water.1, 1)], from: .zero, to: Pt(0, 500)))
        if day > 0.03 {
            for i in 0..<4 {
                let x = 330 + Double(i) * 105 + sin(t * 0.2 + Double(i)) * 12
                b.fill(.polygon([Pt(x, 0), Pt(x + 30, 0), Pt(x + 96, 500), Pt(x + 20, 500)]), .linear([Stop(RGBA("#CFF1FF", 0.26 * day), 0), Stop(RGBA("#CFF1FF", 0), 1)], from: Pt(x, 0), to: Pt(x + 50, 500)), glow: true)
            }
        }
        // Somebody large, a long way off.
        let w = Pt(100 + (t * 9).truncatingRemainder(dividingBy: 900), 210 + sin(t * 0.25) * 12)
        if w.x < 860 {
            b.fill(R.all([.smooth([w + Pt(-70, 2), w + Pt(-40, -14), w + Pt(20, -20), w + Pt(66, -6), w + Pt(72, 6), w + Pt(20, 18), w + Pt(-40, 9)], closed: true),
                          .smooth([w + Pt(-62, 2), w + Pt(-92, -16 + 5 * sin(t)), w + Pt(-84, 2), w + Pt(-94, 14 + 5 * sin(t))], closed: true)]), s.water.1.darker(0.15).alpha(0.6))
        }
        var dust: [Outline] = [], glints: [Outline] = []
        for (n, k) in sprinkles.enumerated() {
            let q = (k.1 - t * 0.011 * k.2).truncatingRemainder(dividingBy: 1), y = (q < 0 ? q + 1 : q) * 480
            let o = Outline.circle(Pt(280 + k.0 * 470 + sin(t * 0.4 + Double(n)) * 5, y), 0.8 + 1.4 * k.2)
            if n % 4 == 0 { glints.append(o) } else { dust.append(o) }
        }
        b.fill(R.all(dust), RGBA("#CFE6F2", 0.4), glow: true)
        b.fill(R.all(glints), RGBA("#7CF5E0", 0.4 + 0.3 * min(1, s.depth / 900)), glow: true)
        dome(b)
        // The low wall the glass stands on.
        let tile = RGBA("#3E6358")
        b.fill(R.box(260, 474, 500, 166, 0), .linear([Stop(tile.lighter(0.08), 0), Stop(tile, 0.3), Stop(tile.darker(0.5), 1)], from: Pt(0, 474), to: Pt(0, 640)))
        var gaps: [(Pt, Pt)] = [502.0, 532, 562, 592, 622].map { (Pt(260, $0), Pt(760, $0)) }
        for (n, y) in [502.0, 532, 562, 592].enumerated() { for x in stride(from: 284.0 + Double(n % 2) * 29, to: 750, by: 58) { gaps.append((Pt(x, y), Pt(x, y + 30))) } }
        b.stroke(R.lines(gaps), RGBA.black.alpha(0.2), 1.6)
        b.fill(R.box(260, 464, 500, 13, 3), R.down(R.brass, 464, 13, light: 0.3, dark: 0.5))
        b.fill(R.box(260, 477, 500, 6, 0), RGBA.black.alpha(0.28))
        floor(b, 260, 500, RGBA("#6C5A41"))
        // Where the pipes go round the outside of the glass.
        b.fill(R.box(738, 66, 24, 42, 4), RGBA("#222B32"))
        // Things growing along the sill, with a gap for the ladder.
        let greens = [leaf, RGBA("#7FB65A"), RGBA("#C2616B"), RGBA("#3F8A8C"), RGBA("#9CC46A")]
        for (i, (x, h)) in [(302.0, 70.0), (330, 44), (428, 40), (454, 56), (582, 46), (610, 62), (676, 40)].enumerated() {
            let c = greens[i % 5]
            let o = (0..<4).map { k in let d = Double(k) - 1.5; return frond(Pt(x + d * 4, 446), h * (0.7 + 0.13 * Double(k)), d * 13, t + Double(i), 6) }
            b.fill(R.all(o), .linear([Stop(c.lighter(0.22), 0), Stop(c.darker(0.45), 1)], from: Pt(x, 446 - h), to: Pt(x, 448)))
            pot(b, Pt(x, 465), 24, 18, i % 2 == 0 ? RGBA("#C06A45") : cream)
        }
        hanging(b, Pt(384, 212), t, RGBA("#C06A45"), RGBA("#FF9F7A")); hanging(b, Pt(644, 206), t, cream, RGBA("#8FE3FF"))
        can(b, Pt(428, 652))
        // Tall ones on the floor by the hull.
        let tall = (0..<5).map { k in frond(Pt(300 + Double(k) * 5, 628), 96 + Double(k * 37 % 50), (Double(k) - 2) * 13, t * 0.8, 11) }
        b.fill(R.all(tall), .linear([Stop(leaf.lighter(0.2), 0), Stop(leaf.darker(0.6), 1)], from: Pt(0, 480), to: Pt(0, 630)))
        R.shadow(b, Pt(312, 654), 36, 6)
        pot(b, Pt(310, 654), 56, 36, RGBA("#A8553A"))
    }

    /// A watering can, for plants that live underwater. Nobody has told it.
    private static func can(_ b: Brush, _ c: Pt) {
        let tin = RGBA("#5E93A6")
        R.shadow(b, c + Pt(4, 2), 30, 5)
        b.stroke(.smooth([c + Pt(-12, -26), c + Pt(-32, -30), c + Pt(-30, -8), c + Pt(-12, -6)]), tin.darker(0.25), 4)
        b.fill(.polygon([c + Pt(10, -14), c + Pt(38, -36), c + Pt(42, -31), c + Pt(12, -4)]), tin.darker(0.12))
        b.fill(.polygon([c + Pt(34, -42), c + Pt(48, -32), c + Pt(42, -26), c + Pt(32, -36)]), tin.lighter(0.1))
        b.fill(R.box(c.x - 16, c.y - 32, 32, 32, 5), R.across(tin, c.x - 16, 32))
        b.fill(.ellipse(c + Pt(0, -31), 14, 3.4), RGBA("#14262C"))
    }

    /// Curved glass, held up by brass.
    private static func dome(_ b: Brush) {
        let c = Pt(510, 474), rx = 246.0, ry = 452.0, brass = R.brass, k = 0.5522847498
        // Round the outside of the glass is the hull.
        b.fill(Outline([.move(Pt(200, 0)), .line(Pt(200, 480)), .line(Pt(c.x - rx, 480)), .line(Pt(c.x - rx, c.y)), .curve(Pt(c.x - rx, c.y - ry * k), Pt(c.x - rx * k, c.y - ry), Pt(c.x, c.y - ry)),
                        .curve(Pt(c.x + rx * k, c.y - ry), Pt(c.x + rx, c.y - ry * k), Pt(c.x + rx, c.y)), .line(Pt(c.x + rx, 480)), .line(Pt(780, 480)), .line(Pt(780, 0)), .close]),
               .linear([Stop(RGBA("#0A0E12"), 0), Stop(RGBA("#24333B"), 0.7), Stop(RGBA("#2F444C"), 1)], from: .zero, to: Pt(0, 480)))
        var bars: [Outline] = [-0.72, -0.27, 0.27, 0.72].map { q in .smooth((0...10).map { i in let a = Double(i) / 20 * .pi; return Pt(c.x + rx * q * cos(a), c.y - ry * sin(a)) }) }
        for a in [0.42, 0.86] {
            let w = rx * cos(a), y = c.y - ry * sin(a)
            bars.append(.smooth((0...6).map { i in let q = Double(i) / 3 - 1; return Pt(c.x + w * q, y + 13 * (1 - q * q)) }))
        }
        b.stroke(R.all(bars), RGBA.black.alpha(0.35), 8)
        b.stroke(R.all(bars), brass.darker(0.42), 5.5)
        b.stroke(R.all(bars), brass.lighter(0.15).alpha(0.8), 1.6)
        func round(_ n: Int) -> [Pt] { (0...n).map { i in let a = .pi * Double(i) / Double(n); return Pt(c.x + rx * cos(a), c.y - ry * sin(a)) } }
        let rim = Outline.smooth(round(24))
        b.stroke(rim, RGBA.black.alpha(0.4), 19)
        b.stroke(rim, .linear([Stop(brass.darker(0.55), 0), Stop(brass.lighter(0.25), 0.3), Stop(brass, 0.6), Stop(brass.darker(0.6), 1)], from: Pt(264, 0), to: Pt(756, 0)), 12)
        b.fill(R.rivets(round(16), 2.2), brass.lighter(0.6))
        // Lamplight caught in the panes.
        let shine: [Outline] = [.smooth([Pt(330, 330), Pt(336, 285), Pt(352, 240)]), .smooth([Pt(462, 150), Pt(468, 95), Pt(484, 40)]), .smooth([Pt(634, 300), Pt(640, 260), Pt(656, 220)])]
        b.stroke(R.all(shine), RGBA.white.alpha(0.16), 7)
    }

    private static func hanging(_ b: Brush, _ p: Pt, _ t: Double, _ c: RGBA, _ bud: RGBA) {
        // From the glass itself, so the cord's as long as the dome is high.
        let q = (p.x - 510) / 246, top = 480 - 452 * (1 - q * q).squareRoot(), y = p.y - top, b = b.at(Pt(p.x, top), angle: 0.022 * sin(t * 0.7 + p.x))
        b.stroke(R.lines([(.zero, Pt(-19, y)), (.zero, Pt(19, y))]), R.brass.darker(0.25), 1.6)
        var o: [Outline] = [], buds: [Outline] = []
        for i in 0..<7 {
            let x = (Double(i) - 3) * 7, long = 48 + Double((i * 29 + Int(p.x)) % 44), out = x * 1.6
            let end = Pt(x + out + sin(t * 0.9 + Double(i)) * 3, y + 14 + long)
            o.append(.ribbon([Pt(x, y + 2), Pt(x + out * 0.8, y + 8), Pt(x + out, y + 14 + long * 0.5), end], width: { 6 * (1 - $0) + 2.4 }))
            if i % 2 == 0 { buds.append(.circle(end, 4)) }
        }
        b.fill(R.all(o), .linear([Stop(leaf.lighter(0.15), 0), Stop(leaf.darker(0.35), 1)], from: Pt(0, y), to: Pt(0, y + 90)))
        b.fill(R.all(buds), bud)
        b.light(Pt(0, y + 66), 60, bud.alpha(0.24))
        b.fill(.smooth([Pt(-22, y - 6), Pt(-17, y + 14), Pt(0, y + 21), Pt(17, y + 14), Pt(22, y - 6)], closed: true), R.across(c, -22, 44))
        b.fill(R.box(-24, y - 10, 48, 8, 3), R.across(c.lighter(0.12), -24, 48))
    }
}
