import Foundation

/// The sea a year is told in. It's one long column of water, a screen for each page, and the camera sinks through it.
/// Like `World`, it knows nothing about SwiftUI: `advance` moves it on, `draw` paints it.
final class YearScene {
    var size = Pt(393, 852)
    /// Reduce Motion: pages fade into each other and nothing travels.
    var calm = false
    let year: Year
    let pages: [Year.Page]

    private(set) var page = 0
    private var from = 0
    private var cam = 0.0, camSpeed = 0.0
    /// How long the page has been here.
    private(set) var age = 0.0
    private(set) var time = 0.0
    private var sub = Pt(196, 600), subSpeed = Pt.zero, subScale = 50.0, aim = 0.0
    private var swell = Swell()
    private var bubbles = Bubbles()
    private var specks: [(x: Double, y: Double, z: Double, tint: Double)] = []
    private var dice = Seed(2026)
    private var last: Double?
    private let look: StrayLook?
    private let parade: [Species]
    private let tint: RGBA

    init(_ y: Year) {
        year = y
        pages = y.pages.isEmpty ? [.poster] : y.pages
        look = y.stray.map { StrayLook(id: $0.id, stage: $0.stage, color: $0.color) }
        // The deepest few, with the star of it kept for the middle.
        parade = Array(y.met.filter { $0 != y.star }.sorted { $0.from > $1.from }.prefix(6))
        tint = RGBA(y.favourite?.color ?? Year.plain)
        specks = (0..<64).map { _ in (dice.unit(), dice.unit(), dice.range(0.25...1), dice.unit()) }
        for _ in 0..<60 { move(1 / 60) }
        age = 0
    }

    // MARK: Moving

    func show(_ i: Int) {
        guard i != page, pages.indices.contains(i) else { return }
        from = page
        page = i
        age = 0
    }

    func advance(to t: Double) {
        let dt = last.map { min(0.1, max(0, t - $0)) } ?? 0
        last = t
        let n = max(1, Int((dt * 60).rounded(.up)))
        for _ in 0..<n { move(dt / Double(n)) }
    }

    /// Straight to a moment on a page, for pictures.
    func jump(to p: Year.Page, after seconds: Double) {
        show(pages.firstIndex(of: p) ?? 0)
        cam = Double(page); camSpeed = 0
        sub = home(pages[page]) - Pt(0, size.y * 0.3)
        for _ in 0..<Int(seconds * 60) { move(1 / 60) }
    }

    private func move(_ dt: Double) {
        time += dt
        age += dt
        if calm { cam = Double(page) } else {
            camSpeed += ((Double(page) - cam) * 14 - camSpeed * 7.2) * dt
            cam += camSpeed * dt
        }
        let p = pages[page], goal = home(p)
        if calm { sub = goal; subSpeed = .zero } else {
            subSpeed = subSpeed + ((goal - sub) * 9 - subSpeed * 5.2) * dt
            sub = sub + subSpeed * dt
        }
        subScale += (hull(p) - subScale) * (calm ? 1 : min(1, dt * 2.4))
        aim += ((p == .stray ? -0.95 : 0) - aim) * min(1, dt * 2.6)
        swell.step(to: pages.first == .hours ? size.y * (0.53 - cam) : nil, held: true, dt, calm: calm)
        if !calm, p == .deepest || abs(camSpeed) > 0.25 { bubbles.trail(sub + Pt(0, -subScale), speed: 160 + rush * 700, dt, &dice) }
        bubbles.step(dt, time, surface: swell.at)
        let fall = calm ? 1.5 : 7 + camSpeed * size.y * 0.75 + rush * 900
        for i in specks.indices {
            specks[i].y -= fall * specks[i].z / size.y * dt
            if specks[i].y < -0.03 { specks[i].y += 1.06; specks[i].x = dice.unit() }
            if specks[i].y > 1.03 { specks[i].y -= 1.06 }
        }
    }

    /// The plunge on the deepest dive's page: fast at first, then it settles.
    private var rush: Double { calm || pages[page] != .deepest ? 0 : exp(-age * 0.95) }

    private func home(_ p: Year.Page) -> Pt {
        let bob = calm ? 0 : sin(time * 0.8) * 5
        let at: Pt = switch p {
        case .hours: Pt(0.5, 0.77)
        case .reached: Pt(0.5, 0.79)
        case .deepest: Pt(0.5, 0.65)
        case .stray: Pt(0.24, 0.53)
        case .subject: Pt(0.5, 0.67)
        case .animals: Pt(0.18, 0.88)
        case .when: Pt(0.5, 0.95)
        case .poster: Pt(0.5, 1.3)
        }
        return Pt(size.x * at.x, size.y * at.y + bob)
    }

    private func hull(_ p: Year.Page) -> Double {
        let r = min(54, size.x * 0.137)
        return switch p { case .animals: r * 0.55; case .when: r * 0.6; case .stray: r * 0.85; case .deepest: r * 1.12; default: r }
    }

    // MARK: Drawing

    private static let water: [(RGBA, RGBA)] = [("#1A7AA8", "#0A3E60"), ("#0E527A", "#06283F"), ("#093653", "#041B2C"), ("#07233C", "#03111E"), ("#081A33", "#030B18"), ("#0A1230", "#040817"), ("#0C0D26", "#040511"), ("#0A081B", "#03030A")]
        .map { (RGBA($0.0), RGBA($0.1)) }

    static func shade(_ k: Double) -> (RGBA, RGBA) {
        let x = max(0, min(1, k)) * Double(water.count - 1), i = min(water.count - 2, Int(x)), q = x - Double(i)
        return (water[i].0.mix(water[i + 1].0, q), water[i].1.mix(water[i + 1].1, q))
    }

    private static func ease(_ x: Double) -> Double { let k = max(0, min(1, x)); return k * k * (3 - 2 * k) }
    /// The same number between 0 and 1 for the same thing, every time.
    private static func any(_ f: Double) -> Double { let x = sin(f * 12.9898 + 4.1) * 43758.5453; return x - x.rounded(.down) }

    func draw(_ b: Brush) {
        let W = size.x, H = size.y, deep = cam / Double(max(1, pages.count - 1))
        let (top, low) = Self.shade(deep)
        let sea: Paint = .linear([Stop(top, 0), Stop(low, 0.62), Stop(low.darker(0.55), 1)], from: Pt(0, max(0, swell.at)), to: Pt(0, H))
        if swell.shows {
            swell.sky(b, size, time, daylight: 0.42, water: top)
            swell.boat(b, W / 2, time)
            swell.water(b, size, time, sea, daylight: 0.6)
        } else {
            b.fill(.box(0, 0, W, H, 0), sea)
        }
        shafts(b, max(0, 1 - deep * 3.2))
        snow(b, near: false)
        // The page that's here, and the one that's leaving.
        if calm {
            let k = Self.ease(age / 0.5)
            if k < 1, from != page { back(b.at(.zero, strength: 1 - k), pages[from], 9) }
            back(b.at(.zero, strength: k), pages[page], 9)
        } else {
            for i in pages.indices where abs(Double(i) - cam) < 1 { back(b.at(Pt(0, (Double(i) - cam) * H)), pages[i], i == page ? age : 9) }
        }
        line(b)
        SubArt.draw(b.at(sub, scale: subScale, angle: calm ? 0 : max(-0.4, min(0.4, subSpeed.x * 0.0012)) + sin(time * 0.7) * 0.03), time,
                    .init(lamp: 1, thrust: calm ? 0 : min(1, 0.12 + rush), cone: 0.8, aim: aim, focus: pages[page] == .stray ? 0.7 : 0))
        if pages[page] == .stray, let look { bow(b.at(.zero, strength: calm ? Self.ease(age / 0.5) : 1), look, calm ? 9 : age) }
        if !calm { bubbles.draw(b) }
        snow(b, near: true)
    }

    private func shafts(_ b: Brush, _ k: Double) {
        guard k > 0.01 else { return }
        let from = max(0, swell.at + 12)
        for i in 0..<6 {
            let f = Double(i), sway = calm ? 0 : sin(time * 0.2 + f * 1.7) * 16, x = size.x * (0.02 + f * 0.19) + sway, w = 13 + 14 * abs(sin(f * 2.1)), long = size.y * (0.36 + 0.14 * abs(sin(f * 1.3)))
            for (g, a) in [(2.2, 0.04), (1.4, 0.05), (0.7, 0.05)] {
                b.fill(.polygon([Pt(x - w * g, from), Pt(x + w * g, from), Pt(x + w * g * 2 + 70, from + long), Pt(x - w * g * 1.3 + 70, from + long)]),
                       .linear([Stop(RGBA("#BFEBFF", a * k), 0), Stop(RGBA("#BFEBFF", a * k * 0.4), 0.5), Stop(RGBA("#BFEBFF", 0), 1)], from: Pt(x, from), to: Pt(x + 70, from + long)), glow: true)
            }
        }
    }

    private func snow(_ b: Brush, near: Bool) {
        let fast = calm ? 0 : max(rush * 1.2, abs(camSpeed) * 0.8)
        for s in specks where (s.z > 0.82) == near {
            let p = Pt(s.x * size.x, s.y * size.y)
            guard p.y > swell.at + 16 else { continue }
            let glows = s.tint < 0.2, a = glows ? 0.4 + 0.3 * sin(time * 1.3 + s.tint * 90) : 0.12 + s.z * 0.2, r = 0.5 + s.z * 1.1
            let c = glows ? RGBA(s.tint < 0.12 ? "#7CF5E0" : "#8FB8FF") : RGBA("#C9DCEB")
            if fast > 0.12 { b.stroke(Outline([.move(p), .line(p + Pt(0, 70 * fast * s.z))]), c.alpha(min(0.7, a)), r * 1.2, glow: true) } else { b.fill(.circle(p, r), c.alpha(a), glow: true) }
        }
    }

    /// The line up to the boat. On the second page it's the whole year: every dive a bead on it.
    private func line(_ b: Brush) {
        guard pages[page] != .poster, pages[page] != .when else { return }
        let ring = sub + Pt(0, SubArt.ring.y * subScale), top = swell.shows ? swell.at + 4 : -20
        guard ring.y > top else { return }
        b.stroke(.smooth([ring, Pt((ring.x + size.x / 2) / 2, top + (ring.y - top) * 0.5), Pt(size.x / 2, top)]),
                 .linear([Stop(RGBA("#A9C4DA", 0.75), 0), Stop(RGBA("#A9C4DA", swell.shows ? 0.5 : 0), 1)], from: ring, to: Pt(size.x / 2, swell.shows ? top : max(ring.y - size.y * 0.42, 0))), 1.3)
    }

    // MARK: The pages

    private func back(_ b: Brush, _ p: Year.Page, _ a: Double) {
        switch p {
        case .hours, .poster: break
        case .reached: beads(b, a)
        case .deepest: cliffs(b)
        case .stray: stage(b)
        case .subject: flood(b, a)
        case .animals: animals(b, a)
        case .when: strings(b, a)
        }
    }

    /// Every dive, let down one after the other, in its subject's colour.
    private func beads(_ b: Brush, _ a: Double) {
        let all = year.beads, n = min(26, all.count)
        guard n > 0 else { return }
        let top = size.y * 0.42, end = size.y * 0.79 - subScale * 1.5, gap = min(22, (end - top) / Double(n))
        for i in 0..<n {
            // Longer years are told by an even handful.
            let one = all[i * all.count / n], k = Self.ease((a - 0.5 - Double(n - i) * 0.06) * 2.4)
            guard k > 0 else { continue }
            let y = end - Double(n - 1 - i) * gap, r = 2.2 + min(90, Double(one.minutes)) / 90 * 4.4, c = RGBA(one.color)
            // They wind round the line, some behind it and some in front.
            let turn = Double(i) * 0.62 + (calm ? 0 : time * 0.35), p = Pt(size.x / 2 + cos(turn) * 24 * k, y)
            b.light(p, r * 5, c.alpha((0.38 + 0.16 * sin(turn)) * k))
            b.fill(.circle(p, r * k), .radial([Stop(c.lighter(0.7), 0), Stop(c, 0.55), Stop(c.darker(0.4), 1)], center: p + Pt(-r * 0.3, -r * 0.4), radius: r * 1.5))
        }
        // A ruler down each side.
        for i in 0..<18 {
            let y = size.y * 0.42 + Double(i) * size.y * 0.03, big = i % 5 == 0
            for x in [0.0, size.x] { b.stroke(Outline([.move(Pt(x, y)), .line(Pt(x + (x == 0 ? 1 : -1) * (big ? 20 : 10), y))]), RGBA("#CFE9F8", big ? 0.4 : 0.18), big ? 1.6 : 1) }
        }
    }

    private var fallen: Double { calm ? 0 : (1 - exp(-max(0, pages[page] == .deepest ? age : 9) * 0.95)) * 950 + time * 5 }

    /// Rock on both sides, going past fast and then slowly.
    private func cliffs(_ b: Brush) {
        for (layer, speed, wide, c) in [(0.0, 0.45, 0.25, RGBA("#0C2A42")), (1.0, 1.0, 0.13, RGBA("#04121F"))] {
            let step = 58.0, gone = fallen * speed, first = Int(gone / step), n = Int(size.y / step) + 4
            for side in [-1.0, 1.0] {
                let edge = side < 0 ? 0.0 : size.x
                let rock: [Pt] = (-1..<n).map { i in
                    let id = Double(first + i) + layer * 300 + (side < 0 ? 0 : 90)
                    return Pt(edge - side * size.x * wide * (0.35 + 0.95 * Self.any(id)), Double(i) * step - (gone - Double(first) * step))
                }
                var o = Outline.smooth(rock)
                o.steps += [.line(Pt(edge + side * 20, rock.last!.y)), .line(Pt(edge + side * 20, rock[0].y)), .close]
                b.fill(o, .linear([Stop(c.lighter(0.1), 0), Stop(c, 0.6), Stop(c.darker(0.4), 1)], from: Pt(edge - side * size.x * wide, 0), to: Pt(edge, 0)))
                b.stroke(.smooth(rock), RGBA("#7FB6D6", layer == 0 ? 0.1 : 0.22), 1.2, glow: true)
                // Something small lives on the ledges.
                for i in rock.indices where Self.any(Double(first + i) + layer * 77 + side * 13) > 0.62 {
                    let c = Glow.ink(Self.any(Double(first + i) * 3)), p = rock[i] + Pt(side * 5, 4)
                    b.light(p, 15, c.alpha(0.5)); b.fill(.circle(p, 1.8), c.lighter(0.5))
                }
            }
        }
    }

    private var floor: Double { size.y * 0.84 }

    private func stage(_ b: Brush) {
        let sand = Outline.smooth([Pt(-20, floor + 26), Pt(size.x * 0.2, floor + 12), Pt(size.x * 0.6, floor + 6), Pt(size.x * 0.85, floor + 14), Pt(size.x + 20, floor + 4)])
        b.fill(Outline(sand.steps + [.line(Pt(size.x + 20, size.y + 20)), .line(Pt(-20, size.y + 20)), .close]),
               .linear([Stop(RGBA("#2B4C63", 0.9), 0), Stop(RGBA("#0A1B2C"), 0.35), Stop(RGBA("#03070F"), 1)], from: Pt(0, floor), to: Pt(0, size.y)))
        // The lamp's pool of light on the sand.
        for i in 0..<7 { let k = 1 - Double(i) * 0.13; b.fill(.ellipse(Pt(size.x * 0.62, floor + 27), size.x * 0.3 * k, 15 * k), RGBA.lamp.alpha(0.045), glow: true) }
    }

    /// It swims in, stops in the light, and takes a bow. Then another, because nobody stopped it.
    private func bow(_ b: Brush, _ l: StrayLook, _ a: Double) {
        let r = min(62, size.x * 0.155), k = Self.ease((a - 0.5) / 1.7), spot = Pt(size.x * 0.62, floor - r * 1.42)
        let at = Pt(size.x * 1.3 + (spot.x - size.x * 1.3) * k, spot.y - sin(k * .pi) * 60 + (calm ? 0 : sin(time * 1.7) * 3))
        let turn = (a - 2.4).truncatingRemainder(dividingBy: 5.5), q = calm || a < 2.4 || turn > 1.7 ? 0 : pow(sin(turn / 1.7 * .pi), 0.8)
        let swims = k < 1 ? (1 - k) * -0.35 : 0
        StrayArt.draw(b.at(at + Pt(-q * r * 0.35, q * r * 0.32), scale: r, angle: swims - q * 0.62, squash: 1 - q * 0.12), l, time, .init(look: Pt(-0.35 - q * 0.3, 0.1 + q * 0.7), joy: k > 0.9 ? 1 : 0.3, glow: 1.3))
        // Applause.
        guard a > 2.6 else { return }
        for i in 0..<18 {
            let f = Double(i), life = ((a - 2.6) * 0.3 + Self.any(f)).truncatingRemainder(dividingBy: 1), p = at + Pt((Self.any(f + 9) - 0.5) * r * 4, r - life * r * 3.6)
            let s = sin(life * .pi), c = i % 3 == 0 ? RGBA.lamp : Glow.ink(Self.any(f + 40))
            b.light(p, 9, c.alpha(0.5 * s)); b.fill(.circle(p, 1.2 + Self.any(f + 3) * 1.8), c.lighter(0.4).alpha(s), glow: true)
        }
    }

    /// The favourite's colour takes over the water, and a ring round the sub shows how much of the time was its.
    private func flood(_ b: Brush, _ a: Double) {
        let k = Self.ease((a - 0.3) / 1.8), c = Pt(size.x * 0.5, size.y * 0.67), W = size.x, H = size.y
        b.fill(.box(0, 0, W, H, 0), .radial([Stop(tint.alpha(0.62 * k), 0), Stop(tint.darker(0.3).alpha(0.42 * k), 0.4), Stop(tint.darker(0.55).alpha(0.3 * k), 0.75), Stop(tint.alpha(0), 1)], center: c, radius: max(1, H * 1.15 * k)))
        for i in 0..<4 {
            let f = Double(i), p = (0...7).map { j -> Pt in
                let q = Double(j) / 7
                return Pt(W * (0.02 + f * 0.32) + sin(q * 4.5 + time * 0.5 + f * 2) * W * 0.12, H * (1.05 - 0.9 * q))
            }
            for wide in [0.34, 0.2, 0.09] { b.fill(.ribbon(p) { W * wide * (0.3 + 0.7 * sin(.pi * $0)) }, .linear([Stop(tint.lighter(0.3).alpha(0), 0), Stop(tint.lighter(0.3).alpha(0.085 * k), 0.5), Stop(tint.alpha(0), 1)], from: Pt(0, H), to: Pt(0, H * 0.15)), glow: true) }
        }
        let share = year.favourite?.share ?? 0, r = min(54, W * 0.137) * 2.15, lit = Self.ease((a - 0.9) / 1.6) * share
        for i in 0..<60 {
            let q = Double(i) / 60, on = q < lit - 1e-9 || (share > 0.995 && lit > 0.98), p = c + .polar(q * 2 * .pi - .pi / 2, r + (on && !calm ? sin(time * 2 + q * 40) * 1.6 : 0))
            if on { b.light(p, 11, tint.lighter(0.25).alpha(0.5)) }
            b.fill(.circle(p, on ? 3.1 : 1.5), on ? tint.lighter(0.62) : RGBA.white.alpha(0.24))
        }
    }

    /// Everyone you met goes by, behind whoever lives deepest.
    private func animals(_ b: Brush, _ a: Double) {
        let W = size.x, H = size.y, long = W + 150.0
        for (i, s) in parade.enumerated() {
            let f = Double(i), lane = f / Double(max(1, parade.count)), v = calm ? 0 : 20 + 7 * Self.any(f)
            let x = (lane * long + 30 + time * v).truncatingRemainder(dividingBy: long) - 75
            let y = H * (i % 2 == 0 ? 0.435 : 0.83) + Double(i % 3) * 20 + (calm ? 0 : sin(time * 0.8 + f * 2) * 9)
            SpeciesArt.draw(b.at(Pt(x, y), scale: 21 + 7 * Self.any(f + 5), strength: 0.8), s, time + f)
        }
        guard let s = year.star else { return }
        let k = Self.ease((a - 0.4) / 1.6), at = Pt(W * (0.5 + (1 - k) * -0.9) + (calm ? 0 : sin(time * 0.4) * 9), H * 0.635 + (calm ? 0 : sin(time * 0.9) * 7)), tall = s.plan == .jelly || s.plan == .squid
        b.light(at, W * 0.44, RGBA(s.color, 0.24))
        SpeciesArt.draw(b.at(at + Pt(s.plan == .eel ? 34 : 0, tall ? -30 : 0), scale: min(66, W * 0.165)), s, time)
    }

    /// How far down the strings on the "when" page may hang, and how far apart they are. The names go above them.
    static let hangs = 0.5, reach = 0.27
    func string(_ i: Int, of n: Int) -> Double { size.x * 0.08 + size.x * 0.84 * (Double(i) + 0.5) / Double(n) }

    /// The months as lanterns: the more time, the lower it hangs, and the best one is lit like yours.
    private func strings(_ b: Brush, _ a: Double) {
        guard let w = year.when, let most = w.bars.map(\.seconds).max(), most > 0 else { return }
        let top = size.y * Self.hangs
        for (i, bar) in w.bars.enumerated() {
            let k = Self.ease((a - 0.4 - Double(i) * 0.07) / 1.3), share = Double(bar.seconds) / Double(most), best = i == w.best
            let x = string(i, of: w.bars.count), y = top + 10 + size.y * Self.reach * share * k, sway = calm ? 0 : sin(time * 0.9 + Double(i) * 0.8) * 3 * share
            let p = Pt(x + sway, y), c = best ? RGBA.lamp : RGBA("#8FD3F2")
            b.stroke(.smooth([Pt(x, top), Pt(x + sway * 0.4, (top + y) / 2), p]), c.alpha(best ? 0.8 : 0.35), 1.2)
            guard bar.seconds > 0 else { b.fill(.circle(p, 1.8), RGBA.white.alpha(0.35)); continue }
            let r = (w.monthly ? 6.0 : 10) * (best ? 1.35 : 1)
            b.light(p, r * (best ? 7 : 4), c.alpha(best ? 0.7 : 0.4))
            // A small jelly of a lamp.
            b.fill(.smooth([Pt(p.x - r, p.y + r * 0.4), Pt(p.x - r * 0.85, p.y - r * 0.5), Pt(p.x, p.y - r), Pt(p.x + r * 0.85, p.y - r * 0.5), Pt(p.x + r, p.y + r * 0.4), Pt(p.x, p.y + r * 0.62)], closed: true),
                   .radial([Stop(c.lighter(0.75), 0), Stop(c, 0.55), Stop(c.darker(0.35), 1)], center: p, radius: r * 1.3))
            for j in -1...1 {
                let f = Double(j), t = calm ? 0 : sin(time * 2 + f + Double(i)) * 1.6
                b.stroke(.smooth([Pt(p.x + f * r * 0.5, p.y + r * 0.55), Pt(p.x + f * r * 0.5 + t, p.y + r * 1.3), Pt(p.x + f * r * 0.55 - t, p.y + r * 2)]), c.lighter(0.3).alpha(0.55), 1, glow: true)
            }
        }
    }

    // MARK: The picture to share

    /// The whole year in one still: from the surface at the top to the dark at the bottom, where the words go.
    static func poster(_ b: Brush, _ size: Pt, _ y: Year) {
        let W = size.x, H = size.y, u = W / 360, t = 1.35
        b.fill(.box(0, 0, W, H, 0), .linear([Stop(RGBA("#2489B8"), 0), Stop(RGBA("#0E5882"), 0.14), Stop(RGBA("#08304E"), 0.32), Stop(RGBA("#061A33"), 0.52), Stop(RGBA("#050C1D"), 0.72), Stop(RGBA("#030510"), 1)], from: .zero, to: Pt(0, H)))
        for i in 0..<6 {
            let f = Double(i), x = W * (0.0 + f * 0.19), w = (11 + 13 * abs(sin(f * 2.1))) * u
            for (g, a) in [(2.2, 0.05), (1.3, 0.06), (0.6, 0.06)] {
                b.fill(.polygon([Pt(x - w * g, 0), Pt(x + w * g, 0), Pt(x + w * g * 2 + 60 * u, H * 0.42), Pt(x - w * g + 60 * u, H * 0.42)]),
                       .linear([Stop(RGBA("#D3F2FF", a), 0), Stop(RGBA("#D3F2FF", 0), 1)], from: Pt(x, 0), to: Pt(x + 60 * u, H * 0.42)), glow: true)
            }
        }
        let tint = RGBA(y.favourite?.color ?? Year.plain), sub = Pt(W * 0.5, H * 0.44)
        b.light(sub + Pt(0, H * 0.04), W * 0.72, tint.alpha(0.3))
        for i in 0..<90 {
            let f = Double(i), p = Pt(any(f) * W, H * (0.12 + 0.88 * any(f + 300))), c = i % 6 == 0 ? Glow.ink(any(f + 20)) : RGBA("#D5E8F5")
            b.fill(.circle(p, (0.5 + any(f + 60) * 1.1) * u), c.alpha(0.18 + 0.4 * any(f + 80)), glow: true)
        }
        // Friends, further away the smaller they are.
        let spots: [(Double, Double, Double, Bool)] = [(0.84, 0.335, 20, true), (0.15, 0.36, 18, false), (0.13, 0.555, 21, false), (0.88, 0.6, 18, true)]
        for (s, q) in zip(y.met.filter({ $0 != y.star }).sorted { $0.from > $1.from }, spots) { SpeciesArt.draw(b.at(Pt(W * q.0, H * q.1), scale: q.2 * u, flip: q.3, strength: 0.85), s, t + q.0 * 9) }
        // The line, with the year's dives on it.
        let hull = 43 * u, ring = sub + Pt(0, SubArt.ring.y * hull), n = min(18, y.beads.count)
        b.stroke(.smooth([ring, Pt(W * 0.5, 0)]), .linear([Stop(RGBA("#BFD9EA", 0.8), 0), Stop(RGBA("#BFD9EA", 0.25), 0.55), Stop(RGBA("#BFD9EA", 0), 0.8)], from: ring, to: Pt(W * 0.5, H * 0.12)), 1.1 * u)
        for i in 0..<n {
            let one = y.beads[i * y.beads.count / n], q = Double(n - 1 - i), r = (1.6 + min(90, Double(one.minutes)) / 90 * 2.6) * u, p = Pt(sub.x + cos(q * 0.7) * 11 * u, ring.y - (8 + q * 5.6) * u), c = RGBA(one.color)
            b.light(p, r * 4, c.alpha(0.45)); b.fill(.circle(p, r), c.lighter(0.35))
        }
        SubArt.draw(b.at(sub, scale: hull), t, .init(lamp: 1, thrust: 0.1, cone: 0.7))
        if let s = y.stray { StrayArt.draw(b.at(Pt(W * 0.755, H * 0.468), scale: 24 * u, angle: 0.1), StrayLook(id: s.id, stage: s.stage, color: s.color), t, .init(look: Pt(-0.6, 0), joy: 1, glow: 1.3)) }
        if let s = y.star { SpeciesArt.draw(b.at(Pt(W * 0.225 + (s.plan == .eel ? 14 * u : 0), H * 0.458), scale: 27 * u), s, t) }
    }
}
