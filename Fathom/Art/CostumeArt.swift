import Foundation

/// What a set of clothes is made of. The shapes are always the same: a top, two sleeves, trousers and something on your feet.
struct Outfit {
    var key = ""
    var top = RGBA("#EDAA45"), sleeves = RGBA("#EDAA45"), legs = RGBA("#2E4259"), boots = RGBA("#7A3F26"), socks = ReaderArt.cream, cuffs = RGBA("#A67730")
    var shine = 1.0
    /// Boots that come up your legs.
    var tall = false

    static func of(_ key: String?) -> Outfit {
        guard let key else { return Outfit() }
        var o = Outfit(key: key)
        func set(_ top: String, _ legs: String, _ boots: String, cuffs: String, socks: String) {
            o.top = RGBA(top); o.sleeves = o.top; o.legs = RGBA(legs); o.boots = RGBA(boots); o.cuffs = RGBA(cuffs); o.socks = RGBA(socks)
        }
        switch key {
        case "stripes": set("#F7F2E6", "#26406B", "#3A2A22", cuffs: "#26406B", socks: "#C8402F")
        case "pyjamas": set("#5C66B8", "#5C66B8", "#F2A7B8", cuffs: "#F6E2B8", socks: "#5C66B8")
        case "raincoat": set("#FFCB2E", "#33506B", "#3F9A6B", cuffs: "#E0A514", socks: "#3F9A6B"); o.tall = true; o.shine = 1.8
        case "octohoodie": set("#A45BC0", "#3B3157", "#E88BB2", cuffs: "#7D3F9C", socks: "#C98BE0")
        case "tuxedo": set("#272C38", "#272C38", "#F29A2E", cuffs: "#FFFFFF", socks: "#F29A2E")
        case "wetsuit": set("#22323D", "#22323D", "#12A6A0", cuffs: "#12A6A0", socks: "#22323D")
        case "captaincoat": set("#2A4470", "#EDE6D6", "#33231F", cuffs: "#E2B04A", socks: "#33231F"); o.tall = true
        case "starsuit": set("#2C2264", "#2C2264", "#5B4BB4", cuffs: "#7CF5E0", socks: "#7CF5E0")
        default: return Outfit()
        }
        return o
    }

    /// Which way the body faces: 0 is at us, pi is away.
    static func angle(_ r: ReaderArt.Rig) -> Double { r.turn * 1.05 * (1 - r.away) + r.way * .pi * r.away }
}

/// Hats, glasses, coats and capes, on you and on their own.
enum CostumeArt {
    /// One on its own for the shop, around (0, 0), about radius 1.
    static func icon(_ b: Brush, _ key: String, _ t: Double) {
        guard let w = Ware.named(key) else { return }
        switch w.slot {
        case .hat:
            let (mid, size): (Double, Double) = switch key {
            case "tophat": (-0.84, 1.2)
            case "partyhat": (-0.96, 1.5)
            case "divehelm": (0, 1.02)
            case "jellyhat": (-0.36, 1.1)
            case "kelpwreath": (-0.42, 1.3)
            case "quillcap": (-0.8, 1.15)
            case "paperhat": (-0.76, 1.1)
            case "pagri": (-0.12, 0.92)
            case "cubehat": (-0.84, 1.3)
            case "atomhat": (-0.93, 1.25)
            case "labgoggles": (-0.62, 1.35)
            case "mushroomcap": (-0.66, 1.08)
            case "explorerhat": (-0.65, 0.98)
            case "crestedhelm": (-0.52, 1.1)
            case "antennahat": (-0.95, 1.2)
            default: (-0.55, 1.15)
            }
            let n = b.at(Pt(0, -mid * size), scale: size, angle: key == "divehelm" || key == "jellyhat" ? 0 : -0.08)
            if key == "divehelm" { helmetBack(n) }
            // A wreath is tipped so you can see that it goes round.
            if key == "kelpwreath" { for s in [true, false] { wreath(n, 0.3, t, back: s, tilt: 0.3) }; return }
            // Turned so that the tail shows.
            let turn = key == "pagri" ? -0.7 : 0.3
            behindHat(n, key, turn, t)
            hat(n, key, turn, t)
        case .face:
            let (mid, size): (Pt, Double) = switch key {
            case "moustache": (Pt(0, 0.22), 2.7)
            case "monocle": (Pt(0.24, 0.24), 2.6)
            case "eyepatch": (Pt(0.1, 0), 1.8)
            case "snorkel": (Pt(0.12, -0.12), 1.4)
            default: (Pt(0, 0.08), 1.75)
            }
            face(b.at(mid * -size, scale: size), key, 0, t)
        case .outfit: garment(b, key, t)
        case .back:
            let (mid, size): (Pt, Double) = switch key {
            case "cape": (Pt(0, 0), 1.15)
            case "mantawings": (Pt(0, -0.45), 0.8)
            case "sharkfin": (Pt(0.3, -0.36), 2.1)
            default: (Pt(0, -0.38), 1.7)
            }
            if key == "sharkfin" { fin(b.at(.zero, scale: size, angle: -.pi / 2).at(mid * -1), .zero, 0.62) } else { back(b.at(mid * -size, scale: size), key, .pi, t, pace: 0.2, low: -2, lean: 0) }
        default: break
        }
    }

    /// Clothes on a hanger, arms out a little.
    private static func garment(_ b: Brush, _ key: String, _ t: Double) {
        let n = b.at(Pt(0, 0.62), scale: 1.42), o = Outfit.of(key)
        var r = ReaderArt.Rig()
        r.hip = .zero; r.turn = 0.12
        r.elbows = [Pt(0.52, -0.4), Pt(-0.52, -0.4)]; r.hands = [Pt(0.6, -0.12), Pt(-0.6, -0.12)]
        n.stroke(.smooth([Pt(0, -0.86), Pt(0, -1.0), Pt(0.09, -1.06), Pt(0.05, -1.17), Pt(-0.05, -1.13)]), RGBA("#C9D6DC"), 0.04)
        n.stroke(.smooth([Pt(-0.36, -0.72), Pt(0, -0.88), Pt(0.36, -0.72)]), RGBA("#96603C"), 0.07)
        if key == "tuxedo" { tails(n, 0.1) }
        for i in 0..<2 {
            let s = r.shoulder(i), e = r.elbows[i], h = r.hands[i], c = o.sleeves
            n.fill(.ribbon([s, e, h], width: { 0.29 - 0.05 * $0 }), .linear([Stop(c.lighter(0.12), 0), Stop(c.darker(0.2), 1)], from: s, to: h))
            sleeve(n, o, s, e, h, true, t)
            let d = (h - e).unit, w = Pt(-d.y, d.x) * 0.13
            n.fill(.polygon([h - w - d * 0.05, h + w - d * 0.05, h + w + d * 0.05, h - w + d * 0.05]), o.cuffs)
        }
        r.hip = Pt(0, -0.01)
        ReaderArt.torso(n, 0, r, o, 0.1, t, hung: true)
    }

    // MARK: Clothes

    /// Whatever's on the top itself, going round it as you turn.
    static func wear(_ b: Brush, _ o: Outfit, _ w: Double, _ body: Double, _ r: ReaderArt.Rig, _ t: Double, hung: Bool) {
        let up = r.up, front = cos(body) > 0
        /// A place on it, `a` round from the middle of your chest. The second is how much it faces us.
        func on(_ a: Double, _ y: Double) -> (Pt, Double) { (up(Pt(w * 0.96 * sin(a + body), y + 0.03 * cos(a + body))), cos(a + body)) }
        func hoop(_ y: Double, _ c: RGBA, _ wide: Double) { b.stroke(.smooth([up(Pt(-w * 0.97, y - 0.03)), up(Pt(0, y + 0.03)), up(Pt(w * 0.97, y - 0.03))]), c, wide) }
        func hem(_ c: RGBA) { b.stroke(.smooth([up(Pt(-w * 0.88, 0.07)), up(Pt(0, 0.11)), up(Pt(w * 0.88, 0.07))]), c, 0.07) }
        func collar(_ c: RGBA) { b.fill(.smooth([up(Pt(-0.24, -0.84)), up(Pt(0, -0.77)), up(Pt(0.24, -0.84)), up(Pt(0.2, -0.93)), up(Pt(-0.2, -0.93))], closed: true), c) }
        /// Down the front, from the collar to the hem.
        func seam(_ c: RGBA, _ wide: Double, _ from: Double = -0.76, _ to: Double = 0.1) { if front { b.stroke(.smooth([on(0, from).0, on(0, (from + to) / 2).0, on(0, to).0]), c, wide) } }
        func buttons(_ c: RGBA, _ a: Double, _ ys: [Double], _ size: Double = 0.035) { for y in ys { let (p, k) = on(a, y); if k > 0.1 { b.fill(.ellipse(p, size * max(0.4, k), size), c) } } }
        // A coat's skirt is only as long as there's room for: none once you're down on the floor.
        let room = hung ? 0.7 : cos(r.lean) > 0.35 && r.legsOver < 0.5 ? min(1, max(0, (-r.hip.y - 0.42) / 0.34)) : 0
        func skirt(_ long: Double, _ c: RGBA) {
            guard room > 0.05 else { return }
            let l = 0.08 + long * room
            let edge: [Pt] = [Pt(-w, -0.12), Pt(-w * 1.2, l), Pt(-w * 0.6, l + 0.06), Pt(0, l + 0.08), Pt(w * 0.6, l + 0.06), Pt(w * 1.2, l), Pt(w, -0.12)]
            b.fill(.smooth(edge.map(up), closed: true), .linear([Stop(c, 0), Stop(c.darker(0.28), 1)], from: up(Pt(0, -0.1)), to: up(Pt(0, l))))
        }
        switch o.key {
        case "stripes":
            let navy = RGBA("#26406B"), red = RGBA("#C8402F")
            for y in [-0.62, -0.48, -0.34, -0.2, -0.06] { hoop(y, navy, 0.05) }
            hem(navy); collar(red)
            let (p, k) = on(0.1, -0.74)
            if k > 0 {
                for s in [-1.0, 1] { b.fill(.smooth([p, p + Pt(s * 0.07, 0.2), p + Pt(s * 0.16, 0.15)], closed: true), red) }
                b.fill(.circle(p, 0.055), red.lighter(0.15))
            }
        case "pyjamas":
            seam(RGBA("#F6E2B8", 0.8), 0.03); buttons(RGBA("#FFF3CF"), 0, [-0.55, -0.32, -0.09]); hem(o.top.darker(0.3)); collar(RGBA("#F6E2B8"))
            let spots: [(Double, Double)] = [(-0.75, -0.5), (0.7, -0.38), (-0.6, -0.12), (0.85, -0.04), (0.62, -0.64), (2.5, -0.5), (3.6, -0.3), (2.8, -0.08)]
            for (i, s) in spots.enumerated() {
                let (p, k) = on(s.0, s.1)
                guard k > 0.25 else { continue }
                if i % 2 == 0 { moon(b, p, 0.065, o.top) } else { LoungeArt.star(b, p, 0.055, RGBA("#FFE39A")) }
            }
        case "raincoat":
            skirt(0.34, o.top); seam(o.top.darker(0.3), 0.03, -0.76, 0.1 + 0.3 * room); buttons(RGBA("#33506B"), 0.12, [-0.56, -0.3, -0.04], 0.04)
            for s in [-1.0, 1] { let (p, k) = on(s * 0.75, -0.05); if k > 0.25 { b.stroke(Outline([.move(p + Pt(-0.08 * k, -0.01)), .line(p + Pt(0.08 * k, 0.01))]), o.top.darker(0.35), 0.045) } }
            b.stroke(.smooth([up(Pt(-w * 0.72, -0.62)), up(Pt(-w * 0.82, -0.36)), up(Pt(-w * 0.8, -0.1))]), RGBA.white.alpha(0.5), 0.045)
            hood(b, on, up, o.top, front)
        case "octohoodie":
            let pink = RGBA("#F0A8D8"), ink = RGBA("#2A1638")
            for i in 0..<7 {
                let a = (Double(i) - 3) * 0.42, sway = 0.05 * sin(t * 2 + Double(i)), long = 0.1 + 0.2 * room, x = w * 0.95 * sin(a)
                let q = [Pt(x, 0.06), Pt(x + sway * 0.4 + 0.05 * sin(a), 0.06 + long * 0.6), Pt(x + sway + 0.13 * sin(a), 0.06 + long)].map(up)
                b.stroke(.smooth(q), i % 2 == 0 ? o.top.lighter(0.08) : o.top.darker(0.14), 0.115)
                b.fill(.circle(q[1], 0.022), pink); b.fill(.circle((q[1] + q[2]) * 0.5, 0.018), pink)
            }
            // A pocket with a face on it.
            let (p, k) = on(0, -0.2)
            if k > 0.1 {
                let n = b.at(p, angle: r.lean)
                n.fill(.smooth([Pt(-0.23 * k, 0.12), Pt(-0.15 * k, -0.1), Pt(0.15 * k, -0.1), Pt(0.23 * k, 0.12)], closed: true), o.top.lighter(0.18))
                for s in [-1.0, 1] { n.fill(.ellipse(Pt(s * 0.08 * k, -0.01), 0.03, 0.045), ink); n.fill(.circle(Pt(s * 0.08 * k - 0.01, -0.025), 0.012), .white) }
                n.stroke(.arc(Pt(0, 0.03), 0.035, 0.2, .pi - 0.2), ink, 0.02)
            }
            hood(b, on, up, o.top, front)
            if front { for s in [-1.0, 1] { let q = on(s * 0.25, -0.72).0; b.stroke(.smooth([q, q + Pt(0.01, 0.12), q + Pt(s * 0.02, 0.2)]), RGBA("#F6E2B8"), 0.03) } }
        case "tuxedo":
            let (p, k) = on(0, -0.3)
            if k > 0 {
                let n = b.at(p, angle: r.lean)
                n.fill(.smooth([Pt(0, -0.48), Pt(0.17 * k, -0.4), Pt(0.29 * k, -0.05), Pt(0.22 * k, 0.32), Pt(0, 0.4), Pt(-0.22 * k, 0.32), Pt(-0.29 * k, -0.05), Pt(-0.17 * k, -0.4)], closed: true), RGBA("#FBF8F0"))
                for y in [-0.16, 0.04, 0.24] { n.fill(.circle(Pt(0, y), 0.026), RGBA("#20242E")) }
                for s in [-1.0, 1] { n.fill(.smooth([Pt(0, -0.42), Pt(s * 0.17 * k, -0.51), Pt(s * 0.18 * k, -0.33)], closed: true), RGBA("#F29A2E")) }
                n.fill(.circle(Pt(0, -0.42), 0.042), RGBA("#C8741A"))
            } else { tails(b.at(r.hip, angle: r.lean), body) }
        case "wetsuit":
            let teal = RGBA("#12A6A0")
            for s in [-1.0, 1] {
                let p = [-0.74, -0.45, -0.15, 0.08].map { on(s * (1.0 + 0.2 * sin($0 * 5)), $0) }
                if p[1].1 > 0.05 { b.stroke(.smooth(p.map(\.0)), teal, 0.09 * max(0.4, min(1, p[1].1 + 0.3))) }
            }
            seam(RGBA("#C9D6DC"), 0.028, -0.8, -0.2); collar(teal)
            if front { b.fill(.circle(on(0, -0.2).0, 0.035), RGBA("#C9D6DC")) }
            b.stroke(.smooth([up(Pt(-w * 0.7, -0.6)), up(Pt(-w * 0.8, -0.36)), up(Pt(-w * 0.76, -0.14))]), RGBA.white.alpha(0.25), 0.05)
        case "captaincoat":
            let gold = RGBA("#F2C45A")
            skirt(0.36, o.top); seam(o.top.darker(0.45), 0.03, -0.74, 0.1 + 0.32 * room)
            // One's missing.
            for s in [-1.0, 1] { buttons(gold, s * 0.42, s > 0 ? [-0.5, -0.06] : [-0.5, -0.28, -0.06], 0.045) }
            hoop(0.03, gold.darker(0.1), 0.035); collar(o.top.darker(0.3))
            for s in [-1.0, 1] { let (p, k) = on(s * 0.5, -0.76); if k > 0, front { b.fill(.polygon([on(0, -0.5).0, p, on(s * 0.15, -0.8).0]), RGBA("#C8402F")) } }
            for i in 0..<2 {
                let p = r.shoulder(i), n = b.at(p, angle: r.lean)
                for j in -2...2 { n.stroke(Outline([.move(Pt(Double(j) * 0.055, -0.06)), .line(Pt(Double(j) * 0.065, 0.04))]), gold.darker(0.2), 0.026) }
                n.fill(.ellipse(Pt(0, -0.08), 0.15, 0.055), gold)
            }
        case "starsuit":
            collar(o.top.lighter(0.2)); hoop(-0.02, RGBA("#7CF5E0", 0.6), 0.025)
            for i in 0..<20 { let (p, k) = on(Double(i) * 2.4, -0.7 + Double(i) * 0.04); if k > 0.1 { spark(b, p, i, t, 0.03) } }
        default:
            for y in [-0.3, -0.17] { hoop(y, ReaderArt.cream.alpha(0.88), 0.055) }
            hem(o.top.darker(0.3)); collar(o.top.darker(0.16))
        }
    }

    private static let sparks = ["#7CF5E0", "#FFD98A", "#FF9FD0", "#9FC4FF"].map { RGBA($0) }
    private static func spark(_ b: Brush, _ p: Pt, _ i: Int, _ t: Double, _ r: Double) {
        let c = sparks[i % 4], k = 0.55 + 0.45 * sin(t * 1.6 + Double(i) * 2.1)
        b.light(p, r * 4.5, c.alpha(0.6 * k)); b.fill(.circle(p, r * (0.7 + 0.3 * k)), c.lighter(0.4))
    }

    private static func moon(_ b: Brush, _ p: Pt, _ r: Double, _ under: RGBA) { b.fill(.circle(p, r), RGBA("#FFE39A")); b.fill(.circle(p + Pt(r * 0.5, -r * 0.25), r * 0.85), under) }

    /// Down, behind your neck. From the back you see all of it.
    private static func hood(_ b: Brush, _ on: (Double, Double) -> (Pt, Double), _ up: (Pt) -> Pt, _ c: RGBA, _ front: Bool) {
        if front {
            for s in [-1.0, 1] { b.stroke(.smooth([up(Pt(s * 0.33, -0.86)), up(Pt(s * 0.2, -0.8)), on(0, -0.7).0]), c.darker(0.16), 0.11) }
        } else {
            let edge: [Pt] = [Pt(-0.34, -0.88), Pt(0.34, -0.88), Pt(0.3, -0.62), Pt(0, -0.42), Pt(-0.3, -0.62)]
            b.fill(.smooth(edge.map(up), closed: true), .linear([Stop(c.darker(0.3), 0), Stop(c.lighter(0.1), 1)], from: up(Pt(0, -0.88)), to: up(Pt(0, -0.42))))
        }
    }

    /// The two ends of a tailcoat.
    static func tails(_ b: Brush, _ body: Double) {
        let x = -0.3 * sin(body), c = RGBA("#1C2029")
        for s in [-1.0, 1] { b.fill(.smooth([Pt(x + s * 0.02, -0.1), Pt(x + s * 0.24, -0.1), Pt(x * 1.3 + s * 0.2, 0.22), Pt(x * 1.4 + s * 0.1, 0.36), Pt(x * 1.2 + s * 0.03, 0.12)], closed: true), c) }
    }

    static func sleeve(_ b: Brush, _ o: Outfit, _ a: Pt, _ e: Pt, _ h: Pt, _ near: Bool, _ t: Double) {
        /// Along the arm, 0 to 1, and which way its edge is.
        func at(_ q: Double) -> (Pt, Pt) { let p = q < 0.5 ? a + (e - a) * (q * 2) : e + (h - e) * (q * 2 - 1), d = (q < 0.5 ? e - a : h - e).unit; return (p, Pt(-d.y, d.x)) }
        func ring(_ q: Double, _ c: RGBA, _ wide: Double) { let (p, n) = at(q), k = 0.12 - 0.03 * q; b.stroke(Outline([.move(p + n * k), .line(p + n * -k)]), near ? c : c.darker(0.3), wide) }
        switch o.key {
        case "stripes": for q in [0.22, 0.4, 0.62, 0.8] { ring(q, RGBA("#26406B"), 0.045) }
        case "wetsuit": ring(0.3, RGBA("#12A6A0"), 0.07)
        case "captaincoat": ring(0.76, RGBA("#F2C45A"), 0.035); ring(0.86, RGBA("#F2C45A"), 0.035)
        case "pyjamas": LoungeArt.star(b, at(0.36).0, 0.045, RGBA("#FFE39A").darker(near ? 0 : 0.3)); moon(b, at(0.7).0, 0.05, o.sleeves.darker(near ? 0.08 : 0.4))
        case "octohoodie": for q in [0.55, 0.7, 0.85] { let (p, n) = at(q); b.fill(.circle(p + n * 0.05, 0.022), RGBA("#F0A8D8").darker(near ? 0 : 0.3)) }
        case "starsuit": for (i, q) in [0.2, 0.45, 0.68, 0.88].enumerated() { let (p, n) = at(q); spark(b, p + n * (i % 2 == 0 ? 0.04 : -0.04), i + (near ? 1 : 0), t, 0.024) }
        default: break
        }
    }

    static func legs(_ b: Brush, _ o: Outfit, _ top: Pt, _ knee: Pt, _ foot: Pt, _ near: Bool, _ t: Double) {
        func at(_ q: Double) -> Pt { q < 1 ? top + (knee - top) * q : knee + (foot - knee) * (q - 1) }
        let dim = near ? 0 : 0.3
        switch o.key {
        case "pyjamas": LoungeArt.star(b, at(1.3), 0.05, RGBA("#FFE39A").darker(dim)); moon(b, at(0.75), 0.05, o.legs.darker(dim))
        case "wetsuit": b.stroke(.smooth([at(0.5), knee, at(1.6)]), RGBA("#12A6A0").darker(dim), 0.05)
        case "captaincoat": b.stroke(.smooth([at(0.6), knee, foot]), RGBA("#E2B04A").darker(dim), 0.03)
        case "starsuit": for (i, q) in [0.4, 0.8, 1.3, 1.65].enumerated() { spark(b, at(q) + Pt(i % 2 == 0 ? 0.05 : -0.05, 0), i + (near ? 0 : 2), t, 0.024) }
        default: break
        }
    }
}
