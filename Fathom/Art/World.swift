import Foundation

/// The living sea behind every screen. It knows nothing about SwiftUI: `step` moves it on, `draw` paints it.
final class World {
    enum Mode: Equatable { case drifting, choosing, planning, reading, diving, paused, adrift, arrived, resting }

    struct Guest: Equatable {
        var id: UUID
        var look: StrayLook
        var holding = true
    }

    final class Node {
        var guest: Guest
        var at: Pt, speed = Pt.zero
        var held: Pt?
        var startled = 0.0, joy = 0.0
        /// Let go of the line and swimming off.
        var leaving = false
        var radius: Double { 21 + Double(guest.look.stage) * 3.5 }
        init(_ g: Guest, at p: Pt) { guest = g; at = p }
    }

    private struct Speck { var x, y, z, tint: Double }
    private struct Ping { var at: Pt, age = 0.0 }
    private final class Visitor {
        let id: Int
        var species: Species, at: Pt, speed: Double, size: Double, strength: Double, age = 0.0, life: Double
        /// In your lamplight; just been touched, and off like a shot.
        var lit = 0.0, dash = 0.0
        init(_ s: Species, id: Int = 0, at p: Pt, speed: Double, size: Double, strength: Double, life: Double) {
            self.id = id; species = s; at = p; self.speed = speed; self.size = size; self.strength = strength; self.life = life
        }
    }

    // What the app tells it
    var size = Pt(393, 852)
    var mode: Mode = .drifting
    var depth = 0.0
    /// 0 at night, 1 in the day: how much light comes down from above.
    var daylight = 1.0
    var calm = false
    /// Where the sub is being held, if a finger has it.
    private var grabbed: Pt?
    /// Where the lamp is being pointed.
    var shine: Pt?
    /// How far the phone is tipped to the right, -1 to 1. Everything hangs a little that way.
    var lean = 0.0
    /// How high the water stands while you choose how deep to go, see `Length`. Nil when it's over the brim.
    var level: Double?
    /// The water is following a finger, so it shouldn't lag.
    var sliding = false
    /// No limit: the line lets go.
    var unbound = false
    /// Going aboard: 0 is out in the sea, 1 is right up against the window. Drawn as the sea coming closer round the sub.
    var boarding = 0.0
    /// The Dive button is being held, 0 to 1.
    var charge = 0.0
    /// The words on the first screen reach down to here. The line starts below them.
    var words = 0.0
    /// The strays have played enough and are pointing at the Dive button.
    var pointing = false
    var chosen: UUID?

    // What it works out
    private(set) var time = 0.0
    private(set) var sub = Pt(196, 400)
    private var subSpeed = Pt.zero
    private var subScale = 54.0
    private(set) var strays: [Node] = []
    private var shownDepth = 0.0
    private var lamp = 1.0, thrust = 0.0, rush = 0.0, wobble = 0.0
    private var loose = 0.0, aim = 0.0, focus = 0.0, tether = 1.0, shownWords = 0.0, gap = 34.0, leaning = 0.0
    private(set) var swell = Swell()
    private var glow = Glow()
    private var bubbles = Bubbles()
    private var visitorCount = 0
    private var specks: [Speck] = []
    private var pings: [Ping] = []
    private var visitors: [Visitor] = []
    private var star: Visitor?
    private var untilVisitor = 6.0
    private var dice = Seed(41)

    init() { specks = (0..<76).map { _ in Speck(x: dice.unit(), y: dice.unit(), z: dice.range(0.25...1), tint: dice.unit()) } }

    // MARK: Things that happen

    func invite(_ guests: [Guest]) {
        for n in strays where !guests.contains(where: { $0.id == n.guest.id }) { n.leaving = true; n.joy = 1 }
        for (i, g) in guests.enumerated() {
            if let n = strays.first(where: { $0.guest.id == g.id }) {
                n.guest = g
                if mode != .diving { n.leaving = false }
            } else {
                strays.append(Node(g, at: Pt(i % 2 == 0 ? size.x + 60 : -60, size.y * 0.2 + Double(i) * 40)))
            }
        }
    }

    enum Hit: Equatable { case stray(UUID), sub, visitor(Int), water }

    func hit(_ p: Pt) -> Hit {
        if let n = strays.filter({ ($0.at - p).length < $0.radius + 16 }).min(by: { ($0.at - p).length < ($1.at - p).length }) { return .stray(n.guest.id) }
        if (sub - p).length < subScale + 22 { return .sub }
        if mode == .drifting, let v = visitors.first(where: { ($0.at - p).length < $0.size * 1.3 + 16 }) { return .visitor(v.id) }
        return .water
    }

    /// Takes the sub by the hull, moves it, and lets it go with nil. It keeps the speed you gave it and swings.
    func grab(_ p: Pt?) {
        if p == nil, grabbed != nil {
            loose = 1
            let v = subSpeed.length
            if v > 1500 { subSpeed = subSpeed * (1500 / v) }
        }
        grabbed = p.map { Pt(min(size.x - 44, max(44, $0.x)), min(size.y * 0.84, max(size.y * 0.2, $0.y))) }
    }

    /// Touches someone passing by. They light up, and leave. Returns who it was.
    func startle(_ id: Int) -> Species? {
        guard let v = visitors.first(where: { $0.id == id }) else { return nil }
        v.dash = 1
        bubbles.puff(v.at, 7, spread: v.size * 0.5, &dice)
        return v.species
    }

    func puff(_ p: Pt) { bubbles.puff(p, 6, spread: 9, &dice) }
    /// The dive with no limit begins.
    func unleash() { glow.wake() }

    func hold(_ id: UUID, at p: Pt?) { node(id)?.held = p; if p != nil { node(id)?.startled = 1 } }
    func poke(_ id: UUID) {
        guard let n = node(id) else { return }
        n.startled = 1
        n.speed = n.speed + Pt(dice.range(-170...170), dice.range(-220...(-90)))
    }
    func shake() { wobble = 1; subSpeed = subSpeed + Pt(dice.range(-60...60), 40); bubbles.puff(sub + Pt(0, -subScale), 9, spread: subScale * 0.6, &dice) }
    func ping() {
        pings.append(Ping(at: sub))
        guard let s = local().randomElement() else { return }
        let left = dice.unit() < 0.5
        let at = Pt(left ? size.x * 0.24 : size.x * 0.76, size.y * dice.range(0.2...0.34))
        visitorCount += 1
        visitors.append(Visitor(s, id: visitorCount, at: at, speed: left ? 9 : -9, size: 46, strength: 0.95, life: 7))
    }
    /// The drop at the start of a dive, or the plunge when a put-off block is finally done.
    func drop(_ k: Double = 1) { rush = calm ? 0 : max(rush, k) }
    /// They've been shaken off. No hard feelings.
    func letGo() { for n in strays { n.leaving = true; n.joy = 1 } }
    func welcome(_ s: Species?) {
        star = s.map { Visitor($0, at: Pt(-90, size.y * 0.27), speed: 0, size: min(74, size.x * 0.19), strength: 1, life: .infinity) }
    }
    /// The stray whose block was just finished swims beside you, delighted.
    func befriend(_ id: UUID) { if let n = node(id) { n.leaving = false; n.joy = 1 } }

    func node(_ id: UUID) -> Node? { strays.first { $0.guest.id == id } }
    private func local() -> [Species] { Species.all.filter { Int(depth) >= $0.from && Int(depth) <= $0.to } }

    // MARK: Moving

    private var last: Double?
    /// Brings the sea up to a moment in time. A long gap (the app was away) is skipped, not replayed.
    func advance(to t: Double) {
        let dt = last.map { t - $0 } ?? 0
        last = t
        guard dt > 0 else { return }
        guard dt < 0.5 else { return step(1 / 60) }
        let n = max(1, Int((dt * 45).rounded(.up)))
        for _ in 0..<n { step(dt / Double(n)) }
    }

    func settle() { for _ in 0..<240 { step(1 / 60) } }

    func step(_ raw: Double) {
        let dt = min(1 / 20, max(0, raw))
        time += dt
        shownDepth += (depth - shownDepth) * min(1, dt * 2.2)
        rush = max(0, rush - dt * 0.55)
        wobble = max(0, wobble - dt * 1.4)

        let bob = calm ? 0.0 : 1.0
        var home = Pt(size.x / 2 + sin(time * 0.35) * 7 * bob, size.y * 0.46 + sin(time * 0.8) * 5 * bob)
        var scale = min(56, size.x * 0.142), wantLamp = 1.0, wantThrust = 0.12, close = 34.0
        switch mode {
        case .drifting:
            // Lower when there's more to read, and the strays bunch up, so nobody ends up behind the words.
            let others = Double(max(0, strays.count - 1))
            let first = shownWords + scale * 1.34 + (strays.isEmpty ? 24 : 70)
            let rest = max(size.y * 0.59, min(size.y * 0.675, first + others * 34))
            home.y += rest - size.y * 0.46
            if others > 0 { close = max(13, min(34, (rest - first) / others)) }
        case .choosing: home.y = size.y * 0.715 + sin(time * 0.8) * 3 * bob; scale *= 0.9
        case .planning: home.y = size.y + 130
        case .reading: home.y = -190
        case .diving: home.y = size.y * 0.47 + sin(time * 0.6) * 9 * bob; scale *= 1.08; wantThrust = 0.75
        case .paused: wantLamp = 0.35; wantThrust = 0
        case .adrift: home.y = size.y * 0.36 - sin(time * 0.5) * 12; wantLamp = 0.14; wantThrust = 0
        case .arrived: home.y = size.y * 0.5; wantThrust = 0
        case .resting: home.y = size.y * 0.42; wantLamp = 0.62; wantThrust = 0
        }
        gap += (close - gap) * min(1, dt * 4)
        leaning += ((calm ? 0 : lean) - leaning) * min(1, dt * 4)
        home.x += leaning * 46
        // Held, it follows the finger. Let go, it swings on its line for a while before it settles.
        var stiff = 20.0, damping = 0.8
        if mode == .drifting, let g = grabbed { home = g; stiff = 190; damping = 0.72 } else if loose > 0 { stiff = 24; damping = calm ? 0.9 : 0.8 - 0.62 * loose }
        loose = max(0, loose - dt / 3.4)
        subSpeed = subSpeed + ((home - sub) * stiff - subSpeed * (2 * stiff.squareRoot() * damping)) * dt
        sub = sub + subSpeed * dt
        subScale += (scale - subScale) * min(1, dt * 3)
        lamp += (wantLamp - lamp) * min(1, dt * 2)
        thrust += (max(wantThrust, rush, min(1, subSpeed.length / 420)) - thrust) * min(1, dt * 4)
        point(dt)
        let under = mode == .choosing || mode == .diving || mode == .paused || mode == .adrift
        tether += ((unbound && under ? 0 : 1) - tether) * min(1, dt * 3.2)
        shownWords += ((mode == .drifting ? words : 0) - shownWords) * min(1, dt * 5)
        swell.step(to: mode == .choosing ? level.map { Swell.y($0, size.y) } : nil, held: sliding, dt, calm: calm)
        glow.step(to: max(charge, unbound ? (mode == .choosing ? 1 : mode == .diving ? 0.26 : 0) : 0), dt)
        if !calm, mode == .drifting { bubbles.trail(sub + Pt(0, -subScale * 0.4), speed: subSpeed.length, dt, &dice) }
        bubbles.step(dt, time, surface: swell.at)

        for (i, n) in strays.enumerated() { move(n, i, dt) }
        strays.removeAll { $0.leaving && $0.at.y < -80 }
        for i in pings.indices { pings[i].age += dt }
        pings.removeAll { $0.age > 3.2 }
        swim(dt)

        let fall = (mode == .diving ? 46.0 : mode == .adrift ? -20 : 5) * (calm ? 0.35 : 1) + rush * 1500
        for i in specks.indices {
            specks[i].y -= fall * specks[i].z / size.y * dt
            specks[i].x += (sin(time * 0.3 + specks[i].tint * 20) * 0.004 * bob + leaning * 0.05 * specks[i].z) * dt
            if abs(specks[i].x - 0.5) > 0.54 { specks[i].x += specks[i].x < 0.5 ? 1.08 : -1.08 }
            if specks[i].y < -0.03 { specks[i].y += 1.06; specks[i].x = dice.unit() }
            if specks[i].y > 1.03 { specks[i].y -= 1.06 }
        }
    }

    /// It hangs along its line, and the water drags at it.
    private var tilt: Double {
        let hang = mode == .drifting ? atan((size.x / 2 - sub.x) / max(120, sub.y)) : 0
        return max(-0.7, min(0.7, hang + subSpeed.x * (mode == .drifting ? 0.0005 : 0.0016))) + sin(time * 0.7) * (calm ? 0 : 0.02) + sin(time * 24) * wobble * 0.05
    }
    /// A place on the sub, wherever it's hanging.
    private func onSub(_ p: Pt) -> Pt { sub + Pt(p.x * cos(tilt) - p.y * sin(tilt), p.x * sin(tilt) + p.y * cos(tilt)) * subScale }
    private var lampAt: Pt { onSub(Pt(0, 1.06)) }

    /// Swings the lamp round to the finger, and back down when it's gone.
    private func point(_ dt: Double) {
        var goal = 0.0
        if let s = shine, mode == .drifting { goal = atan2(lampAt.x - s.x, s.y - lampAt.y) }
        var turn = (goal - aim).truncatingRemainder(dividingBy: 2 * .pi)
        if turn > .pi { turn -= 2 * .pi } else if turn < -.pi { turn += 2 * .pi }
        aim += turn * min(1, dt * 7)
        focus += ((shine != nil && mode == .drifting ? 1 : 0) - focus) * min(1, dt * 5)
    }

    /// How much of the pointed lamp falls here.
    private func beam(_ p: Pt) -> Double {
        guard focus > 0.02 else { return 0 }
        let d = p - lampAt, dir = Pt(-sin(aim), cos(aim))
        let along = d.x * dir.x + d.y * dir.y, off = abs(d.x * dir.y - d.y * dir.x)
        guard along > 0 else { return 0 }
        return focus * max(0, 1 - off / (14 + along * 0.27)) * max(0, 1 - along / (subScale * 8))
    }

    private func perch(_ i: Int) -> Pt {
        let side = i % 2 == 0 ? 1.0 : -1.0
        if pointing { return Pt(size.x / 2 + side * (40 + Double(i / 2) * 50), size.y * 0.8 + Double(i / 2) * -46) }
        let sway = calm ? 0.0 : 1.0
        // Out of the way of the water, peering in from the sides.
        if mode == .choosing { return Pt(sub.x + side * (subScale * 1.9 + Double(i / 2) * 44), sub.y - 8 + Double(i / 2) * 34 + sin(time * 1.3 + Double(i) * 2.4) * 5 * sway) }
        return Pt(sub.x + side * (47 + Double(i % 3) * 13 + (34 - gap) * 1.3) + sin(time * 0.9 + Double(i) * 1.9) * 6 * sway,
                  sub.y - subScale * 1.34 - 28 - Double(i) * gap + sin(time * 1.3 + Double(i) * 2.4) * 5 * sway)
    }

    private func move(_ n: Node, _ i: Int, _ dt: Double) {
        n.startled = max(0, n.startled - dt * 0.9)
        var goal = perch(i), k = 26.0
        if n.leaving { goal = Pt(n.at.x + sin(time * 2 + Double(i)) * 50, -200); k = 1.6 }
        if let h = n.held { goal = h; k = 170; n.startled = 1 }
        if mode == .arrived || mode == .resting, n.joy > 0, !n.leaving { goal = Pt(size.x * 0.5 + 112, sub.y - 30 + sin(time * 2) * 8) }
        n.speed = n.speed + ((goal - n.at) * k - n.speed * (2 * k.squareRoot() * 0.55)) * dt
        n.at = n.at + n.speed * dt
    }

    private func swim(_ dt: Double) {
        if let s = star { s.age += dt; s.at = s.at + (Pt(size.x * 0.5 + sin(time * 0.5) * 16, size.y * 0.27 + sin(time * 0.9) * 7) - s.at) * min(1, dt * 1.5) }
        for v in visitors {
            v.lit += (beam(v.at) - v.lit) * min(1, dt * 4)
            v.dash = max(0, v.dash - dt * 0.55)
            v.age += dt * (1 + v.dash * 7)
            v.at.x += v.speed * (1 + v.dash * 11) * dt
            v.at.y += (sin(time + v.at.x * 0.01) * 3 - v.dash * 46) * dt
        }
        visitors.removeAll { $0.age > $0.life }
        guard mode == .diving || mode == .drifting || mode == .resting else { return }
        // A light brings them out.
        untilVisitor -= dt * (1 + 3 * focus)
        guard untilVisitor <= 0, visitors.count < 2, let s = local().randomElement() else { return }
        untilVisitor = dice.range(14...30)
        let right = dice.unit() < 0.5
        let v = dice.range(12...22) * (calm ? 0.5 : 1)
        visitorCount += 1
        visitors.append(Visitor(s, id: visitorCount, at: Pt(right ? -70 : size.x + 70, size.y * dice.range(0.16...0.72)), speed: right ? v : -v, size: dice.range(17...30), strength: 0.42, life: (size.x + 160) / v))
    }

    // MARK: Drawing

    private static let water: [(Double, RGBA, RGBA)] = [
        (0, RGBA("#14658F"), RGBA("#062B45")), (150, RGBA("#0C4467"), RGBA("#041D31")), (600, RGBA("#07233A"), RGBA("#020E19")),
        (1_500, RGBA("#040F1B"), RGBA("#01060C")), (4_000, RGBA("#04060E"), RGBA("#010206")), (6_500, RGBA("#050309"), RGBA("#010103")),
    ]

    private func shade() -> (RGBA, RGBA) {
        let w = Self.water, d = max(0, shownDepth + (mode == .reading ? 60 : 0))
        guard let i = w.firstIndex(where: { $0.0 > d }), i > 0 else { return d >= 1 ? (w.last!.1, w.last!.2) : (w[0].1, w[0].2) }
        let k = (d - w[i - 1].0) / (w[i].0 - w[i - 1].0)
        return (w[i - 1].1.mix(w[i].1, k), w[i - 1].2.mix(w[i].2, k))
    }

    private func closer(_ b: Brush) -> Brush {
        let e = max(0, min(1, boarding))
        guard e > 0 else { return b }
        let k = 1 + 0.4 * e + 8 * e * e, to = sub + (Pt(size.x / 2, size.y / 2) - sub) * e
        return b.at(to - sub * k, scale: k)
    }

    func draw(_ plain: Brush) {
        let b = closer(plain)
        let W = size.x, H = size.y
        let (top, mid) = shade()
        let sun = 0.32 + 0.68 * daylight
        let sea = [Stop(top.darker(1 - sun), 0), Stop(mid.darker(1 - sun), 0.3), Stop(.black, 0.72), Stop(.black, 1)]
        if swell.shows {
            swell.sky(b, size, time, daylight: daylight, water: sea[0].color)
            if tether > 0.05 { swell.boat(b.at(.zero, strength: tether), W / 2, time) }
            swell.water(b, size, time, .linear(sea, from: Pt(0, max(0, swell.at)), to: Pt(0, H)), daylight: daylight)
        } else {
            b.fill(.box(0, 0, W, H, 0), .linear(sea, from: .zero, to: Pt(0, H)))
        }
        shafts(b.at(Pt(0, max(0, swell.at + 14))), max(0, 1 - shownDepth / 260) * sun)
        glow.curtains(b, size, time)
        for v in visitors where v.at.y > swell.at + v.size {
            let fade = min(1, v.age / 1.2, max(0, v.life - v.age) / 1.6)
            if v.dash > 0.02 { b.light(v.at, v.size * 3, RGBA(v.species.color, 0.75 * v.dash * fade)) }
            SpeciesArt.draw(b.at(v.at, scale: v.size, angle: v.dash * (v.speed < 0 ? 0.3 : -0.3), flip: v.speed < 0, strength: fade * max(v.strength, v.lit, min(1, v.dash * 2))), v.species, time + v.life)
        }
        snow(b, near: false)
        for p in pings {
            let r = 40 + p.age * 210, k = pow(max(0, 1 - p.age / 3.2), 1.6)
            b.stroke(.circle(p.at, r), RGBA("#BFE9FF", 0.5 * k), 1.6, glow: true)
            b.stroke(.circle(p.at, r * 0.86), RGBA("#BFE9FF", 0.18 * k), 5, glow: true)
        }
        if let s = star { SpeciesArt.draw(b.at(s.at, scale: s.size), s.species, time) }
        glow.plankton(b, size, around: sub, subScale, time, front: false)
        line(b)
        for (i, n) in strays.enumerated().reversed() { stray(b, n, i) }
        let pose = SubArt.Pose(lamp: lamp, thrust: thrust, reading: mode == .paused || mode == .adrift || mode == .arrived ? 0 : 1, cone: mode == .drifting ? 0.8 : 1, aim: aim - tilt * focus, focus: focus)
        glow.halo(b, sub, subScale, time)
        SubArt.draw(b.at(sub, scale: subScale, angle: tilt), time, pose)
        glow.plankton(b, size, around: sub, subScale, time, front: true)
        bubbles.draw(b)
        snow(b, near: true)
    }

    private func shafts(_ b: Brush, _ k: Double) {
        guard k > 0.01 else { return }
        let tint = RGBA("#9FD8F2").mix(RGBA("#C9D6EE"), 1 - daylight)
        for i in 0..<6 {
            let f = Double(i), sway = calm ? 0 : sin(time * 0.16 + f * 1.7) * 18
            let x = size.x * (0.02 + f * 0.19) + sway, w = 16 + 15 * abs(sin(f * 2.1)), long = size.y * (0.42 + 0.16 * abs(sin(f * 1.3)))
            for (g, a) in [(2.4, 0.035), (1.6, 0.045), (0.9, 0.05)] {
                let lean = size.x * 0.2
                let strength = a * k * (0.7 + 0.3 * sin(time * 0.4 + f * 2))
                let shape = [Pt(x - w * g, -10), Pt(x + w * g, -10), Pt(x + w * g * 2.2 + lean, long), Pt(x - w * g * 1.4 + lean, long)]
                b.fill(.polygon(shape), .linear([Stop(tint.alpha(strength), 0), Stop(tint.alpha(strength * 0.4), 0.5), Stop(tint.alpha(0), 1)], from: Pt(x, 0), to: Pt(x + lean, long)), glow: true)
            }
        }
    }

    private func snow(_ b: Brush, near: Bool) {
        let deep = min(1, max(0, (shownDepth - 250) / 900))
        for s in specks where (s.z > 0.82) == near {
            let p = Pt(s.x * size.x, s.y * size.y)
            guard p.y > swell.at + 16 else { continue }
            let d = (p - sub).length
            let lit = max(max(0, 1 - d / (subScale * 4)) * lamp, min(1, beam(p) * 1.6))
            let r = 0.5 + s.z * 1.15
            let glows = s.tint < 0.12 + deep * 0.16
            let c = glows ? RGBA(s.tint < 0.09 ? "#7CF5E0" : "#8FB8FF") : RGBA("#C9DCEB").mix(.lamp, lit * 0.8)
            let a = (glows ? 0.35 + 0.35 * sin(time * 1.3 + s.tint * 90) : 0.13 + s.z * 0.2) + lit * 0.5
            if rush > 0.05 {
                b.stroke(Outline([.move(p), .line(p + Pt(0, 90 * rush * s.z))]), c.alpha(min(0.8, a)), r * 1.3, glow: true)
            } else {
                b.fill(.circle(p, r), c.alpha(max(0, min(1, a))), glow: true)
            }
        }
    }

    /// The line to the surface. The strays hang on it, so it bends to where they are.
    private func line(_ b: Brush) {
        let ring = onSub(SubArt.ring)
        guard ring.y > 0 else { return }
        var p = [ring]
        if !pointing { for (i, n) in strays.enumerated() where !n.leaving && n.guest.holding && n.at.y < p.last!.y { p.append(grip(n, i)) } }
        let last = p.last!, top = swell.shows ? swell.wave(size.x / 2, time) + 5 : -20
        if tether > 0.03 {
            // Pushed up, the line has more than it needs, and it bows out to the side.
            let slack = mode == .drifting ? max(0, size.y * 0.59 - sub.y) * 0.3 : 0
            let side = last.x < size.x / 2 ? 1.0 : -1.0
            let end = Pt(size.x / 2 + (last.x - size.x / 2) * (1 - tether), last.y + (top - last.y) * tether)
            p.append(Pt(size.x / 2 + (last.x - size.x / 2) * 0.35 + slack * side, last.y + (end.y - last.y) * 0.55))
            p.append(end)
        }
        guard p.count > 1 else { return }
        // It fades out below whatever is written at the top.
        let fade = shownWords > 1 && !swell.shows
        b.stroke(.smooth(p), .linear([Stop(RGBA("#8FA9C2", 0.75), 0), Stop(RGBA("#8FA9C2", swell.shows ? 0.5 : fade ? 0 : 0.12), 1)], from: ring, to: Pt(size.x / 2, max(0, fade ? min(shownWords, ring.y - 20) : top))), 1.3)
    }

    private func grip(_ n: Node, _ i: Int) -> Pt { n.at + Pt((i % 2 == 0 ? -0.86 : 0.86) * n.radius, 0.5 * n.radius) }

    private func stray(_ b: Brush, _ n: Node, _ i: Int) {
        let target = pointing ? Pt(size.x / 2, size.y) : n.held ?? (mode == .diving ? Pt(size.x / 2, -200) : sub)
        let look = (target - n.at).unit
        let wink = StrayArt.Mood(look: look, joy: n.joy, startled: max(n.startled, mode == .diving && rush > 0.2 ? 1 : 0), glow: chosen == n.guest.id ? 1.8 : 1)
        let stretch = 1 + min(0.22, abs(n.speed.y) * 0.0006)
        StrayArt.draw(b.at(n.at, scale: n.radius, angle: max(-0.5, min(0.5, n.speed.x * 0.0022)), squash: stretch), n.guest.look, time, wink)
    }
}
