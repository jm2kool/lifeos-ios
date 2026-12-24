import Foundation

/// Places aboard where something could be hiding.
struct CabinSpot: Sendable {
    enum Kind: Sendable { case locker, toolbox, bucket, cushion, books, cupboard, rug, plant, vase, drawer, crate, barrel, valve, sack, rope }
    var id: Int
    var kind: Kind
    /// The middle of its foot.
    var at: Pt
    var size = 1.0
    /// Furniture that has to be there first.
    var needs: String?
    /// Nearer than you, so it's drawn in front.
    var front = false

    /// What VoiceOver and an empty one call it.
    var name: String {
        switch kind {
        case .locker: "The desk locker"
        case .toolbox: "The toolbox"
        case .bucket: "The coal bucket"
        case .cushion: "The cushion"
        case .books: "Behind the books"
        case .cupboard: "The little cupboard"
        case .rug: "Under the rug"
        case .plant: "The plant pot"
        case .vase: "The big vase"
        case .drawer: "The bottom drawer"
        case .crate: "A crate"
        case .barrel: "A barrel"
        case .valve: "Behind the pipe"
        case .sack: "A sack"
        case .rope: "A coil of rope"
        }
    }

    /// What's in it when nothing is.
    var nothing: String {
        switch kind {
        case .locker: "Manuals. Nobody has read them. It shows."
        case .toolbox: "One spanner, and the shape of another."
        case .bucket: "Coal. You were warned."
        case .cushion: "Biscuit crumbs, historic."
        case .books: "Only more books."
        case .cupboard: "Spare fuses and a single glove."
        case .rug: "Floor."
        case .plant: "Soil. The plant would like some privacy."
        case .vase: "An echo."
        case .drawer: "String. So much string."
        case .crate: "Tinned peaches, for emergencies."
        case .barrel: "Drinking water, and your own face."
        case .valve: "Dust. The pipe says glug."
        case .sack: "Potatoes, minding their own business."
        case .rope: "Rope, all the way down."
        }
    }

    /// Where to stand to look in it, and where the thing itself comes out.
    var stand: Pt { Pt(at.x + (at.x > 2400 || kind == .cupboard || kind == .cushion ? -52 : kind == .rug ? -20 : at.x < 200 ? 50 : -46) * (front ? 0.9 : 1), front ? min(736, at.y - 14) : 688) }
    var mouth: Pt {
        switch kind {
        case .books, .valve: at
        case .rug: at + Pt(0, -4)
        case .locker, .cupboard, .drawer: at + Pt(0, -24)
        default: at + Pt(0, -46 * size)
        }
    }
    /// How far from `mouth` a finger still counts.
    var reach: Double { kind == .rug ? 46 : kind == .cushion ? 28 : 40 }

    static let all: [CabinSpot] = [
        .init(id: 0, kind: .locker, at: Pt(104, 640)),
        .init(id: 1, kind: .toolbox, at: Pt(452, 664)),
        .init(id: 2, kind: .bucket, at: Pt(668, 662)),
        .init(id: 3, kind: .cushion, at: Pt(884, 640)),
        .init(id: 4, kind: .books, at: Pt(1072, 482)),
        .init(id: 5, kind: .cupboard, at: Pt(1184, 640)),
        .init(id: 6, kind: .rug, at: Pt(1012, 716), needs: "rug"),
        .init(id: 7, kind: .plant, at: Pt(796, 650), needs: "plant"),
        .init(id: 8, kind: .vase, at: Pt(1276, 664)),
        .init(id: 9, kind: .drawer, at: Pt(1466, 640)),
        .init(id: 10, kind: .vase, at: Pt(1922, 662), size: 0.8),
        .init(id: 11, kind: .crate, at: Pt(2078, 668), size: 1.15),
        .init(id: 12, kind: .crate, at: Pt(2160, 660), size: 0.92),
        .init(id: 13, kind: .barrel, at: Pt(2238, 664)),
        .init(id: 14, kind: .valve, at: Pt(2482, 560)),
        .init(id: 15, kind: .sack, at: Pt(2420, 666)),
        .init(id: 16, kind: .rope, at: Pt(2330, 748), front: true),
        .init(id: 17, kind: .crate, at: Pt(2010, 754), size: 1.1, front: true),
    ]

    /// Where every treasure is hidden. Worked out from its key alone, so it's in the same place on every phone, every day, and
    /// never under something you haven't got yet.
    static let places: [String: CabinSpot] = {
        var free = all, out: [String: CabinSpot] = [:]
        for t in Thing.treasures {
            var s = Seed(t.key.unicodeScalars.reduce(UInt64(29)) { ($0 ^ UInt64($1.value)) &* 0x100_0000_01b3 })
            let fit = free.indices.filter { i in free[i].needs.flatMap(Thing.named).map { $0.from <= t.from } ?? true }
            out[t.key] = free.remove(at: s.pick(fit))
        }
        return out
    }()

    // MARK: Drawing

    /// `open` is how far the lid is up, 0 to 1, and `shake` how hard it's being rummaged in.
    func draw(_ plain: Brush, open: Double, shake: Double, _ t: Double) {
        let b = plain.at(at + Pt(sin(t * 34) * 1.6 * shake, 0), scale: size, angle: sin(t * 27) * 0.02 * shake)
        typealias R = CabinRooms
        let wood = RGBA("#9A6A40"), dark = RGBA("#1A0D07")
        switch kind {
        case .locker:
            door(b, w: 78, h: 56, RGBA("#6B4530"), open)
        case .cupboard:
            if open > 0.02 { door(b, w: 46, h: 66, RGBA("#6E4432"), open) }
        case .toolbox:
            let red = RGBA("#B8432F")
            R.shadow(b, Pt(0, 2), 36, 7)
            b.fill(R.box(-30, -28, 60, 28, 4), R.down(red, -28, 28, light: 0.1))
            lid(b, y: -28, w: 32, h: 11, red.lighter(0.08), open)
            if open < 0.1 { b.stroke(.arc(Pt(0, -40), 9, .pi, 2 * .pi), RGBA("#2A2F34"), 3.2) }
            b.fill(R.box(-6, -30, 12, 9, 2), R.brass)
        case .bucket:
            R.shadow(b, Pt(0, 2), 24, 6)
            b.fill(.polygon([Pt(-20, -34), Pt(20, -34), Pt(15, 0), Pt(-15, 0)]), R.across(RGBA("#5D6B73"), -20, 40))
            b.fill(.ellipse(Pt(0, -34), 20, 5.5), dark)
            for (x, y, r) in [(-9.0, -37.0, 7.0), (4, -39, 8), (12, -36, 5)] { b.fill(.smooth([Pt(x - r, y), Pt(x - r * 0.3, y - r * 0.9), Pt(x + r * 0.8, y - r * 0.5), Pt(x + r, y + 1), Pt(x, y + r * 0.6)], closed: true), RGBA("#2B2A30").lighter(0.08 * open)) }
        case .cushion:
            let c = b.at(Pt(-8, -22 - 16 * open), angle: -0.18 - 0.5 * open), rose = RGBA("#D9785F")
            c.fill(.smooth([Pt(-25, -20), Pt(0, -24), Pt(25, -20), Pt(28, 0), Pt(25, 18), Pt(0, 21), Pt(-25, 18), Pt(-28, 0)], closed: true), .radial([Stop(rose.lighter(0.3), 0), Stop(rose, 0.6), Stop(rose.darker(0.4), 1)], center: Pt(-6, -8), radius: 36))
            c.stroke(R.lines([(Pt(-12, -21), Pt(-12, 18)), (Pt(12, -21), Pt(12, 18))]), RGBA("#FFF0D2", 0.55), 2.6)
        case .books:
            for (i, h) in ["#D9A653", "#3E5E86", "#B5523B"].enumerated() {
                b.at(Pt(-14 + Double(i) * 11, 32), angle: open * (0.55 - Double(i) * 0.1) + 0.08).fill(R.box(0, -46, 10, 46, 1.5), R.across(RGBA(h), 0, 10))
            }
        case .rug, .plant: break
        case .vase:
            let c = RGBA("#3E7C86")
            R.shadow(b, Pt(0, 2), 30, 7)
            b.fill(.smooth([Pt(-16, 0), Pt(-30, -30), Pt(-24, -58), Pt(-11, -72), Pt(-14, -84), Pt(14, -84), Pt(11, -72), Pt(24, -58), Pt(30, -30), Pt(16, 0)], closed: true), .radial([Stop(c.lighter(0.4), 0), Stop(c, 0.45), Stop(c.darker(0.55), 1)], center: Pt(-9, -52), radius: 62))
            b.stroke(.smooth([Pt(-28, -40), Pt(-14, -34), Pt(0, -41), Pt(14, -34), Pt(28, -40)]), RGBA("#F6E2B8", 0.8), 3)
            b.stroke(.smooth([Pt(-29, -30), Pt(-14, -24), Pt(0, -31), Pt(14, -24), Pt(29, -30)]), RGBA("#F6E2B8", 0.45), 1.8)
            b.fill(.ellipse(Pt(0, -84), 14, 4), dark)
        case .drawer:
            let d = 12 * open
            b.fill(R.box(-150, -36 + d * 0.4, 300, 30, 4), R.down(RGBA("#7C4A2C"), -36 + d * 0.4, 30, light: 0.14, dark: 0.35))
            if open > 0.02 { b.fill(R.box(-144, -38, 288, d * 0.6 + 2, 2), dark) }
            b.fill(R.rivets([Pt(-70, -21 + d * 0.4), Pt(70, -21 + d * 0.4)], 4.4), R.brass.lighter(0.2))
        case .crate:
            R.shadow(b, Pt(0, 2), 42, 8)
            b.fill(R.box(-35, -58, 70, 58, 3), R.down(wood, -58, 58, light: 0.08, dark: 0.45))
            b.stroke(R.lines([(Pt(-34, -39), Pt(34, -39)), (Pt(-34, -20), Pt(34, -20))]), RGBA.black.alpha(0.4), 2)
            b.fill(R.all([R.box(-35, -58, 10, 58, 2), R.box(25, -58, 10, 58, 2)]), R.down(wood.lighter(0.1), -58, 58, light: 0.12, dark: 0.45))
            b.fill(R.rivets([Pt(-30, -50), Pt(-30, -30), Pt(-30, -10), Pt(30, -50), Pt(30, -30), Pt(30, -10)], 1.7), RGBA.black.alpha(0.5))
            lid(b, y: -57, w: 38, h: 8, wood.lighter(0.16), open)
        case .barrel:
            R.shadow(b, Pt(0, 2), 32, 7)
            b.fill(.smooth([Pt(-23, 0), Pt(-30, -24), Pt(-30, -46), Pt(-23, -70), Pt(23, -70), Pt(30, -46), Pt(30, -24), Pt(23, 0)], closed: true), R.across(wood.darker(0.1), -30, 60))
            b.stroke(R.lines([(Pt(-9, -69), Pt(-11, -1)), (Pt(9, -69), Pt(11, -1))]), RGBA.black.alpha(0.3), 1.5)
            b.stroke(R.all([.smooth([Pt(-27, -58), Pt(0, -54), Pt(27, -58)]), .smooth([Pt(-27, -13), Pt(0, -9), Pt(27, -13)])]), RGBA("#6E7F88"), 5)
            lid(b, y: -69, w: 24, h: 7, wood.lighter(0.08), open)
        case .valve:
            b.fill(R.box(-15, -16, 30, 32, 5), R.across(RGBA("#8C5834"), -15, 30))
            b.fill(R.rivets([Pt(-9, -10), Pt(9, -10), Pt(-9, 10), Pt(9, 10)], 2.2), R.brass)
        case .sack:
            let c = RGBA("#B79A6C")
            R.shadow(b, Pt(0, 2), 32, 7)
            b.fill(.smooth([Pt(-27, 0), Pt(-31, -22), Pt(-17, -48), Pt(-8, -53), Pt(-14, -66 - 3 * open), Pt(0, -61), Pt(13, -67 - 3 * open), Pt(8, -53), Pt(19, -46), Pt(31, -20), Pt(26, 0)], closed: true), .radial([Stop(c.lighter(0.25), 0), Stop(c, 0.5), Stop(c.darker(0.5), 1)], center: Pt(-8, -34), radius: 52))
            b.stroke(.smooth([Pt(-10, -53), Pt(0, -50), Pt(10, -53)]), RGBA("#6B3F25"), 3.4)
            b.stroke(R.lines([(Pt(-9, -28), Pt(9, -14)), (Pt(9, -28), Pt(-9, -14))]), RGBA("#7A5A34", 0.7), 3)
        case .rope:
            R.shadow(b, Pt(0, 2), 40, 8)
            for i in 0..<4 {
                let y = -5 - Double(i) * 8, c = RGBA("#C9A66B").darker(0.12 * Double(3 - i))
                b.stroke(.ellipse(Pt(Double(i % 2) * 2, y), 29 - Double(i), 8), c.darker(0.45), 9.5); b.stroke(.ellipse(Pt(Double(i % 2) * 2, y - 1), 29 - Double(i), 8), c, 6.5)
            }
        }
    }

    private func lid(_ b: Brush, y: Double, w: Double, h: Double, _ c: RGBA, _ open: Double) {
        if open > 0.02 { b.fill(.ellipse(Pt(0, y), w * 0.88, 5 * open), RGBA("#1A0D07")); b.light(Pt(0, y - 4), 40 * open, RGBA.lamp.alpha(0.5)) }
        b.at(Pt(-w, y), angle: -1.15 * open).fill(CabinRooms.box(-2, -h, w * 2 + 4, h, 3), CabinRooms.down(c, -h, h, light: 0.2, dark: 0.3))
    }

    private func door(_ b: Brush, w: Double, h: Double, _ c: RGBA, _ open: Double) {
        b.fill(CabinRooms.box(-w / 2, -h, w, h, 4), RGBA("#120906"))
        let k = 1 - 0.72 * open
        b.fill(CabinRooms.box(-w / 2, -h, w * k, h, 4), CabinRooms.down(c, -h, h, light: 0.14, dark: 0.35))
        b.stroke(CabinRooms.box(-w / 2 + 6, -h + 7, max(4, w * k - 12), h - 14, 3), RGBA.black.alpha(0.3), 1.6)
        b.fill(.circle(Pt(-w / 2 + w * k - 9, -h / 2), 3), CabinRooms.brass.lighter(0.25))
    }
}
