import Foundation

/// A test's wreck, on the seabed. The sub drifts in, lamps come on along the hull, and the light goes where you point it.
/// Somewhere in there something glints. Like `World`, it knows nothing about SwiftUI.
final class WreckScene {
    enum Stage: Equatable { case looking, lifting, holding, home, seen }
    var size = Pt(393, 852)
    var calm = false
    /// Where a finger is. Without one the lamp looks about by itself.
    var finger: Pt?

    let ship: WreckArt
    let key: String
    private(set) var stage: Stage
    private(set) var time = 0.0
    private var since = 0.0
    private var spot = Pt(120, 420)
    private var pan = 0.0, lit = 0.0, dusk = 0.0, held = 0.0, touching = 0.0, tilt = 0.0
    private var sub = Pt(-90, 60)
    private var bubbles = Bubbles()
    private var specks: [(x: Double, y: Double, z: Double)] = []
    private var school: [(at: Pt, speed: Pt, size: Double, phase: Double)] = []
    private var weeds: [(x: Double, long: Double, near: Bool, phase: Double, tone: Double)] = []
    private var stones: [(x: Double, r: Double, tall: Double, near: Bool)] = []
    private var corals: [(x: Double, r: Double, kind: Int, tint: RGBA)] = []
    private var dice: Seed
    private var last: Double?
    private var entered = false

    /// `found` shows it as you left it, with the lamps on.
    init(test: UUID, key: String, found: Bool) {
        ship = WreckArt(test)
        self.key = key
        stage = found ? .seen : .looking
        var s = Seed(test)
        _ = s.next()
        specks = (0..<44).map { _ in (s.unit(), s.unit(), s.range(0.3...1)) }
        school = (0..<9).map { _ in (Pt(s.range(0.55...0.85), s.range(0.4...0.5)), .zero, s.range(3.6...5.6), s.range(0...6.28)) }
        weeds = (0..<6).map { _ in (s.range(-0.1...1.1), s.range(0.08...0.19), false, s.range(0...6.28), s.unit()) }
        // Up close there are only a few, in the corners, where nobody's looking for anything.
        weeds += [0.0, 0.07, 0.94, 1.02].map { ($0 + s.range(-0.03...0.03), s.range(0.12...0.24), true, s.range(0...6.28), s.unit()) }
        stones = (0..<8).map { i in (s.range(-0.08...1.08), s.range(12...30), s.range(0.45...0.8), i % 2 == 0) }
        corals = (0..<7).map { i in (s.range(0.02...0.98), s.range(13...26), i % 3, RGBA(s.pick(["#FF8E7C", "#E9A0FF", "#7CE0C4", "#FFC27A", "#8FB8FF"]))) }
        dice = s
        if found { lit = 99; dusk = 1 }
    }

    // MARK: Where things are

    private var scale: Double { min(size.x * 0.49, size.y * 0.25) }
    private var floor: Double { size.y * 0.76 }
    private var origin: Pt { Pt(size.x / 2 - pan, floor - scale * 0.36) }
    var glint: Pt { world(ship.glint) }

    private func world(_ p: Pt) -> Pt {
        let x = p.x * (ship.flip ? -1 : 1) * scale, y = p.y * scale, c = cos(ship.tilt), s = sin(ship.tilt)
        return origin + Pt(x * c - y * s, x * s + y * c)
    }
    private func local(_ p: Pt) -> Pt {
        let d = p - origin, c = cos(ship.tilt), s = sin(ship.tilt)
        return Pt((d.x * c + d.y * s) / scale * (ship.flip ? -1 : 1), (-d.x * s + d.y * c) / scale)
    }

    /// The name board, for whoever writes on it: its middle, its slope, its size, and how much light is on it.
    var plate: (at: Pt, angle: Double, width: Double, height: Double, light: Double) {
        let p = world(ship.plate), near = max(0, 1 - (p - spot).length / torch)
        return (p, ship.tilt, scale * 0.52, scale * 0.09, min(1, 0.1 + 0.42 * dusk + near * 1.2) * (1 - held * 0.5))
    }

    private var torch: Double { size.x * 0.4 }

    // MARK: Things that happen

    /// The lamp's on something: true if that was it.
    @discardableResult func touch(_ p: Pt) -> Bool {
        guard stage == .looking, since > 0.8, (p - glint).length < 34 else { return false }
        lift()
        return true
    }
    /// Up it comes.
    func lift() {
        guard stage == .looking else { return }
        go(.lifting)
        bubbles.puff(glint, 12, spread: 16, &dice)
    }
    /// Into the sub with it.
    func take() { if stage == .holding || stage == .lifting { go(.home) } }

    private func go(_ s: Stage) { stage = s; since = 0 }

    // MARK: Moving

    func advance(to t: Double) {
        let dt = last.map { t - $0 } ?? 0
        last = t
        guard dt > 0 else { return }
        guard dt < 0.5 else { return step(1 / 60) }
        let n = max(1, Int((dt * 45).rounded(.up)))
        for _ in 0..<n { step(dt / Double(n)) }
    }

    func step(_ dt: Double) {
        time += dt
        since += dt
        if stage == .lifting, since > 1.5 { go(.holding) }
        let still = calm ? 0.0 : 1.0
        // The lamps come on one after another once the sub is near.
        if time > 2.2 || calm { lit = max(lit, 0) + dt * 1.5 }
        let goalDusk = stage == .looking ? min(0.5, lit / Double(ship.lamps.count) * 0.5) : 0.95
        dusk += (goalDusk - dusk) * min(1, dt * 1.6)
        held += ((stage == .holding || stage == .lifting ? 1 : 0) - held) * min(1, dt * 2.6)

        let idle = Pt(size.x * (0.5 + 0.34 * sin(time * 0.42 - 1.1)), floor - scale * (0.34 + 0.3 * sin(time * 0.63)))
        let aim = stage == .lifting ? glint : finger ?? (calm && stage != .looking ? Pt(size.x / 2, floor - scale * 0.4) : idle)
        spot = spot + (aim - spot) * min(1, dt * (finger == nil ? 2.2 : 13))
        let side = (spot.x - size.x / 2) * 0.16 * still
        pan += (side - pan) * min(1, dt * 1.8)

        let away = stage == .home ? Pt(size.x / 2, size.y * 0.2 - pow(max(0, since - 0.7), 2) * 260) : Pt(size.x / 2 + (spot.x - size.x / 2) * 0.32 + sin(time * 0.4) * 8 * still, size.y * 0.235 + sin(time * 0.75) * 6 * still)
        if !entered { sub = calm || stage == .seen ? away : Pt(size.x * 0.1, -70); entered = true }
        let was = sub
        sub = sub + (away - sub) * min(1, dt * (stage == .home ? 6 : time < 4 ? 0.95 : 1.6))
        tilt += (max(-0.3, min(0.3, (sub.x - was.x) / max(dt, 0.001) * 0.0028)) - tilt) * min(1, dt * 4)

        bubbles.step(dt, time, surface: -200)
        if stage == .looking || stage == .seen, !calm, dice.unit() < dt * 0.5 { bubbles.puff(world(ship.hole), 1, spread: 5, &dice) }
        for i in specks.indices {
            specks[i].y -= dt * 0.006 * specks[i].z * (calm ? 0.3 : 1)
            specks[i].x += sin(time * 0.3 + specks[i].z * 20) * 0.004 * dt * still
            if specks[i].y < -0.02 { specks[i].y = 1.02 }
        }
        swim(dt)
    }

    func settle(_ seconds: Double) { for _ in 0..<Int(seconds * 60) { step(1 / 60) } }

    /// Little fish that keep out of the light, but only just.
    private func swim(_ dt: Double) {
        let home = Pt(0.5 + 0.36 * sin(time * 0.11 + 2), 0.44 + 0.07 * sin(time * 0.17))
        for i in school.indices {
            let f = school[i], at = Pt(f.at.x * size.x, f.at.y * size.y)
            var push = Pt((home.x + 0.1 * sin(f.phase * 3 + time * 0.5) - f.at.x) * size.x, (home.y + 0.045 * sin(f.phase * 5 + time * 0.7) - f.at.y) * size.y) * 0.5
            let d = at - spot
            if d.length < 80 { push = push + d.unit * ((80 - d.length) * 5) }
            school[i].speed = (f.speed + push * dt) * max(0, 1 - dt * 1.1)
            let v = school[i].speed * (calm ? 0.35 : 1)
            school[i].at = f.at + Pt(v.x / size.x, v.y / size.y) * dt
        }
    }

    // MARK: Drawing

    func draw(_ b: Brush) {
        let W = size.x, H = size.y, light = Torch(at: spot, radius: torch, dusk: dusk)
        b.fill(.box(0, 0, W, H, 0), .linear([Stop(RGBA("#0B3450"), 0), Stop(RGBA("#06202F"), 0.35), Stop(RGBA("#030F19"), 0.75), Stop(RGBA("#01060B"), 1)], from: .zero, to: Pt(0, H)))
        shafts(b)
        // Haze behind the ship, so its shape shows before any light's on it.
        let c = origin + Pt(0, -scale * 0.35)
        b.light(c, scale * 2.1, RGBA("#2E7F96", 0.3 + 0.12 * dusk))
        far(b)
        snow(b, near: false)
        fish(b, light)
        for w in weeds where !w.near { weed(b, w, light) }

        var there = light
        there.at = local(spot)
        there.radius = light.radius / scale
        let hull = b.at(origin, scale: scale, angle: ship.tilt, flip: ship.flip)
        ground(b, light, back: true)
        ship.draw(hull, there, lit: lit, time, calm: calm)
        peek(b)
        ground(b, light, back: false)
        for c in corals { coral(b, c, light) }
        if stage == .looking { twinkle(b) }
        beam(b)
        for w in weeds where w.near { weed(b, w, light) }
        snow(b, near: true)
        if held > 0.01 { b.fill(.box(0, 0, W, H, 0), RGBA("#01060B", 0.58 * held)) }
        treasure(b)
        SubArt.draw(b.at(sub, scale: 27, angle: tilt + (calm ? 0 : sin(time * 0.7) * 0.03)), time, .init(lamp: 1, thrust: stage == .home ? 1 : 0.2, reading: 0, cone: 0))
        bubbles.draw(b)
    }

    private func shafts(_ b: Brush) {
        for i in 0..<4 {
            let f = Double(i), x = size.x * (0.1 + f * 0.27) + (calm ? 0 : sin(time * 0.15 + f * 1.7) * 16), w = 18 + 14 * abs(sin(f * 2.1)), long = size.y * (0.5 + 0.12 * sin(f * 1.3))
            for (g, a) in [(2.2, 0.018), (1.4, 0.024), (0.7, 0.026)] {
                b.fill(.polygon([Pt(x - w * g, -10), Pt(x + w * g, -10), Pt(x + w * g * 2 + 60, long), Pt(x - w * g * 1.4 + 60, long)]),
                       .linear([Stop(RGBA("#8FD6F2", a), 0), Stop(RGBA("#8FD6F2", a * 0.4), 0.5), Stop(RGBA("#8FD6F2", 0), 1)], from: Pt(x, 0), to: Pt(x + 60, long)), glow: true)
            }
        }
    }

    private func hills(_ base: Double, _ high: Double, _ wave: Double, _ shift: Double, _ phase: Double) -> Outline {
        let n = 14
        let top = (0...n).map { i -> Pt in
            let x = -20 + (size.x + 40) * Double(i) / Double(n), q = (x + shift) / size.x
            let long = sin(q * wave + phase) * 0.5, short = sin(q * wave * 2.3 + phase * 2) * 0.3, small = sin(q * wave * 4.1) * 0.2
            return Pt(x, base - high * (long + short + small))
        }
        return Outline(Outline.smooth(top).steps + [.line(Pt(size.x + 20, size.y + 20)), .line(Pt(-20, size.y + 20)), .close])
    }

    private func far(_ b: Brush) {
        b.fill(hills(floor - 74, 46, 5, pan * 0.3, ship.tilt * 40), RGBA("#0A3346", 0.55))
        b.fill(hills(floor - 34, 30, 7, pan * 0.5, ship.tilt * 70 + 2), RGBA("#07273A", 0.85))
    }

    private func ground(_ b: Brush, _ l: Torch, back: Bool) {
        let sand = RGBA("#8F8D7C")
        if back {
            b.fill(hills(floor + 2, 9, 6, pan, 1), l.paint(sand.darker(0.2)))
            for s in stones where !s.near { stone(b, s, l, floor + 6) }
        } else {
            // A drift of sand up against the keel, and the shadow under it.
            let y = floor + scale * 0.045
            b.fill(.ellipse(Pt(origin.x, y + 4), scale * 1.0, 13), RGBA.black.alpha(0.35))
            b.fill(hills(y + 9, 10, 8, pan, 2.4), l.paint(sand))
            for i in 0..<5 {
                let r = y + 34 + Double(i * i) * 5 + Double(i) * 16
                let line = (0...8).map { j -> Pt in
                    let q = Double(j), a: Double = q * 1.3 + Double(i) * 2.1, x: Double = (size.x + 20) * q / 8
                    return Pt(x - 10, r + sin(a + pan * 0.02) * 5)
                }
                b.stroke(.smooth(line), l.paint(sand.darker(0.45).alpha(0.6)), 2)
            }
            // It falls away into the dark towards you.
            b.fill(.box(0, y, size.x, size.y - y + 20, 0), .linear([Stop(RGBA("#01070D", 0), 0), Stop(RGBA("#01070D", 0.25), 0.2), Stop(RGBA("#01070D", 0.9), 0.75), Stop(RGBA("#01070D", 0.97), 1)], from: Pt(0, y), to: Pt(0, size.y)))
            for s in stones where s.near { stone(b, s, l, y + 26) }
        }
    }

    private func stone(_ b: Brush, _ s: (x: Double, r: Double, tall: Double, near: Bool), _ l: Torch, _ y: Double) {
        let x = s.x * size.x - pan, h = s.r * s.tall
        let o = Outline.smooth([Pt(x - s.r, y + 6), Pt(x - s.r * 0.8, y - h * 0.7), Pt(x - s.r * 0.1, y - h * 1.1), Pt(x + s.r * 0.7, y - h * 0.75), Pt(x + s.r, y + 6)], closed: true)
        b.fill(o, l.paint(RGBA("#6B7C84")))
        b.stroke(.smooth([Pt(x - s.r * 0.72, y - h * 0.7), Pt(x - s.r * 0.1, y - h * 1.05), Pt(x + s.r * 0.6, y - h * 0.78)]), l.color(RGBA("#B9CDD2", 0.7), at: Pt(x, y)), 1.4)
    }

    private func coral(_ b: Brush, _ c: (x: Double, r: Double, kind: Int, tint: RGBA), _ l: Torch) {
        let p = Pt(c.x * size.x - pan, floor + scale * 0.045 + 16 + sin(c.x * 40) * 6), ink = l.paint(c.tint), r = c.r
        switch c.kind {
        case 0: // a fan of branches
            for i in 0..<5 {
                let a = -Double.pi / 2 + (Double(i) - 2) * 0.36, tip = p + .polar(a, r * (1.25 - 0.12 * abs(Double(i) - 2)))
                let mid = p + .polar(a * 0.9 - 0.157, r * 0.6)
                b.stroke(.smooth([p, mid, tip]), ink, 3)
                b.fill(.circle(tip, 2.4), l.paint(c.tint.lighter(0.35)))
            }
        case 1: // tubes, with someone at home in one of them
            for (dx, k) in [(-0.42, 0.72), (0.0, 1.1), (0.44, 0.86)] {
                let x = p.x + dx * r, y = p.y - r * k
                b.fill(.polygon([Pt(x - r * 0.15, p.y + 3), Pt(x - r * 0.2, y), Pt(x + r * 0.2, y), Pt(x + r * 0.15, p.y + 3)]), ink)
                b.fill(.ellipse(Pt(x, y), r * 0.2, r * 0.085), l.paint(c.tint.darker(0.7)))
            }
        default: // an anemone, waving
            for i in 0..<9 {
                let a = -Double.pi / 2 + (Double(i) - 4) * 0.3, sway = calm ? 0 : sin(time * 1.1 + Double(i) * 0.7 + c.x * 9) * 0.16
                let mid = p + .polar(a, r * 0.45), tip = p + .polar(a + sway, r * 0.86)
                b.stroke(.smooth([p, mid, tip]), ink, 2.6)
            }
            b.fill(.ellipse(p + Pt(0, 1), r * 0.42, r * 0.2), l.paint(c.tint.darker(0.3)))
        }
    }

    private func weed(_ b: Brush, _ w: (x: Double, long: Double, near: Bool, phase: Double, tone: Double), _ l: Torch) {
        let foot = Pt(w.x * size.x - pan * (w.near ? 1.7 : 0.8), w.near ? size.y * 1.01 : floor + 10), long = w.long * size.y * (w.near ? 1.25 : 1), k = calm ? 0.2 : 1.0
        let spine = (0...6).map { i -> Pt in
            let q = Double(i) / 6
            return Pt(foot.x + sin(time * 0.8 + w.phase - q * 2.4) * (w.near ? 24 : 15) * q * k + w.tone * 14 * q, foot.y - long * q)
        }
        let green = RGBA("#3E8A5E").mix(RGBA("#8E7A34"), w.tone)
        let ink = w.near ? Paint.flat(RGBA("#020B12")) : l.paint(green), leaf = w.near ? ink : l.paint(green.lighter(0.08)), big = w.near ? 2.5 : 1.0
        b.fill(.ribbon(spine) { (w.near ? 9 : 6.5) * (1 - $0 * 0.75) }, ink)
        for i in 1..<6 {
            let p = spine[i], s = (i % 2 == 0 ? 1.0 : -1.0) * big * (1 - Double(i) * 0.05)
            b.fill(.smooth([p, p + Pt(s * 9, -7 * big), p + Pt(s * 16, -5 * big), p + Pt(s * 8, big)], closed: true), leaf)
        }
    }

    private func fish(_ b: Brush, _ l: Torch) {
        for f in school {
            let p = Pt(f.at.x * size.x - pan * 0.7, f.at.y * size.y), c = b.at(p, scale: f.size, angle: max(-0.5, min(0.5, f.speed.y * 0.01)) * (f.speed.x < 0 ? -1 : 1), flip: f.speed.x < 0)
            let ink = l.color(RGBA("#BFE6F2"), at: p).lighter(0.08), wag = sin(time * 9 + f.phase) * 0.25
            c.fill(.smooth([Pt(1.4, 0), Pt(0.3, -0.55), Pt(-1, -0.08), Pt(-1, 0.08), Pt(0.3, 0.55)], closed: true), ink)
            c.fill(.polygon([Pt(-0.9, 0), Pt(-1.7, -0.5 + wag), Pt(-1.45, wag), Pt(-1.7, 0.5 + wag)]), ink)
        }
    }

    /// Someone lives in the hole. They'd rather you didn't shine that in here.
    private func peek(_ b: Brush) {
        let p = world(ship.hole) + Pt(0, -1), shy = max(0, 1 - (p - spot).length / 58), open = (time * 0.21).truncatingRemainder(dividingBy: 1) > 0.965 ? 0.1 : 1.0
        let k = max(0, 1 - shy * 1.6) * min(1, max(0, time - 3)) * (stage == .looking && ship.glint != ship.hole + Pt(0, 0.03) || stage == .seen ? 1 : 0)
        guard k > 0.02 else { return }
        let look = (spot - p).unit
        for s in [-1.0, 1.0] {
            let e = p + Pt(s * scale * 0.036, shy * 8)
            b.fill(.ellipse(e, scale * 0.026, scale * 0.027 * open), RGBA("#FFF3D2", 0.95 * k))
            if open > 0.5 { b.fill(.circle(e + look * (scale * 0.01), scale * 0.014), RGBA("#0A0D14", k)) }
        }
    }

    private func beam(_ b: Brush) {
        let from = sub + Pt(0, 27 * 1.06), d = spot - from, k = 1 - held * 0.8
        guard d.length > 10 else { return }
        let dir = d.unit, across = Pt(-dir.y, dir.x), r = torch * 0.42
        for i in 0..<5 {
            let w = r * (0.35 + 0.16 * Double(i))
            b.fill(.polygon([from + across * 3, from + across * -3, spot + across * -w, spot + across * w]),
                   .linear([Stop(RGBA.lamp.alpha(0.075 * k), 0), Stop(RGBA.lamp.alpha(0.03 * k), 0.6), Stop(RGBA.lamp.alpha(0), 1)], from: from, to: spot), glow: true)
        }
        b.light(spot, torch * 0.8, RGBA("#FFD08A", 0.2 * k))
    }

    /// The glint. It catches the lamp, and gives itself away more and more if you don't see it.
    private func twinkle(_ b: Brush) {
        let p = glint, near = max(0, 1 - (p - spot).length / (torch * 0.7)), wait = max(0, min(1, (since - 9) / 12)), come = min(1, max(0, (time - 3) / 2))
        let k = come * min(1, max(0.22 + 0.24 * sin(time * 2.3), near * 1.3, wait))
        let r = 5 + 7 * max(near, wait) + sin(time * 3.4) * 1.4
        b.light(p, 14 + 30 * max(near * 0.8, wait), RGBA("#FFE4A8", 0.5 * k))
        for i in 0..<2 {
            let a = Double(i) * .pi / 2 + time * 0.25 * (calm ? 0 : 1), l = r * (i == 0 ? 1.25 : 0.85)
            b.fill(.polygon([p + .polar(a, l), p + .polar(a + 0.5 * .pi, l * 0.13), p + .polar(a + .pi, l), p + .polar(a - 0.5 * .pi, l * 0.13)]), RGBA("#FFFBEA", k), glow: true)
        }
        if wait > 0 {
            let q = (time * 0.45).truncatingRemainder(dividingBy: 1)
            b.stroke(.circle(p, 10 + q * 34), RGBA("#FFE4A8", 0.5 * wait * (1 - q)), 1.5, glow: true)
        }
    }

    /// Up out of the wreck, held in the light, and then home.
    private func treasure(_ b: Brush) {
        guard stage == .lifting || stage == .holding || stage == .home else { return }
        let up = Pt(size.x / 2, size.y * 0.42), q = stage == .lifting ? min(1, since / 1.5) : 1, e = 1 - pow(1 - q, 3)
        var p = glint + (up - glint) * e, r = 9 + (min(64, size.x * 0.165) - 9) * e, k = 1.0
        p.x += sin(e * .pi) * (glint.x < size.x / 2 ? -26 : 26)
        if stage == .holding { p.y += calm ? 0 : sin(time * 1.4) * 5 }
        if stage == .home {
            let h = min(1, since / 0.75), g = h * h * (3 - 2 * h)
            p = up + (sub - up) * g; r *= 1 - 0.9 * g; k = h >= 1 ? 0 : 1
        }
        guard k > 0 else { return }
        let c = b.at(p, scale: r)
        c.light(.zero, 3.4, RGBA.lamp.alpha(0.42 * e))
        for i in 0..<10 {
            let a = Double(i) * .pi / 5 + (calm ? 0 : time * 0.12), l = 2.5 + 0.35 * sin(time * 0.9 + Double(i) * 2.2), w = i % 2 == 0 ? 0.11 : 0.06
            c.fill(.polygon([.zero, .polar(a - w, l), .polar(a + w, l)]), .radial([Stop(RGBA("#FFE0A0", 0.5 * e), 0), Stop(RGBA("#FFE0A0", 0), 1)], center: .zero, radius: 2.15), glow: true)
        }
        ThingArt.draw(c, key, time)
        for i in 0..<7 {
            let f = Double(i), s = p + .polar(f * 0.9 + time * 0.22, r * (1.35 + 0.35 * sin(f * 2.7))), g = max(0, sin(time * 1.9 + f * 1.8)) * e
            b.light(s, 7, RGBA("#FFF3CF", 0.5 * g))
            b.fill(.circle(s, 1.3), RGBA("#FFFBEA", g), glow: true)
        }
    }

    private func snow(_ b: Brush, near: Bool) {
        for s in specks where (s.z > 0.8) == near {
            let p = Pt(s.x * size.x, s.y * size.y), k = max(0, 1 - (p - spot).length / torch)
            b.fill(.circle(p, 0.5 + s.z), RGBA("#C9DCEB").mix(.lamp, k * 0.7).alpha(0.1 + 0.16 * s.z + k * 0.45), glow: true)
        }
    }
}
