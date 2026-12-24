import Foundation

/// The reefs, side by side along one long seabed. It's drawn small at the top of the chapters and big when you go and look
/// around. It knows nothing about SwiftUI: `show` says what's there, `step` moves it on, `draw` paints it.
final class ReefScene {
    private final class Plant {
        var coral: Reef.Coral
        let body: ReefCoral
        let color: String
        let phase: Double
        var at = Pt.zero, scale = 1.0, tier = 0
        var glow: Double, strength: Double
        /// From a bud, 0, to all it can be, 1.
        var grown: Double
        /// Counts down from 1 while it lights up. Above 1 it's still about to.
        var bloom = 0.0
        init(_ c: Reef.Coral, _ body: ReefCoral, _ color: String, _ phase: Double) {
            coral = c; self.body = body; self.color = color; self.phase = phase
            glow = c.glow; grown = c.state == .bud ? 0 : 1; strength = c.aside ? 0.28 : 1
        }
    }

    private struct Ground {
        var id: UUID, x: Double, width: Double, tiers: Int, color: RGBA, seed: Double
        var plants: [Plant]
    }

    private struct Fish { var x, y, speed, size, phase: Double }

    /// Full screen, or a band across the top of a list.
    let whole: Bool
    var calm = false
    /// How far along the seabed we're looking, in points.
    var pan = 0.0
    var picked: UUID?
    /// When a chapter's coral last lit up for you, and somewhere to say that it just has.
    var seen: (UUID) -> Date? = { _ in nil }
    var bloomed: (Reef.Coral) -> Void = { _ in }

    private(set) var size = Pt(393, 168)
    private(set) var width = 393.0
    private var patches: [Reef.Patch] = []
    private var grounds: [Ground] = []
    private var plants: [UUID: Plant] = [:]
    private var fish: [Fish] = []
    private var bubbles = Bubbles()
    private var dice = Seed(77)
    private var t = 0.0, last: Double?

    init(whole: Bool) {
        self.whole = whole
        var s = Seed(4)
        fish = (0..<(whole ? 13 : 6)).map { i in
            let shoal = Double(i / 5)
            return Fish(x: 190 + shoal * 210 + s.range(-52...52), y: 0.3 + shoal * 0.17 + s.range(-0.07...0.07), speed: (i / 5) % 2 == 0 ? 15 : -11, size: s.range(3.4...5.6) * (whole ? 1.35 : 1), phase: s.range(0...6.28))
        }
    }

    private var unit: Double { whole ? 100 : 50 }
    /// The bottom of the front step.
    private var floor: Double { whole ? size.y * 0.72 : size.y - 20 }
    private var rise: Double { whole ? 80 : 33 }

    // MARK: What's there

    /// Cheap to call with what's already there. Anything that changed since gets there gradually.
    func show(_ patches: [Reef.Patch], size: Pt, now: Date = Date()) {
        guard patches != self.patches || size != self.size else { return }
        let moved = size != self.size || patches.map(\.id) != self.patches.map(\.id) || patches.map { $0.corals.map(\.id) } != self.patches.map { $0.corals.map(\.id) }
            || patches.map(\.color) != self.patches.map(\.color)
        self.patches = patches
        self.size = size
        if moved { settle() }
        for c in patches.flatMap(\.corals) {
            guard let p = plants[c.id] else { continue }
            let news = c.last != p.coral.last || moved
            p.coral = c
            if news, p.bloom == 0, c.state != .bud, Reef.isNews(c.last, seen: seen(c.id), at: now) { p.bloom = 1.25 }
        }
    }

    private func settle() {
        let unit = unit
        var x = 0.0, kept: [UUID: Plant] = [:]
        grounds = patches.map { patch in
            let plot = Reef.plot(patch.corals.map(\.id), unit: unit, named: whole)
            var s = Seed(patch.id)
            var g = Ground(id: patch.id, x: x, width: plot.width, tiers: plot.tiers, color: RGBA(patch.color), seed: s.range(0...6.28), plants: [])
            // A lone reef sits in the middle of what you can see.
            if patches.count == 1 { g.width = max(size.x, plot.width) } else if whole { g.width = max(size.x * 0.62, plot.width) }
            let inset = (g.width - plot.width) / 2
            for (c, spot) in zip(patch.corals, plot.spots) {
                var d = Seed(c.id)
                let phase = d.range(0...6.28)
                let p = plants[c.id].flatMap { $0.color == patch.color ? $0 : nil } ?? Plant(c, ReefCoral(c.id, color: g.color, simple: !whole), patch.color, phase)
                p.tier = spot.tier
                p.scale = unit * 0.5 * spot.size * (1 - 0.09 * Double(spot.tier)) * (whole ? 1 : 1.06)
                p.at = Pt(x + inset + spot.x, 0)
                p.at.y = ledge(g, spot.tier, p.at.x) + 2
                g.plants.append(p)
                kept[c.id] = p
            }
            x += g.width
            return g
        }
        plants = kept
        // Not enough to fill the view: the whole lot stands in the middle.
        let spare = size.x - x
        if spare > 0, !grounds.isEmpty {
            for i in grounds.indices { grounds[i].x += spare / 2; for p in grounds[i].plants { p.at.x += spare / 2 } }
        }
        width = max(size.x, x)
    }

    /// How high a step of a reef is here. It slopes away at both ends, and no two are the same.
    private func ledge(_ g: Ground, _ tier: Int, _ x: Double) -> Double {
        let k = max(-1, min(1, (x - g.x) / g.width * 2 - 1)), hump = 1 - pow(abs(k), 3.2)
        let bump = sin(x * 0.021 + g.seed + Double(tier) * 2.1) * 0.12 + sin(x * 0.047 + g.seed * 2 + Double(tier)) * 0.06
        return floor - rise * (0.32 + Double(tier) + bump) * hump
    }

    /// Whose reef is at this point on the seabed.
    func subject(at x: Double) -> UUID? { (grounds.last { $0.x <= x } ?? grounds.first)?.id }
    func reef(_ id: UUID?) -> (x: Double, width: Double)? { grounds.first { $0.id == id }.map { ($0.x, $0.width) } }
    /// Where a coral stands on the seabed.
    func place(of id: UUID?) -> Pt? { id.flatMap { plants[$0]?.at } }
    /// How much room a name has if there is any.
    var roomForNames: Double { unit * 1.42 }

    /// The coral at a point on the seabed, or as good as.
    func coral(at p: Pt) -> UUID? {
        let near = plants.values.map { q -> (Plant, Double) in
            let tall = q.coral.state == .bud ? 0.3 : 0.65
            return (q, Pt((p.x - q.at.x) / 0.95, p.y - (q.at.y - q.scale * tall)).length)
        }
        return near.filter { $0.1 < max(24, $0.0.scale * 1.05) }.min { $0.1 < $1.1 }?.0.coral.id
    }

    // MARK: Moving

    func advance(to now: Double) {
        defer { last = now }
        guard let last else { return }
        step(min(0.1, max(0, now - last)))
    }

    func step(_ dt: Double) {
        if !calm { t += dt }
        for p in plants.values {
            p.glow += (p.coral.glow - p.glow) * min(1, dt * 1.6)
            p.grown += ((p.coral.state == .bud ? 0 : 1) - p.grown) * min(1, dt * 2.4)
            p.strength += ((p.coral.aside ? 0.28 : 1) - p.strength) * min(1, dt * 6)
            guard p.bloom > 0, p.at.x > pan - 10, p.at.x < pan + size.x + 10 else { continue }
            let was = p.bloom
            p.bloom = max(0, p.bloom - dt * 0.42)
            if was > 1, p.bloom <= 1 {
                bloomed(p.coral)
                if !calm { bubbles.puff(p.at + Pt(0, -p.scale), whole ? 12 : 7, spread: p.scale * 0.7, &dice) }
            }
        }
        bubbles.step(dt, t, surface: -20)
    }

    // MARK: Drawing

    func draw(_ b: Brush) {
        if whole { water(b) }
        let sea = b.at(Pt(-pan, 0))
        for f in fish.enumerated() where f.offset % 2 == 0 { swim(b, f.element) }
        for g in grounds where g.x < pan + size.x + 60 && g.x + g.width > pan - 60 { reef(sea, g) }
        for f in fish.enumerated() where f.offset % 2 == 1 { swim(b, f.element) }
        bubbles.draw(sea)
        if whole { front(b) }
    }

    private func water(_ b: Brush) {
        let lit = grounds.first { $0.x + $0.width > pan + size.x / 2 }?.color ?? RGBA("#7FD6FF")
        b.fill(.box(0, 0, size.x, size.y, 0), .linear([Stop(RGBA("#1C6E98").mix(lit, 0.08), 0), Stop(RGBA("#0C4467").mix(lit, 0.05), 0.35), Stop(RGBA("#06263F"), 0.7), Stop(RGBA("#030F1B"), 1)], from: .zero, to: Pt(0, size.y)))
        for i in 0..<4 {
            let f = Double(i), x = size.x * (0.02 + 0.28 * f) + sin(t * 0.13 + f * 2) * 24, w = 20 + 13 * sin(f * 2.7 + 1)
            // Three thin ones on top of each other, for a soft edge.
            for k in [1, 0.72, 0.42] {
                b.fill(.polygon([Pt(x - w * k, -10), Pt(x + w * k, -10), Pt(x + w * 2.4 * k + 110, size.y * 0.74), Pt(x - w * 2.4 * k + 110, size.y * 0.74)]),
                       .linear([Stop(RGBA("#BFEBFF", 0.026 + 0.009 * sin(t * 0.4 + f)), 0), Stop(RGBA("#BFEBFF", 0), 1)], from: Pt(x, 0), to: Pt(x + 110, size.y * 0.74)), glow: true)
            }
        }
        // Hills a long way off. They go by more slowly.
        for (k, high, c) in [(0.18, 0.47, "#0A3654"), (0.38, 0.555, "#082B45")] {
            let line = (0...9).map { j -> Pt in
                let x = Double(j) / 9 * (size.x + 80) - 40, w = x + pan * k
                return Pt(x, size.y * high + sin(w * 0.011 + high * 40) * 30 + sin(w * 0.027 + high * 90) * 13)
            }
            b.fill(closed(line, down: size.y), .linear([Stop(RGBA(c, 0.9), 0), Stop(RGBA("#051D31", 0.5), 1)], from: Pt(0, size.y * high - 40), to: Pt(0, size.y * 0.8)))
        }
    }

    /// The sand at your own feet, too close for the light to reach.
    private func front(_ b: Brush) {
        let far = pan * 1.25
        let line = (0...8).map { j -> Pt in
            let x = Double(j) / 8 * (size.x + 60) - 30, w = x + far
            return Pt(x, size.y * 0.875 + sin(w * 0.012 + 1) * 16 + sin(w * 0.031) * 6)
        }
        b.fill(closed(line, down: size.y), .linear([Stop(RGBA("#0A2A3F"), 0), Stop(RGBA("#020A13"), 1)], from: Pt(0, size.y * 0.85), to: Pt(0, size.y)))
        var blades: [Step] = []
        let gap = 230.0, first = Int(((far - 60) / gap).rounded(.down))
        for i in first...(first + Int(size.x / gap) + 2) {
            var s = Seed(UInt64(bitPattern: Int64(i)))
            let x = Double(i) * gap + s.range(0...90) - far
            for k in 0..<5 {
                let h = s.range(46...120), lean = (Double(k) - 2) * 9 + sin(t * 0.8 + Double(i + k)) * 9, foot = x + Double(k) * 9
                blades += Outline.ribbon([Pt(foot, size.y * 0.91), Pt(foot + lean * 0.15, size.y * 0.91 - h * 0.4), Pt(foot + lean * 0.5, size.y * 0.91 - h * 0.75), Pt(foot + lean, size.y * 0.91 - h)], width: { 8 * (1 - $0 * $0) + 0.5 }).steps
            }
        }
        b.fill(Outline(blades), .linear([Stop(RGBA("#0F4A55"), 0), Stop(RGBA("#06202F"), 1)], from: Pt(0, size.y * 0.79), to: Pt(0, size.y * 0.91)))
    }

    /// Everything below a line, down to the bottom.
    private func closed(_ line: [Pt], down: Double) -> Outline {
        var o = Outline.smooth(line)
        o.steps += [.line(Pt(line[line.count - 1].x, down)), .line(Pt(line[0].x, down)), .close]
        return o
    }

    private func reef(_ b: Brush, _ g: Ground) {
        let from = max(g.x, pan - 60), to = min(g.x + g.width, pan + size.x + 60), n = max(2, Int((to - from) / 26))
        let rock = RGBA("#14405C")
        for tier in (0..<g.tiers).reversed() {
            let far = Double(tier) / 3, line = (0...n).map { i -> Pt in let x = from + (to - from) * Double(i) / Double(n); return Pt(x, ledge(g, tier, x)) }
            let top = floor - rise * (Double(tier) + 0.5), foot = whole ? size.y : size.y - 2
            let face = rock.mix(ReefCoral.water, 0.25 + 0.3 * far)
            b.fill(closed(line, down: foot), .linear([Stop(face, 0), Stop(face.mix(RGBA("#04121F"), 0.62), min(0.9, rise * 1.3 / (foot - top))), Stop(RGBA("#04121F", whole ? 0.9 : 0), 1)], from: Pt(0, top), to: Pt(0, foot)))
            // Its own colour in the middle, gone by the edges, so one reef runs into the next.
            let middle = Pt(g.x + g.width / 2, top)
            b.fill(closed(line, down: foot), .radial([Stop(g.color.alpha(0.16), 0), Stop(g.color.alpha(0), 1)], center: middle, radius: g.width / 2))
            b.stroke(.smooth(line), face.lighter(0.3).alpha(0.4), whole ? 1.6 : 1.1)
            if whole { weeds(b, g, tier, from, to, rock) }
            for p in g.plants where p.tier == tier && p.at.x > pan - 70 && p.at.x < pan + size.x + 70 { plant(b, g, p, far) }
        }
    }

    private func plant(_ b: Brush, _ g: Ground, _ p: Plant, _ far: Double) {
        let lit = min(1, p.bloom), pop = calm ? 0 : sin(lit * .pi) * 0.1
        if p.coral.id == picked {
            let c = p.at + Pt(0, -p.scale * 0.6 * max(0.4, p.grown))
            b.light(c, p.scale * 2.5, RGBA.lamp.alpha(0.42))
            b.stroke(.ellipse(p.at + Pt(0, 2), p.scale * 0.95, p.scale * 0.2), RGBA.lamp.alpha(0.85), 1.6)
        }
        if p.grown < 0.98 { ReefCoral.bud(b.at(p.at, scale: p.scale, strength: p.strength * (1 - p.grown)), color: g.color, p.phase, t + p.phase) }
        if p.grown > 0.02 {
            p.body.draw(b.at(p.at, scale: p.scale * (0.35 + 0.65 * p.grown) * (1 + pop), strength: p.strength * min(1, p.grown * 1.6)), glow: p.glow, bloom: sin(lit * .pi), far: far, t)
        }
        guard lit > 0, lit < 1 else { return }
        // Lights up, and lets go of a few sparks.
        let c = p.at + Pt(0, -p.scale * 0.7), gone = 1 - lit, ink = g.color.lighter(0.4)
        b.light(c, p.scale * (1.4 + 1.8 * gone), ink.alpha(0.5 * sin(lit * .pi)))
        guard !calm else { return }
        b.stroke(.circle(c, p.scale * (0.9 + 2 * gone)), ink.alpha(0.4 * sin(lit * .pi)), 1.4, glow: true)
        for i in 0..<9 {
            let a = Double(i) * 2.4 + p.phase, far = p.scale * (0.7 + 1.9 * pow(gone, 0.6) * (0.7 + 0.3 * sin(a * 3)))
            b.fill(.circle(c + Pt(cos(a) * far, sin(a) * far * 0.8 - gone * p.scale * 0.8), (whole ? 2.4 : 1.5) * lit + 0.3), ink.lighter(0.4).alpha(lit), glow: true)
        }
    }

    /// Sea grass and pebbles in the gaps.
    private func weeds(_ b: Brush, _ g: Ground, _ tier: Int, _ from: Double, _ to: Double, _ rock: RGBA) {
        let gap = 58.0
        var blades: [Step] = [], stones: [Step] = []
        for i in Int((from / gap).rounded(.up))...max(Int((from / gap).rounded(.up)), Int(to / gap)) {
            var s = Seed(UInt64(i + 1000 * tier + 7))
            let x = Double(i) * gap + s.range(-20...20), y = ledge(g, tier, x), kind = s.unit()
            guard x > g.x + 12, x < g.x + g.width - 12 else { continue }
            if kind < 0.55 {
                for k in 0..<4 {
                    let h = s.range(12...30), lean = (Double(k) - 1.5) * 4 + sin(t * 1.1 + x * 0.02 + Double(k)) * 4
                    blades += Outline.ribbon([Pt(x + Double(k) * 4, y + 2), Pt(x + Double(k) * 4 + lean * 0.3, y - h * 0.55), Pt(x + Double(k) * 4 + lean, y - h)], width: { 3.4 * (1 - $0) + 0.4 }).steps
                }
            } else { for k in 0..<2 { stones += Outline.ellipse(Pt(x + Double(k) * 9, y + 1), s.range(4...8), s.range(3...5)).steps } }
        }
        if !blades.isEmpty { b.fill(Outline(blades), RGBA("#2F8C8A").mix(ReefCoral.water, 0.45 + 0.1 * Double(tier))) }
        if !stones.isEmpty { b.fill(Outline(stones), rock.mix(RGBA("#04121F"), 0.35)) }
    }
    private typealias Step = Outline.Step

    private func swim(_ b: Brush, _ f: Fish) {
        let lap = size.x + 160
        var x = (f.x + t * f.speed - pan * 0.25).truncatingRemainder(dividingBy: lap)
        if x < 0 { x += lap }
        let p = Pt(x - 80, floor * f.y * (whole ? 1.2 : 1) + sin(t * 0.7 + f.phase) * 5), tail = sin(t * 7 + f.phase) * 0.35
        let q = b.at(p, scale: f.size, flip: f.speed < 0), c = RGBA("#CFEBFA", whole ? 0.75 : 0.6)
        q.fill(Outline(Outline.smooth([Pt(1.3, 0), Pt(0.4, -0.52), Pt(-0.9, -0.1), Pt(-0.9, 0.1), Pt(0.4, 0.52)], closed: true).steps
            + Outline.polygon([Pt(-0.8, 0), Pt(-1.7, -0.55 + tail), Pt(-1.7, 0.55 + tail)]).steps), .linear([Stop(c, 0), Stop(c.alpha(0.35), 1)], from: Pt(0, -0.5), to: Pt(0, 0.6)))
    }
}
