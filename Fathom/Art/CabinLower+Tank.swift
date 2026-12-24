import Foundation

/// The aquarium. Whole breaks are spent looking at this, so nothing in it hurries.
extension CabinLower {
    private static let sand = RGBA("#C9B083")

    static func tank(_ b: Brush, from: Double, to: Double, _ time: Double, _ s: CabinDecks.Scene) {
        let g = CabinDecks.glass, x0 = g.x.lowerBound, x1 = g.x.upperBound, y0 = g.y.lowerBound, y1 = g.y.upperBound
        let t = s.calm ? time * 0.45 : time
        // The sea's own colour, with the sub's lights in it: it's never too dark to see who's there.
        let high = s.water.0.mix(RGBA("#2E9CBE"), 0.62), low = s.water.1.mix(RGBA("#0F4766"), 0.7)
        let far = max(-70, min(70, from + 206 - 1540)) * 0.14
        b.fill(R.box(x0 - 4, y0 - 4, x1 - x0 + 8, y1 - y0 + 8, 40), .linear([Stop(high, 0), Stop(high.mix(low, 0.6), 0.5), Stop(low, 1)], from: Pt(0, y0), to: Pt(0, y1)))
        b.fill(.ellipse(Pt(1530, 200), 330, 210), .fade(RGBA("#A6F2FF", 0.3), center: Pt(1530, 200), radius: 330), glow: true)
        // Hills a long way off.
        b.fill(hills([480, 440, 466, 408, 452, 430, 476, 422, 458, 486], shift: far * 2), high.mix(low, 0.55).lighter(0.05))
        shafts(b, t)
        b.fill(hills([540, 520, 486, 512, 540, 528, 496, 470, 508, 530], shift: far), low.mix(high, 0.24))

        let feeding = fade(s.on["feeder"] ?? 0, 0.16, 0.22) * (s.on["feeder"] == nil ? 0 : 1)
        let swimmers = Array((s.met.isEmpty ? Array(Species.all.prefix(1)) : s.met).suffix(7))
        func swim(_ i: Int) { fish(b, swimmers[i], i, swimmers.count, t, feeding, far) }
        for i in swimmers.indices where i % 3 == 0 { swim(i) }
        kelp(b, 1290, 5, 250, t, back: true); kelp(b, 1770, 5, 300, t + 9, back: true)
        for i in swimmers.indices where i % 3 == 1 { swim(i) }
        shoal(b, t, feeding)
        floor(b, t)
        if let on = s.on["feeder"] { flakes(b, on) }
        for i in swimmers.indices where i % 3 == 2 { swim(i) }
        kelp(b, 1262, 3, 190, t + 4, back: false); kelp(b, 1808, 3, 150, t + 2, back: false)
        bubbles(b, t)
    }

    private static func hills(_ y: [Double], shift: Double) -> Outline {
        let p = y.enumerated().map { Pt(1210 + Double($0.0) * 74 - shift, $0.1) }
        var o = Outline.smooth(p)
        o.steps += [.line(Pt(1880, 612)), .line(Pt(1190, 612)), .close]
        return o
    }

    private static func shafts(_ b: Brush, _ t: Double) {
        for i in 0..<5 {
            let f = Double(i), x = 1290 + f * 112 + 14 * sin(t * 0.14 + f * 1.7), w = 13 + 9 * abs(sin(f * 2.1)), k = 0.7 + 0.3 * sin(t * 0.3 + f * 2)
            for (m, a) in [(2.0, 0.06), (1, 0.08)] {
                b.fill(.polygon([Pt(x - w * m, 146), Pt(x + w * m, 146), Pt(x + w * m * 2.4 + 60, 590), Pt(x - w * m * 1.4 + 60, 590)]), .linear([Stop(RGBA("#D6FBFF", a * k * 1.5), 0), Stop(RGBA("#D6FBFF", a * k * 0.6), 0.5), Stop(RGBA("#D6FBFF", 0), 1)], from: Pt(x, 146), to: Pt(x + 60, 590)), glow: true)
            }
        }
    }

    /// One of the animals you've met, on a slow round of its own. All worked out from the time.
    private static func fish(_ b: Brush, _ s: Species, _ i: Int, _ n: Int, _ t: Double, _ feeding: Double, _ far: Double) {
        let f = Double(i), near = Double(i % 3) / 2, r = 34 + 17 * near
        let pace = 0.085 + 0.035 * dice(f + 2), a = t * pace + f * 2.399
        let row = 236 + 236 * ((f * 0.618 + 0.18).truncatingRemainder(dividingBy: 1))
        let floats = s.plan == .jelly || s.plan == .squid || s.plan == .octopus
        let wide = 214 - 26 * near
        var p = Pt(1530 + wide * sin(a) + 24 * sin(a * 2.7 + f) - far * (1 - near), row + 20 * sin(a * 1.9 + f) + 5 * sin(t * 0.9 + f))
        if floats { p.y += 11 * sin(t * 0.55 + f) }
        // Which way it's going, turning slowly at either end.
        var turn = max(-1, min(1, cos(a) * 3.2))
        if feeding > 0 {
            let to = Pt(1330 + (f / Double(max(1, n))) * 210 + 12 * sin(t * 0.8 + f), 268 + Double(i * 5 % 7) * 30 + 8 * sin(t * 1.3 + f))
            let way = to.x - p.x
            p = p + (to - p) * feeding
            turn += (max(-1, min(1, way / 60)) - turn) * min(1, feeding * 1.4)
        }
        if abs(turn) < 0.18 { turn = turn < 0 ? -0.18 : 0.18 }
        let fit = Cabin.fit(s)
        b.light(p, r * 1.7, RGBA(s.color, 0.16))
        var m = b.at(p, scale: r * fit.scale * 1.18, angle: 0.05 * sin(t * 0.6 + f), strength: 0.66 + 0.34 * near)
        m.a *= turn; m.b *= turn
        SpeciesArt.draw(m.at(fit.shift), s, t + f * 7, glow: 0.9 + 0.5 * feeding)
    }

    /// Thirty small silver ones that go everywhere together.
    private static func shoal(_ b: Brush, _ t: Double, _ feeding: Double) {
        func middle(_ t: Double) -> Pt { Pt(1530 + 190 * sin(t * 0.13), 356 + 78 * sin(t * 0.21 + 1)) }
        var body: [Outline] = [], shine: [Outline] = []
        for i in 0..<30 {
            let f = Double(i), lag = t - dice(f) * 2.4
            let off = Pt((dice(f + 40) - 0.5) * 132, (dice(f + 80) - 0.5) * 62)
            func at(_ t: Double) -> Pt { middle(t) + off + Pt(8 * sin(t * 0.8 + f), 6 * sin(t * 1.1 + f * 2)) }
            var p = at(lag)
            let v = at(lag + 0.1) - p, q = v.x < 0 ? -1.0 : 1
            p = p + (Pt(1400 + off.x * 1.1, 330 + off.y * 1.7) - p) * feeding
            let l = 6.5 + 2.5 * dice(f + 7), h = l * 0.36, up = max(-0.35, min(0.35, v.y / max(0.4, abs(v.x)))) * l * 0.5, wag = 1.6 * sin(t * 7 + f * 3)
            body.append(.smooth([p + Pt(q * l, up), p + Pt(0, -h), p + Pt(-q * l * 0.75, -up), p + Pt(-q * l * 1.35, -h - up + wag), p + Pt(-q * l * 1.25, h - up + wag), p + Pt(-q * l * 0.7, 0.8 - up), p + Pt(0, h)], closed: true))
            shine.append(R.lines([(p + Pt(q * l * 0.6, up * 0.5 - 0.6), p + Pt(-q * l * 0.5, -up * 0.5 - 0.6))]))
        }
        b.fill(R.all(body), RGBA("#8FC9D8", 0.85)); b.stroke(R.all(shine), RGBA("#F2FEFF", 0.85), 1.3)
    }

    private static func kelp(_ b: Brush, _ x: Double, _ n: Int, _ tall: Double, _ t: Double, back: Bool) {
        let c = back ? RGBA("#2B7A6B") : RGBA("#3E9B6A")
        for i in 0..<n {
            let f = Double(i), foot = Pt(x + (f - Double(n - 1) / 2) * 17, 590), h = tall * (0.62 + 0.38 * dice(f + x))
            func at(_ q: Double) -> Pt { foot + Pt((16 * sin(t * 0.55 + q * 3.1 + f * 1.3) + 9 * sin(q * 9 + f)) * q, -h * q) }
            let stem = (0...6).map { at(Double($0) / 6) }
            b.fill(.ribbon(stem, width: { 6.5 * (1 - $0 * 0.75) }), .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.15), 1)], from: foot, to: foot + Pt(0, -h)))
            var leaves: [Outline] = []
            for k in 1..<7 {
                let q = Double(k) / 7, p = at(q), s = k % 2 == 0 ? 1.0 : -1, w = 22 * (1 - q * 0.45), up = -11 + 4 * sin(t * 0.7 + q * 5 + f)
                leaves.append(.smooth([p, p + Pt(s * w * 0.5, up - 5), p + Pt(s * w, up - 3), p + Pt(s * w * 0.55, up + 5)], closed: true))
            }
            b.fill(R.all(leaves), .linear([Stop(c.darker(0.4), 0), Stop(c.lighter(back ? 0.05 : 0.22), 1)], from: foot, to: foot + Pt(0, -h)))
        }
    }

    private static func floor(_ b: Brush, _ t: Double) {
        var o = Outline.smooth([Pt(1210, 568), Pt(1290, 556), Pt(1380, 570), Pt(1480, 580), Pt(1590, 572), Pt(1690, 556), Pt(1770, 562), Pt(1850, 552)])
        o.steps += [.line(Pt(1850, 616)), .line(Pt(1210, 616)), .close]
        b.fill(o, .linear([Stop(sand.mix(RGBA("#4FA3B2"), 0.42), 0), Stop(sand.mix(RGBA("#1F5C72"), 0.5).darker(0.2), 1)], from: Pt(0, 552), to: Pt(0, 610)))
        let combed = (0..<4).map { i -> Outline in
            let f = Double(i), y = 578 + f * 8
            return .smooth((0...8).map { n -> Pt in let u = Double(n); return Pt(1220 + u * 78, y + 2.4 * sin(u * 1.7 + f * 2)) })
        }
        b.stroke(R.all(combed), RGBA("#FFF3CF", 0.12), 1.5)
        // Rocks, with a cave somebody lives in.
        func rock(_ p: [Pt], _ c: RGBA) {
            let top = p.map(\.y).min()!, mid = p.map(\.x).reduce(0, +) / Double(p.count)
            b.fill(.smooth(p, closed: true), .radial([Stop(c.lighter(0.3), 0), Stop(c, 0.45), Stop(c.darker(0.5), 1)], center: Pt(mid - 14, top + 6), radius: 96))
        }
        let stone = RGBA("#47697A")
        rock([Pt(1632, 588), Pt(1638, 534), Pt(1664, 498), Pt(1700, 488), Pt(1734, 512), Pt(1752, 552), Pt(1756, 590)], stone)
        rock([Pt(1600, 592), Pt(1606, 560), Pt(1630, 548), Pt(1656, 562), Pt(1662, 592)], stone.lighter(0.08))
        b.fill(.smooth([Pt(1674, 590), Pt(1674, 556), Pt(1694, 540), Pt(1716, 554), Pt(1720, 590)], closed: true), RGBA("#0A2231"))
        let blink = (t * 0.17).truncatingRemainder(dividingBy: 1) > 0.94 ? 0.15 : 1, look = 1.8 * sin(t * 0.35)
        b.fill(R.all([.ellipse(Pt(1689, 568), 4.6, 4.6 * blink), .ellipse(Pt(1704, 568), 4.6, 4.6 * blink)]), RGBA("#FFF4C9"))
        if blink == 1 { b.fill(R.all([.circle(Pt(1689 + look, 568.5), 2.2), .circle(Pt(1704 + look, 568.5), 2.2)]), RGBA("#0A1620")) }
        rock([Pt(1330, 584), Pt(1338, 552), Pt(1366, 536), Pt(1398, 548), Pt(1410, 582)], stone.darker(0.08))
        // Branching coral, a brain coral, a fan and some anemones.
        coral(b, Pt(1356, 548), 46, RGBA("#FF8E72"), t); coral(b, Pt(1732, 540), 40, RGBA("#F277A6"), t + 3)
        let br = Pt(1448, 580), pink = RGBA("#E7A45C")
        b.fill(.smooth([br + Pt(-28, 6), br + Pt(-26, -14), br + Pt(-8, -26), br + Pt(14, -23), br + Pt(28, -8), br + Pt(28, 6)], closed: true), .radial([Stop(pink.lighter(0.35), 0), Stop(pink, 0.5), Stop(pink.darker(0.45), 1)], center: br + Pt(-8, -18), radius: 42))
        let folds = (0..<3).map { i -> Outline in
            let y = br.y - 16 + Double(i) * 7
            return .smooth((0...6).map { n -> Pt in Pt(br.x - 20 + Double(n) * 7, y + (n % 2 == 0 ? 2.4 : -2.4)) })
        }
        b.stroke(R.all(folds), pink.darker(0.4).alpha(0.7), 1.8)
        for (x, c) in [(1536.0, "#B58CFF"), (1584, "#7FE8D2")] {
            let foot = Pt(x, 590), ink = RGBA(c)
            b.fill(.ellipse(foot + Pt(0, 0), 15, 7), ink.darker(0.4))
            let arms = (0..<9).map { i -> Outline in
                let k = Double(i) - 4, l = 24 - abs(k) * 1.8, lean = k * 9.2 + 4 * sin(t * 0.9 + k * 0.7)
                return .smooth([foot + Pt(k * 7, -2), foot + Pt(k * 8.6, -l * 0.6), foot + Pt(lean, -l)])
            }
            b.stroke(R.all(arms), ink, 4); b.stroke(R.all(arms), ink.lighter(0.5).alpha(0.5), 1.2)
        }
        // A starfish and pebbles, right up by the glass.
        let star = Pt(1500, 597)
        let points = (0..<10).map { i -> Pt in let d = Pt.polar(Double(i) * .pi / 5 - .pi / 2, i % 2 == 0 ? 13 : 5.5); return star + Pt(d.x, d.y * 0.6) }
        b.fill(.smooth(points, closed: true), RGBA("#FFB35C"))
        let pebbles = (0..<16).map { i -> Outline in
            let f = Double(i), at = Pt(1250 + f * 36 + 14 * dice(f), 592 + 9 * dice(f + 5))
            return .ellipse(at, 4 + 5 * dice(f + 11), 2.5 + 2.5 * dice(f + 13))
        }
        b.fill(R.all(pebbles), RGBA("#51737E"))
    }

    private static func coral(_ b: Brush, _ p: Pt, _ h: Double, _ c: RGBA, _ t: Double) {
        var o: [Outline] = [], tips: [Pt] = []
        for i in 0..<5 {
            let a = (Double(i) - 2) * 0.42 + 0.02 * sin(t * 0.6 + Double(i)), l = h * (1 - 0.1 * abs(Double(i) - 2)), top = p + Pt(sin(a) * l, -cos(a) * l), mid = p + (top - p) * 0.5
            o.append(.smooth([p, mid + Pt(cos(a) * 3, 0), top])); tips.append(top)
            let s = i % 2 == 0 ? 1.0 : -1, e = mid + Pt(sin(a + s * 0.75) * l * 0.36, -cos(a + s * 0.75) * l * 0.36)
            o.append(.smooth([mid, e])); tips.append(e)
        }
        b.stroke(R.all(o), c.darker(0.38), 8.5); b.stroke(R.all(o), c, 5.5)
        b.fill(R.rivets(tips, 3.6), c.lighter(0.45))
    }

    private static func bubbles(_ b: Brush, _ t: Double) {
        var o: [Outline] = [], shine: [Outline] = []
        for i in 0..<20 {
            let f = Double(i), q = (t * (0.055 + 0.03 * dice(f)) + dice(f + 3)).truncatingRemainder(dividingBy: 1), x = [1392.0, 1622, 1758][i % 3]
            let p = Pt(x + 10 * sin(q * 11 + f) + (dice(f + 6) - 0.5) * 18, 566 - 410 * q), r = 1.8 + 3.2 * dice(f + 9) * (0.6 + 0.5 * q)
            o.append(.circle(p, r)); shine.append(.circle(p + Pt(-r * 0.3, -r * 0.35), r * 0.25))
        }
        b.fill(R.all(o), RGBA("#C9F6FF", 0.13), glow: true); b.stroke(R.all(o), RGBA("#DDFBFF", 0.55), 0.9); b.fill(R.all(shine), RGBA.white.alpha(0.8))
    }

    /// Dinner: it spreads out from the hatch over the glass, and mostly gets eaten on the way down.
    private static func flakes(_ b: Brush, _ on: Double) {
        let age = (1 - on) * 9
        var o: [[Outline]] = [[], [], []]
        for i in 0..<46 {
            let f = Double(i), q = age - 0.2 - dice(f) * 3.4, long = 2.6 + 2.6 * dice(f + 2)
            guard q > 0, q < long else { continue }
            let p = Pt(1316 + 236 * dice(f + 5) + 7 * sin(q * 2.4 + f), 146 + q * (48 + 26 * dice(f + 8))), r = (2 + 1.6 * dice(f + 1)) * min(1, (long - q) * 3)
            let a = q * 2 + f
            o[i % 3].append(.polygon([p + .polar(a, r), p + .polar(a + 1.9, r * 0.8), p + .polar(a + 3.8, r)]))
        }
        for (n, c) in ["#FFB45C", "#FF7F63", "#FFE29A"].enumerated() where !o[n].isEmpty { b.fill(R.all(o[n]), RGBA(c)) }
    }

    /// Brass round the glass, and what you see in the glass itself.
    static func frame(_ b: Brush) {
        let g = CabinDecks.glass, x = g.x.lowerBound, y = g.y.lowerBound, w = g.x.upperBound - x, h = g.y.upperBound - y, c = R.brass.darker(0.08)
        let edge = Outline.box(x, y, w, h, 54)
        for i in 1...8 { b.stroke(edge, RGBA("#02101A", 0.05), Double(i) * 6) }
        for (a, n, k) in [(0.0, 26.0, 0.05), (46.0, 9.0, 0.045)] {
            let l = x + 120 + a, foot = max(x + 4, l - 180), side = max(x + 4, l + n - 180)
            b.fill(.polygon([Pt(l, y), Pt(l + n, y), Pt(side, y + h), Pt(foot, y + h)]), RGBA("#E9FCFF", k), glow: true)
        }
        b.stroke(.box(x - 8, y - 4, w + 20, h + 18, 60), RGBA.black.alpha(0.4), 24)
        b.stroke(.box(x - 10, y - 10, w + 20, h + 20, 62), .linear([Stop(c.lighter(0.35), 0), Stop(c, 0.3), Stop(c.darker(0.5), 1)], from: Pt(x, y - 20), to: Pt(x + 120, y + h + 20)), 22)
        b.stroke(edge, c.darker(0.62), 3)
        b.stroke(.box(x - 18, y - 18, w + 36, h + 36, 68), c.lighter(0.55).alpha(0.55), 1.6)
        var studs: [Pt] = []
        for i in 0..<12 { let q = x + 60 + Double(i) * (w - 120) / 11; studs += [Pt(q, y - 10), Pt(q, y + h + 10)] }
        for i in 0..<8 { let q = y + 60 + Double(i) * (h - 120) / 7; studs += [Pt(x - 10, q), Pt(x + w + 10, q)] }
        b.fill(R.rivets(studs.map { $0 + Pt(0.8, 1.6) }, 4), RGBA.black.alpha(0.45)); b.fill(R.rivets(studs, 3.4), c.lighter(0.5))
    }

    /// The rest of the room: light from the glass, and soft things to land on.
    static func lounge(_ b: Brush, _ t: Double, _ s: CabinDecks.Scene) {
        b.fill(.ellipse(Pt(1530, 700), 330, 62), .fade(RGBA("#6FDBF5", 0.34), center: Pt(1530, 700), radius: 330), glow: true)
    }

    static func rug(_ b: Brush) {
        let c = Pt(1540, 716), blue = RGBA("#31536F")
        b.fill(.ellipse(c + Pt(0, 3), 197, 33), RGBA.black.alpha(0.3))
        b.fill(.ellipse(c, 194, 31), .linear([Stop(blue.darker(0.25), 0), Stop(blue.lighter(0.12), 1)], from: c + Pt(0, -31), to: c + Pt(0, 31)))
        b.stroke(.ellipse(c, 184, 27), RGBA("#F0DDB4", 0.85), 2.4)
        b.stroke(.ellipse(c, 168, 23), RGBA("#D9785F", 0.9), 5)
        let marks = (0..<9).map { i -> Outline in
            let k = Double(i) - 4, m = c + Pt(k * 29, 0), r = 1 - abs(k) * 0.08
            return .polygon([m + Pt(-10 * r, 0), m + Pt(0, -6 * r), m + Pt(10 * r, 0), m + Pt(0, 6 * r)])
        }
        b.fill(R.all(marks), RGBA("#F0DDB4", 0.6))
        func cushion(_ p: Pt, _ w: Double, _ a: Double, _ ink: RGBA) {
            R.shadow(b, p + Pt(0, 3), w * 0.95, 6)
            let n = b.at(p + Pt(0, -w * 0.52), scale: w, angle: a)
            n.fill(.smooth([Pt(-0.82, -0.5), Pt(0, -0.6), Pt(0.82, -0.5), Pt(0.96, 0), Pt(0.84, 0.5), Pt(0, 0.58), Pt(-0.84, 0.5), Pt(-0.96, 0)], closed: true), .radial([Stop(ink.lighter(0.28), 0), Stop(ink, 0.55), Stop(ink.darker(0.45), 1)], center: Pt(-0.2, -0.3), radius: 1.3))
            n.stroke(.smooth([Pt(-0.7, -0.36), Pt(0, -0.44), Pt(0.7, -0.36)]), ink.lighter(0.4).alpha(0.5), 0.05)
            n.fill(.circle(Pt(0, -0.02), 0.07), ink.darker(0.4))
        }
        cushion(Pt(1676, 676), 34, 0.06, RGBA("#C9705A")); cushion(Pt(1716, 682), 30, -0.24, RGBA("#D9A653")); cushion(Pt(1692, 652), 27, -0.1, RGBA("#4E8C9C"))
        cushion(Pt(1446, 672), 28, 0.12, RGBA("#6E6AA8"))
    }
}
