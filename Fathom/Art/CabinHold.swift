import Foundation

/// What's under the floor, where the sub is cut open: lamps, pipes and things in boxes. Under the last deck there are windows in the
/// keel too, with the seabed going by. Small and quiet, since it's under everything else you look at.
enum CabinHold {
    typealias R = CabinRooms
    /// From the edge of the deck down to the bottom of the screen, and what everything in it stands on.
    static let top = 778.0, foot = 842.0, bay = 150.0

    enum Kind: Sendable { case crates, jars, barrels, crab, books, anchor, window }

    static func kind(_ n: Int, _ deck: Int) -> Kind {
        let list: [Kind] = switch deck {
        case CabinDecks.below: [.window, .barrels, .window, .crab, .window, .anchor, .window, .crates, .window, .jars]
        case CabinDecks.home: [.jars, .crates, .crab, .barrels, .books, .crates, .jars, .barrels, .anchor, .crates, .books]
        default: [.crates, .jars, .books, .barrels, .jars, .anchor]
        }
        return list[(n % list.count + list.count) % list.count]
    }

    static func draw(_ b: Brush, from: Double, to: Double, _ t: Double, deck: Int, _ s: CabinDecks.Scene) {
        let span = CabinDecks.spans[deck], a = max(from, span.lowerBound), z = min(to, span.upperBound)
        guard z > a else { return }
        b.fill(R.box(a, top - 6, z - a, 80, 0), .linear([Stop(RGBA("#1B120D"), 0), Stop(RGBA("#4A3020"), 0.45), Stop(RGBA("#38241A"), 0.84), Stop(RGBA("#1A110D"), 1)], from: Pt(0, top - 6), to: Pt(0, 852)))
        // Boards along the back.
        b.stroke(R.lines([800, 822].map { (Pt(a, $0), Pt(z, $0)) }), RGBA.black.alpha(0.2), 1.4)
        let first = Int((a / bay).rounded(.down)), last = Int((z / bay).rounded(.down))
        for n in first...last {
            let x = Double(n) * bay, m = x + bay / 2, k = kind(n, deck)
            if k != .window { lamp(b, Pt(m + (n % 2 == 0 ? -34 : 30), 797), t) }
            switch k {
            case .crates: crates(b, m, n)
            case .jars: jars(b, m, n, t)
            case .barrels: barrels(b, m)
            case .crab: crab(b, m, t, calm: s.calm)
            case .books: books(b, m)
            case .anchor: anchor(b, m)
            case .window: window(b, m, n, t, s)
            }
        }
        // The planks it all stands on, and the pipe over it.
        b.fill(R.box(a, foot, z - a, 14, 0), R.down(RGBA("#6A452C"), foot, 14, light: 0.22, dark: 0.55))
        for (c, w) in [(RGBA("#5E2F1B"), 7.0), (RGBA("#B5683C"), 4.4)] { b.stroke(R.lines([(Pt(a, 784), Pt(z, 784))]), c, w) }
        b.stroke(R.lines([(Pt(a, 782.8), Pt(z, 782.8))]), RGBA("#FFC79A", 0.6), 1)
        for n in first...(last + 1) { rib(b, Double(n) * bay) }
    }

    /// A beam holding the deck up, with a knee either side.
    private static func rib(_ b: Brush, _ x: Double) {
        let c = RGBA("#7A5236")
        b.fill(Outline([.move(Pt(x - 24, 776)), .curve(Pt(x - 10, 778), Pt(x - 6, 786), Pt(x - 6, 800)), .line(Pt(x - 6, 852)), .line(Pt(x + 6, 852)), .line(Pt(x + 6, 800)), .curve(Pt(x + 6, 786), Pt(x + 10, 778), Pt(x + 24, 776)), .close]),
               .linear([Stop(c.darker(0.5), 0), Stop(c.lighter(0.12), 0.45), Stop(c.darker(0.55), 1)], from: Pt(x - 8, 0), to: Pt(x + 8, 0)))
        b.fill(R.rivets([Pt(x, 793), Pt(x, 834)], 1.8), RGBA("#E8C58C", 0.7))
    }

    private static func lamp(_ b: Brush, _ p: Pt, _ t: Double) {
        let k = 0.94 + 0.06 * sin(t * 1.9 + p.x)
        b.light(p + Pt(0, 14), 72, RGBA("#FFB25A", 0.5 * k))
        b.stroke(R.lines([(p + Pt(0, -12), p + Pt(0, -4))]), RGBA("#1A120D"), 2)
        b.fill(.circle(p + Pt(0, 2), 5.4), .radial([Stop(RGBA("#FFFBE8"), 0), Stop(RGBA("#FFCB78"), 1)], center: p + Pt(0, 1), radius: 6))
        b.fill(.smooth([p + Pt(-6, -1), p + Pt(-3, -6), p + Pt(3, -6), p + Pt(6, -1)], closed: true), R.brass.darker(0.15))
        b.light(p + Pt(0, 2), 20, RGBA("#FFE0A4", 0.7 * k))
    }

    private static func crate(_ b: Brush, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: RGBA) {
        b.fill(R.box(x, y - h, w, h, 2), R.down(c, y - h, h, light: 0.22, dark: 0.35))
        b.stroke(R.lines([(Pt(x, y - h * 0.66), Pt(x + w, y - h * 0.66)), (Pt(x, y - h * 0.33), Pt(x + w, y - h * 0.33))]), RGBA.black.alpha(0.28), 1.1)
        b.stroke(R.box(x + 1.5, y - h + 1.5, w - 3, h - 3, 1.5), c.darker(0.4), 2.6)
        b.fill(R.rivets([Pt(x + 3, y - h + 3), Pt(x + w - 3, y - h + 3), Pt(x + 3, y - 3), Pt(x + w - 3, y - 3)], 1), RGBA("#FFE2B0", 0.7))
    }

    private static func crates(_ b: Brush, _ x: Double, _ n: Int) {
        crate(b, x - 6, foot, 40, 30, RGBA("#A8713F"))
        crate(b, x - 48, foot, 34, 24, RGBA("#8C5B34"))
        // Something orange, packed in straw.
        b.fill(R.all((0..<3).map { .circle(Pt(x - 40 + Double($0) * 9, foot - 27), 5) }), RGBA("#E8894A"))
        b.fill(R.all((0..<3).map { .circle(Pt(x - 41.5 + Double($0) * 9, foot - 29), 1.4) }), RGBA("#FFD9A8", 0.8))
        crate(b, x + 38, foot, 22, 18, RGBA("#4E7F86"))
    }

    private static func jars(_ b: Brush, _ x: Double, _ n: Int, _ t: Double) {
        let inks = ["#7DE3FF", "#8FF0B0", "#FF9FC0", "#FFD36E"].map { RGBA($0) }
        for i in 0..<4 {
            let f = Double(i), p = Pt(x - 45 + f * 29, foot), h = [26.0, 32, 22, 29][i], c = inks[(i + abs(n)) % 4], k = 0.8 + 0.2 * sin(t * 1.1 + f * 1.8 + Double(n))
            b.light(p + Pt(0, -h * 0.5), 26, c.alpha(0.42 * k))
            b.fill(R.box(p.x - 9, p.y - h, 18, h, 5), .linear([Stop(c.alpha(0.35), 0), Stop(c.alpha(0.75), 1)], from: p + Pt(0, -h), to: p))
            b.stroke(R.box(p.x - 9, p.y - h, 18, h, 5), RGBA.white.alpha(0.45), 1.1)
            b.fill(R.box(p.x - 7, p.y - h - 4, 14, 5, 1.5), RGBA("#B98A52"))
            b.fill(R.all((0..<3).map { j in let g = Double(j); return .circle(p + Pt(4.5 * sin(t * 0.7 + g * 2.2 + f), -h * (0.25 + 0.23 * g)), 1.5) }), RGBA.white.alpha(0.8 * k), glow: true)
        }
    }

    private static func barrels(_ b: Brush, _ x: Double) {
        for (dx, h, c) in [(-32.0, 34.0, RGBA("#8A5A36")), (4, 40, RGBA("#A06A3E"))] {
            let p = Pt(x + dx, foot), o = Outline.smooth([p + Pt(-12, 0), p + Pt(-16, -h / 2), p + Pt(-12, -h), p + Pt(12, -h), p + Pt(16, -h / 2), p + Pt(12, 0)], closed: true)
            b.fill(o, R.across(c, p.x - 16, 32))
            b.stroke(R.lines([-5.0, 5].map { (p + Pt($0, -h + 2), p + Pt($0, -2)) }), RGBA.black.alpha(0.22), 1)
            for y in [0.22, 0.78] { b.stroke(R.lines([(p + Pt(-14.5, -h * y), p + Pt(14.5, -h * y))]), RGBA("#C9CFD2", 0.75), 2.6) }
        }
        // Rope, coiled by somebody with time on their hands.
        for i in 0..<4 { let y = foot - 3 - Double(i) * 5; b.stroke(.ellipse(Pt(x + 45, y), 15 - Double(i), 4), RGBA("#6E5330"), 5); b.stroke(.ellipse(Pt(x + 45, y - 0.6), 15 - Double(i), 4), RGBA("#D9B77A"), 3) }
    }

    /// Asleep, with a blanket.
    private static func crab(_ b: Brush, _ x: Double, _ t: Double, calm: Bool) {
        crate(b, x + 28, foot, 30, 34, RGBA("#A8713F"))
        let q = sin(t * 1.3), p = Pt(x - 18, foot - 11), red = RGBA("#E5694E")
        b.fill(.ellipse(Pt(p.x, foot - 3), 34, 5), RGBA("#5E7FA8")); b.fill(.ellipse(Pt(p.x, foot - 4.6), 32, 4), RGBA("#86A9CF"))
        for s in [-1.0, 1] {
            b.stroke(R.all((0..<3).map { let f = Double($0); return .smooth([p + Pt(s * 13, 1 + f * 2), p + Pt(s * (21 + f), 0 + f * 3), p + Pt(s * (24 + f), 7 + f)]) }), red.darker(0.25), 2.4)
            b.fill(.ellipse(p + Pt(s * 24, -6), 7, 5.5), red); b.fill(.polygon([p + Pt(s * 25, -7), p + Pt(s * 32, -13), p + Pt(s * 33, -7)]), RGBA("#4A3020"))
            b.stroke(R.lines([(p + Pt(s * 6, -7), p + Pt(s * 7, -15))]), red.darker(0.1), 2)
            b.fill(.circle(p + Pt(s * 7, -16), 3.4), red.lighter(0.1)); b.stroke(.arc(p + Pt(s * 7, -17), 2.2, 0.3, .pi - 0.3), RGBA("#3A1712"), 1.1)
        }
        b.fill(.ellipse(p + Pt(0, -0.6 * q), 17, 10 + 0.7 * q), .linear([Stop(red.lighter(0.25), 0), Stop(red.darker(0.2), 1)], from: p + Pt(0, -10), to: p + Pt(0, 10)))
        b.stroke(.arc(p + Pt(0, 0), 3, 0.4, .pi - 0.4), RGBA("#7A2A1E"), 1.2)
        // Zs, one after another.
        for i in 0..<2 {
            let k = ((calm ? 0.05 : 0.16) * t + Double(i) / 2).truncatingRemainder(dividingBy: 1), z = Pt(p.x + 14 + 12 * k, p.y - 18 - 18 * k), r = 2.4 + 2 * k
            b.stroke(Outline([.move(z + Pt(-r, -r)), .line(z + Pt(r, -r)), .line(z + Pt(-r, r)), .line(z + Pt(r, r))]), RGBA("#FFF1D0", 0.85 * sin(.pi * k)), 1.5)
        }
    }

    private static func books(_ b: Brush, _ x: Double) {
        for (i, (w, dx, c)) in [(46.0, 0.0, "#B5533C"), (40, 3, "#3F7C86"), (44, -2, "#D9A653"), (34, 2, "#6E6AA8")].enumerated() {
            let y = foot - Double(i) * 8
            b.fill(R.box(x - 40 + dx, y - 8, w, 8, 1.5), R.down(RGBA(c), y - 8, 8)); b.fill(R.box(x - 40 + dx + w - 5, y - 6.4, 4, 4.8, 0), RGBA("#F6E9CC"))
        }
        // A sack of letters nobody's posted.
        let p = Pt(x + 34, foot)
        b.fill(.smooth([p + Pt(-19, 0), p + Pt(-21, -18), p + Pt(-9, -30), p + Pt(9, -30), p + Pt(21, -18), p + Pt(19, 0)], closed: true), R.across(RGBA("#C2A06C"), p.x - 21, 42))
        b.fill(.smooth([p + Pt(-8, -29), p + Pt(-12, -38), p + Pt(0, -35), p + Pt(12, -38), p + Pt(8, -29)], closed: true), RGBA("#D8B884"))
        b.stroke(R.lines([(p + Pt(-9, -30), p + Pt(9, -30))]), RGBA("#7A4A2E"), 2.4)
        b.fill(R.box(p.x - 8, p.y - 19, 16, 10, 1), RGBA("#FFF6E0")); b.stroke(Outline([.move(p + Pt(-8, -19)), .line(p + Pt(0, -13)), .line(p + Pt(8, -19))]), RGBA("#B98A52"), 1)
    }

    private static func anchor(_ b: Brush, _ x: Double) {
        let p = Pt(x - 20, foot - 4), c = RGBA("#93A6B0")
        for (o, w) in [(c.darker(0.45), 7.0), (c, 4.6)] {
            b.stroke(Outline([.move(p + Pt(0, -34)), .line(p)]), o, w)
            b.stroke(.arc(p + Pt(0, -18), 19, 0.25, .pi - 0.25), o, w)
            b.stroke(R.lines([(p + Pt(-10, -30), p + Pt(10, -30))]), o, w * 0.8)
            b.stroke(.circle(p + Pt(0, -40), 5), o, w * 0.6)
        }
        // Its chain, over a box.
        crate(b, x + 16, foot, 38, 22, RGBA("#8C5B34"))
        b.stroke(R.all((0..<8).map { let q = Double($0) / 7; return .ellipse(Pt(p.x + 6 + 52 * q, p.y - 40 + 22 * q + 16 * q * (1 - q)), 4.2, 2.8) }), c.lighter(0.1), 1.7)
    }

    /// The seabed, going by under the keel.
    private static func window(_ b: Brush, _ x: Double, _ n: Int, _ t: Double, _ s: CabinDecks.Scene) {
        let w = 118.0, l = x - w / 2, y = 793.0, h = 45.0, t = s.calm ? t * 0.4 : t, f = Double(n)
        let high = s.water.0.mix(RGBA("#35A9CC"), 0.7), low = s.water.1.mix(RGBA("#12557A"), 0.7)
        b.light(Pt(x, y + 20), 92, RGBA("#58D2F2", 0.3))
        b.fill(R.box(l, y, w, h, 16), .linear([Stop(high, 0), Stop(low, 1)], from: Pt(0, y), to: Pt(0, y + h)))
        // Sand, and what lives on it.
        b.fill(Outline([.move(Pt(l + 3, y + 35)), .curve(Pt(x - 30, y + 26), Pt(x - 12, y + 40), Pt(x + 8, y + 33)), .curve(Pt(x + 26, y + 27), Pt(x + 42, y + 34), Pt(l + w - 3, y + 31)), .curve(Pt(l + w - 3, y + 42), Pt(l + w - 8, y + h), Pt(l + w - 16, y + h)),
                         .line(Pt(l + 16, y + h)), .curve(Pt(l + 8, y + h), Pt(l + 3, y + 42), Pt(l + 3, y + 35)), .close]), RGBA("#D8BE8C").mix(low, 0.25))
        for i in 0..<3 {
            let g = Double(i), p = Pt(l + 18 + g * 7, y + 37), sway = 3 * sin(t * 0.9 + g + f)
            b.stroke(.smooth([p, p + Pt(sway * 0.4, -9), p + Pt(sway, -19 - g * 2)]), RGBA("#4FC08A"), 2.6)
        }
        let coral = Pt(l + w - 28, y + 36), pink = RGBA(["#FF8E7A", "#FFB35C", "#D58BFF"][(n % 3 + 3) % 3])
        b.stroke(R.all([.smooth([coral, coral + Pt(-2, -9), coral + Pt(-8, -16)]), .smooth([coral, coral + Pt(1, -10), coral + Pt(1, -20)]), .smooth([coral + Pt(0, -6), coral + Pt(7, -10), coral + Pt(9, -17)])]), pink, 4)
        // Two or three small fish, in no hurry.
        for i in 0..<3 {
            let g = Double(i), a = t * (0.16 + 0.05 * g) + g * 2.3 + f, right = cos(a) > 0
            let fish = b.at(Pt(x + 34 * sin(a), y + 11 + g * 6 + 1.5 * sin(t + g)), scale: 5.6 - g * 0.6, flip: !right), c = RGBA(["#FFC46B", "#FF8FA8", "#BFF2FF"][i])
            fish.fill(.ellipse(.zero, 1.2, 0.72), c); fish.fill(.polygon([Pt(-0.9, 0), Pt(-1.9, -0.7), Pt(-1.9, 0.7)]), c.darker(0.12)); fish.fill(.circle(Pt(0.62, -0.14), 0.17), RGBA("#10212C"))
        }
        b.stroke(Outline([.move(Pt(l + 14, y + 7)), .line(Pt(l + 44, y + 7))]), RGBA.white.alpha(0.4), 2)
        b.stroke(R.box(l, y, w, h, 16), R.brass.darker(0.45), 7); b.stroke(R.box(l, y, w, h, 16), R.brass, 4.4); b.stroke(R.box(l - 1, y - 1, w + 2, h + 2, 17), RGBA("#FFE9BE", 0.5), 0.9)
    }
}
