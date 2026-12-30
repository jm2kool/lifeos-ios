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

    /// A stray that stayed. It tags along behind the sub in its hat.
    final class Pal {
        var guest: Guest
        fileprivate(set) var at: Pt, speed = Pt.zero
        fileprivate(set) var radius: Double
        /// How much of it is here yet, and how much of its somersault is left.
        fileprivate(set) var here = 0.0, flip = 0.0
        fileprivate var leaving = false
        fileprivate init(_ g: Guest, at p: Pt, radius r: Double) { guest = g; at = p; radius = r }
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
    /// What time of day it is up there.
    var light = Daylight.day
    var calm = false
    /// Whose sea it is, and that subject's colour. Neither is open water, as it always was.
    var realm: Realm?
    var hue: String?
    /// What's on the sub, and round it.
    var look = Look()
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
    /// No limit. While you're choosing, the line shows the three clamps that hold it; under way there's no line at all.
    var unbound = false
    /// How many of the clamps are open. See `unclamp`.
    private(set) var open = 0
    private var ajar = [0.0, 0, 0], clamps = 0.0
    /// The moment after the last clamp, before anything falls: everything goes dark.
    var hushed = false
    /// What's following a dive with no limit, and how long it has been growing.
    var follower: (id: UUID, seconds: Double)? { didSet { if let l = follower, l.id != oldValue?.id { lightArt = LightArt(l.id) } } }
    private var lightArt: LightArt?
    private var lightAt: Pt?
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
    private(set) var pets: [Pal] = []
    /// Which side of the sub they trail on, -1 or 1, and how far across they are.
    private var side = -1.0, across = -1.0
    private var shownDepth = 0.0
    /// The sea that's showing, and how much of it is.
    private var scene: Realm?, sceneK = 0.0, tone = RGBA("#7FD6FF"), toned = 0.0, sunk = 0.0, begun = false
    /// Studying makes the scene quieter. Halfway from 0 to 1 it has faded right out, and that's when it changes.
    private var hush = 0.0
    /// With a list to read on top of it the scene is hardly there, and on the first screen it stays behind the sub and the strays.
    private var covered: Bool { mode == .planning || mode == .reading }
    private var clear = 1.0
    private var studying: Bool { [.diving, .paused, .adrift, .arrived, .resting].contains(mode) }
    /// On the way to another sea: how long it's been, and which way, -1 or 1.
    private var voyage: (t: Double, way: Double)?
    var sailing: Bool { voyage != nil }
    private var sky: Daylight?
    private var plankton = Plankton()
    private var lamp = 1.0, thrust = 0.0, rush = 0.0, wobble = 0.0
    private var loose = 0.0, aim = 0.0, focus = 0.0, tether = 1.0, shownWords = 0.0, gap = 34.0, leaning = 0.0
    private(set) var swell = Swell()
    private var glow = Glow()
    private var wake = Slipstream(), aura = 0.0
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

    /// Strays that are yours now, the newest first. Three come along, and the rest stay in.
    func keep(_ guests: [Guest]) {
        let mine = guests.prefix(3)
        for p in pets { p.leaving = !mine.contains { $0.id == p.guest.id } }
        for (i, g) in mine.enumerated() {
            let n = node(g.id)
            if let p = pets.first(where: { $0.guest.id == g.id }) {
                p.guest = g
            } else if let n, n.leaving {
                // Just won over: it comes straight across from where it is.
                strays.removeAll { $0 === n }
                let p = Pal(g, at: n.at, radius: n.radius)
                p.speed = n.speed
                p.here = 1
                pets.append(p)
                bubbles.puff(n.at, 7, spread: n.radius, &dice)
            } else if n == nil {
                pets.append(Pal(g, at: Pt(-40 - Double(i) * 34, size.y * 0.66), radius: 14))
            }
        }
        // Still a stray, or one again: there's only ever one of anybody.
        pets.removeAll { p in strays.contains { $0.guest.id == p.guest.id && !$0.leaving } }
        pets.sort { a, b in (mine.firstIndex { $0.id == a.guest.id } ?? 9) < (mine.firstIndex { $0.id == b.guest.id } ?? 9) }
    }

    /// A pet you've just said hello to.
    func cheer(_ id: UUID) {
        guard let p = pets.first(where: { $0.guest.id == id }) else { return }
        p.flip = 1
        if !calm { p.speed = p.speed + Pt(0, -150) }
        bubbles.puff(p.at, 6, spread: p.radius, &dice)
    }

    enum Hit: Equatable { case stray(UUID), pet(UUID), sub, visitor(Int), water }

    func hit(_ p: Pt) -> Hit {
        if let n = strays.filter({ ($0.at - p).length < $0.radius + 16 }).min(by: { ($0.at - p).length < ($1.at - p).length }) { return .stray(n.guest.id) }
        let far = (sub - p).length
        if far > subScale, let n = pets.filter({ !$0.leaving && ($0.at - p).length < $0.radius + 14 }).min(by: { ($0.at - p).length < ($1.at - p).length }) { return .pet(n.guest.id) }
        if far < subScale + 22 { return .sub }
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
    /// One more clamp bangs open. The sub drops a hand's width and the lamp dims.
    func unclamp() {
        guard open < 3 else { return }
        open += 1
        wobble = 1
        subSpeed = subSpeed + Pt(open % 2 == 0 ? -70 : 70, calm ? 20 : 130)
        bubbles.puff(onSub(SubArt.ring), 8, spread: subScale * 0.3, &dice)
    }
    /// They all snap shut again.
    func clampUp() {
        if open > 0 { wobble = 1 }
        open = 0
        hushed = false
    }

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
    private func local() -> [Species] { 
        let here = Species.all.filter { Int(depth) >= $0.from && Int(depth) <= $0.to }, ours = Species.natives.filter { $0.sea == realm && Int(depth) >= $0.from }
        // The ones that only live here come by about as often as all the others together.
        return here + (ours.isEmpty ? [] : (0..<max(1, here.count)).map { ours[$0 % ours.count] })
    }

    // MARK: Another sea

    /// Up to the surface, across, and down into the next one. Say which sea it is by setting `realm`, `hue` and `depth` as usual.
    func sail(_ way: Double) {
        guard !calm else { return }
        voyage = (0, way < 0 ? -1 : 1)
        grab(nil)
        shine = nil
    }

    /// Where a journey is at: up by 1, out of the picture by `turn`, across by `down`, and home by `end`.
    private static let turn = 1.45, down = 2.0, end = 3.1

    private func carry(_ dt: Double) {
        let goal = hue.map { RGBA($0) }
        func become() { scene = realm; toned = goal == nil ? 0 : 1; if let g = goal { tone = g } }
        hush = begun ? max(0, min(1, hush + (studying ? dt : -dt) * 1.4)) : studying ? 1 : 0
        clear += ((covered ? 0.1 : mode == .drifting ? 0.55 : 1) - clear) * (begun ? min(1, dt * 4) : 1)
        guard begun else { begun = true; sceneK = realm == nil ? 0 : 1; return become() }
        guard let v = voyage else {
            if scene != realm { sceneK = max(0, sceneK - dt * 1.8); if sceneK == 0 { scene = realm } } else { sceneK += ((realm == nil ? 0 : 1) - sceneK) * min(1, dt * 1.6) }
            if let g = goal { tone = toned < 0.02 ? g : tone.mix(g, min(1, dt * 2.4)) }
            toned += ((goal == nil ? 0 : 1) - toned) * min(1, dt * 2.4)
            return
        }
        let t = v.t + dt
        if v.t < Self.turn, t >= Self.turn {
            // Out of sight: this is where one sea becomes the other.
            let to = Pt(size.x / 2 - v.way * (size.x / 2 + 90), sub.y), jump = to - sub
            sub = to
            for n in strays { n.at = n.at + jump }
            for p in pets { p.at = p.at + jump }
            visitors = []
            become()
        }
        sceneK += ((t < 0.7 || t > Self.down ? 1 : 0) * (scene == nil ? 0 : 1) - sceneK) * min(1, dt * 4)
        voyage = t >= Self.end ? nil : (t, v.way)
    }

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
        carry(dt)
        let above = voyage.map { $0.t < Self.down } ?? false
        shownDepth += ((above ? 0 : depth) - shownDepth) * min(1, dt * (above ? 4.5 : 2.2))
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
        wantLamp *= hushed ? 0 : 1 - 0.25 * Double(open)
        gap += (close - gap) * min(1, dt * 4)
        leaning += ((calm ? 0 : lean) - leaning) * min(1, dt * 4)
        home.x += leaning * 46
        // Held, it follows the finger. Let go, it swings on its line for a while before it settles.
        var stiff = 20.0, damping = 0.8
        if mode == .drifting, let g = grabbed { home = g; stiff = 190; damping = 0.72 } else if loose > 0 { stiff = 24; damping = calm ? 0.9 : 0.8 - 0.62 * loose }
        if let v = voyage {
            home = Pt(size.x / 2 + (v.t > 1 && v.t < Self.turn ? v.way * (size.x / 2 + 130) : 0), v.t < Self.down ? size.y * 0.47 + sin(time * 2) * 3 : home.y)
            stiff = v.t > 1 && v.t < Self.down ? 46 : 20
            damping = 0.95
        }
        loose = max(0, loose - dt / 3.4)
        subSpeed = subSpeed + ((home - sub) * stiff - subSpeed * (2 * stiff.squareRoot() * damping)) * dt
        sub = sub + subSpeed * dt
        subScale += (scale - subScale) * min(1, dt * 3)
        lamp += (wantLamp - lamp) * min(1, dt * (hushed || open > 0 ? 9 : 2))
        thrust += (max(wantThrust, rush, min(1, subSpeed.length / 420)) - thrust) * min(1, dt * 4)
        point(dt)
        let under = mode == .choosing || mode == .diving || mode == .paused || mode == .adrift
        tether += (sailing || (unbound && under && mode != .choosing) ? -tether : 1 - tether) * min(1, dt * (sailing ? 9 : 3.2))
        clamps += (((unbound && mode == .choosing) || open > 0 || charge > 0.3 ? 1 : 0) - clamps) * min(1, dt * 7)
        for i in 0..<3 { ajar[i] += ((i < open ? 1 : 0) - ajar[i]) * min(1, dt * 16) }
        follow(dt)
        shownWords += ((mode == .drifting ? words : 0) - shownWords) * min(1, dt * 5)
        swell.step(to: above ? size.y * 0.44 : mode == .choosing ? level.map { Swell.y($0, size.y) } : nil, held: sliding, dt, calm: calm)
        // It wakes a little more for every minute you stay.
        let long = min(1, (follower?.seconds ?? 0) / 7_200)
        glow.step(to: hushed ? 0 : max(charge, unbound ? (mode == .choosing ? 0.55 : mode == .diving ? 0.26 + 0.3 * long : 0) : 0), dt)
        if !calm, mode == .drifting { bubbles.trail(sub + Pt(0, -subScale * 0.4), speed: subSpeed.length, dt, &dice) }
        bubbles.step(dt, time, surface: swell.at)
        aura += (elements - aura) * min(1, dt * 1.8)
        wake.step(to: look[.trail], from: sub, subScale, speed: subSpeed, sinking: mode == .diving, resting: mode == .paused || mode == .adrift, dt, time, surface: swell.at, calm: calm, &dice)

        for (i, n) in strays.enumerated() { move(n, i, dt) }
        strays.removeAll { $0.leaving && $0.at.y < -80 }
        trail(dt)
        for i in pings.indices { pings[i].age += dt }
        pings.removeAll { $0.age > 3.2 }
        swim(dt)
        // It's always the right light when you open the app, and changes gently after that.
        sky = sky?.mix(light, min(1, dt * 0.6)) ?? light

        glow.tint = tone
        glow.tinted = toned
        // Coming up everything goes past downwards, and going down again it all comes back.
        let trip = voyage.map { v in v.t < 1 ? -1100 * sin(.pi * v.t) : v.t > Self.down ? 1300 * sin(.pi * (v.t - Self.down) / (Self.end - Self.down)) : 0 } ?? 0
        let fall = (mode == .diving ? 46.0 : mode == .adrift ? -20 : 5) * (calm ? 0.35 : 1) + rush * 1500 + trip
        // Drifting, the scene hangs still. It goes by slowly on a dive, and fast on a drop.
        sunk += ((mode == .diving ? 16.0 : 0) * (calm ? 0.35 : 1) + rush * 900 + trip * 0.7) * dt
        for i in specks.indices {
            specks[i].y -= fall * specks[i].z / size.y * dt
            specks[i].x += (sin(time * 0.3 + specks[i].tint * 20) * 0.004 * bob + leaning * 0.05 * specks[i].z) * dt
            if abs(specks[i].x - 0.5) > 0.54 { specks[i].x += specks[i].x < 0.5 ? 1.08 : -1.08 }
            if specks[i].y < -0.03 { specks[i].y += 1.06; specks[i].x = dice.unit() }
            if specks[i].y > 1.03 { specks[i].y -= 1.06 }
        }
        shimmer(fall, dt)
    }

    /// The glowing plankton lights up for whatever goes past it: the sub, your finger, the lamp, a ping.
    private func shimmer(_ fall: Double, _ dt: Double) {
        let finger = mode == .drifting ? shine : nil, pace = min(1, subSpeed.length / 240)
        plankton.step(to: (sky ?? light).glow * (mode == .diving ? 0.75 : 1), fall: fall, size, dt, calm: calm) { p in
            var k = 0.0
            if pace > 0.12 { k = pace * max(0, 1 - (p - sub).length / (subScale * 2.3)) * 1.6 }
            if focus > 0.02 { k = max(k, beam(p)) }
            if let f = finger { k = max(k, 1.4 - (p - f).length / 62) }
            for g in pings { k = max(k, (1 - abs((p - g.at).length - 40 - g.age * 210) / 34) * (1 - g.age / 3.2)) }
            return k
        }
        guard !calm else { return }
        plankton.wake("sub", at: sub, spread: subScale * 0.8, dt, &dice)
        plankton.wake("finger", at: finger ?? grabbed, spread: 9, dt, &dice)
    }

    /// It hangs along its line, and the water drags at it.
    private var tilt: Double {
        let hang = mode == .drifting ? atan((size.x / 2 - sub.x) / max(120, sub.y)) : 0
        return max(-0.7, min(0.7, hang + subSpeed.x * (mode == .drifting ? 0.0005 : 0.0016))) + sin(time * 0.7) * (calm ? 0 : 0.02) + sin(time * 24) * wobble * 0.05
    }
    /// A place on the sub, wherever it's hanging.
    private func onSub(_ p: Pt) -> Pt { sub + Pt(p.x * cos(tilt) - p.y * sin(tilt), p.x * sin(tilt) + p.y * cos(tilt)) * subScale }
    /// How strongly the elements round the sub burn. Down there it's for studying, so they keep themselves to themselves.
    private var elements: Double {
        switch mode {
        case .diving: 0.5
        case .paused, .adrift: 0.26
        case .choosing: 0.7
        default: 1
        }
    }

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

    /// The light keeps above the sub, where the line used to be. Landed, it moves over if there's somebody to meet.
    private func follow(_ dt: Double) {
        guard follower != nil else { return lightAt = nil }
        let landed = mode == .arrived, sway = calm ? 0.0 : 1.0
        let goal = landed ? Pt(size.x * (star == nil ? 0.5 : 0.78), size.y * 0.285) : Pt(sub.x, sub.y - subScale * 2.45)
        let from = lightAt ?? goal
        lightAt = from + (goal + Pt(sin(time * 0.6) * 5, sin(time * 0.9) * 4) * sway - from) * min(1, dt * 2)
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

    /// Where the pets like to be, in hulls from the sub: sideways, away from the middle, and down.
    private var spots: [Pt] {
        if pointing { return [Pt(1.75, -0.15), Pt(2.4, -0.75), Pt(1.8, -1.3)] }
        switch mode {
        case .choosing: return [Pt(1.35, 1.12), Pt(-1.35, 1.12), Pt(2.2, 1.3)]
        // Well back, so there's nothing to look at but the clock.
        case .diving, .paused, .adrift: return [Pt(1.9, 0.75), Pt(2.4, 1.5), Pt(1.75, 2.15)]
        case .arrived, .resting: return [Pt(1.95, -0.1), Pt(2.45, 0.62), Pt(1.85, 1.2)]
        default: return [Pt(1.75, 0.3), Pt(2.35, 1.02), Pt(1.6, 1.7)]
        }
    }

    /// They follow each other as much as the sub, so a line of them whips round after it.
    private func trail(_ dt: Double) {
        guard !pets.isEmpty else { return }
        if mode == .arrived || mode == .resting { side = -1 } else if sub.x < size.x * 0.4 { side = 1 } else if sub.x > size.x * 0.6 { side = -1 }
        across += (side - across) * min(1, dt * 2.6)
        let away = mode == .planning || mode == .reading, down = mode == .diving || mode == .paused || mode == .adrift
        let spots = spots, sway = calm ? 0.0 : 1.0
        var ahead = sub, was = Pt.zero
        for (i, p) in pets.enumerated() {
            let f = Double(i), spot = spots[min(i, spots.count - 1)]
            p.here += ((p.leaving ? 0 : 1) - p.here) * min(1, dt * (p.leaving ? 2.4 : 1.6))
            p.radius += ((down ? 12 : 15.5 - f * 0.7) - p.radius) * min(1, dt * 1.8)
            p.flip = max(0, p.flip - dt / 0.85)
            var goal = ahead + Pt((spot.x - was.x) * across, spot.y - was.y) * subScale
            goal = goal + Pt(sin(time * 0.83 + f * 2.1) * 7, sin(time * 1.21 + f * 1.4) * 6) * sway
            if p.leaving { goal = Pt(across > 0 ? size.x + 70 : -70, p.at.y + 10) } else if !away {
                let hat = p.radius * 2.4
                goal.x = min(size.x - p.radius - 10, max(p.radius + 10, goal.x))
                goal.y = min(size.y * 0.785, max(max(shownWords, swell.at) + hat, goal.y))
                // Round the sub, never through it.
                let d = goal - sub, room = subScale * 1.18 + p.radius
                if d.length < room { goal = sub + (d.length < 1 ? Pt(0, 1) : d.unit) * room }
            }
            let k = away ? 12.0 : [15.0, 11, 8][min(i, 2)]
            p.speed = p.speed + ((goal - p.at) * k - p.speed * (2 * k.squareRoot() * (calm ? 1 : 0.62))) * dt
            p.at = p.at + p.speed * dt
            ahead = p.at
            was = spot
        }
        pets.removeAll { $0.leaving && $0.here < 0.03 }
    }

    private func swim(_ dt: Double) {
        if let s = star { s.age += dt; s.at = s.at + (Pt(size.x * (follower == nil ? 0.5 : 0.3) + sin(time * 0.5) * 16, size.y * 0.27 + sin(time * 0.9) * 7) - s.at) * min(1, dt * 1.5) }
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

    /// The water in the subject's own colour. It never goes quite as black as open water, or they'd all look the same further down.
    private func coloured() -> (RGBA, RGBA) {
        let (top, mid) = shade(), deep = min(1, shownDepth / 3_000)
        // Greyed out, a warm colour turns to mud, so it's made stronger before it's made darker.
        let low = min(tone.r, tone.g, tone.b) * 0.6, high = max(tone.r, tone.g, tone.b), k = high / max(0.01, high - low)
        let deepened = RGBA((tone.r - low) * k, (tone.g - low) * k, (tone.b - low) * k)
        return (top.mix(deepened.darker(0.46 + 0.22 * deep), 0.82 * toned), mid.mix(deepened.darker(0.74 + 0.1 * deep), 0.82 * toned))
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
        let (top, mid) = coloured()
        let sky = sky ?? light
        // The sun never reached the deep, so it isn't missed there at night.
        let near = max(0, 1 - shownDepth / 420), sun = 1 - 0.74 * (1 - sky.sun) * max(0, 1 - shownDepth / 1_400)
        let warm = RGBA("#C8607C").mix(RGBA("#7A4C9E"), sky.dusk), glowing = max(sky.dawn, sky.dusk) * (0.12 + 0.88 * near)
        let high = top.darker(1 - sun).mix(RGBA("#1B2F63"), sky.moon * 0.42 * near).mix(warm, glowing * 0.34)
        let sea = [Stop(high, 0), Stop(mid.darker(1 - sun).mix(RGBA("#2A2A6B"), glowing * 0.4), 0.3), Stop(.black, 0.72), Stop(.black, 1)]
        if swell.shows {
            swell.sky(b, size, time, daylight: sky.sun, warm: max(sky.dawn, sky.dusk), moon: sky.moon, water: sea[0].color)
            if tether > 0.05 { swell.boat(b.at(.zero, strength: tether), W / 2, time) }
            swell.water(b, size, time, .linear(sea, from: Pt(0, max(0, swell.at)), to: Pt(0, H)), daylight: sky.sun)
        } else {
            b.fill(.box(0, 0, W, H, 0), .linear(sea, from: .zero, to: Pt(0, H)))
        }
        let above = b.at(Pt(0, max(0, swell.at + 14)))
        shafts(above, max(0, 1 - shownDepth / 260) * sun, sky)
        if glowing > 0.01 { lowSun(above, glowing, sky) }
        moonlight(above, sky.moon * (0.1 + 0.9 * max(0, 1 - shownDepth / 460)))
        glow.curtains(b, size, time)
        if let s = scene, sceneK > 0.01 {
            SeaArt.draw(b.at(.zero, strength: sceneK * clear * abs(hush * 2 - 1)), s, .init(size: size, time: calm ? 2.4 : time, sunk: sunk, depth: shownDepth, surface: swell.at + 14, ink: tone, quiet: hush > 0.5, calm: calm))
            // Clear water behind the words, so whatever goes by there they can be read.
            if mode != .choosing {
                let low = studying ? 200 : max(200, words + 14), end = low + 90, k = sceneK * clear * (studying ? 0.4 : 0.6), c = top.mix(mid, 0.5).darker(0.35)
                b.fill(.box(0, 0, size.x, end, 0), .linear([Stop(c.alpha(k), 0), Stop(c.alpha(k), low / end), Stop(c.alpha(0), 1)], from: .zero, to: Pt(0, end)))
            }
        }
        for v in visitors where v.at.y > swell.at + v.size {
            let fade = min(1, v.age / 1.2, max(0, v.life - v.age) / 1.6)
            if v.dash > 0.02 { b.light(v.at, v.size * 3, RGBA(v.species.color, 0.75 * v.dash * fade)) }
            SpeciesArt.draw(b.at(v.at, scale: v.size, angle: v.dash * (v.speed < 0 ? 0.3 : -0.3), flip: v.speed < 0, strength: fade * max(v.strength, v.lit, min(1, v.dash * 2))), v.species, time + v.life)
        }
        snow(b, near: false)
        plankton.draw(b, size, time, words: shownWords, surface: swell.at + 14)
        for p in pings {
            let r = 40 + p.age * 210, k = pow(max(0, 1 - p.age / 3.2), 1.6)
            b.stroke(.circle(p.at, r), RGBA("#BFE9FF", 0.5 * k), 1.6, glow: true)
            b.stroke(.circle(p.at, r * 0.86), RGBA("#BFE9FF", 0.18 * k), 5, glow: true)
        }
        if let s = star { SpeciesArt.draw(b.at(s.at, scale: s.size), s.species, time) }
        glow.plankton(b, size, around: sub, subScale, time, front: false)
        line(b)
        if let l = follower, let at = lightAt, mode == .diving || mode == .paused || mode == .adrift || mode == .arrived { lightArt?.draw(b.at(at, scale: mode == .arrived ? min(62, size.x * 0.155) : subScale * 0.62, strength: mode == .paused || mode == .adrift ? 0.45 : 1), seconds: l.seconds, time) }
        for p in pets.reversed() { pet(b, p) }
        for (i, n) in strays.enumerated().reversed() { stray(b, n, i) }
        let pose = SubArt.Pose(lamp: lamp, thrust: thrust, reading: mode == .paused || mode == .adrift || mode == .arrived ? 0 : 1, cone: mode == .drifting ? 0.8 : 1, aim: aim - tilt * focus, focus: focus)
        glow.halo(b, sub, subScale, time)
        let round = b.at(sub, scale: subScale, strength: aura), still = calm ? 2.4 : time
        wake.draw(b, still)
        if let k = look[.aura] { AuraArt.draw(round, k, still, front: false) }
        SubArt.draw(b.at(sub, scale: subScale, angle: tilt), time, pose, look)
        if let k = look[.aura] { AuraArt.draw(round, k, still, front: true) }
        glow.plankton(b, size, around: sub, subScale, time, front: true)
        bubbles.draw(b)
        snow(b, near: true)
    }

    /// The sun, low over the water, first thing or last thing.
    private func lowSun(_ b: Brush, _ k: Double, _ sky: Daylight) {
        let late = sky.dusk > sky.dawn
        let gold = RGBA(late ? "#FF9A5C" : "#FFC98A"), rose = RGBA(late ? "#A65CC2" : "#FF8FA3")
        let at = Pt(size.x * (late ? 0.7 : 0.42), -size.y * 0.1), breath = 1 + (calm ? 0 : 0.05 * sin(time * 0.35))
        b.light(at, size.y * 0.6 * breath, rose.alpha(0.24 * k))
        b.light(at, size.y * 0.34 * breath, gold.alpha(0.46 * k))
        b.fill(.box(0, 0, size.x, size.y * 0.3, 0), .linear([Stop(gold.alpha(0.1 * k), 0), Stop(rose.alpha(0.05 * k), 0.5), Stop(rose.alpha(0), 1)], from: .zero, to: Pt(0, size.y * 0.3)), glow: true)
    }

    /// A few cool blades of it, fanning out from where the moon is.
    private func moonlight(_ b: Brush, _ k: Double) {
        guard k > 0.01 else { return }
        let tint = RGBA("#AFC8FF"), at = Pt(size.x * 0.76, -size.y * 0.03)
        if !swell.shows {
            b.light(at, size.y * 0.42, tint.alpha(0.22 * k))
            b.light(at, size.x * 0.24, RGBA("#E9F0FF", 0.34 * k))
        }
        for i in 0..<4 {
            let f = Double(i), sway = calm ? 0 : sin(time * 0.13 + f * 1.9) * 0.05
            let angle = 0.86 - f * 0.42 + sway, long = size.y * (0.56 + 0.12 * sin(f * 2.3)), strength = k * (0.75 + 0.25 * sin(time * 0.33 + f * 2.2))
            let from = at + Pt((1.5 - f) * -30, 0), far = from + Pt(-sin(angle), cos(angle)) * long, out = Pt(cos(angle), sin(angle))
            for (w, a) in [(1.0, 0.05), (0.62, 0.06), (0.28, 0.07)] {
                let shape = [from + Pt(20 * w, 0), from + Pt(-20 * w, 0), far + out * (-52 * w), far + out * (52 * w)]
                b.fill(.polygon(shape), .linear([Stop(tint.alpha(a * strength), 0), Stop(tint.alpha(a * strength * 0.45), 0.5), Stop(tint.alpha(0), 1)], from: from, to: far), glow: true)
            }
        }
    }

    private func pet(_ b: Brush, _ p: Pal) {
        guard p.here > 0.02, p.at.y > -50, p.at.y < size.y + 50 else { return }
        let back = mode == .diving || mode == .paused || mode == .adrift
        let q = 1 - p.flip, turn = calm || p.flip == 0 ? 0 : q * q * (3 - 2 * q) * 2 * .pi * (across > 0 ? 1 : -1)
        let look = p.flip > 0 ? Pt(0, -0.3) : (sub - p.at).unit
        StrayArt.draw(b.at(p.at, scale: p.radius, angle: max(-0.4, min(0.4, p.speed.x * 0.0026)) + turn, squash: 1 + min(0.18, abs(p.speed.y) * 0.0007), strength: p.here * (back ? 0.62 : 1)),
                      p.guest.look, time, .init(look: look, joy: 1, glow: 0.8 + 0.8 * p.flip))
    }

    private func shafts(_ b: Brush, _ k: Double, _ sky: Daylight) {
        guard k > 0.01 else { return }
        let tint = RGBA("#9FD8F2").mix(RGBA("#C9D6EE"), 1 - sky.sun).mix(RGBA("#FFC7A0"), max(sky.dawn, sky.dusk) * 0.8)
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
        let deep = min(1, max(0, (shownDepth - 250) / 900)), warm = SubDecor.lamp(look, time)
        for s in specks where (s.z > 0.82) == near {
            let p = Pt(s.x * size.x, s.y * size.y)
            guard p.y > swell.at + 16 else { continue }
            let d = (p - sub).length
            let lit = max(max(0, 1 - d / (subScale * 4)) * lamp, min(1, beam(p) * 1.6))
            let r = 0.5 + s.z * 1.15
            let glows = s.tint < 0.12 + deep * 0.16
            let c = glows ? RGBA(s.tint < 0.09 ? "#7CF5E0" : "#8FB8FF") : RGBA("#C9DCEB").mix(warm, lit * 0.8)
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
        if clamps > 0.02 { for i in 0..<3 { clamp(b.at(ring + (p[1] - ring).unit * (subScale * (0.36 + 0.46 * Double(i))), scale: subScale * 0.21, angle: atan2(p[1].x - ring.x, ring.y - p[1].y), strength: clamps), ajar[2 - i], i) } }
    }

    /// Two steel jaws round the line. Open, they've swung wide and the light gets out.
    private func clamp(_ b: Brush, _ k: Double, _ i: Int) {
        let ink = Glow.ink(Double(i) * 0.3 + time * 0.1)
        b.light(.zero, 2.6, ink.alpha(0.22 + 0.65 * k))
        for s in [-1.0, 1] {
            let j = b.at(Pt(s * (0.1 + 0.75 * k), 0.5 * k), angle: s * 0.95 * k)
            j.fill(.box(s < 0 ? -1 : 0, -0.62, 1, 1.24, 0.28), .linear([Stop(RGBA("#8296AC"), 0), Stop(RGBA("#2B3848"), 1)], from: Pt(0, -0.62), to: Pt(0, 0.62)))
            j.fill(.circle(Pt(s * 0.55, 0), 0.17), RGBA("#141C26"))
        }
        b.fill(.box(-0.07, -0.5, 0.14, 1, 0.06), ink.lighter(0.4).alpha(0.9 * (1 - k)), glow: true)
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
