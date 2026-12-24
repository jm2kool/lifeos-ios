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
    case let n where n.hasPrefix("choose-"):
        let w = World(), m = Int(n.split(separator: "-")[1]) ?? 45
        w.depth = 40 + Double(m) * 4
        w.daylight = n.hasSuffix("night") ? 0.2 : 1
        w.mode = .choosing
        w.level = m == 0 ? nil : Length.level(m)
        w.unbound = m == 0
        w.settle()
        w.draw(b)
        return (w.size.x, w.size.y, [r])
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
    // The widget's pictures, each on clear: the sub at 60 points a radius, and one per species.
    case "sub-art": SubArt.draw(b.at(Pt(220, 180), scale: 60), 1.3); return (440, 600, [r])
    case "sub-dim-art": SubArt.draw(b.at(Pt(220, 180), scale: 60), 1.3, .init(lamp: 0.25)); return (440, 600, [r])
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
