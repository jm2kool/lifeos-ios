import Foundation

/// The last test is over. Up through the whole sea, out into the sunrise, and everyone's there.
final class PartyScene {
    var size = Pt(393, 852)
    let calm: Bool
    private(set) var time = 0.0
    /// Out of the water, and the words can come.
    var surfaced: Bool { up }

    private struct Floater { var pet: StrayLook? = nil, species: Species? = nil, x: Double, row: Int, r: Double, phase: Double, hop = 0.0, speed = 0.0, wait: Double }
    private struct Leaper { var pet: StrayLook? = nil, species: Species? = nil, from: Double, to: Double, high: Double, row: Int, r: Double, age = 0.0, long: Double, landed = false }
    private struct Drop { var at: Pt, speed: Pt, r: Double, age = 0.0, row: Int }

    private var floaters: [Floater] = []
    private var queue: [(pet: StrayLook?, species: Species?)] = []
    private var leapers: [Leaper] = []
    private var drops: [Drop] = []
    private var works: [Firework] = []
    private var waiting = 0, nextLeap = 1.5, nextWork = 0.9, show = 0.0
    private var up = false, climbed = 0.0, dawn = 0.0
    private var subY = 0.0, subSpeed = 0.0, afloat = false, tilt = 0.0
    private var streaks: [(x: Double, y: Double, z: Double)] = []
    private var bubbles = Bubbles()
    private var dice: Seed
    private var last: Double?
    private var begun = false
    private let deep: Double

    static let rise = 4.4, tall = 5200.0

    init(pets: [StrayLook], met: [Species], depth: Int, calm: Bool = false, seed: UInt64 = 7) {
        self.calm = calm
        dice = Seed(seed)
        deep = Double(max(400, min(11_000, depth)))
        streaks = (0..<46).map { _ in (dice.unit(), dice.unit(), dice.range(0.3...1)) }
        // Everyone dresses up.
        let dressed = pets.map { p -> StrayLook in var p = p; p.stage = 3; return p }
        let seats: [(Double, Int)] = [(0.17, 2), (0.83, 2), (0.3, 3), (0.73, 3), (0.06, 1), (0.95, 1), (0.1, 3), (0.92, 3), (0.27, 1), (0.52, 3)]
        let soft = met.filter { $0.plan == .jelly || $0.plan == .octopus }, sitting = min(dressed.count, met.isEmpty ? 10 : 8)
        for (i, s) in seats.enumerated() {
            let jelly = i >= sitting ? soft.dropFirst(i - sitting).first : nil
            guard i < sitting || jelly != nil else { break }
            let near = Double(s.1)
            floaters.append(Floater(pet: i < sitting ? dressed[i] : nil, species: jelly, x: s.0 + dice.range(-0.02...0.02), row: s.1, r: 9 + near * 5.5, phase: dice.range(0...6), wait: dice.range(0.5...3.5)))
        }
        // Never an empty sea: gulls will come to anything.
        for x in [0.2, 0.79, 0.4].dropFirst(floaters.count) { floaters.append(Floater(x: x, row: x == 0.4 ? 3 : 2, r: x == 0.4 ? 19 : 15, phase: x * 9, wait: dice.range(1...4))) }
        // The rest take turns to jump, the newest first.
        queue = met.reversed().map { (nil, $0) }
        for (i, p) in dressed.dropFirst(sitting).enumerated() { queue.insert((p, nil), at: min(queue.count, i * 2 + 1)) }
        if queue.isEmpty { queue = dressed.map { ($0, nil) } }
    }

    // MARK: Where things are

    private var horizon: Double { size.y * 0.565 }
    private var hull: Double { min(47, size.x * 0.118) }
    private var float: Double { PartyArt.wave(size.x / 2, 2, size, horizon: horizon, time, calm: calm) - hull * 0.42 }
    /// How far below the surface it still is.
    private var under: Double { up ? 0 : PartyScene.tall * pow(1 - min(1, climbed), 1.55) }
    /// Metres to go, for the numbers.
    var metres: Int { Int((deep * pow(under / PartyScene.tall, 1.35)).rounded()) }

    // MARK: Things that happen

    /// One more, there. Anywhere over the water will do.
    @discardableResult func fire(at p: Pt) -> Bool {
        guard up, works.count < 8 else { return false }
        launch(Pt(min(size.x - 20, max(20, p.x)), min(horizon - 70, max(50, p.y))))
        return true
    }

    /// One wherever there's room, when nobody's pointing.
    func fire() { fire(at: Pt(size.x * dice.range(0.22...0.78), horizon * dice.range(0.2...0.62))) }

    private func launch(_ to: Pt) {
        let from = Pt(to.x + (size.x / 2 - to.x) * 0.3, horizon + 8)
        works.append(Firework(from: from, to: to, size: dice.range(58...96) * size.x / 393, calm: calm, &dice))
    }

    private func splash(_ x: Double, _ row: Int, _ n: Int, _ k: Double) {
        guard !calm else { return }
        let y = PartyArt.wave(x, row, size, horizon: horizon, time, calm: calm)
        for _ in 0..<min(n, 110 - drops.count) where drops.count < 110 {
            drops.append(Drop(at: Pt(x + dice.range(-9...9) * k, y), speed: Pt(dice.range(-85...85) * k, dice.range(-250...(-70)) * k), r: dice.range(1...2.7) * (0.7 + 0.3 * k), row: row))
        }
    }

    // MARK: Moving

    func advance(to t: Double) {
        let dt = last.map { t - $0 } ?? 0
        last = t
        guard dt > 0 else { return }
        guard dt < 0.5 else { return step(1 / 60) }
        let n = max(1, Int((dt * 45).rounded(.up)))
        for _ in 0..<n { step(dt / Double(n)) }
    }

    func settle(_ seconds: Double) { for _ in 0..<Int(seconds * 60) { step(1 / 60) } }

    func step(_ dt: Double) {
        time += dt
        if !begun {
            begun = true
            subY = size.y * 0.5
            // No rush to the top for anyone who'd rather not: the sun's just coming up.
            if calm { up = true; afloat = true; climbed = 1; subY = float }
        }
        bubbles.step(dt, time, surface: up ? 9_999 : horizon - under)
        guard up else {
            climbed += dt / PartyScene.rise * (0.45 + 0.85 * min(1, time / 1.2))
            subY += (size.y * (0.52 + 0.03 * sin(time * 2)) - subY) * min(1, dt * 3)
            tilt = sin(time * 7) * 0.03
            for i in streaks.indices {
                streaks[i].y += dt * streaks[i].z * (0.5 + 2.2 * min(1, time / 1.2))
                if streaks[i].y > 1.1 { streaks[i].y -= 1.2; streaks[i].x = dice.unit() }
            }
            if dice.unit() < dt * 26 { bubbles.puff(Pt(size.x / 2, subY + hull * 1.2), 1, spread: hull * 0.8, &dice) }
            if climbed >= 1 {
                // Out it comes.
                up = true
                subSpeed = -size.y * 0.76
                splash(size.x / 2, 2, 46, 1.9)
            }
            return
        }
        dawn = min(1, dawn + dt / (calm ? 16 : 13))
        show += dt
        ride(dt)
        for i in floaters.indices { bob(i, dt) }
        jump(dt)
        for i in drops.indices {
            drops[i].age += dt
            drops[i].speed.y += 460 * dt
            drops[i].at = drops[i].at + drops[i].speed * dt
        }
        drops.removeAll { $0.age > 0.2 && $0.at.y > horizon + PartyArt.drop($0.row) * size.y + 10 }
        nextWork -= dt
        if nextWork <= 0 {
            // A good many to begin with, then one now and again.
            nextWork = (calm ? 3.4 : show < 18 ? 0.8 : 2.2) * dice.range(0.7...1.3)
            if works.count < 4 { fire() }
        }
        for i in works.indices { works[i].age += dt }
        works.removeAll { $0.age > Firework.life }
    }

    /// The jump out of the water, the splash, and then rocking on it.
    private func ride(_ dt: Double) {
        let rest = float
        if !afloat {
            subSpeed += size.y * 0.92 * dt
            subY += subSpeed * dt
            tilt = subSpeed * 0.00022
            if subSpeed > 0, subY > rest { afloat = true; subSpeed *= 0.45; splash(size.x / 2 - hull * 0.7, 2, 20, 1.4); splash(size.x / 2 + hull * 0.7, 2, 20, 1.4) }
        } else {
            subSpeed += ((rest - subY) * 38 - subSpeed * 5) * dt
            subY += subSpeed * dt
            tilt += (PartyArt.slope(size.x / 2, 2, size, horizon: horizon, time, calm: calm) * 1.3 - tilt) * min(1, dt * 5)
        }
    }

    /// They can't keep still.
    private func bob(_ i: Int, _ dt: Double) {
        guard !calm else { return }
        if floaters[i].hop <= 0, floaters[i].speed == 0 {
            floaters[i].wait -= dt
            if floaters[i].wait <= 0 { floaters[i].speed = dice.range(100...190); floaters[i].wait = dice.range(0.7...3.2) }
            return
        }
        floaters[i].speed -= 420 * dt
        floaters[i].hop += floaters[i].speed * dt
        if floaters[i].hop < 0 { splash(floaters[i].x * size.x, floaters[i].row, floaters[i].speed < -150 ? 5 : 2, 0.5); floaters[i].hop = 0; floaters[i].speed = 0 }
    }

    private func jump(_ dt: Double) {
        for i in leapers.indices {
            leapers[i].age += dt
            if !leapers[i].landed, leapers[i].age > leapers[i].long * 0.94 { leapers[i].landed = true; splash(leapers[i].to, leapers[i].row, 9, 0.8) }
        }
        leapers.removeAll { $0.age > $0.long }
        nextLeap -= dt
        guard nextLeap <= 0, !queue.isEmpty, leapers.count < 4 else { return }
        let who = queue[waiting % queue.count]
        waiting += 1
        nextLeap = (queue.count == 1 ? 3.5 : show < 16 ? 0.7 : 1.3) * dice.range(0.7...1.3)
        // Never the same one twice in the air.
        guard !leapers.contains(where: { $0.species != nil && $0.species == who.species || $0.pet != nil && $0.pet == who.pet }) else { return }
        let row = waiting % 3 == 0 ? 3 : waiting % 3 == 1 ? 1 : 2, side = waiting % 2 == 0 ? 1.0 : -1.0, near = Double(row)
        let from = size.x * (0.5 + side * dice.range(0.24...0.46)), far = size.x * dice.range(0.2...0.34)
        let to = min(size.x * 1.02, max(-size.x * 0.02, from + (dice.unit() < 0.6 ? -side : side) * far))
        leapers.append(Leaper(pet: who.pet, species: who.species, from: from, to: to, high: size.y * dice.range(0.12...0.2) * (0.7 + near * 0.14), row: row, r: 13 + near * 5, long: calm ? 3 : dice.range(1.25...1.6)))
        splash(from, row, 6, 0.7)
    }

    // MARK: Drawing

    private static let water: [(Double, RGBA, RGBA)] = [
        (0, RGBA("#3FB4CC"), RGBA("#12698F")), (0.05, RGBA("#1B7FA8"), RGBA("#0A4468")), (0.16, RGBA("#0C4467"), RGBA("#041D31")),
        (0.36, RGBA("#07233A"), RGBA("#020E19")), (0.7, RGBA("#040A16"), RGBA("#010308")), (1, RGBA("#050309"), RGBA("#010103")),
    ]

    func draw(_ b: Brush) {
        guard up else { return drawClimb(b) }
        scenery(b)
        // It comes out of the light and into the morning.
        if show < 1.1, !calm { b.fill(.box(0, 0, size.x, size.y, 0), RGBA("#FFF0D2", 0.24 * (1 - show / 1.1))) }
        if calm, show < 2.5 { b.fill(.box(0, 0, size.x, size.y, 0), RGBA("#03060E", 1 - show / 2.5)) }
    }

    private func drawClimb(_ b: Brush) {
        let W = size.x, H = size.y, k = under / PartyScene.tall, w = PartyScene.water
        let i = max(1, w.firstIndex { $0.0 >= k } ?? w.count - 1), q = (k - w[i - 1].0) / (w[i].0 - w[i - 1].0)
        // The last of the way, with the morning in sight over the surface.
        let top = horizon - under, edge = max(0, top)
        if top > -40 { PartyArt.sky(b.at(Pt(0, -under)), size, horizon: horizon, dawn: 0, sun: horizon + 22, time) }
        b.fill(.box(0, edge, W, H - edge, 0), .linear([Stop(w[i - 1].1.mix(w[i].1, q), 0), Stop(w[i - 1].2.mix(w[i].2, q), 0.75), Stop(w[i - 1].2.mix(w[i].2, q).darker(0.4), 1)], from: Pt(0, edge), to: Pt(0, H)))
        let light = max(0, 1 - k * 2.4)
        // The morning, coming down to meet it.
        if top < 0 { b.light(Pt(W * 0.6, -H * 0.05), W * (0.7 + light), RGBA("#FFDFA8", 0.62 * light * light)) }
        for j in 0..<6 {
            let f = Double(j), x = W * (0.02 + f * 0.19) + sin(time * 0.7 + f * 1.7) * 18, wide = 14 + 14 * abs(sin(f * 2.1))
            for (g, a) in [(1.7, 0.07), (0.8, 0.1)] {
                b.fill(.polygon([Pt(x - wide * g, edge - 4), Pt(x + wide * g, edge - 4), Pt(x + wide * g * 2.4 - 30, H * 0.85), Pt(x - wide * g * 1.5 - 30, H * 0.85)]),
                       .linear([Stop(RGBA("#D6F3FF", a * light), 0), Stop(RGBA("#D6F3FF", 0), 1)], from: Pt(x, 0), to: Pt(x - 30, H * 0.85)), glow: true)
            }
        }
        let fast = min(1, time / 1.2)
        for s in streaks {
            let p = Pt(s.x * W, s.y * H)
            guard p.y > edge + 60 || edge == 0 else { continue }
            let glows = s.z > 0.72 && k > 0.12, c = glows ? Glow.ink(s.x * 3) : RGBA("#D3EEFB")
            b.stroke(Outline([.move(p), .line(p + Pt(0, -(6 + 62 * fast * s.z)))]), .linear([Stop(c.alpha(0.2 + 0.4 * s.z), 0), Stop(c.alpha(0), 1)], from: p, to: p + Pt(0, -(6 + 62 * fast * s.z))), 0.8 + s.z * 1.2, glow: true)
        }
        if top > -10 {
            b.stroke(.smooth(stride(from: -10.0, through: W + 10, by: 24).map { Pt($0, top + sin($0 * 0.03 + time * 3) * 5) }), RGBA("#FFF3DC", 0.9), 3, glow: true)
        }
        bubbles.draw(b)
        SubArt.draw(b.at(Pt(W / 2, subY), scale: hull, angle: tilt), time, .init(lamp: 1, thrust: 1, reading: 0, cone: 0.5 * min(1, k * 3)))
    }

    private func scenery(_ b: Brush) {
        let e = dawn * dawn * (3 - 2 * dawn), sun = Pt(size.x * 0.72, horizon + 22 - 74 * e)
        PartyArt.sky(b, size, horizon: horizon, dawn: e, sun: sun.y, time)
        for w in works { w.draw(b, calm: calm) }
        let best = works.filter { $0.age >= 0 }.min { $0.age < $1.age }
        let shine = best.map { ($0.color, max(0, 1 - $0.age / 1.8) * min(1, $0.age * 6)) } ?? (RGBA.lamp, 0)
        for row in 0..<PartyArt.rows {
            // Whoever's in a row is behind its water, up to the chest.
            for l in leapers where l.row == row { leap(b, l) }
            for (i, f) in floaters.enumerated() where f.row == row { sit(b, f, i, best?.to) }
            if row == 2 { sub(b) }
            for d in drops where d.row == row { b.fill(.circle(d.at, d.r), RGBA("#EFE6FF", 0.75 * min(1, d.age * 12))) }
            PartyArt.water(b, row, size, horizon: horizon, dawn: e, sun: sun, time, calm: calm, glow: shine)
        }
    }

    private func sub(_ b: Brush) {
        let at = Pt(size.x / 2, subY), c = b.at(at, scale: hull, angle: tilt), ring = c.point(SubArt.ring), here = b.point(.zero), k = b.scale
        SubArt.draw(c, time, .init(lamp: 1, thrust: 0, reading: 0, cone: 0))
        // The sun on its side.
        c.stroke(.arc(.zero, 0.975, -.pi * 0.42, .pi * 0.16), RGBA("#FFC9A0", 0.35 + 0.45 * dawn), 0.05, glow: true)
        guard afloat else { return }
        let hung = min(1, max(0, show - 2.2) / 0.8)
        if hung > 0 {
            let top = Pt((ring.x - here.x) / k, (ring.y - here.y) / k), out = size.x * 0.27 * hung
            for s in [-1.0, 1.0] {
                let x = size.x / 2 + s * out, y = PartyArt.wave(x, 2, size, horizon: horizon, time, calm: calm)
                PartyArt.bunting(b, top, Pt(x, y - 7), sag: 9, time)
                b.fill(.circle(Pt(x, y - 4), 6), .radial([Stop(RGBA("#FFB3A0"), 0), Stop(RGBA("#D8503F"), 1)], center: Pt(x - 2, y - 7), radius: 9))
            }
        }
        // It flies in, and stays.
        let land = min(1, max(0, show - 3) / 1.4), g = 1 - pow(1 - land, 2)
        if land > 0 { PartyArt.gull(b.at(c.point(Pt(0, -1.62)) - here + Pt((1 - g) * -size.x * 0.6, (1 - g) * -120 - abs(sin(time * 2.8)) * 2), scale: hull * 0.36, strength: min(1, land * 3)), time) }
    }

    private func sit(_ b: Brush, _ f: Floater, _ i: Int, _ look: Pt?) {
        let x = f.x * size.x, come = min(1, max(0, show - 0.7 - Double(i) * 0.16) / 0.7), y = PartyArt.wave(x, f.row, size, horizon: horizon, time, calm: calm)
        guard come > 0 else { return }
        let rise = 1 - pow(1 - come, 3), p = Pt(x, y - f.r * (f.species == nil ? 0.36 : 0.3) - f.hop + (1 - rise) * f.r * 3.4)
        let lean = PartyArt.slope(x, f.row, size, horizon: horizon, time, calm: calm) + (calm ? 0 : sin(time * 2.2 + f.phase) * 0.12)
        if let s = f.species { return SpeciesArt.draw(b.at(p, scale: f.r * 1.15, angle: lean), s, time + f.phase) }
        guard let l = f.pet else { return PartyArt.gull(b.at(p + Pt(0, f.r * 0.1), scale: f.r, angle: lean, flip: f.x > 0.5), time + f.phase) }
        let to = ((look ?? Pt(size.x / 2, subY)) - p).unit
        StrayArt.draw(b.at(p, scale: f.r, angle: lean, squash: 1 + min(0.14, abs(f.speed) * 0.0008)), l, time, .init(look: to, joy: 1, glow: 1.15))
    }

    private func leap(_ b: Brush, _ l: Leaper) {
        let q = min(1, l.age / l.long), base = PartyArt.wave(l.from + (l.to - l.from) * q, l.row, size, horizon: horizon, time, calm: calm) + l.r * 1.6
        let p = Pt(l.from + (l.to - l.from) * q, base - l.high * 4 * q * (1 - q)), right = l.to > l.from
        // It points along its way through the air.
        let turn = atan2(-l.high * 4 * (1 - 2 * q), abs(l.to - l.from)) * 0.8
        if let s = l.species {
            let upright = s.plan == .jelly || s.plan == .octopus
            SpeciesArt.draw(b.at(p, scale: l.r, angle: upright ? (right ? 1 : -1) * (q - 0.5) * 0.7 : right ? turn : -turn, flip: !right, strength: calm ? sin(.pi * q) : 1), s, time)
        } else if let pet = l.pet {
            StrayArt.draw(b.at(p, scale: l.r, angle: (right ? 1 : -1) * (q - 0.5) * 0.9, strength: calm ? sin(.pi * q) : 1), pet, time, .init(look: Pt(right ? 0.6 : -0.6, -0.3), joy: 1))
        }
    }
}
