import Foundation

/// A sea's stage: puts things in it at their own distance, and keeps them under the water.
struct SeaStage {
    let b: Brush, p: SeaArt.Place
    /// Slower while you study.
    let t: Double
    /// One point of the drawing, on this screen.
    let u: Double
    /// 0 near the top, 1 where no daylight comes.
    let night: Double

    init(_ b: Brush, _ p: SeaArt.Place) {
        self.b = b.at(.zero, strength: p.quiet ? 0.78 : 1); self.p = p
        t = p.time * (p.quiet ? 0.45 : 1)
        u = max(0.85, min(1.7, p.size.x / 393))
        night = min(1, max(0, (p.depth - 100) / 1500))
    }

    var ink: RGBA { p.ink }
    var width: Double { p.size.x / u }
    /// The water here, nearly black: what everything fades towards.
    var dark: RGBA { p.ink.mix(RGBA("#061326"), 0.62).darker(0.5) }

    /// How bright a lamp is: next to nothing while you study.
    var glow: Double { p.quiet ? 0.5 : 1 }
    /// Something lit from inside. The dark doesn't dull it, only studying does.
    func lit(_ c: RGBA) -> RGBA { c.mix(dark, p.quiet ? 0.42 : 0) }

    /// A colour as it looks down here. `haze` is how much water is in between.
    func wet(_ c: RGBA, _ haze: Double = 0) -> RGBA { c.mix(dark, min(0.95, 0.14 + 0.3 * night + (p.quiet ? 0.3 : 0) + haze)) }

    /// Things one below the other. `up` and `down` say how far each reaches from its own middle, `draw` gets a brush at the left edge.
    func pass(every gap: Double, far: Double, from: Double = 0, up: Double, down: Double, _ draw: (Brush, Int) -> Void) {
        // When the surface comes into view, everything comes down with it.
        let shown = max(0, p.surface + 96), k = min(1, shown / 90)
        SeaArt.passing(p, every: gap * u, far: far, from: from * u + shown) { y, i in
            let top = y - up * u
            guard top < p.size.y, y + down * u > 0 else { return }
            let under = max(0, min(1, (top - p.surface) / 50)), s = 1 - k + k * under
            if s > 0.01 { draw(b.at(Pt(0, y), scale: u, strength: s), i) }
        }
    }

    /// The same, standing in at one side: 0 is the edge of the screen and x goes inwards.
    func edge(right: Bool, every gap: Double, far: Double, from: Double, up: Double, down: Double, _ draw: (Brush, Int) -> Void) {
        pass(every: gap, far: far, from: from, up: up, down: down) { b, i in draw(right ? b.at(Pt(width, 0), flip: true) : b, i) }
    }

    /// Light from the side the sub is on, fading into the dark at the edge of the screen.
    func side(_ c: RGBA, _ x: Double, _ w: Double) -> Paint {
        .linear([Stop(wet(c.darker(0.62)), 0), Stop(wet(c.darker(0.12)), 0.45), Stop(wet(c.lighter(0.22)), 0.8), Stop(wet(c.darker(0.2)), 1)], from: Pt(x, 0), to: Pt(x + w, 0))
    }
    func drop(_ c: RGBA, _ y: Double, _ h: Double, light: Double = 0.25, dark: Double = 0.55) -> Paint {
        .linear([Stop(wet(c.lighter(light)), 0), Stop(wet(c), 0.4), Stop(wet(c.darker(dark)), 1)], from: Pt(0, y), to: Pt(0, y + h))
    }
    /// A far shape: there at the top, gone at the bottom.
    func ghost(_ k: Double, _ y: Double, _ h: Double) -> Paint {
        let c = p.ink.mix(RGBA("#BFD8FF"), 0.25)
        return .linear([Stop(c.alpha(k), 0), Stop(c.alpha(k * 0.7), 0.5), Stop(c.alpha(0), 1)], from: Pt(0, y), to: Pt(0, y + h))
    }
}

extension Outline {
    func placed(_ at: Pt, _ scale: Double = 1, angle: Double = 0, flip: Bool = false) -> Outline {
        let c = cos(angle) * scale, s = sin(angle) * scale, f = flip ? -1.0 : 1.0
        func m(_ p: Pt) -> Pt { let x = p.x * f; return Pt(at.x + x * c - p.y * s, at.y + x * s + p.y * c) }
        return Outline(steps.map {
            switch $0 {
            case .move(let a): .move(m(a))
            case .line(let a): .line(m(a))
            case .curve(let a, let b, let c): .curve(m(a), m(b), m(c))
            case .close: .close
            }
        })
    }

    /// A round-topped window or door, standing on y.
    static func archway(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Outline {
        let r = w / 2, k = r * 0.55
        return Outline([.move(Pt(x, y)), .line(Pt(x, y - h + r)), .curve(Pt(x, y - h + r - k), Pt(x + r - k, y - h), Pt(x + r, y - h)),
                        .curve(Pt(x + r + k, y - h), Pt(x + w, y - h + r - k), Pt(x + w, y - h + r)), .line(Pt(x + w, y)), .close])
    }
}

/// Story Sea: a library that sank, with everybody still up reading.
extension SeaArt {
    private static let gold = RGBA("#E8BE6A"), page = RGBA("#F3E6C8"), lamplit = RGBA("#FFD27A"), wine = RGBA("#B8405A")

    static func stories(_ b: Brush, _ p: Place) {
        let s = SeaStage(b, p), W = s.width
        s.pass(every: 430, far: 0.84, from: 330, up: 210, down: 230) { shelves($0, s, $1) }
        s.pass(every: 300, far: 0.62, from: 40, up: 150, down: 150) { loosePages($0, s, $1) }
        s.pass(every: 330, far: 0.5, from: 330, up: 60, down: 70) { b, i in
            let left = i % 2 == 0, x = left ? 88 + 22 * sin(s.t * 0.13) : W - 92 + 22 * sin(s.t * 0.11 + 2)
            flying(b.at(Pt(x, 8 * sin(s.t * 0.5 + Double(i))), scale: 0.62 + 0.24 * any(i, 3), angle: left ? 0.22 : -0.25), s, i)
        }
        for right in [false, true] {
            s.edge(right: right, every: 640, far: 0.16, from: right ? 560 : 350, up: 330, down: 200) { b, i in
                switch (right, i % 2 == 0) {
                case (false, true): towers(b, s, i)
                case (false, false): inkwell(b, s)
                case (true, true): theatre(b, s)
                case (true, false): castle(b, s)
                }
            }
        }
        s.pass(every: 640, far: 0.3, from: 135, up: 50, down: 50) { b, i in
            paperBoat(b.at(Pt(W - 62 + 10 * sin(s.t * 0.21), 5 * sin(s.t * 0.7)), scale: 1.05, angle: 0.09 * sin(s.t * 0.6), flip: i % 2 == 0), s)
        }
    }

    /// Bookcases as tall as buildings, a long way off.
    private static func shelves(_ b: Brush, _ s: SeaStage, _ i: Int) {
        var books: [Outline] = [], lights: [Outline] = [], bands: [(Pt, Pt)] = []
        var x = -14.0, n = 0
        while x < s.width + 10 {
            let k = i * 31 + n, w = 15 + 20 * any(k, 1), side = abs(x + w / 2 - s.width / 2) / (s.width / 2)
            let h = 60 + 115 * side * side + 60 * any(k, 2), lean = any(k, 5) < 0.2 ? 0.1 : 0.0
            books.append(Outline.box(0, -h, w - 2, h + 220, 3).placed(Pt(x, 0), angle: lean))
            for f in [0.1, 0.16, 0.7] { bands.append((Pt(x + 2 + lean * h * (1 - f), -h * (1 - f)), Pt(x + w - 4 + lean * h * (1 - f), -h * (1 - f)))) }
            if w > 22, side > 0.35 { for r in 0..<3 where any(k + r, 7) < 0.7 { lights.append(.archway(x + w / 2 - 3, -h * 0.75 + Double(r) * 26, 5, 9)) } }
            x += w; n += 1
        }
        b.fill(CabinRooms.all(books), s.ghost(0.2, -210, 400))
        b.stroke(CabinRooms.lines(bands), s.ghost(0.22, -210, 330), 1.4)
        b.fill(CabinRooms.all(lights), lamplit.alpha(0.42), glow: true)
    }

    private static func loosePages(_ b: Brush, _ s: SeaStage, _ i: Int) {
        var sheets: [Outline] = [], print: [(Pt, Pt)] = []
        for n in 0..<6 {
            let k = i * 11 + n, f = Double(n), edge = any(k, 1) * 0.27, x = (n % 2 == 0 ? edge : 1 - edge) * s.width
            let at = Pt(x + 12 * sin(s.t * 0.3 + f * 2), -140 + f * 50 + 9 * sin(s.t * 0.4 + f)), a = any(k, 2) * 6 + 0.35 * sin(s.t * 0.33 + f * 1.7), w = 7 + 4 * any(k, 3), h = w * 1.35, curl = 4 * sin(s.t * 0.5 + f)
            sheets.append(Outline([.move(Pt(-w, -h)), .curve(Pt(-w * 0.3, -h - curl), Pt(w * 0.3, -h + curl), Pt(w, -h)), .line(Pt(w, h)), .curve(Pt(w * 0.3, h + curl), Pt(-w * 0.3, h - curl), Pt(-w, h)), .close]).placed(at, angle: a))
            for r in 0..<4 { let y = -h * 0.55 + Double(r) * h * 0.36, c = Pt.polar(a, w * 0.62), d = Pt.polar(a + .pi / 2, y); print.append((at + d - c, at + d + c * (r == 3 ? 0.1 : 1))) }
        }
        b.fill(CabinRooms.all(sheets), s.wet(page, 0.2).alpha(0.75))
        b.stroke(CabinRooms.lines(print), s.wet(s.ink.darker(0.4), 0.1).alpha(0.7), 0.9)
    }

    /// An open book, flapping along like a ray.
    private static func flying(_ b: Brush, _ s: SeaStage, _ i: Int) {
        let flap = sin(s.t * 1.1 + Double(i) * 1.3) * (s.p.quiet ? 0.5 : 1), cover = i % 2 == 0 ? wine : s.ink.darker(0.15)
        func wing(_ o: Double, _ long: Double, _ deep: Double) -> Outline {
            var both: [Outline] = []
            for m in [-1.0, 1.0] {
                let tip = Pt(m * long, -14 * flap + o), mid = Pt(m * long * 0.5, -17 + o - 5 * flap)
                both.append(Outline([.move(Pt(0, -deep * 0.5 + o)), .curve(mid + Pt(-m * 10, -deep * 0.5), mid + Pt(m * 8, -deep * 0.5), tip + Pt(0, -deep * 0.42)),
                                     .line(tip + Pt(m * 5, deep * 0.5)), .curve(mid + Pt(m * 12, deep * 0.55), mid + Pt(-m * 8, deep * 0.6), Pt(0, deep * 0.62 + o)), .close]))
            }
            return CabinRooms.all(both)
        }
        b.stroke(.smooth([Pt(0, 20), Pt(3 * sin(s.t + 1), 38), Pt(6 * sin(s.t * 1.1), 54), Pt(5 * sin(s.t * 1.1 - 1), 70)]), s.wet(gold), 3)
        b.fill(wing(5, 52, 44), s.drop(cover, -20, 50))
        b.fill(wing(0, 48, 38), .linear([Stop(s.wet(page.darker(0.25)), 0), Stop(s.wet(page), 0.3), Stop(s.wet(page.darker(0.5)), 0.5), Stop(s.wet(page), 0.7), Stop(s.wet(page.darker(0.25)), 1)], from: Pt(-50, 0), to: Pt(50, 0)))
        var rows: [Outline] = []
        for m in [-1.0, 1.0] { for r in 0..<4 { let y = -13 + Double(r) * 7; rows.append(.smooth([Pt(m * 8, y - 4), Pt(m * 24, y - 6 - 5 * flap), Pt(m * 41, y - 1 - 12 * flap)])) } }
        b.stroke(CabinRooms.all(rows), s.wet(RGBA("#6A5A6E")).alpha(0.6), 1.1)
    }

    // MARK: At the edges

    /// A piece of the library's shelf, still screwed to nothing.
    private static func shelf(_ b: Brush, _ s: SeaStage, _ w: Double) {
        let wood = RGBA("#8A5A3C").mix(s.ink, 0.25)
        b.fill(.smooth([Pt(-20, 14), Pt(w * 0.8, 14), Pt(w * 0.66, 34), Pt(w * 0.36, 46), Pt(w * 0.3, 78), Pt(w * 0.06, 108), Pt(-20, 120)], closed: true), .linear([Stop(s.wet(wood.darker(0.25)), 0), Stop(s.wet(wood.darker(0.55)), 0.5), Stop(s.wet(wood.darker(0.8)).alpha(0.4), 1)], from: Pt(0, 14), to: Pt(0, 122)))
        b.stroke(.smooth((0...16).map { (n: Int) -> Pt in let a = Double(n) * 0.52; return Pt(w * 0.3, 40) + .polar(a - 1, 18 - Double(n) * 1.05) }), s.wet(gold.darker(0.25)), 2.4)
        b.fill(.box(-20, 0, w + 20, 15, 4), s.drop(wood.lighter(0.12), 0, 15))
        b.stroke(CabinRooms.lines([(Pt(-10, 2), Pt(w - 5, 2))]), s.wet(gold.lighter(0.3)), 1.4)
    }

    /// A book lying down, its spine to you.
    private static func lying(_ b: Brush, _ s: SeaStage, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: RGBA, pages: Bool = false) {
        if pages {
            b.fill(.box(x, y - h + 3, w - 6, h - 6, 2), s.side(page.darker(0.1), x, w))
            var l: [(Pt, Pt)] = []
            for r in 1..<4 { let q = y - h + 3 + (h - 6) * Double(r) / 4; l.append((Pt(x, q), Pt(x + w - 8, q))) }
            b.stroke(CabinRooms.lines(l), s.wet(page.darker(0.55)).alpha(0.6), 0.9)
            b.fill(CabinRooms.all([.box(x, y - h, w, 4.5, 2), .box(x, y - 4.5, w, 4.5, 2)]), s.side(c, x, w))
        } else {
            b.fill(.box(x, y - h, w, h, 5), s.side(c, x, w))
            b.fill(.box(x, y - h, w, h, 5), .linear([Stop(RGBA.white.alpha(0.2), 0), Stop(RGBA.white.alpha(0), 0.3), Stop(RGBA.black.alpha(0.4), 1)], from: Pt(0, y - h), to: Pt(0, y)))
            b.fill(CabinRooms.all([0.62, 0.68, 0.92].map { .box(x + w * $0, y - h, 3, h, 1) }), s.drop(gold, y - h, h))
        }
    }

    /// A book standing up, tall as a house, with people living in its spine.
    private static func standing(_ b: Brush, _ s: SeaStage, _ w: Double, _ h: Double, _ c: RGBA, _ seed: Int) {
        let deep = w * 0.42
        b.fill(.polygon([Pt(w, 0), Pt(w, -h), Pt(w + deep, -h + 9), Pt(w + deep, -8)]), .linear([Stop(s.wet(c.darker(0.5)), 0), Stop(s.wet(c.darker(0.15)), 1)], from: Pt(w, 0), to: Pt(w + deep, 0)))
        b.fill(.polygon([Pt(4, -h - 3), Pt(w * 0.5, -h - 10), Pt(w + deep - 2, -h + 7), Pt(w, -h + 2)]), s.wet(page.darker(0.1)))
        b.fill(Outline([.move(Pt(0, 0)), .line(Pt(0, -h)), .curve(Pt(w * 0.3, -h - 7), Pt(w * 0.7, -h - 7), Pt(w, -h)), .line(Pt(w, 0)), .curve(Pt(w * 0.7, 5), Pt(w * 0.3, 5), Pt(0, 0)), .close]), s.side(c, 0, w))
        var bands: [Outline] = [], windows: [Outline] = [], bars: [(Pt, Pt)] = []
        let floors = max(3, Int(h / 52)), high = h / Double(floors)
        for f in 0...floors {
            let y = min(-7, -h + 9 + Double(f) * high)
            bands.append(Outline([.move(Pt(-1, y)), .curve(Pt(w * 0.3, y - 6), Pt(w * 0.7, y - 6), Pt(w + 1, y)), .line(Pt(w + 1, y + 5)), .curve(Pt(w * 0.7, y - 1), Pt(w * 0.3, y - 1), Pt(-1, y + 5)), .close]))
            guard f < floors else { continue }
            if f == 1 { continue }
            let many = w > 44 ? 2 : 1
            for n in 0..<many where any(seed + f * 5 + n, 4) < 0.86 {
                let x = w * (many == 1 ? 0.5 : 0.3 + 0.4 * Double(n)) - 5.5, y2 = y + high - 11
                windows.append(.archway(x, y2, 11, 23)); bars.append((Pt(x + 5.5, y2), Pt(x + 5.5, y2 - 23))); bars.append((Pt(x, y2 - 10), Pt(x + 11, y2 - 10)))
            }
        }
        let y = -h + 9 + high
        b.fill(.box(w * 0.14, y + 6, w * 0.72, high - 14, 2), s.wet(c.darker(0.6)))
        b.stroke(CabinRooms.all([.box(w * 0.2, y + 9, w * 0.6, high - 20, 1), CabinRooms.lines([(Pt(w * 0.32, y + 18), Pt(w * 0.68, y + 18)), (Pt(w * 0.38, y + 25), Pt(w * 0.62, y + 25))])]), s.wet(gold), 1.2)
        b.fill(CabinRooms.all(bands), s.side(gold, 0, w))
        b.light(Pt(w * 0.5, -h * 0.4), h * 0.42, lamplit.alpha(0.24 * s.glow))
        b.fill(CabinRooms.all(windows), .linear([Stop(s.lit(lamplit.lighter(0.4)), 0), Stop(s.lit(RGBA("#FFA94F")), 1)], from: Pt(0, -h), to: Pt(0, 0)))
        b.stroke(CabinRooms.lines(bars), s.wet(c.darker(0.7)), 1.2)
    }

    private static func ribbon(_ b: Brush, _ s: SeaStage, _ at: Pt, _ long: Double, _ c: RGBA) {
        let pts = (0...6).map { (n: Int) -> Pt in let f = Double(n) / 6; return at + Pt(9 * f * sin(s.t * 0.7 - f * 4), long * f) }
        b.fill(.ribbon(pts) { _ in 7 }, s.drop(c, at.y, long, light: 0.2, dark: 0.35))
    }

    private static func towers(_ b: Brush, _ s: SeaStage, _ i: Int) {
        shelf(b, s, 122)
        lying(b, s, -20, 0, 136, 24, s.ink.darker(0.25)); lying(b, s, -20, -24, 122, 17, wine, pages: true); lying(b, s, -20, -41, 130, 20, RGBA("#3F7A78").mix(s.ink, 0.2))
        standing(b.at(Pt(38, -60), angle: 0.13), s, 42, 176, wine.mix(s.ink, 0.15), i * 7 + 2)
        standing(b.at(Pt(-22, -60), angle: 0.035), s, 56, 262, s.ink.darker(0.12), i * 7)
        ribbon(b, s, Pt(92, -48), 82, gold)
    }

    /// Where the ink for all of it came from.
    private static func inkwell(_ b: Brush, _ s: SeaStage) {
        shelf(b, s, 116)
        lying(b, s, -20, 0, 128, 22, s.ink.darker(0.1)); lying(b, s, -20, -22, 116, 18, RGBA("#C98A3C"), pages: true)
        let q = b.at(Pt(44, -96), angle: 0.2 + 0.02 * sin(s.t * 0.4))
        let vane = Outline.smooth([Pt(0, 30), Pt(-13, -20), Pt(-26, -80), Pt(-24, -150), Pt(2, -214), Pt(20, -168), Pt(25, -110), Pt(15, -40)], closed: true)
        q.fill(vane, .linear([Stop(s.wet(page.darker(0.35)), 0), Stop(s.wet(page), 0.5), Stop(s.wet(s.ink.lighter(0.4)), 1)], from: Pt(-26, 0), to: Pt(26, -40)))
        var barbs: [Outline] = []
        for n in 0..<11 { let y = -10 - Double(n) * 17, w = 11 + 12 * sin(Double(n) * 0.29); barbs.append(.smooth([Pt(0, y), Pt(-w * 0.6, y - 9), Pt(-w, y - 22)])); barbs.append(.smooth([Pt(0, y), Pt(w * 0.55, y - 9), Pt(w * 0.92, y - 22)])) }
        q.stroke(CabinRooms.all(barbs), s.wet(s.ink.darker(0.3)).alpha(0.5), 1.1)
        q.stroke(.smooth([Pt(0, 52), Pt(-1, -60), Pt(2, -206)]), s.wet(gold), 2.6)
        let glass = Outline.smooth([Pt(-6, -40), Pt(-10, -70), Pt(12, -92), Pt(26, -98), Pt(62, -98), Pt(78, -92), Pt(98, -70), Pt(94, -40)], closed: true)
        b.fill(glass, .linear([Stop(s.wet(s.ink.darker(0.7)), 0), Stop(s.wet(s.ink.darker(0.35)), 0.6), Stop(s.wet(s.ink.lighter(0.35)), 0.93), Stop(s.wet(s.ink), 1)], from: Pt(-10, 0), to: Pt(98, 0)))
        b.fill(.smooth([Pt(0, -44), Pt(0, -64), Pt(44, -70), Pt(88, -64), Pt(86, -44)], closed: true), s.wet(RGBA("#120E30")).alpha(0.85))
        b.fill(.box(20, -108, 48, 13, 4), s.side(gold, 20, 48))
        b.stroke(.smooth([Pt(84, -78), Pt(90, -66), Pt(89, -50)]), RGBA.white.alpha(0.55), 3)
        // The ink that got away.
        for n in 0..<2 {
            let f = Double(n), pts = (0...7).map { (m: Int) -> Pt in let g = Double(m) / 7; let sway: Double = 15 * g * sin(s.t * 0.5 - g * 5 + f * 2), x: Double = 66 + 26 * f + g * 22, y: Double = -106 - g * (120 + 40 * f); return Pt(x + sway, y) }
            b.fill(.ribbon(pts) { 3 + 13 * $0 * (1 - $0 * 0.4) }, .linear([Stop(s.ink.lighter(0.2).alpha(0.6), 0), Stop(s.ink.alpha(0), 1)], from: pts[0], to: pts[7]), glow: true)
        }
    }

    /// Somebody's balcony. They've been standing under it since 1597.
    private static func theatre(_ b: Brush, _ s: SeaStage) {
        let oak = RGBA("#6B432C"), plaster = RGBA("#E9D9B4").mix(s.ink, 0.12), thatch = RGBA("#C9974A")
        b.fill(.smooth([Pt(-20, 50), Pt(92, 50), Pt(74, 84), Pt(34, 112), Pt(-20, 150)], closed: true), .linear([Stop(s.wet(oak.darker(0.2)), 0), Stop(s.wet(oak.darker(0.75)).alpha(0.5), 1)], from: Pt(0, 50), to: Pt(0, 150)))
        b.fill(.box(-20, -196, 112, 250, 3), .linear([Stop(s.wet(plaster.darker(0.6)), 0), Stop(s.wet(plaster), 0.85), Stop(s.wet(plaster.darker(0.2)), 1)], from: Pt(-20, 0), to: Pt(92, 0)))
        // Down in the yard, a door left open.
        b.fill(.archway(18, 50, 46, 76), .linear([Stop(s.lit(RGBA("#FFB45C")), 0), Stop(s.wet(RGBA("#7A3320")), 1)], from: Pt(0, -26), to: Pt(0, 50)))
        b.stroke(CabinRooms.lines([(Pt(-20, 50), Pt(92, 50)), (Pt(88, -196), Pt(88, 50)), (Pt(8, -40), Pt(8, 50)), (Pt(72, -40), Pt(72, 50)), (Pt(72, 20), Pt(88, -6)), (Pt(-10, 20), Pt(8, -6)), (Pt(8, -196), Pt(8, -172)), (Pt(-20, -172), Pt(92, -172)), (Pt(30, -172), Pt(44, -196)), (Pt(60, -172), Pt(46, -196))]), s.wet(oak.darker(0.2)), 7)
        // The stage, lit
        b.fill(.archway(6, -58, 76, 108), .radial([Stop(s.lit(lamplit.lighter(0.35)), 0), Stop(s.lit(RGBA("#F08A3C")), 0.45), Stop(s.lit(RGBA("#5A1E2A")), 1)], center: Pt(44, -104), radius: 82))
        var folds: [Outline] = []
        for (x, m) in [(6.0, 1.0), (82.0, -1.0)] { folds.append(.smooth([Pt(x, -160), Pt(x + m * 30, -158), Pt(x + m * 24, -122), Pt(x + m * 8, -100), Pt(x + m * 14, -58), Pt(x, -58)], closed: true)) }
        b.fill(CabinRooms.all(folds), s.drop(wine, -160, 100))
        b.fill(.smooth([Pt(2, -168), Pt(86, -168), Pt(86, -146), Pt(72, -138), Pt(58, -147), Pt(44, -138), Pt(30, -147), Pt(16, -138), Pt(2, -146)], closed: true), s.drop(wine.lighter(0.1), -168, 30))
        b.stroke(.smooth([Pt(2, -145), Pt(16, -137), Pt(30, -146), Pt(44, -137), Pt(58, -146), Pt(72, -137), Pt(86, -145)]), s.wet(gold), 2)
        // The rail
        var posts: [Outline] = []
        for n in 0..<9 { let x = -14 + Double(n) * 14; posts.append(.smooth([Pt(x - 2, -76), Pt(x - 4.5, -60), Pt(x - 1.5, -50), Pt(x - 3, -42), Pt(x + 3, -42), Pt(x + 1.5, -50), Pt(x + 4.5, -60), Pt(x + 2, -76)], closed: true)) }
        b.fill(CabinRooms.all(posts), s.side(RGBA("#B07A4C"), -20, 124))
        b.fill(CabinRooms.all([.box(-20, -82, 126, 8, 3), .box(-20, -44, 130, 11, 3)]), s.side(RGBA("#A06A40"), -20, 128))
        b.fill(CabinRooms.all([Outline.polygon([Pt(88, -34), Pt(106, -34), Pt(88, -8)]), .polygon([Pt(-6, -34), Pt(12, -34), Pt(2, -10)])]), s.wet(oak))
        // Thatch
        b.fill(.smooth([Pt(-24, -262), Pt(20, -258), Pt(60, -238), Pt(112, -188), Pt(104, -180), Pt(-24, -184)], closed: true), .linear([Stop(s.wet(thatch.darker(0.55)), 0), Stop(s.wet(thatch), 0.7), Stop(s.wet(thatch.lighter(0.2)), 1)], from: Pt(-20, -190), to: Pt(80, -250)))
        var straw: [(Pt, Pt)] = []
        for n in 0..<13 { let x = -16 + Double(n) * 9.6; straw.append((Pt(x * 0.55, -250 + x * 0.2), Pt(x, -184))) }
        b.stroke(CabinRooms.lines(straw), s.wet(thatch.darker(0.5)).alpha(0.6), 1.5)
        let flag = (0...5).map { (n: Int) -> Pt in let f = Double(n); return Pt(22 + f * 9, -300 + 3 * sin(s.t * 1.6 - f) * f / 3 + f) }
        b.stroke(CabinRooms.lines([(Pt(22, -254), Pt(22, -314))]), s.wet(gold), 2.4)
        b.fill(.ribbon(flag) { 22 * (1 - $0) + 1 }, s.wet(wine.lighter(0.15)))
        b.light(Pt(48, -100), 100, lamplit.alpha(0.3 * s.glow))
        // A lantern on a hook
        b.stroke(.smooth([Pt(92, -156), Pt(108, -160), Pt(110, -148)]), s.wet(oak.darker(0.4)), 2.4)
        b.fill(.box(104, -148, 12, 17, 3), s.lit(lamplit.lighter(0.4)))
        b.light(Pt(110, -139), 34, lamplit.alpha(0.6 * s.glow))
    }

    /// Open it at page one and up it pops.
    private static func castle(_ b: Brush, _ s: SeaStage) {
        let paper = s.ink.lighter(0.45), back = s.ink.darker(0.2)
        b.light(Pt(34, -90), 150, lamplit.alpha(0.22 * s.glow))
        func keep(_ x: Double, _ w: Double, _ h: Double) -> Outline {
            var pts: [Pt] = [Pt(x, 0), Pt(x, -h)]
            let n = 3, step = w / Double(n * 2 - 1)
            for k in 0..<n { let l = x + Double(k) * 2 * step; pts += [Pt(l, -h - 9), Pt(l + step, -h - 9), Pt(l + step, -h)]; if k < n - 1 { pts.append(Pt(l + 2 * step, -h)) } }
            pts.append(Pt(x + w, 0))
            return .polygon(pts)
        }
        func roof(_ x: Double, _ w: Double, _ h: Double, _ up: Double) -> Outline { .polygon([Pt(x - 5, -h), Pt(x + w / 2, -h - up), Pt(x + w + 5, -h)]) }
        b.fill(CabinRooms.all([keep(-16, 34, 196), keep(44, 24, 150)]), s.drop(back, -205, 200))
        b.fill(CabinRooms.all([roof(-16, 34, 204, 66), roof(44, 24, 158, 48)]), s.drop(wine, -270, 130))
        b.fill(CabinRooms.all([keep(-20, 70, 112), keep(70, 25, 92)]), .linear([Stop(s.wet(paper), 0), Stop(s.wet(paper.darker(0.5)), 1)], from: Pt(60, -120), to: Pt(0, 0)))
        b.fill(roof(70, 25, 100, 50), s.drop(gold, -150, 50))
        var lit: [Outline] = [.archway(18, 0, 26, 42)]
        for (x, y) in [(-6.0, -160.0), (6, -160), (-6, -130), (6, -130), (52, -122), (-8, -66), (8, -66), (28, -70), (78, -60), (78, -30)] { lit.append(.archway(x, y, 8, 15)) }
        b.fill(CabinRooms.all(lit), .linear([Stop(s.lit(lamplit.lighter(0.4)), 0), Stop(s.lit(RGBA("#FFA94F")), 1)], from: Pt(0, -180), to: Pt(0, 0)))
        let wave = 4 * sin(s.t * 1.4)
        b.stroke(CabinRooms.lines([(Pt(1, -270), Pt(1, -292)), (Pt(56, -206), Pt(56, -224))]), s.wet(gold), 1.8)
        b.fill(CabinRooms.all([.polygon([Pt(1, -292), Pt(24, -286 + wave), Pt(1, -279)]), .polygon([Pt(56, -224), Pt(74, -219 - wave), Pt(56, -213)])]), s.wet(gold))
        // The book it lives in
        b.fill(Outline([.move(Pt(-24, 26)), .line(Pt(-24, 6)), .curve(Pt(20, -8), Pt(80, -12), Pt(122, 0)), .line(Pt(130, 20)), .curve(Pt(90, 10), Pt(30, 16), Pt(-24, 32)), .close]), s.side(page, -24, 152))
        var edges: [Outline] = []
        for r in 0..<4 { let y = Double(r) * 4.5; edges.append(Outline([.move(Pt(-24, 10 + y)), .curve(Pt(24, -4 + y), Pt(84, -7 + y), Pt(124, 4 + y))])) }
        b.stroke(CabinRooms.all(edges), s.wet(page.darker(0.5)).alpha(0.7), 1)
        b.fill(Outline([.move(Pt(-24, 30)), .curve(Pt(30, 14), Pt(90, 8), Pt(132, 18)), .line(Pt(134, 27)), .curve(Pt(90, 18), Pt(30, 26), Pt(-24, 44)), .close]), s.side(wine, -24, 156))
        b.fill(.smooth([Pt(-24, 40), Pt(70, 24), Pt(60, 56), Pt(20, 84), Pt(-24, 110)], closed: true), .linear([Stop(s.wet(RGBA("#4A2A3A")), 0), Stop(s.dark.alpha(0.2), 1)], from: Pt(0, 30), to: Pt(0, 110)))
        ribbon(b, s, Pt(96, 18), 74, gold)
    }

    private static func paperBoat(_ b: Brush, _ s: SeaStage) {
        let c = page
        b.fill(.polygon([Pt(0, -34), Pt(-19, 4), Pt(0, 4)]), s.wet(c.darker(0.3)))
        b.fill(.polygon([Pt(0, -34), Pt(19, 4), Pt(0, 4)]), s.wet(c))
        b.fill(.polygon([Pt(-38, -8), Pt(-22, 17), Pt(22, 17), Pt(38, -8), Pt(12, 2), Pt(-12, 2)]), .linear([Stop(s.wet(c.darker(0.4)), 0), Stop(s.wet(c), 0.5), Stop(s.wet(c.darker(0.1)), 1)], from: Pt(-38, 0), to: Pt(38, 0)))
        b.stroke(CabinRooms.lines([(Pt(-22, 6), Pt(16, 6)), (Pt(-20, 10), Pt(20, 10)), (Pt(4, -14), Pt(9, -14)), (Pt(4, -8), Pt(12, -8)), (Pt(4, -2), Pt(14, -2))]), s.wet(s.ink.darker(0.4)).alpha(0.6), 1.1)
        b.light(Pt(26, -14), 26, lamplit.alpha(0.55 * s.glow))
        b.fill(.circle(Pt(26, -13), 3), s.lit(lamplit.lighter(0.5)))
    }
}
