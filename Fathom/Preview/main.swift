import Foundation

// Draws the art to JSON so it can be looked at without a Mac: `swift run Preview <sheet> > out.json`.
final class Recorder: Pen {
    var ops: [[Any]] = []
    func n(_ v: Double) -> Double { (v * 100).rounded() / 100 }
    func css(_ c: RGBA) -> String { "rgba(\(Int(c.r * 255)),\(Int(c.g * 255)),\(Int(c.b * 255)),\((c.a * 1000).rounded() / 1000))" }
    func path(_ o: Outline) -> String {
        o.steps.map {
            switch $0 {
            case .move(let p): "M\(n(p.x)) \(n(p.y))"
            case .line(let p): "L\(n(p.x)) \(n(p.y))"
            case .curve(let a, let b, let c): "C\(n(a.x)) \(n(a.y)) \(n(b.x)) \(n(b.y)) \(n(c.x)) \(n(c.y))"
            case .close: "Z"
            }
        }.joined()
    }
    func paint(_ p: Paint) -> Any {
        switch p {
        case .flat(let c): css(c)
        case .radial(let s, let c, let r): ["r", n(c.x), n(c.y), n(r), s.map { [$0.at, css($0.color)] as [Any] }] as [Any]
        case .linear(let s, let a, let b): ["l", n(a.x), n(a.y), n(b.x), n(b.y), s.map { [$0.at, css($0.color)] as [Any] }] as [Any]
        }
    }
    func fill(_ o: Outline, _ p: Paint, glow: Bool) { ops.append(["f", path(o), paint(p), glow]) }
    func stroke(_ o: Outline, _ p: Paint, width: Double, glow: Bool) { ops.append(["s", path(o), paint(p), glow, n(width)]) }
}

func crew(_ w: World, strays: Int, pets: Int) {
    func one(_ i: Int, _ stage: Int) -> World.Guest {
        let id = UUID(uuid: (UInt8(i * 31 + 7), 2, 3, UInt8(i), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
        return .init(id: id, look: StrayLook(id: id, stage: stage, color: ["#5CC8FF", "#FF7A9C", "#5BE3A1", "#FFB35C", "#C38BFF"][i % 5]))
    }
    w.invite((0..<strays).map { one($0, $0 % 3 + 1) })
    w.keep((0..<pets).map { one($0 + 5, 3) })
}

func madeUpYear() -> Year {
    let colors = ["#5CC8FF", "#5BE3A1", "#FFB35C", "#C38BFF"], id = UUID(uuid: (69, 2, 3, 2, 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
    var y = Year()
    y.number = 2026; y.dives = 52; y.seconds = 38 * 3600; y.reached = 9_120; y.sunk = 9_120
    y.beads = (0..<52).map { .init(minutes: [45, 25, 60, 12, 90, 45][$0 % 6], color: colors[($0 * 7) % 4]) }
    y.deepest = Session(title: "Force", startedAt: Date(timeIntervalSince1970: 1_790_000_000), endedAt: Date(timeIntervalSince1970: 1_790_005_400), focusedSeconds: 5400)
    y.longest = y.deepest
    y.stray = .init(id: id, title: "Lenses", pushes: 5, stage: 3, color: "#FF7A9C", tamed: true)
    y.favourite = .init(name: "Biology", color: "#5BE3A1", seconds: 15 * 3600, share: 0.39)
    y.met = [0, 3, 5, 7, 8, 11, 12, 14, 19].map { Species.all[$0] }
    y.star = Species.all[14]
    y.when = .init(bars: [3, 2, 5, 9, 4, 0, 1, 6, 12, 8, 7, 5].map { .init(name: "x", seconds: $0 * 3600) }, best: 8, monthly: true, part: .evening, dives: 31)
    return y
}

func reefId(_ i: Int) -> UUID { UUID(uuid: (UInt8(i % 251), 9, UInt8(i % 7), 4, 5, UInt8(i / 251), 0x40, 8, 9, 1, 2, 3, 4, 5, 6, 7)) }

func reefPatches(_ kind: String) -> [Reef.Patch] {
    func patch(_ s: Int, _ name: String, _ color: String, _ glows: [Double], resting: Bool = false, last: Date? = nil) -> Reef.Patch {
        Reef.Patch(id: reefId(200 + s), name: name, color: color, corals: glows.enumerated().map { i, g in
            Reef.Coral(id: reefId(s * 40 + i), name: "Chapter \(i + 1)", state: g == 0 ? .bud : resting ? .resting : .alive, glow: g, last: last)
        })
    }
    switch kind {
    case "fresh": return [patch(0, "Physics", "#5CC8FF", [1, 1, 0.97, 1, 0.95, 1])]
    case "mixed": return [patch(0, "Physics", "#5CC8FF", [1, 0.4, 0, 0.8, 0.25, 0, 0.6, 0.95])]
    case "fading": return [patch(1, "Biology", "#5BE3A1", [0.4, 0.3, 0.26, 0.24, 0.35, 0.4, 0.24])]
    case "one": return [patch(2, "Eng Lit", "#FF7A9C", [0.9])]
    case "buds": return [patch(3, "Math", "#C38BFF", [0, 0, 0, 0, 0])]
    case "resting": return [patch(3, "Math", "#C38BFF", [0.62, 0.62, 0.62, 0.62], resting: true)]
    case "forty": return [patch(4, "History", "#FFB35C", (0..<40).map { [1, 0.7, 0.4, 0, 0.25, 0.9][$0 % 6] })]
    case "bloom": return [patch(5, "Chemistry", "#FFD65C", [1, 1, 1], last: Date())]
    case "none": return [patch(6, "Geography", "#8FE0FF", [])]
    default: return [patch(0, "Physics", "#5CC8FF", [1, 0.4, 0, 0.8]), patch(1, "Biology", "#5BE3A1", [0.5, 0.9]), patch(2, "Eng Lit", "#FF7A9C", [1]), patch(3, "Math", "#C38BFF", (0..<14).map { Double($0 % 4) / 3 })]
    }
}

func sheet(_ name: String) -> (Double, Double, [Recorder]) {
    let r = Recorder(), b = Brush(r)
    switch name {
    case "sub":
        for (i, p) in [SubArt.Pose(), .init(lamp: 1, thrust: 1), .init(lamp: 0.25, reading: 0), .init(simple: true)].enumerated() {
            SubArt.draw(b.at(Pt(170 + Double(i) * 300, 200), scale: i == 3 ? 40 : 90), 1.3 + Double(i), p)
        }
        return (1240, 620, [r])
    case "strays":
        let colors = ["#5CC8FF", "#FF7A9C", "#5BE3A1", "#FFB35C", "#C38BFF", "#FFD65C", "#5CFFE0", "#FF8A5C"]
        for row in 0..<3 { for col in 0..<8 {
            let id = UUID(uuid: (UInt8(col * 31 + 7), 2, 3, UInt8(col), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
            let m = StrayArt.Mood(look: Pt(sin(Double(col)), 0.6), joy: col == 3 || col == 6 ? 1 : 0, startled: col == 5 ? 1 : 0)
            StrayArt.draw(b.at(Pt(90 + Double(col) * 160, 130 + Double(row) * 200), scale: 48), StrayLook(id: id, stage: row + 1, color: colors[col]), 2.2 + Double(col), m)
        } }
        return (1300, 640, [r])
    case "species":
        for (i, s) in Species.all.enumerated() { SpeciesArt.draw(b.at(Pt(110 + Double(i % 6) * 210, 100 + Double(i / 6) * 210), scale: 52), s, 1.7 + Double(i)) }
        return (1280, 860, [r])
    case "icon":
        let b = b
        b.fill(.box(0, 0, 1024, 1024, 0), .linear([Stop(RGBA("#1E7EAD"), 0), Stop(RGBA("#0A3E63"), 0.34), Stop(RGBA("#031521"), 0.72), Stop(RGBA("#010409"), 1)], from: .zero, to: Pt(0, 1024)))
        for (x, w, a) in [(170.0, 70.0, 0.10), (380, 50, 0.08), (560, 90, 0.09), (820, 60, 0.07)] {
            b.fill(.polygon([Pt(x - w, -10), Pt(x + w, -10), Pt(x + w * 2 + 170, 620), Pt(x - w + 170, 620)]),
                   .linear([Stop(RGBA("#BFEBFF", a), 0), Stop(RGBA("#BFEBFF", 0), 1)], from: Pt(x, 0), to: Pt(x + 170, 620)), glow: true)
        }
        b.stroke(.smooth([Pt(512, 210), Pt(512, -20)]), RGBA("#A9C4DA", 0.7), 9)
        SubArt.draw(b.at(Pt(512, 505), scale: 262), 1.1, .init(thrust: 0, cone: 1))
        return (1024, 1024, [r])
    case "world", "deep", "dive", "arrive", "point":
        let w = World()
        w.depth = ["world": 40, "deep": 5200, "dive": 1240, "arrive": 640, "point": 420][name]!
        let colors = ["#5CC8FF", "#FF7A9C", "#5BE3A1", "#FFB35C", "#C38BFF"]
        let count = name == "world" ? 3 : name == "point" ? 5 : name == "arrive" ? 1 : 2
        w.invite((0..<count).map { i in
            let id = UUID(uuid: (UInt8(i * 31 + 7), 2, 3, UInt8(i), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
            return .init(id: id, look: StrayLook(id: id, stage: i % 3 + 1, color: colors[i]))
        })
        w.settle()
        w.pointing = name == "point"
        if name == "dive" { w.mode = .diving; w.settle(); w.ping(); for _ in 0..<50 { w.step(1 / 60) } }
        if name == "arrive" { w.mode = .arrived; w.strays[0].joy = 1; w.welcome(Species.all[6]); w.settle() }
        if name == "point" { w.settle() }
        w.draw(b)
        return (w.size.x, w.size.y, [r])
    // The subjects' seas. `seas-40` is all ten drifting at that depth, `seas-900-dive` diving, `seas-900-free` with no limit, and `sea-maps-40` is one on its own.
    // `voyage` is the way from one to another, `natives` who lives in them, `finds` what drifts by, and `marks` every landmark.
    case let n where n.hasPrefix("seas-") || n.hasPrefix("sea-"):
        let p = n.split(separator: "-").map(String.init), one = p[0] == "sea"
        let colors: [Realm: String] = [.stories: "#7C8CFF", .words: "#FF7A9C", .verses: "#5BE3A1", .numbers: "#FFB35C", .forces: "#5CC8FF", .potions: "#C38BFF", .life: "#FF8A5C", .maps: "#FFD65C", .ages: "#FF5CD1", .signals: "#5CFFE0"]
        let list = one ? Realm.allCases.filter { $0.rawValue == p[1] } : Realm.allCases, depth = Double(p[one ? 2 : 1]) ?? 40, how = p.last ?? ""
        for (i, k) in list.enumerated() {
            let w = World()
            w.realm = k; w.hue = colors[k]; w.depth = depth; w.words = 270
            crew(w, strays: how == "dive" ? 0 : 1, pets: 2)
            if how == "dive" || how == "free" { w.mode = .diving; w.unbound = how == "free" }
            if how == "choose" { w.mode = .choosing; w.level = Length.level(45) }
            w.settle()
            w.draw(b.at(Pt(Double(i % 5) * 403, Double(i / 5) * 862)))
        }
        return (Double(min(5, list.count)) * 403 - 10, list.count > 5 ? 1714 : 852, [r])
    // Every landmark of every sea, one row further down each time.
    case "marks":
        for (i, k) in Realm.allCases.enumerated() {
            for n in 0..<4 {
                let q = b.at(Pt(Double(i) * 200, Double(n) * 432), scale: 0.5)
                q.fill(.box(0, 0, 393, 852, 0), RGBA("#0A2233"))
                SeaArt.draw(q, k, .init(size: Pt(393, 852), time: 2.4, sunk: Double(n) * 680 / 0.84, depth: 60, surface: -900, ink: RGBA("#7FD6FF"), quiet: false, calm: false))
            }
        }
        return (2000, 1728, [r])
    case "voyage":
        let w = World()
        w.realm = .stories; w.hue = "#7C8CFF"; w.depth = 700; w.words = 270
        crew(w, strays: 1, pets: 2)
        w.settle()
        w.sail(1); w.realm = .numbers; w.hue = "#FFB35C"; w.depth = 180
        for i in 0..<8 {
            for _ in 0..<(i == 0 ? 18 : 26) { w.step(1 / 60) }
            w.draw(b.at(Pt(Double(i) * 403, 0)))
        }
        return (8 * 403, 852, [r])
    case "natives":
        b.fill(.box(0, 0, 1300, 1040, 0), RGBA("#03101B"))
        for (i, s) in Species.natives.enumerated() { SpeciesArt.draw(b.at(Pt(130 + Double(i % 5) * 260, 130 + Double(i / 5) * 260), scale: 72), s, 1.7 + Double(i)) }
        return (1300, 1040, [r])
    case "finds":
        b.fill(.box(0, 0, 1400, 1560, 0), RGBA("#0A2233"))
        for (i, w) in Ware.all.filter({ $0.sea != nil }).enumerated() {
            let at = Pt(140 + Double(i % 5) * 280, 90 + Double(i / 5) * 390)
            WareArt.draw(b.at(at, scale: 62), w.key, 1.3)
            SubArt.draw(b.at(at + Pt(0, 205), scale: 78), 1.3, .init(cone: 0), Look([w.key]))
        }
        return (1400, 1560, [r])
    // Dressed up: `dress-ember-duck` is a whole sea with those on, drifting, thrown about, diving and paused. `dress-hats` is every hat in the window.
    case "dress-hats":
        for (i, w) in ([nil] + Ware.all.filter { $0.slot == .hat || $0.slot == .face }.map(Optional.some)).enumerated() {
            SubArt.draw(b.at(Pt(150 + Double(i % 6) * 280, 200 + Double(i / 6) * 330), scale: 125), 1.3, .init(cone: 0), Look(w.map { [$0.key] } ?? []))
        }
        return (1700, 1720, [r])
    case let n where n.hasPrefix("dress-"):
        for i in 0..<4 {
            let w = World()
            w.depth = [640, 640, 1240, 1240][i]
            w.look = Look(n.split(separator: "-").dropFirst().map(String.init))
            w.settle()
            if i == 1 { for k in 0..<40 { w.grab(Pt(90 + Double(k) * 5, 640 - Double(k) * 7)); w.step(1 / 60) } }
            if i > 1 { w.mode = .diving; w.settle(); w.settle() }
            if i == 3 { w.mode = .paused; w.settle() }
            let before = r.ops.count
            w.draw(b.at(Pt(Double(i) * 400, 0)))
            FileHandle.standardError.write("\(n) \(i): \(r.ops.count - before) shapes\n".data(using: .utf8)!)
        }
        return (1593, 852, [r])
    // A lot to read, and a lot of strays: `crowd-310-4` is words down to 310 and four of them.
    case let n where n.hasPrefix("crowd-"):
        let w = World(), p = n.split(separator: "-").compactMap { Int($0) }
        w.depth = 2288
        w.words = Double(p[0])
        w.invite((0..<p[1]).map { i in
            let id = UUID(uuid: (UInt8(i * 31 + 7), 2, 3, UInt8(i), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
            return .init(id: id, look: StrayLook(id: id, stage: i % 3 + 1, color: ["#5CC8FF", "#FF7A9C", "#5BE3A1", "#FFB35C", "#C38BFF"][i % 5]))
        })
        w.settle()
        w.draw(b)
        b.fill(.box(22, Double(p[0] - 60), w.size.x - 44, 60, 18), RGBA("#FFFFFF", 0.16))
        return (w.size.x, w.size.y, [r])
    // The first screen being played with, and choosing how deep: `choose-45`, `choose-0` for no limit, `-night` for the dark.
    case "swing", "shine", "hold":
        let w = World()
        w.depth = 40
        w.words = 270
        for _ in 0..<900 { w.step(1 / 60) }
        if name == "swing" { for i in 0..<14 { w.grab(Pt(196 - Double(i) * 9, 510 - Double(i) * 13)); w.step(1 / 60) }; w.grab(nil); for _ in 0..<5 { w.step(1 / 60) } }
        if name == "shine" { w.shine = Pt(330, 330); for _ in 0..<200 { w.step(1 / 60) } }
        if name == "hold" { w.charge = 0.8; for _ in 0..<40 { w.step(1 / 60) } }
        w.draw(b)
        return (w.size.x, w.size.y, [r])
    // Letting go of the line: held, one open, two, dark. Then down for 5, 25, 60, 90, 130 and 200 minutes, and landed.
    case "letgo":
        for i in 0..<4 {
            let w = World(), b = b.at(Pt(Double(i) * 403, 0))
            w.depth = 740; w.mode = .choosing; w.unbound = true; w.settle()
            for _ in 0..<min(i, 2) { w.unclamp(); w.charge = 0.8; for _ in 0..<30 { w.step(1 / 60) } }
            if i == 3 { w.unclamp(); w.charge = 0; w.hushed = true; for _ in 0..<27 { w.step(1 / 60) } }
            w.draw(b)
        }
        return (1602, 852, [r])
    case "nolimit":
        for (i, m) in [12.0, 25, 60, 130, 200, 90].enumerated() {
            let w = World()
            w.depth = 400 + m * 5; w.unbound = i < 5; w.mode = i < 5 ? .diving : .arrived
            w.follower = (UUID(uuid: (UInt8(i * 37 + 3), 2, 3, UInt8(i), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7)), m * 60)
            if i == 5 { w.welcome(Species.all[8]) }
            w.settle()
            w.draw(b.at(Pt(Double(i) * 403, 0)))
        }
        return (2408, 852, [r])
    case "lights":
        b.fill(.box(0, 0, 1200, 1000, 0), RGBA("#03101B"))
        for i in 0..<5 { for (j, m) in Light.steps.enumerated() {
            LightArt(UUID(uuid: (UInt8(i * 53 + 9), 7, 3, UInt8(i), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))).draw(b.at(Pt(120 + Double(j) * 240, 100 + Double(i) * 200), scale: 72), seconds: Double(m * 60), 1.7)
        } }
        return (1200, 1000, [r])
    case let n where n.hasPrefix("choose-"):
        let w = World(), m = Int(n.split(separator: "-")[1]) ?? 45
        w.depth = 40 + Double(m) * 4
        w.light = .at(hour: n.hasSuffix("night") ? 0.5 : n.hasSuffix("dawn") ? 6.4 : n.hasSuffix("dusk") ? 18.4 : 12)
        w.mode = .choosing
        w.level = m == 0 ? nil : Length.level(m)
        w.unbound = m == 0
        w.settle()
        w.draw(b)
        return (w.size.x, w.size.y, [r])
    // The same water round the clock: `hours-40` is noon, dawn, dusk and midnight at 40 m, with pets and things to read.
    case let n where n.hasPrefix("hours-"):
        let deep = Double(n.split(separator: "-")[1]) ?? 40
        for (i, h) in [12, 6.4, 18.4, 0.8].enumerated() {
            let w = World()
            w.depth = deep
            w.words = 270
            w.light = .at(hour: h)
            crew(w, strays: 2, pets: 3)
            w.settle()
            for _ in 0..<(i * 60) { w.step(1 / 60) }
            let b = b.at(Pt(Double(i) * 403, 0))
            w.draw(b)
            for (y, wide) in [(196.0, 210.0), (226, 150)] { b.fill(.box(196 - wide / 2, y, wide, 20, 5), RGBA("#EAF4FB", 0.9)) }
        }
        return (1602, 852, [r])
    // Pets everywhere they turn up: at home, sub thrown to a side at night, choosing, diving, and landed with a new one.
    case "pets":
        for i in 0..<5 {
            let w = World()
            w.depth = 300
            w.words = 290
            w.light = .at(hour: i == 1 ? 1 : 12)
            crew(w, strays: i == 4 ? 1 : 2, pets: 3)
            w.settle()
            if i == 1 { for j in 0..<44 { w.grab(Pt(70 + Double(j) * 6, 560 - Double(j) * 6)); w.step(1 / 60) } }
            if i == 2 { w.mode = .choosing; w.level = Length.level(45); w.settle() }
            if i == 3 { w.mode = .diving; w.settle() }
            if i == 4 { w.mode = .arrived; w.strays[0].joy = 1; w.settle() }
            if i == 0 { w.cheer(w.pets[1].guest.id); for _ in 0..<17 { w.step(1 / 60) } }
            w.draw(b.at(Pt(Double(i) * 403, 0)))
        }
        return (2005, 852, [r])
    case "tide":
        for (i, l) in Tide.stops.enumerated() {
            let t = Tide()
            t.level = l
            t.settle()
            t.draw(b.at(Pt(Double(i) * 410, 0)))
        }
        return (1213, 852, [r])
    case "tide-moving":
        for i in 0..<3 {
            let t = Tide()
            t.level = 0.2; t.settle(); t.level = 0.95; t.held = true
            for _ in 0..<(4 + i * 7) { t.step(1 / 60) }
            t.draw(b.at(Pt(Double(i) * 410, 0)))
        }
        return (1213, 852, [r])
    case "chest":
        for (i, z) in RewardSize.allCases.enumerated() { for (j, k) in [0, 0.4, 1].enumerated() {
            ChestArt.draw(b.at(Pt(170 + Double(i) * 300, 150 + Double(j) * 290), scale: 85), z, open: k, 1.7)
        } }
        return (1240, 860, [r])
    case "mystery":
        for (i, z) in RewardSize.allCases.enumerated() { for (j, k) in [0.0, 1].enumerated() {
            let c = b.at(Pt(170 + Double(i) * 300, 150 + Double(j) * 300), scale: 85)
            ChestArt.draw(c, z, open: k, 1.7); ChestArt.mystery(c, open: k, 1.7 + Double(i))
        } }
        return (1240, 580, [r])
    // Everything aboard, large and then as small as it gets. `things-dark` is with the lights out.
    case "things", "things-dark":
        for (i, k) in Thing.all.enumerated() {
            let c = Pt(110 + Double(i % 8) * 190, 105 + Double(i / 8) * 190)
            ThingArt.draw(b.at(c, scale: 75), k.key, 1.7 + Double(i) * 0.3, glow: name == "things" ? 1 : 0.1)
            ThingArt.draw(b.at(Pt(30 + Double(i % 19) * 80, 990 + Double(i / 19) * 60), scale: 20), k.key, 1.7)
        }
        return (1560, 1090, [r])
    // The same, a few at a time and up close: `things-1` to `things-5`.
    case let n where n.hasPrefix("things-"):
        for (i, k) in Thing.all.dropFirst(((Int(n.dropFirst(7)) ?? 1) - 1) * 8).prefix(8).enumerated() { ThingArt.draw(b.at(Pt(190 + Double(i % 4) * 370, 180 + Double(i / 4) * 350), scale: 150), k.key, 5.2) }
        return (1490, 700, [r])
    // One thing up close, at four moments: `thing-cat`.
    case let n where n.hasPrefix("thing-"):
        for i in 0..<4 { ThingArt.draw(b.at(Pt(200 + Double(i) * 380, 200), scale: 160), String(n.dropFirst(6)), [1.7, 3.9, 6.05, 12.6][i]) }
        return (1540, 400, [r])
    case "tank":
        for (i, m) in [0, 3, 10, 25, 60].enumerated() { TankArt.draw(b.at(Pt(130 + Double(i) * 230, 170), scale: 120), full: TankArt.fill(m), 1.7) }
        for (i, m) in [0, 3, 10, 25, 60].enumerated() { TankArt.draw(b.at(Pt(130 + Double(i) * 230, 350), scale: 11), full: TankArt.fill(m), 1.7) }
        return (1200, 400, [r])
    // Out, half in and corked, then two sizes of bubble.
    case "bottle":
        b.fill(.box(0, 0, 1200, 760, 0), RGBA("#06202F"))
        for (i, k) in [0, 0.5, 1].enumerated() { BottleArt.draw(b.at(Pt(200 + Double(i) * 390, 170), scale: 54, angle: -0.06), cork: k, 1.7 + Double(i) * 1.6) }
        BottleArt.draw(b.at(Pt(430, 490), scale: 130, angle: -0.06), 3.1)
        BottleArt.bubble(b.at(Pt(1010, 380)), half: Pt(70, 34), 1.7)
        BottleArt.bubble(b.at(Pt(1010, 540)), half: Pt(140, 46), 2.7)
        return (1200, 760, [r])
    case "bottle-dive":
        let w = World()
        w.depth = 640
        w.mode = .diving
        w.settle()
        w.draw(b)
        BottleArt.draw(b.at(Pt(196, 852 * 0.71), scale: 54, angle: -0.06), 1.7)
        return (w.size.x, w.size.y, [r])
    // Reefs in the band, one under the other, and full screen: `reef-look`, `reef-look-40`.
    case "reef-kinds":
        var found: [ReefCoral.Kind: Int] = [:], n = 0
        b.fill(.box(0, 0, 1240, 900, 0), RGBA("#0A2E47"))
        for i in 0..<200 {
            let c = ReefCoral(reefId(i), color: RGBA("#5CC8FF"), simple: false)
            guard found[c.kind] == nil, let col = ReefCoral.Kind.allCases.firstIndex(of: c.kind) else { continue }
            found[c.kind] = i
            for (row, glow) in [1, 0.62, 0.4, 0.24].enumerated() {
                ReefCoral(reefId(i), color: RGBA(["#5CC8FF", "#5BE3A1", "#FFB35C", "#C38BFF", "#FF7A9C", "#FFD65C"][col]), simple: row > 2).draw(b.at(Pt(110 + Double(col) * 200, 200 + Double(row) * 215), scale: 82), glow: glow, 1.3)
            }
            n += 1
        }
        return (1240, 900, [r])
    case "reefs":
        var y = 0.0
        for k in ["fresh", "mixed", "fading", "one", "buds", "resting", "forty", "several", "none", "bloom"] {
            b.fill(.box(0, y, 393, 168, 0), .linear([Stop(RGBA("#0E4B70"), 0), Stop(RGBA("#0A3654"), 1)], from: Pt(0, y), to: Pt(0, y + 168)))
            let s = ReefScene(whole: false)
            s.show(reefPatches(k), size: Pt(393, 168))
            for _ in 0..<(k == "bloom" ? 50 : 120) { s.step(1 / 60) }
            s.draw(b.at(Pt(0, y)))
            y += 176
        }
        return (393, y, [r])
    case let n where n.hasPrefix("reef-look"):
        let kinds: [String] = n == "reef-look" ? ["one", "mixed", "several"] : ["forty", "bloom", "none"]
        for (i, k) in kinds.enumerated() {
            let s = ReefScene(whole: true)
            s.show(reefPatches(k), size: Pt(393, 852))
            for _ in 0..<(k == "bloom" ? 50 : 120) { s.step(1 / 60) }
            if k == "several" { s.pan = 260 }
            if k == "mixed" { s.picked = reefId(2) }
            s.draw(b.at(Pt(Double(i) * 480, 0)))
            b.fill(.box(Double(i) * 480 + 393, 0, 87, 852, 0), RGBA("#000000"))
        }
        return (1353, 852, [r])
    // A test's wreck: `wreck-dark-3` is the third ship a few seconds in, `wreck-lit`, `wreck-glint`, `wreck-found`, `wreck-seen`.
    case let n where n.hasPrefix("wreck-"):
        let p = n.split(separator: "-"), v = UInt8(p.count > 2 ? Int(p[2]) ?? 1 : 1)
        let id = UUID(uuid: (v &* 37 &+ 11, 2, 3, v, 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
        let w = WreckScene(test: id, key: Thing.keepsake(for: id, []).key, found: p[1] == "seen")
        if p.count > 3 { w.size = Pt(375, 667) }
        w.settle(p[1] == "dark" ? 2.6 : p[1] == "glint" ? 22 : 12)
        if p[1] == "found" { w.lift(); w.settle(1.4); w.draw(Brush(Recorder())); w.settle(1.2); w.draw(Brush(Recorder())); w.settle(0.5) }
        w.draw(b)
        let q = w.plate
        b.at(q.at, angle: q.angle).fill(.box(-q.width / 2, -q.height * 0.22, q.width, q.height * 0.44, 2), RGBA("#FFF1D0", q.light))
        return (w.size.x, w.size.y, [r])
    // The last-test party: `party-rise`, `party-near`, `party-leap`, `party-sun`, `party-late`, `party-alone`, `party-calm`.
    case let n where n.hasPrefix("party-"):
        let colors = ["#5CC8FF", "#FF7A9C", "#5BE3A1", "#FFB35C", "#C38BFF"], alone = n.hasSuffix("alone")
        var pets: [StrayLook] = []
        for i in 0..<(alone ? 0 : 9) {
            let id = UUID(uuid: (UInt8(i * 31 + 7), 2, 3, UInt8(i), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
            pets.append(StrayLook(id: id, stage: i % 3 + 1, color: colors[i % 5]))
        }
        let p = PartyScene(pets: pets, met: alone ? [] : Array(Species.all.prefix(13)), depth: 2288, calm: n.hasSuffix("calm"))
        p.settle(["party-rise": 1.8, "party-near": 3.45, "party-leap": 5.0, "party-sun": 12.4, "party-late": 22, "party-alone": 13, "party-calm": 9][n] ?? 12)
        p.draw(b)
        return (p.size.x, p.size.y, [r])
    // The widget's pictures, each on clear: the sub at 60 points a radius, and one per species.
    case "sub-art": SubArt.draw(b.at(Pt(220, 180), scale: 60), 1.3); return (440, 600, [r])
    case "sub-dim-art": SubArt.draw(b.at(Pt(220, 180), scale: 60), 1.3, .init(lamp: 0.25)); return (440, 600, [r])
    // You, walking, reading, digging and holding something up.
    case "reader":
        var poses = (0..<6).map { ReaderArt.Pose(turn: 1, gait: Double($0) / 6, pace: 1) }
        poses += [.init(turn: 0.3), .init(turn: 0), .init(turn: -0.85, look: Pt(-1, 0)), .init(turn: 0.45, sit: 1, read: 1), .init(turn: 1, dig: 1), .init(turn: 0.15, lift: 1, joy: 1)]
        for (i, p) in poses.enumerated() {
            let at = Pt(120 + Double(i % 6) * 200, 330 + Double(i / 6) * 380)
            b.fill(.box(at.x - 95, at.y - 310, 190, 340, 10), RGBA("#3A5058"))
            ReaderArt.draw(b.at(at, scale: 88), 1.3 + Double(i) * 0.3, p)
        }
        return (1240, 780, [r])
    // Inside: `cabin-300` stands at 300, with everything in it. `-new` is the first visit, `-dig` a treasure coming out.
    case let n where n.hasPrefix("cabin-"):
        let c = Cabin(), p = n.split(separator: "-"), x = Double(p[1]) ?? 300
        c.depth = n.hasSuffix("new") ? 40 : 1100
        if n.hasSuffix("small") { c.size = Pt(375, 667) }
        let fresh = n.hasSuffix("new")
        if !fresh {
            c.furnish(Thing.furniture.map(\.key))
            c.shelve(treasures: Thing.treasures.prefix(9).map { .init(id: $0.key, key: $0.key) }, keepsakes: Thing.keepsakes.prefix(6).map { .init(id: $0.key, key: $0.key) })
            c.hide(Thing.treasures.suffix(4).map(\.key))
        }
        if !fresh { c.hang([185, 50, 22, 80, 130].enumerated().compactMap { i, m in
            Light(Session(id: UUID(uuid: (UInt8(i * 31 + 7), 2, 3, UInt8(i), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7)), startedAt: Date(), endedAt: Date(), focusedSeconds: m * 60, plannedMinutes: 0))
        }) }
        let colors = ["#5CC8FF", "#FF7A9C", "#5BE3A1", "#FFB35C", "#C38BFF"]
        var guests: [Cabin.Guest] = fresh ? [.init(id: "Moon jelly", who: .animal(Species.all[0]))] : Species.all.enumerated().filter { $0.0 % 2 == 0 }.prefix(10).map { .init(id: $0.1.name, who: .animal($0.1)) }
        if !fresh { guests += (0..<8).map { i in
            let id = UUID(uuid: (UInt8(i * 31 + 7), 2, 3, UInt8(i), 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7))
            return .init(id: id.uuidString, who: .pet(StrayLook(id: id, stage: 3, color: colors[i % 5])))
        } }
        c.invite(guests)
        c.settleIn()
        if x != 300 { c.go(to: Pt(x, 700)); for _ in 0..<900 { c.step(1 / 60) } } else { for _ in 0..<300 { c.step(1 / 60) } }
        if n.hasSuffix("dig"), let s = CabinSpot.all.filter({ c.holds($0) != nil }).min(by: { abs($0.at.x - x) < abs($1.at.x - x) }) {
            c.look(in: s.id)
            var left = 3000
            while c.prize == nil, left > 0 { c.step(1 / 60); left -= 1 }
            for _ in 0..<70 { c.step(1 / 60) }
        }
        if n.hasSuffix("walk") { c.go(to: Pt(x + 300, 700)); for _ in 0..<52 { c.step(1 / 60) } }
        c.draw(b)
        FileHandle.standardError.write("\(n): \(r.ops.count) shapes\n".data(using: .utf8)!)
        return (c.size.x, c.size.y, [r])
    // The hatch opening, a third at a time.
    case let n where n.hasPrefix("hatch-"):
        let w = World(), c = Cabin(), h = Hatch.Moment(p: (Double(n.dropFirst(6)) ?? 0) / 100, calm: false)
        w.depth = 640; w.settle(); w.boarding = h.sea
        c.depth = 640; c.settleIn(); c.step(1 / 60); c.inside = h.inside
        w.draw(b)
        c.draw(b.at(.zero, strength: h.cabin))
        return (393, 852, [r])
    // The other decks: `deck-0-600` stands at 600 up top, `deck-2-1540` down below. `deck-0` is the whole deck at once. `-on` has everything going,
    // `-shop` everything bought, `-climb` halfway up a ladder.
    case let n where n.hasPrefix("deck-"):
        let c = Cabin(), p = n.split(separator: "-").map(String.init), d = Int(p[1]) ?? 0, x = p.count > 2 ? Double(p[2]) : nil
        c.depth = 640
        c.met = Array(Species.all.prefix(14))
        c.look = Look(p)
        if n.contains("shop") { c.bought = Set(Ware.all.filter { $0.slot == .room }.map(\.key)) }
        c.furnish(Thing.furniture.map(\.key))
        c.settleIn()
        func wait(_ s: Double) { for _ in 0..<Int(s * 60) { c.step(1 / 60) } }
        if d != 1 { c.climb(to: d); wait(14) }
        if x == nil { c.size = Pt(CabinDecks.spans[d].upperBound - CabinDecks.spans[d].lowerBound, 852); wait(4) }
        if let x { c.go(to: Pt(x, 706)); wait(12) }
        if n.hasSuffix("climb") { c.climb(to: d == 1 ? 0 : 1); wait(3.6) }
        // `-use-rocker` is you, on it.
        if p.contains("use"), let k = p.last { c.use(k); wait(3) }
        if p.contains("on") { for g in Gadget.on(d, c.bought) where !g.built && g.move == .touch && abs(g.at.x - (x ?? g.at.x)) < 190 { c.use(g.key); wait(1.6) } }
        c.draw(b)
        return (c.size.x, c.size.y, [r])
    // A break in the aquarium: `rest-nap`, or all of them side by side.
    case let n where n.hasPrefix("rest"):
        let all = n == "rest" ? Lounge.allCases : [Lounge(rawValue: String(n.dropFirst(5))) ?? .crossed]
        for (i, l) in all.enumerated() {
            let c = Cabin()
            c.depth = 640
            c.met = Array(Species.all.prefix(14))
            c.invite(Species.all.prefix(5).map { .init(id: $0.name, who: .animal($0)) })
            c.rest(l)
            for _ in 0..<420 { c.step(1 / 60) }
            c.draw(b.at(Pt(Double(i % 5) * 405, Double(i / 5) * 864)))
        }
        return (Double(min(5, all.count)) * 405 - 12, all.count > 5 ? 1716 : 852, [r])
    // Everything in the shop, by aisle: `wares-costume`, `wares-sub`, `wares-dive`, `wares-room`.
    case let n where n.hasPrefix("wares-"):
        let list = Ware.all.filter { n == "wares-rare" ? $0.isRare : $0.slot.aisle.rawValue == n.dropFirst(6) }
        for (i, w) in list.enumerated() {
            let at = Pt(90 + Double(i % 6) * 180, 90 + Double(i / 6) * 180)
            b.fill(.box(at.x - 84, at.y - 84, 168, 168, 20), RGBA("#10283A"))
            WareArt.draw(b.at(at, scale: 58), w.key, 1.7)
        }
        return (1080, Double((list.count + 5) / 6) * 180, [r])
    // You in everything of one kind: `wear-hat`, `wear-face`, `wear-outfit`, `wear-back`. Front, both sides, behind, sitting, digging, lifting.
    case let n where n.hasPrefix("wear-"):
        let list = Ware.all.filter { "\($0.slot)" == n.dropFirst(5) }
        let poses: [ReaderArt.Pose] = [.init(turn: 0.15), .init(turn: 0.9), .init(turn: -0.9, gait: 0.2, pace: 1), .init(turn: 0.02, gait: 0.1, climb: 1), .init(turn: 0.42, sit: 1, read: 1), .init(turn: 1, dig: 1), .init(turn: 0.1, lift: 1, joy: 1)]
        for (i, w) in list.enumerated() { for (j, p) in poses.enumerated() {
            let at = Pt(90 + Double(j) * 170, 200 + Double(i) * 220)
            b.fill(.box(at.x - 80, at.y - 190, 160, 210, 10), RGBA("#3A5058"))
            ReaderArt.draw(b.at(at, scale: 54), 1.3 + Double(j) * 0.4, p, Look([w.key]))
        } }
        return (1200, Double(list.count) * 220 + 10, [r])
    // The hats that only turn up in one sea, close up and all the way round.
    case "seahats":
        let poses: [ReaderArt.Pose] = [.init(turn: 0), .init(turn: 0.5), .init(turn: 1), .init(turn: -1), .init(turn: 0.02, climb: 1), .init(turn: 0.02, climb: 0.5)]
        for (i, w) in Ware.all.filter({ $0.sea != nil && $0.slot == .hat }).enumerated() { for (j, p) in poses.enumerated() {
            let at = Pt(100 + Double(i % 2) * 1210 + Double(j) * 200, 300 + Double(i / 2) * 270)
            b.fill(.box(at.x - 96, at.y - 246, 192, 262, 10), RGBA("#3A5058"))
            ReaderArt.draw(b.at(at, scale: 78), 1.3 + Double(j) * 0.4, p, Look([w.key]))
        } }
        return (2410, 1410, [r])
    // Getting settled, and staying there: `down` is every way of doing it, `down-tea` one of them. The last is dressed up.
    case let n where n.hasPrefix("down"):
        let list = Lounge.allCases.filter { n == "down" || n == "down-\($0.rawValue)" }, look = Look(["cape", "buckethat", "raincoat"])
        for (i, l) in list.enumerated() { for (j, q) in [0.12, 0.25, 0.4, 0.55, 0.7, 0.85, 1, 1, 1].enumerated() {
            let at = Pt(120 + Double(j) * 200, 190 + Double(i) * 205), t = 1.3 + Double(j) * (j > 6 ? 0.6 : 0.1)
            let p = ReaderArt.Pose(turn: i % 2 == 0 ? 0.34 : -0.34, lounge: l, rest: q), c = b.at(at, scale: 46)
            b.fill(.box(at.x - 96, at.y - 180, 192, 196, 10), RGBA("#3A5058"))
            LoungeArt.behind(c, l, t, q); ReaderArt.draw(c, t, p, j == 8 ? look : Look()); LoungeArt.front(c, l, t, q)
        } }
        return (1830, Double(list.count) * 205 + 10, [r])
    // Hand over hand, and the other things you do.
    case "moves":
        var poses = (0..<6).map { ReaderArt.Pose(turn: 0.3, gait: Double($0) / 6, climb: 1) }
        poses += [.init(turn: 0.9, reach: 1), .init(turn: -0.9, peer: 1), .init(turn: 0.6, joy: 1, dance: 1), .init(turn: 0, joy: 1, dance: 1), .init(turn: -0.6, joy: 1, dance: 1), .init(turn: 0.3, climb: 0.5)]
        for (i, p) in poses.enumerated() {
            let at = Pt(120 + Double(i % 6) * 200, 330 + Double(i / 6) * 350)
            b.fill(.box(at.x - 95, at.y - 310, 190, 340, 10), RGBA("#3A5058"))
            if i < 6 { for s in [-1.0, 1] { b.fill(.box(at.x + s * 44 - 7, at.y - 310, 14, 330, 4), RGBA("#D9A653")) } }
            ReaderArt.draw(b.at(at, scale: 88), 1.3 + Double(i) * 0.3, p)
        }
        return (1240, 740, [r])
    case "breath":
        let who: [Cabin.Who] = [.animal(Species.all[0]), .animal(Species.all[14]), .pet(StrayLook(id: UUID(uuid: (7, 2, 3, 0, 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7)), stage: 3, color: "#FF7A9C"))]
        for (i, open) in [0, 0.5, 1].enumerated() { for (j, w) in who.enumerated() {
            CabinBreath.draw(b.at(Pt(200 + Double(i) * 400, 200 + Double(j) * 400), scale: 170), w, open: open, 1.7 + Double(i))
        } }
        return (1200, 1200, [r])
    case "cabin":
        let c = Cabin()
        c.size = Pt(CabinRooms.width, 852)
        c.furnish(Thing.furniture.map(\.key))
        c.settleIn()
        c.draw(b)
        return (CabinRooms.width, 852, [r])
    // The year's pages, each a few seconds in: `year-hours`, `year-stray-1` for a second, `year-0` for the whole strip.
    case let n where n.hasPrefix("year-"):
        let p = n.split(separator: "-").map(String.init), y = madeUpYear()
        if p[1] == "poster" { YearScene.poster(b, Pt(360, 640), y); return (360, 640, [r]) }
        let list = Year.Page(rawValue: p[1]).map { [$0] } ?? y.pages
        for (i, page) in list.enumerated() {
            let s = YearScene(y)
            if p.last == "calm" { s.calm = true }
            s.jump(to: page, after: p.count > 2 ? (Double(p[2]) ?? 30) / 10 : 3.2)
            s.draw(b.at(Pt(Double(i) * 410, 0)))
        }
        return (Double(list.count) * 410 - 17, 852, [r])
    default:
        if let s = Species.all.first(where: { $0.name.lowercased().split(whereSeparator: { !($0.isASCII && $0.isLetter) }).joined(separator: "-") == name }) {
            SpeciesArt.draw(b.at(Pt(100, 100), scale: 50), s, 1.7)
            return (200, 200, [r])
        }
        fatalError("sheet?")
    }
}

let (w, h, frames) = sheet(CommandLine.arguments.dropFirst().first ?? "sub")
let out: [String: Any] = ["w": w, "h": h, "frames": frames.map(\.ops)]
FileHandle.standardOutput.write(try! JSONSerialization.data(withJSONObject: out))
