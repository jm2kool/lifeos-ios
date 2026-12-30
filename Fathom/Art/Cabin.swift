import Foundation

/// Inside the sub. You walk about in it, the animals you've met float round you, and things turn up in it. Like `World`, it
/// knows nothing about SwiftUI: `step` moves it on, `draw` paints it.
final class Cabin {
    enum Who: Equatable, Sendable { case pet(StrayLook), animal(Species) }
    struct Guest: Equatable, Sendable { var id: String, who: Who }
    /// Something standing on a shelf.
    struct Trinket: Equatable, Sendable { var id: String, key: String }
    enum Hit: Equatable { case guest(String), furniture(String), trinket(String), spot(Int), gadget(String), ladder(Int), floor }

    final class Floater {
        let guest: Guest
        var at: Pt, speed = Pt.zero, goal: Pt
        /// 0 is far back, 1 is right up front.
        let depth: Double
        let phase: Double
        /// Which deck it's floating about on.
        var deck = CabinDecks.home
        var turn = 1.0, joy = 0.6, startled = 0.0, look = Pt.zero
        var again = 0.0
        var radius: Double { if case .pet(let l) = guest.who { 19 + Double(l.stage) * 2.4 } else { 33 + 7 * depth } }
        init(_ g: Guest, at p: Pt, depth: Double, phase: Double) { guest = g; at = p; goal = p; self.depth = depth; self.phase = phase }
    }

    private struct Mote { var at: Pt, speed: Pt, age = 0.0, life: Double, kind: Int, ink: RGBA }

    // What the app tells it
    var size = Pt(393, 852)
    var calm = false
    var depth = 0.0
    var daylight = 1.0
    /// 0 is out in the sea with your nose against the glass, 1 is inside.
    var inside = 1.0
    private(set) var furniture: Set<String> = []
    /// What you've got on, the animals you've met and the room things you've bought.
    var look = Look()
    var met: [Species] = []
    var bought: Set<String> = []
    private(set) var treasures: [Trinket] = [], keepsakes: [Trinket] = []
    private(set) var hidden: Set<String> = []
    /// Lights brought home from dives with no limit, in jars.
    private(set) var jars: [(light: Light, art: LightArt)] = []
    /// Dug something out, and it's yours. Or looked, and there was nothing there.
    var found: ((String) -> Void)?
    var empty: ((CabinSpot) -> Void)?
    var stepped: (() -> Void)?
    /// Used something aboard, and how many times that makes; got to the other end of a ladder; settled down in the aquarium.
    var used: ((Gadget, Int) -> Void)?
    var climbed: ((Int) -> Void)?
    var settled: ((Lounge) -> Void)?

    // You
    private(set) var at = Cabin.helm
    private(set) var speed = Pt.zero
    private(set) var pose = ReaderArt.Pose(turn: 0.4, sit: 1, read: 1)
    private var goal = Cabin.helm, facing = 1.0
    /// The finger it's following, on the screen.
    private var finger: Pt?
    private var steering: Bool { finger != nil }
    private var idle = 0.0
    private var seat: Pt?
    private var job: CabinSpot?
    /// Which deck you're on. On a ladder it's the one you're leaving until you're halfway, and `level` is how far between them you are.
    private(set) var deck = CabinDecks.home
    private(set) var level = Double(CabinDecks.home)
    private var climb: (ladder: CabinDecks.Ladder, from: Int, to: Int, q: Double)?
    var climbing: Bool { climb != nil }
    /// On your way to use something, or to a ladder.
    private var errand: Gadget?, rung: CabinDecks.Ladder?
    /// Using it.
    private var act: (gadget: Gadget, left: Double)?
    /// How each gadget is getting on, 1 down to 0, and how often it's been touched.
    private(set) var on: [String: Double] = [:]
    private var times: [String: Int] = [:]
    /// Going to settle in front of the fish, or settled. And on a break, so you go back there by yourself.
    private(set) var lounging: Lounge?
    private var lastLounge: Lounge?
    private var resting = false
    private var digging = 0.0
    private(set) var prize: (key: String, age: Double, from: Pt)?

    private(set) var time = 0.0
    private(set) var camera = 0.0
    private(set) var floaters: [Floater] = []
    private var lids: [Int: Double] = [:]
    private var nudges: [String: Double] = [:]
    private var motes: [Mote] = []
    private var specks: [(Double, Double, Double)] = []
    private var passer: (who: Species, x: Double, y: Double, v: Double, size: Double)?
    private var untilPasser = 5.0, untilNote = 3.0
    private var dice = Seed(77)
    private var last: Double?

    static let body = 48.0
    static let helm = CabinRooms.helm + Pt(-6, -2), chair = CabinRooms.chair + Pt(-4, -4)
    /// On the deck you live on. `CabinDecks` has the others.
    static let walk = CabinDecks.walk(CabinDecks.home), air = CabinDecks.air(CabinDecks.home)
    private var paths: (x: ClosedRange<Double>, y: ClosedRange<Double>) { CabinDecks.walk(deck) }

    /// Where each piece goes, and how big it is there.
    static let places: [String: (at: Pt, scale: Double)] = [
        "mug": (Pt(955, 600), 11), "plant": (Pt(796, 612), 38), "radio": (Pt(1062, 342), 24), "cat": (Pt(742, 370), 32),
        "gramophone": (Pt(1184, 508), 42), "telescope": (Pt(408, 610), 48), "hammock": (Pt(2352, 520), 74), "globe": (Pt(1662, 604), 40),
        "lava": (Pt(256, 486), 26), "piano": (Pt(1796, 592), 58), "helmet": (Pt(1560, 238), 28), "rug": (Pt(868, 712), 180), "lights": (Pt(870, 190), 40),
    ]

    init() { specks = (0..<34).map { _ in (dice.unit(), dice.unit(), dice.range(0.3...1)) } }

    // MARK: Moving in

    func furnish(_ keys: [String]) { furniture = Set(keys) }
    func shelve(treasures t: [Trinket], keepsakes k: [Trinket]) {
        treasures = Array(t.suffix(16))
        keepsakes = Array(k.suffix(CabinRooms.keepsakeRoom))
        hidden.subtract(t.map(\.key))
    }
    /// The newest first. Only so many hooks.
    func hang(_ lights: [Light]) { jars = lights.prefix(CabinRooms.hooks.count).map { ($0, LightArt($0.id)) } }
    func hide(_ keys: [String]) { hidden = Set(keys) }

    func invite(_ guests: [Guest]) {
        floaters.removeAll { f in !guests.contains { $0 == f.guest } }
        for (i, g) in guests.enumerated() where !floaters.contains(where: { $0.guest.id == g.id }) {
            // Spread out over the rooms, the first ones nearest the door.
            var s = Seed(g.id.unicodeScalars.reduce(UInt64(5)) { ($0 ^ UInt64($1.value)) &* 0x100_0000_01b3 })
            let share = CabinRooms.width / Double(max(6, guests.count))
            let p = Pt(200 + share * (Double(i * 7 % max(6, guests.count)) + s.range(0.1...0.7)), s.range(260...540))
            floaters.append(Floater(g, at: keep(p, Self.air), depth: s.unit(), phase: s.range(0...40)))
        }
    }

    /// Back in your chair, book open, for the moment the hatch opens.
    func settleIn() {
        at = Self.helm; goal = at; speed = .zero; seat = at; facing = 1
        pose = ReaderArt.Pose(turn: 0.4, sit: 1, read: 1)
        ashore()
        idle = 20
        deck = CabinDecks.home; level = Double(deck)
        for f in floaters { f.deck = deck }
        camera = aim()
    }

    /// Whatever you were in the middle of, you aren't any more.
    private func ashore() {
        job = nil; prize = nil; digging = 0; finger = nil; last = nil
        climb = nil; errand = nil; rung = nil; act = nil; on = [:]
        lounging = nil; resting = false; seat = nil
        pose.climb = 0; pose.rest = 0; pose.lounge = nil; pose.reach = 0; pose.peer = 0; pose.dance = 0
    }

    /// A break: you come into the aquarium and get comfortable in front of the glass. Already there, you just stay there.
    func rest(_ l: Lounge, there: Bool = false) {
        ashore()
        resting = true
        deck = CabinDecks.below; level = Double(deck)
        speed = .zero; idle = 0
        pose = ReaderArt.Pose(turn: 0.9)
        facing = 1
        at = there ? CabinDecks.lounge : Pt(CabinDecks.lounge.x - 250, 704)
        settle(l)
        if there { at = goal; pose.lounge = l; pose.rest = 1 }
        // A few of them come down to sit with you.
        for (i, f) in floaters.enumerated() {
            f.deck = i < 7 ? deck : CabinDecks.home
            if i < 7 { f.at = keep(Pt(CabinDecks.lounge.x + (Double(i) - 3) * 96, 300 + Double(i * 5 % 7) * 32), CabinDecks.air(deck)); f.goal = f.at; f.speed = .zero }
        }
        camera = aim()
    }

    private func settle(_ l: Lounge) {
        lounging = l; lastLounge = l
        seat = nil
        goal = CabinDecks.lounge
    }

    /// The next way of sitting: anything but the last one.
    private func another() -> Lounge { dice.pick(Lounge.allCases.filter { $0 != lastLounge }) }

    // MARK: Touching

    private var k: Double { size.y / CabinRooms.high }
    private var across: Double { size.x / k }
    /// A point on the screen, in the cabin.
    func place(_ p: Pt) -> Pt { Pt(p.x / k + camera, p.y / k) }
    /// And back.
    func screen(_ p: Pt) -> Pt { Pt((p.x - camera) * k, p.y * k) }

    func hit(_ screen: Pt) -> Hit {
        guard climb == nil else { return .floor }
        let p = place(screen)
        if let f = floaters.filter({ $0.deck == deck && ($0.at - p).length < $0.radius + 13 }).min(by: { ($0.at - p).length < ($1.at - p).length }) { return .guest(f.guest.id) }
        if let l = ladder(p) { return .ladder(l.id) }
        guard deck == CabinDecks.home else { return gadget(p).map { .gadget($0) } ?? .floor }
        // Something glinting under your finger wins over what it's hidden in.
        let spots = CabinSpot.all.filter { ($0.needs.map(furniture.contains) ?? true) && ($0.mouth - p).length < $0.reach }
        if let s = spots.first(where: { holds($0) != nil && near($0) }) { return .spot(s.id) }
        if let t = shelf(p) { return .trinket(t) }
        if let f = Self.places.filter({ furniture.contains($0.key) && over($0.key, $0.value, p) }).min(by: { ($0.value.at - p).length < ($1.value.at - p).length }) { return .furniture(f.key) }
        if let s = spots.min(by: { ($0.mouth - p).length < ($1.mouth - p).length }) { return .spot(s.id) }
        return gadget(p).map { .gadget($0) } ?? .floor
    }

    private func gadget(_ p: Pt) -> String? {
        Gadget.on(deck, bought).filter { ($0.touch - p).length < $0.reach }.min { ($0.touch - p).length / $0.reach < ($1.touch - p).length / $1.reach }?.key
    }

    /// Going up, it's the ladder itself. Going down, it's the hole in the floor and the rails that stick out of it.
    private func ladder(_ p: Pt) -> CabinDecks.Ladder? {
        CabinDecks.ladders.first { abs($0.x - p.x) < 36 && ($0.foot == deck ? p.y < 660 : $0.head == deck && p.y > 530 && p.y < 712) }
    }

    private func over(_ key: String, _ f: (at: Pt, scale: Double), _ p: Pt) -> Bool {
        switch key {
        // It's floor, really: you have to be standing on it for it to be about the rug.
        case "rug": p.x > f.at.x - 170 && p.x < f.at.x + 100 && abs(p.y - f.at.y) < 20 && (p - at).length < 70
        case "lights": p.x > 560 && p.x < 1200 && p.y > 112 && p.y < 206
        case "plant": abs(p.x - f.at.x) < 34 && p.y > 566 && p.y < 612
        default: (f.at - p).length < max(26, f.scale)
        }
    }

    private func shelf(_ p: Pt) -> String? {
        for (i, t) in treasures.enumerated() where (CabinRooms.treasureSpot(i) - p).length < 34 { return t.id }
        for (i, t) in keepsakes.enumerated() where (CabinRooms.keepsakeSpot(i) - p).length < 31 { return t.id }
        for (j, h) in zip(jars, CabinRooms.hooks) where (h - p).length < 32 { return j.light.id.uuidString }
        return nil
    }

    /// What a tap does. The app shows the words; everything that moves is seen to here.
    @discardableResult
    func tap(_ screen: Pt) -> Hit {
        guard climb == nil else { return .floor }
        let h = hit(screen), p = place(screen)
        idle = 0
        switch h {
        case .guest(let id): poke(id)
        case .furniture(let k): nudge(k)
        case .trinket(let id): nudges[id] = 1
        case .spot(let i): look(in: i)
        case .gadget(let k): use(k)
        case .ladder(let i): if let l = CabinDecks.ladders.first(where: { $0.id == i }) { take(l) }
        case .floor:
            go(to: p)
            if deck == CabinDecks.home, let s = [Self.chair, Self.helm].first(where: { abs(p.x - $0.x) < 46 && p.y > 540 && p.y < 684 }) { goal = s; seat = s }
        }
        return h
    }

    func poke(_ id: String) {
        guard let f = floaters.first(where: { $0.guest.id == id }) else { return }
        f.startled = 1; f.joy = 1
        f.speed = f.speed + Pt(dice.range(-60...60), -70)
        facing = f.at.x < at.x ? -1 : 1
    }

    func go(to p: Pt) {
        guard climb == nil, prize.map({ $0.age > 1.3 }) ?? true else { return }
        prize = nil; job = nil; digging = 0; idle = 0; errand = nil; rung = nil; act = nil; lounging = nil
        goal = keep(p, paths)
        // Pointing at the wall or the air means going there, not to the back of the room.
        if p.y < CabinRooms.skirting { goal.y = min(max(at.y, 690), 712) }
        seat = nil
    }

    /// Walks towards the finger for as long as it's down.
    func steer(_ screen: Pt?) {
        if screen == nil, steering { goal = keep(at + speed * 0.12, paths) }
        finger = screen
    }

    /// Goes over to a hiding place and has a rummage.
    func look(in id: Int) {
        guard deck == CabinDecks.home, climb == nil, let s = CabinSpot.all.first(where: { $0.id == id }), prize == nil else { return }
        go(to: s.stand)
        goal = keep(s.stand, paths)
        job = s
    }

    /// Goes over to something and has a go on it.
    func use(_ key: String) {
        guard climb == nil, prize == nil, let g = Gadget.on(deck, bought).first(where: { $0.key == key }) else { return }
        go(to: g.stand)
        if g.move == .lounge { return settle(another()) }
        goal = keep(g.stand, paths)
        errand = g
    }

    /// Up or down a ladder, to whichever deck you aren't on.
    func take(_ l: CabinDecks.Ladder) {
        guard climb == nil, prize == nil, l.foot == deck || l.head == deck else { return }
        go(to: Pt(l.x, CabinDecks.Ladder.hold))
        goal = Pt(l.x, CabinDecks.Ladder.hold)
        rung = l
    }
    /// The ladder from this deck to another, for buttons.
    func climb(to d: Int) { if let l = CabinDecks.ladder(from: deck, to: d) { take(l) } }

    private func nudge(_ key: String) {
        nudges[key] = 1
        guard let f = Self.places[key] else { return }
        facing = f.at.x < at.x ? -1 : 1
        switch key {
        case "cat": puff(f.at + Pt(0, -24), 4, kind: 1, RGBA("#FF8FA0"))
        case "radio", "gramophone", "piano": puff(f.at + Pt(10, -f.scale), 5, kind: 2, .lamp)
        case "plant": puff(f.at + Pt(0, -30), 4, kind: 0, RGBA("#9BE08A"))
        case "lights": for i in 0..<5 { puff(Pt(600 + Double(i) * 140, 190), 2, kind: 0, .lamp) }
        default: puff(f.at + Pt(0, -f.scale * 0.6), 4, kind: 0, .lamp)
        }
    }

    private func puff(_ p: Pt, _ n: Int, kind: Int, _ c: RGBA) {
        guard motes.count < 60 else { return }
        for i in 0..<n { motes.append(Mote(at: p + Pt(dice.range(-12...12), dice.range(-6...6)), speed: Pt(dice.range(-22...22), dice.range(-52...(-26))), age: -Double(i) * 0.16, life: dice.range(1.2...2), kind: kind, ink: c)) }
    }

    /// What's hidden here, if anything still is.
    func holds(_ s: CabinSpot) -> String? { CabinSpot.places.first { $0.value.id == s.id && hidden.contains($0.key) }?.key }
    func near(_ s: CabinSpot) -> Bool { abs(s.stand.x - at.x) < 150 }

    private func keep(_ p: Pt, _ r: (x: ClosedRange<Double>, y: ClosedRange<Double>)) -> Pt {
        Pt(min(r.x.upperBound, max(r.x.lowerBound, p.x)), min(r.y.upperBound, max(r.y.lowerBound, p.y)))
    }

    // MARK: Moving

    func advance(to t: Double) {
        let dt = last.map { t - $0 } ?? 0
        if last == nil { camera = aim() }
        last = t
        guard dt > 0 else { return }
        guard dt < 0.5 else { return step(1 / 60) }
        let n = max(1, Int((dt * 45).rounded(.up)))
        for _ in 0..<n { step(dt / Double(n)) }
    }

    func step(_ raw: Double) {
        let dt = min(1 / 20, max(0, raw))
        time += dt
        if let finger { go(to: place(finger)) }
        if climb != nil { ascend(dt) } else { walk(dt) }
        rummage(dt)
        tinker(dt)
        for f in floaters { float(f, dt) }
        untilNote -= dt
        if untilNote < 0 {
            untilNote = dice.range(2.2...3.4)
            if deck == CabinDecks.home { for k in ["radio", "gramophone"] where furniture.contains(k) { if let f = Self.places[k] { puff(f.at + Pt(12, -f.scale * 0.8), 1, kind: 2, RGBA("#FFDFA0")) } } }
        }
        for (k, v) in nudges { nudges[k] = v > dt * 0.7 ? v - dt * 0.7 : nil }
        for i in motes.indices { motes[i].age += dt; if motes[i].age > 0 { motes[i].at = motes[i].at + motes[i].speed * dt + Pt(sin(time * 3 + motes[i].life * 9) * 10 * dt, 0) } }
        motes.removeAll { $0.age > $0.life }
        camera += (aim() - camera) * min(1, dt * (steering ? 4.5 : 3.2))
        outside(dt)
    }

    /// The camera keeps you a little behind the middle, so you see where you're going, and never looks past the hull.
    private func aim() -> Double {
        let s = CabinDecks.spans[deck]
        return min(s.upperBound - across, max(s.lowerBound, at.x + speed.x * 0.32 - across / 2))
    }

    private func ease(_ v: inout Double, _ to: Double, _ dt: Double, _ rate: Double) { v += (to - v) * min(1, dt * rate) }

    private func walk(_ dt: Double) {
        var to = goal - at
        // Get up first.
        if pose.sit > 0.35, seat == nil { to = .zero }
        if pose.rest > 0.12 { to = .zero }
        let far = to.length, top = min(far * 4.2, steering || far > 420 ? 250 : 178)
        let want = to.unit * top
        speed = speed + (want - speed) * min(1, dt * 8)
        if far < 1.5, speed.length < 6 { speed = .zero }
        at = keep(at + speed * dt, paths)
        let v = speed.length, moving = v > 14
        if moving { idle = 0; if abs(speed.x) > 6 { facing = speed.x < 0 ? -1 : 1 } } else { idle += dt }

        let was = pose.gait
        ease(&pose.pace, min(1, v / 165), dt, 12)
        pose.gait = (pose.gait + v * dt / (1.68 * Self.body * max(0.35, pose.pace))).truncatingRemainder(dividingBy: 1)
        if v > 40, was < 0.5 && pose.gait >= 0.5 || was > pose.gait { stepped?() }

        let sitting = seat.map { ($0 - at).length < 4 && !moving } ?? false
        ease(&pose.sit, sitting ? 1 : 0, dt, 7)
        ease(&pose.read, sitting && pose.sit > 0.8 ? 1 : 0, dt, sitting ? 3 : 14)
        ease(&pose.dig, digging > 0 ? 1 : 0, dt, 10)
        ease(&pose.lift, prize != nil ? 1 : 0, dt, 9)
        ease(&pose.joy, prize != nil ? 1 : 0, dt, 9)

        if let l = rung, !moving, (goal - at).length < 3 {
            rung = nil; speed = .zero
            climb = (l, deck, deck == l.foot ? l.head : l.foot, 0)
        }
        comfort(dt, moving)

        // Left alone, it looks about, and then finds something better to do.
        var turn = moving || digging > 0 ? 0.95 * facing : 0.34 * facing
        var eyes = Pt.zero
        if sitting { turn = 0.42 }
        if prize != nil { turn = 0.12 * facing }
        if let a = act { turn = a.gadget.move == .dance ? 0.7 * sin(time * 4.2) : a.gadget.move == .hop ? 0.1 * facing : 0.9 * facing }
        if !moving, !sitting, idle > 1.6, prize == nil, digging <= 0, act == nil, pose.rest < 0.1 {
            let glance = sin(time * 0.55) + 0.6 * sin(time * 0.23)
            eyes = Pt(max(-1, min(1, glance)), 0)
            turn = 0.3 * facing + 0.32 * glance
        }
        ease(&pose.turn, turn, dt, 9)
        ease(&pose.look.x, eyes.x, dt, 5)
        if resting, deck == CabinDecks.below, idle > 7, lounging == nil, act == nil, !steering { settle(another()) }
        if deck == CabinDecks.home, idle > 6, seat == nil, errand == nil, act == nil, rung == nil, job == nil, prize == nil, !steering, let s = [Self.chair, Self.helm].min(by: { abs($0.x - at.x) < abs($1.x - at.x) }), abs(s.x - at.x) < 270 {
            goal = s
            seat = s
        }
    }

    /// Getting down in front of the fish, and up again.
    private func comfort(_ dt: Double, _ moving: Bool) {
        let there = lounging != nil && !moving && (goal - at).length < 4
        if there, pose.rest < 0.02, pose.lounge != lounging { pose.lounge = lounging; if let l = lounging { settled?(l) } }
        let to = there && pose.lounge == lounging ? 1.0 : 0
        // Down slowly, up a bit quicker. The same speed all the way, so it reads as one movement.
        pose.rest = to > pose.rest ? min(to, pose.rest + dt / 1.5) : max(to, pose.rest - dt / 0.8)
        if pose.rest == 0, lounging == nil { pose.lounge = nil }
    }

    /// Hand over hand to the next deck.
    private func ascend(_ dt: Double) {
        guard var c = climb else { return }
        idle = 0
        speed = .zero
        ease(&pose.climb, 1, dt, 12)
        for k in [\ReaderArt.Pose.pace, \.sit, \.read, \.dig, \.lift, \.joy, \.reach, \.peer, \.dance] { ease(&pose[keyPath: k], 0, dt, 12) }
        guard pose.climb > 0.7 else { return }
        c.q = min(1, c.q + dt / (calm ? 1.2 : 2.3))
        let was = pose.gait
        pose.gait = (pose.gait + dt * 1.25).truncatingRemainder(dividingBy: 1)
        if was > pose.gait || was < 0.5 && pose.gait >= 0.5 { stepped?() }
        let e = c.q * c.q * (3 - 2 * c.q)
        level = Double(c.from) + Double(c.to - c.from) * e
        climb = c
        guard c.q >= 1 else { return }
        climb = nil
        deck = c.to
        level = Double(deck)
        at = Pt(c.ladder.x, CabinDecks.Ladder.hold)
        goal = at + Pt(deck == CabinDecks.below ? -70 : 70, 16)
        facing = goal.x < at.x ? -1 : 1
        // Whoever was near comes along, through the same hole.
        let near = floaters.filter { $0.deck == c.from && abs($0.at.x - at.x) < 420 }.sorted { abs($0.at.x - at.x) < abs($1.at.x - at.x) }.prefix(3)
        for (i, f) in near.enumerated() {
            f.deck = deck
            f.at = keep(Pt(at.x + Double(i) * 30 - 30, c.to < c.from ? 585 : 215), CabinDecks.air(deck))
            f.goal = keep(f.at + Pt(Double(i - 1) * 120, c.to < c.from ? -170 : 170), CabinDecks.air(deck))
            f.speed = .zero
        }
        climbed?(deck)
    }

    /// Using things, and how they get on by themselves afterwards.
    private func tinker(_ dt: Double) {
        if climb == nil { ease(&pose.climb, 0, dt, 9) }
        for (k, v) in on { let left = v - dt / (Gadget.named(k)?.long ?? 3); on[k] = left > 0 ? left : nil }
        if let g = errand, (goal - at).length < 3, speed.length < 20 {
            errand = nil
            facing = g.move == .hop || g.move == .ride ? facing : g.touch.x < at.x ? -1 : 1
            act = (g, g.move.long)
            on[g.key] = 1
            times[g.key, default: 0] += 1
            spark(g)
            used?(g, times[g.key]!)
        }
        if var a = act {
            idle = 0
            a.left -= dt
            act = a.left > 0 ? a : nil
        }
        guard climb == nil else { return }
        let m = act?.gadget.move
        ease(&pose.reach, m == .touch ? 1 : 0, dt, 11)
        ease(&pose.peer, m == .peer ? 1 : 0, dt, 7)
        ease(&pose.dance, m == .dance ? 1 : 0, dt, 7)
        if m == .ride { ease(&pose.sit, 1, dt, 9); pose.joy = 1 }
        if m == .hop || m == .dance { pose.joy = 1 }
    }

    private func spark(_ g: Gadget) {
        let p = g.touch
        switch g.key {
        case "stove": puff(p + Pt(14, -90), 6, kind: 3, RGBA("#F4EEE2"))
        case "organ", "disco", "tubes", "orrery": puff(p + Pt(0, -30), 6, kind: 2, .lamp)
        case "kelp": puff(p, 6, kind: 0, RGBA("#9BE08A"))
        case "octopus", "rocker", "beanbag": puff(p + Pt(0, -40), 4, kind: 1, RGBA("#FF8FA0"))
        case "wheel2", "engine": puff(p, 6, kind: 3, RGBA("#E6EEF2"))
        default: puff(p + Pt(0, -24), 5, kind: 0, .lamp)
        }
    }

    /// How far off the floor you are: bouncing, or up on something.
    private var hop: Double {
        guard let a = act else { return 0 }
        switch a.gadget.move {
        case .hop:
            let t = a.gadget.move.long - a.left, k = min(1, t / 1.2) * min(1, a.left / 0.5)
            return 12 * min(1, t * 6) + (calm ? 14 : 92) * k * abs(sin(t * .pi / 0.72))
        case .ride: return 20 * pose.sit
        case .dance: return 7 * abs(sin(time * 8.4)) * pose.dance
        default: return 0
        }
    }

    private func rummage(_ dt: Double) {
        for s in CabinSpot.all {
            let open = job?.id == s.id && digging > 0 || prize.map { $0.age < 1.1 && CabinSpot.places[$0.key]?.id == s.id } ?? false
            var v = lids[s.id] ?? 0
            ease(&v, open ? 1 : 0, dt, open ? 7 : 4)
            lids[s.id] = v < 0.004 ? nil : v
        }
        if let s = job, (goal - at).length < 3, speed.length < 20 {
            facing = s.mouth.x < at.x ? -1 : 1
            digging += dt
            if digging > 1.05 {
                digging = 0; job = nil; idle = 0
                if let key = holds(s) {
                    hidden.remove(key)
                    prize = (key, 0, s.mouth)
                    puff(s.mouth, 9, kind: 0, .lamp)
                    found?(key)
                } else {
                    puff(s.mouth, 3, kind: 3, RGBA("#D8C8B0"))
                    empty?(s)
                }
            }
        }
        if let p = prize {
            idle = 0
            prize!.age += dt
            if p.age < 2.6, time.truncatingRemainder(dividingBy: 0.3) < dt { puff(overhead, 1, kind: 0, .lamp) }
            if p.age > 3.4 { prize = nil }
        }
    }

    private var overhead: Pt { at + ReaderArt.overhead * Self.body }

    private func float(_ f: Floater, _ dt: Double) {
        f.startled = max(0, f.startled - dt * 0.8)
        ease(&f.joy, 0.75, dt, 0.6)
        f.again -= dt
        let you = at + Pt(0, -Self.body * 2.2), to = you - f.at, far = f.deck == deck ? to.length : .infinity, air = CabinDecks.air(f.deck)
        if f.again <= 0 {
            f.again = dice.range(4...9)
            // Mostly its own business. Whoever is nearby likes to come along.
            let along = far < 420 && dice.unit() < 0.7
            let about = along ? you + Pt(dice.range(-150...150), dice.range(-170...10)) : f.at + Pt(dice.range(-190...190), dice.range(-120...120))
            f.goal = keep(about, air)
        }
        var push = (f.goal - f.at) * 0.5
        for o in floaters where o !== f && o.deck == f.deck {
            let d = f.at - o.at, l = d.length, room = f.radius + o.radius + 16
            if l < room { push = push + (l < 0.5 ? Pt(1, 0) : d.unit) * ((room - l) * 3.2) }
        }
        // Never in your face, or over your head while you're holding something up.
        let wide = prize == nil ? 74.0 + f.radius : 150 + f.radius
        if far < wide { push = push + to.unit * (-(wide - far) * 4) }
        f.speed = f.speed + (push - f.speed * 1.15) * dt
        let most = calm ? 22.0 : 60
        if f.speed.length > most { f.speed = f.speed.unit * most }
        f.at = f.at + f.speed * dt
        let safe = keep(f.at, air)
        if safe != f.at { f.speed = f.speed * 0.5; f.at = safe }
        let eyes = far < 460 ? to.unit : (f.goal - f.at).unit
        f.look = f.look + (eyes - f.look) * min(1, dt * 3)
        let want = far < 300 ? (to.x < 0 ? -1.0 : 1) : abs(f.speed.x) > 5 ? (f.speed.x < 0 ? -1.0 : 1) : (f.turn < 0 ? -1.0 : 1)
        ease(&f.turn, want, dt, 3.5)
    }

    private func outside(_ dt: Double) {
        for i in specks.indices { specks[i].1 -= dt * 0.012 * specks[i].2; if specks[i].1 < 0 { specks[i].1 += 1 } }
        if var p = passer {
            p.x += p.v * dt
            passer = p.x < -120 || p.x > across + 120 ? nil : p
        } else {
            untilPasser -= dt
            guard untilPasser <= 0, let s = Species.all.filter({ Int(depth) >= $0.from && Int(depth) <= $0.to }).randomElement() else { return }
            untilPasser = dice.range(9...20)
            let right = dice.unit() < 0.5
            passer = (s, right ? -110 : across + 110, dice.range(290...390), (right ? 1 : -1) * dice.range(20...34), dice.range(26...44))
        }
    }

    // MARK: Drawing

    func draw(_ plain: Brush) {
        // Coming in, the room starts close round your chair and settles back.
        let e = 1 - max(0, min(1, inside)), zoom = k * (1 + 0.85 * e), eye = Pt(at.x, at.y - Self.body * 1.9)
        let mid = Pt(size.x / 2, size.y * 0.5), rest = Pt((eye.x - camera) * k, eye.y * k)
        let b = plain.at(rest + (mid - rest) * e - eye * zoom, scale: zoom)
        let from = max(0, camera - 10), to = camera + across + 10
        func seen(_ x: Double, _ r: Double) -> Bool { x + r > from && x - r < to }

        for d in 0..<3 where abs(Double(d) - level) < 0.999 && d != CabinDecks.home { storey(b.at(Pt(0, (Double(d) - level) * CabinRooms.high)), d, from, to, seen) }
        if abs(level - Double(CabinDecks.home)) < 0.999 { home(b.at(Pt(0, (Double(CabinDecks.home) - level) * CabinRooms.high)), from, to, seen) }
        // On a ladder you're between decks, so you go on last of all.
        if climb != nil { you(b) }
        if let p = prize { reveal(b, p) }
        for m in motes where m.age > 0 { mote(b, m) }
    }

    /// You, and whatever you're sitting on.
    private func you(_ b: Brush) {
        let up = hop
        if climb == nil { CabinRooms.shadow(b, at + Pt(0, 1), 34 + 20 * pose.rest, 7, 0.8 - 0.4 * pose.sit - min(0.4, up * 0.004)) }
        let n = b.at(at + Pt(0, -4 * pose.sit - up), scale: Self.body, angle: act?.gadget.move == .ride ? 0.1 * sin(time * 5) * pose.sit : 0)
        if let l = pose.lounge { LoungeArt.behind(n, l, time, pose.rest) }
        ReaderArt.draw(n, time, pose, look)
        if let l = pose.lounge { LoungeArt.front(n, l, time, pose.rest) }
    }

    private func scene() -> CabinDecks.Scene {
        .init(depth: depth, daylight: daylight, calm: calm, met: met, water: tint, on: on, times: times, bought: bought, you: at, deck: deck)
    }

    /// The top deck or the bottom one, and everything on it.
    private func storey(_ b: Brush, _ d: Int, _ from: Double, _ to: Double, _ seen: (Double, Double) -> Bool) {
        let s = scene(), here = d == deck && climb == nil
        if d == CabinDecks.top { CabinUpper.draw(b, from: from, to: to, time, s) } else { CabinLower.draw(b, from: from, to: to, time, s) }
        for l in CabinDecks.ladders where seen(l.x, 100) { if l.foot == d { CabinDecks.foot(b, l) } else if l.head == d { CabinDecks.head(b, l) } }
        gadgets(b, d, s, seen, near: false)
        for f in floaters where f.deck == d && f.depth <= 0.5 && seen(f.at.x, 90) { floater(b, f) }
        if here { you(b) }
        gadgets(b, d, s, seen, near: true)
        for f in floaters where f.deck == d && f.depth > 0.5 && seen(f.at.x, 90) { floater(b, f) }
        if d == CabinDecks.top { CabinUpper.front(b, from: from, to: to, time, s) } else { CabinLower.front(b, from: from, to: to, time, s) }
        gloom(b, from, to, here)
    }

    /// Behind you, or in front if its foot is nearer than yours.
    private func gadgets(_ b: Brush, _ d: Int, _ s: CabinDecks.Scene, _ seen: (Double, Double) -> Bool, near: Bool) {
        for g in Gadget.on(d, bought) where !g.built && g.move != .lounge && seen(g.at.x, 200) {
            let ahead = d == deck && g.at.y > at.y + 6 && g.move != .hop && g.move != .ride
            if ahead == near { GadgetArt.draw(b.at(g.at), g.key, time, on: on[g.key] ?? 0, times: times[g.key] ?? 0, s) }
        }
    }

    /// The deck you live on.
    private func home(_ b: Brush, _ from: Double, _ to: Double, _ seen: (Double, Double) -> Bool) {
        let here = deck == CabinDecks.home && climb == nil, s = scene()
        sea(b, from, to)
        CabinRooms.draw(b, from: from, to: to, time, s)
        if furniture.contains("rug"), seen(868, 200) { rug(b) }
        for (key, f) in Self.places where key != "rug" && key != "lights" && furniture.contains(key) && seen(f.at.x, f.scale * 1.4) { piece(b, key, f) }
        shelves(b, seen)
        for l in CabinDecks.ladders where seen(l.x, 100) { if l.foot == CabinDecks.home { CabinDecks.foot(b, l) } else if l.head == CabinDecks.home { CabinDecks.head(b, l) } }
        gadgets(b, CabinDecks.home, s, seen, near: false)
        if seen(CabinRooms.helm.x, 60) { CabinRooms.pilotSeat(b) }
        for s in CabinSpot.all where !s.front && seen(s.at.x, 160) { s.draw(b, open: lids[s.id] ?? 0, shake: job?.id == s.id ? min(1, digging * 4) : 0, time) }
        if furniture.contains("lights"), from < 1220, to > 540 { fairyLights(b) }
        for f in floaters where f.deck == CabinDecks.home && f.depth <= 0.5 && seen(f.at.x, 90) { floater(b, f) }

        if here { you(b) }
        gadgets(b, CabinDecks.home, s, seen, near: true)
        if here, pose.sit > 0.3, (at - Self.chair).length < 12 { CabinRooms.armrest(b) }

        for s in CabinSpot.all where s.front && seen(s.at.x, 60) { s.draw(b, open: lids[s.id] ?? 0, shake: job?.id == s.id ? min(1, digging * 4) : 0, time) }
        if here { for s in CabinSpot.all where holds(s) != nil && near(s) && job?.id != s.id && seen(s.at.x, 40) { glint(b, s) } }
        for f in floaters where f.deck == CabinDecks.home && f.depth > 0.5 && seen(f.at.x, 90) { floater(b, f) }
        front(b)
        if to > 1900 { b.fill(.box(1900, 0, CabinRooms.width - 1900, 852, 0), .linear([Stop(RGBA("#05060A", 0), 0), Stop(RGBA("#05060A", 0.2), 1)], from: Pt(1900, 0), to: Pt(2100, 0))) }
        gloom(b, from, to, here)
    }

    /// The water, as it is at this depth. The same colours as `World`'s.
    private static let water: [(Double, RGBA, RGBA)] = [
        (0, RGBA("#2A8DBB"), RGBA("#0B4468")), (150, RGBA("#17628F"), RGBA("#082F4C")), (600, RGBA("#0C3A5C"), RGBA("#041B2D")),
        (1_500, RGBA("#071D31"), RGBA("#020B14")), (4_000, RGBA("#070D1C"), RGBA("#02040A")), (6_500, RGBA("#0A0714"), RGBA("#020207")),
    ]

    private var tint: (RGBA, RGBA) {
        let w = Self.water, i = w.firstIndex { $0.0 > depth } ?? w.count - 1
        let a = w[max(0, i - 1)], z = w[i], q = max(0, min(1, (depth - a.0) / max(1, z.0 - a.0))), night = 0.55 * (1 - daylight) * max(0, 1 - depth / 900)
        return (a.1.mix(z.1, q).darker(night), a.2.mix(z.2, q).darker(night))
    }

    private func sea(_ b: Brush, _ from: Double, _ to: Double) {
        let water = tint
        b.fill(.box(from, 180, to - from, 330, 0), .linear([Stop(water.0, 0), Stop(water.1, 1)], from: Pt(0, 200), to: Pt(0, 510)))
        guard CabinRooms.ports.contains(where: { $0.c.x + $0.r > from && $0.c.x - $0.r < to }) else { return }
        // Far away, so it slides past more slowly than the wall does.
        let shift = camera * 0.35, wide = to - from
        let sun = max(0, 1 - depth / 300) * (0.3 + 0.7 * daylight)
        if sun > 0.02 {
            for n in 0..<5 {
                let x = from + (Double(n) * 130 + 40 - shift).truncatingRemainder(dividingBy: wide + 200) + sin(time * 0.2 + Double(n)) * 12
                b.fill(.polygon([Pt(x, 180), Pt(x + 34, 180), Pt(x + 110, 510), Pt(x + 30, 510)]), .linear([Stop(RGBA("#BFEBFF", 0.2 * sun), 0), Stop(RGBA("#BFEBFF", 0), 1)], from: Pt(x, 180), to: Pt(x + 60, 510)), glow: true)
            }
        }
        if let p = passer { SpeciesArt.draw(b.at(Pt(camera + p.x, p.y + sin(time * 0.8) * 8), scale: p.size, flip: p.v < 0, strength: 0.75), p.who, time) }
        var dust: [Outline] = [], stars: [Outline] = []
        for (n, s) in specks.enumerated() {
            var x = (s.0 * wide - shift * s.2).truncatingRemainder(dividingBy: wide)
            if x < 0 { x += wide }
            let o = Outline.circle(Pt(from + x + sin(time * 0.4 + Double(n)) * 5, 190 + s.1 * 320), 0.8 + 1.3 * s.2)
            if n % 4 == 0 { stars.append(o) } else { dust.append(o) }
        }
        b.fill(CabinRooms.all(dust), RGBA("#CFE6F2", 0.34), glow: true)
        b.fill(CabinRooms.all(stars), RGBA("#7CF5E0", 0.35 + 0.3 * min(1, depth / 900)), glow: true)
    }

    private func piece(_ b: Brush, _ key: String, _ f: (at: Pt, scale: Double)) {
        let n = nudges[key] ?? 0, wag = sin(n * 22) * n
        let hop = key == "cat" || key == "hammock" ? 0 : abs(sin(n * 10)) * n * 5
        if key == "mug" { CabinRooms.steam(b, f.at + Pt(0, -12), time, 0.42) }
        if key == "hammock" { b.stroke(CabinRooms.lines([(f.at + Pt(-72, -50), f.at + Pt(-84, -400)), (f.at + Pt(72, -50), f.at + Pt(84, -400))]), RGBA("#C9A66B").darker(0.4), 2.6) }
        if key == "lava" { b.light(f.at, 84, RGBA("#FF7A5C", 0.4 + 0.4 * n)) }
        ThingArt.draw(b.at(f.at + Pt(0, -hop), scale: f.scale, angle: wag * 0.06, squash: 1 + wag * 0.05), key, time, glow: 1 + n)
    }

    private func rug(_ b: Brush) {
        let c = Pt(868, 712), red = RGBA("#A33F35"), lift = lids[6] ?? 0, n = nudges["rug"] ?? 0, w = 188 + 4 * sin(n * 20) * n
        b.fill(.ellipse(c + Pt(0, 3), w + 3, 31), RGBA.black.alpha(0.3))
        b.fill(.ellipse(c, w, 29), .linear([Stop(red.darker(0.25), 0), Stop(red.lighter(0.1), 1)], from: c + Pt(0, -28), to: c + Pt(0, 28)))
        b.stroke(.ellipse(c, w - 9, 25), RGBA("#F3D59B"), 2.6)
        b.stroke(.ellipse(c, w - 24, 21), RGBA("#2E5F73"), 6)
        b.fill(.ellipse(c, w - 60, 14), RGBA("#C96A45"))
        b.stroke(.ellipse(c, w - 60, 14), RGBA("#F3D59B", 0.9), 1.8)
        var marks: [Outline] = []
        for i in 0..<9 { let x = c.x + (Double(i) - 4) * 25; marks.append(.polygon([Pt(x, c.y - 5), Pt(x + 8, c.y), Pt(x, c.y + 5), Pt(x - 8, c.y)])) }
        b.fill(CabinRooms.all(marks), RGBA("#F3D59B"))
        if lift > 0.02 {
            // One edge folded back.
            let p = Pt(1022, 716)
            b.fill(.ellipse(p + Pt(4, 3), 36 * lift, 11 * lift), RGBA("#140A07"))
            b.fill(.smooth([p + Pt(-32, 10), p + Pt(-26, -14 * lift), p + Pt(6, -26 * lift), p + Pt(18, -16 * lift), p + Pt(-6, 8)], closed: true), red.darker(0.42))
        }
    }

    private static let bulbs = ["#FFD98A", "#FF9F7A", "#8FE3FF", "#FFD98A", "#B9F2A0", "#FFB3D1"].map { RGBA($0) }

    private func fairyLights(_ b: Brush) {
        let n = nudges["lights"] ?? 0
        for s in 0..<4 {
            let x0 = 552 + Double(s) * 162, sag = 40 + 3 * sin(time * 0.7 + Double(s)) * (calm ? 0 : 1)
            let p = (0...8).map { i -> Pt in let q = Double(i) / 8; return Pt(x0 + q * 162, 118 + sag * 4 * q * (1 - q)) }
            b.stroke(.smooth(p), RGBA("#10211E", 0.9), 1.8)
            for i in 1..<8 {
                let c = Self.bulbs[(i + s) % 6], on = 0.72 + 0.28 * sin(time * 1.7 + Double(i * 5 + s * 3)) + 0.8 * n * sin(time * 16 + Double(i))
                b.light(p[i] + Pt(0, 7), 25, c.alpha(max(0.1, min(1, 0.62 * on))))
                b.fill(.ellipse(p[i] + Pt(0, 7), 3.6, 5), c.lighter(0.35))
            }
        }
    }

    private func shelves(_ b: Brush, _ seen: (Double, Double) -> Bool) {
        func put(_ t: Trinket, _ p: Pt, _ s: Double) {
            guard seen(p.x, 40) else { return }
            let n = nudges[t.id] ?? 0
            if let z = prize, z.key == t.key, z.age < 3 { return }
            b.fill(.ellipse(p + Pt(0, s), s * 0.8, 3), RGBA.black.alpha(0.35))
            ThingArt.draw(b.at(p + Pt(0, -abs(sin(n * 10)) * n * 6), scale: s, angle: sin(n * 20) * n * 0.12), t.key, time, glow: 1 + n)
        }
        for (i, t) in treasures.enumerated() { put(t, CabinRooms.treasureSpot(i), CabinRooms.treasureScale) }
        for (j, h) in zip(jars, CabinRooms.hooks) where seen(h.x, 60) { jar(b, h, j.art, Double(j.light.seconds), nudges[j.light.id.uuidString] ?? 0) }
        for (i, t) in keepsakes.enumerated() { put(t, CabinRooms.keepsakeSpot(i), CabinRooms.keepsakeScale) }
    }

    /// A light in a jar, on a string from the ceiling.
    private func jar(_ plain: Brush, _ p: Pt, _ art: LightArt, _ seconds: Double, _ n: Double) {
        let b = plain.at(Pt(p.x, 108), angle: (calm ? 0 : sin(time * 0.7 + p.x) * 0.025) + sin(n * 14) * n * 0.12), y = p.y - 108
        b.stroke(CabinRooms.lines([(.zero, Pt(0, y - 31))]), RGBA("#C9A66B").darker(0.35), 1.8)
        let glass = Outline.box(-21, y - 22, 42, 46, 13)
        b.fill(glass, .linear([Stop(RGBA("#0B1826", 0.62), 0), Stop(RGBA("#16344A", 0.5), 1)], from: Pt(0, y - 22), to: Pt(0, y + 24)))
        art.draw(b.at(Pt(0, y + 1), scale: 19 * (1 + 0.12 * n)), seconds: seconds, time)
        b.stroke(glass, RGBA("#DDF4FF", 0.55), 1.4)
        b.stroke(.smooth([Pt(-15, y + 12), Pt(-16, y), Pt(-14, y - 13)]), RGBA.white.alpha(0.5), 2)
        b.fill(.box(-15, y - 31, 30, 10, 3), CabinRooms.down(CabinRooms.brass, y - 31, 10, light: 0.3))
    }

    private func floater(_ b: Brush, _ f: Floater) {
        let t = time + f.phase, bob = calm ? 0 : 1.0
        let p = f.at + Pt(sin(t * 0.7) * 4 * bob, sin(t * 1.1) * 6 * bob), r = f.radius
        switch f.guest.who {
        case .pet(let l):
            StrayArt.draw(b.at(p, scale: r, angle: max(-0.3, min(0.3, f.speed.x * 0.005))), l, t, .init(look: f.look, joy: f.joy, startled: f.startled * 0.6, glow: 1.1 + f.startled))
        case .animal(let s):
            // Each brings its own water.
            let wob = 1 + 0.025 * sin(t * 1.9) + 0.06 * f.startled * sin(t * 14), c = RGBA(s.color)
            b.fill(.ellipse(p, r * wob, r / wob), .radial([Stop(RGBA("#1B5A7C", 0.34), 0), Stop(RGBA("#2C83A8", 0.4), 0.72), Stop(RGBA("#8FD9F5", 0.5), 1)], center: p, radius: r))
            var n = b.at(p, scale: r * Self.fit(s).scale, angle: sin(t * 0.8) * 0.05)
            let q = abs(f.turn) < 0.18 ? (f.turn < 0 ? -0.18 : 0.18) : f.turn
            n.a *= q; n.b *= q
            SpeciesArt.draw(n.at(Self.fit(s).shift), s, t, glow: 1 + f.startled * 2)
            b.stroke(.ellipse(p, r * wob, r / wob), .linear([Stop(RGBA("#EAFBFF", 0.95), 0), Stop(c.alpha(0.35), 0.5), Stop(RGBA("#BFEFFF", 0.6), 1)], from: p + Pt(-r * 0.6, -r), to: p + Pt(r * 0.6, r)), 1.5)
            b.stroke(.arc(p, r * 0.8, .pi * 1.12, .pi * 1.4), RGBA.white.alpha(0.75), r * 0.07)
            b.fill(.circle(p + Pt(r * 0.5, r * 0.56), r * 0.06), RGBA.white.alpha(0.6))
        }
    }

    /// Animals come in every shape, and all of it has to fit in the bubble.
    static func fit(_ s: Species) -> (scale: Double, shift: Pt) {
        switch s.plan {
        case .jelly: (0.44, Pt(0, -0.5))
        case .squid: s.name == "Bigfin squid" ? (0.36, Pt(0, -0.95)) : (0.46, Pt(0, -0.3))
        case .eel: (0.46, Pt(0.55, 0))
        case .octopus: (0.55, Pt(0, -0.15))
        case .fish: (s.name == "Abyssal grenadier" ? 0.5 : s.name == "Tripod fish" ? 0.52 : 0.62, Pt(s.name == "Abyssal grenadier" ? 0.35 : 0.08, s.name == "Tripod fish" ? -0.4 : 0))
        case .ray: (0.52, Pt(0.3, 0.1))
        }
    }

    private func glint(_ b: Brush, _ s: CabinSpot) {
        let q = (time * 0.42 + Double(s.id) * 0.3).truncatingRemainder(dividingBy: 1)
        let near = max(0, 1 - abs(s.stand.x - at.x) / 150), on = q < 0.32 ? sin(q / 0.32 * .pi) : 0
        let p = s.mouth + Pt(10, 2)
        b.light(p, 26, RGBA("#FFE9B0", (0.16 + 0.55 * on) * near))
        guard on > 0.02 else { return }
        star(b.at(p, scale: 11 * on, angle: q * 1.5), RGBA("#FFF7DF", 0.5 + 0.5 * near))
    }

    private func star(_ b: Brush, _ c: RGBA) {
        let p = (0..<8).map { Pt.polar(Double($0) * .pi / 4, $0 % 2 == 0 ? 1 : 0.18) }
        b.fill(.polygon(p), c, glow: true)
    }

    private func reveal(_ b: Brush, _ p: (key: String, age: Double, from: Pt)) {
        let up = min(1, p.age / 0.55), e = 1 - pow(1 - up, 3), out = max(0, min(1, (p.age - 2.9) / 0.5))
        let top = overhead + Pt(0, sin(time * 2.2) * 3), arc = -60 * sin(.pi * up)
        let at = p.from + (top - p.from) * e + Pt(0, arc), k = 1 - out
        b.light(at, 190 * e, RGBA("#FFD27A", 0.6 * k))
        if !calm {
            for i in 0..<10 {
                let a = Double(i) / 10 * 2 * .pi + time * 0.35, w = 0.07 + 0.03 * sin(time * 3 + Double(i))
                b.fill(.polygon([at, at + .polar(a - w, 128 * e), at + .polar(a + w, 128 * e)]), .radial([Stop(RGBA("#FFE6A8", 0.42 * k), 0), Stop(RGBA("#FFE6A8", 0), 1)], center: at, radius: 128 * e + 1), glow: true)
            }
        }
        ThingArt.draw(b.at(at, scale: (13 + 21 * e) * k + 0.01, angle: 0.08 * sin(time * 1.8)), p.key, time, glow: 1.3)
        for i in 0..<5 {
            let q = (time * 0.7 + Double(i) * 0.2).truncatingRemainder(dividingBy: 1)
            star(b.at(at + .polar(Double(i) * 1.9 + 0.4, 34 + 26 * q), scale: 7 * sin(.pi * q) * k + 0.01, angle: q), RGBA("#FFF3CF"))
        }
    }

    private func mote(_ b: Brush, _ m: Mote) {
        let q = m.age / m.life, k = min(1, q * 6) * (1 - q)
        switch m.kind {
        case 1:
            let h = b.at(m.at, scale: 7 + 3 * q)
            h.fill(Outline([.move(Pt(0, 0.9)), .curve(Pt(-1.3, 0), Pt(-0.9, -0.95), Pt(0, -0.35)), .curve(Pt(0.9, -0.95), Pt(1.3, 0), Pt(0, 0.9)), .close]), m.ink.alpha(k))
        case 2:
            let n = b.at(m.at, scale: 8, angle: 0.25 * sin(m.age * 4 + m.life))
            n.fill(.ellipse(Pt(0, 0.8), 0.55, 0.42), m.ink.alpha(k)); n.stroke(.smooth([Pt(0.48, 0.75), Pt(0.48, -1), Pt(1.15, -0.6)]), m.ink.alpha(k), 0.2)
        case 3: b.fill(.circle(m.at, 4 + 9 * q), m.ink.alpha(0.3 * k))
        default: star(b.at(m.at, scale: 5 * k + 0.5, angle: m.age), m.ink.alpha(min(1, k * 1.4)))
        }
    }

    /// Dark shapes right up against the glass, sliding past faster than you walk.
    private func front(_ b: Brush) {
        let c = RGBA("#07090B")
        for x in [600.0, 1330, 2240] {
            let at = x + (x - camera - across / 2) * 0.35
            guard at > camera - 160, at < camera + across + 160 else { continue }
            let sway = calm ? 0 : 3 * sin(time * 0.6 + x)
            b.stroke(.smooth([Pt(at - 90, 60), Pt(at - 40 + sway, 126), Pt(at + 40 + sway, 124), Pt(at + 100, 60)]), c, 8)
            b.stroke(.smooth([Pt(at - 60, 60), Pt(at - 10 + sway, 108), Pt(at + 70, 60)]), c, 5)
        }
    }

    /// Lamplight only reaches so far, and it's a little warmer wherever you are.
    private func gloom(_ b: Brush, _ from: Double, _ to: Double, _ here: Bool) {
        let c = RGBA("#05060A")
        b.fill(.box(from, 0, to - from, 200, 0), .linear([Stop(c.alpha(0.8), 0), Stop(c.alpha(0.25), 0.55), Stop(c.alpha(0), 1)], from: .zero, to: Pt(0, 200)))
        b.fill(.box(from, 740, to - from, 112, 0), .linear([Stop(c.alpha(0), 0), Stop(c.alpha(0.12), 0.5), Stop(c.alpha(0.4), 1)], from: Pt(0, 740), to: Pt(0, 852)))
        if here { b.light(Pt(at.x, at.y - 130), 230, RGBA("#FFB860", 0.13)) }
    }
}
