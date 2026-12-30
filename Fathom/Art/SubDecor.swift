import Foundation

/// Paint, flags and garlands for the outside of the sub. The same measurements as `SubArt`: a hull of radius 1 round (0, 0).
enum SubDecor {
    /// One on its own for the shop, about radius 1.
    static func icon(_ b: Brush, _ key: String, _ t: Double) {
        let pose = SubArt.Pose(lamp: 0.9, cone: 0)
        switch Ware.named(key)?.slot {
        case .paint: SubArt.draw(b.at(Pt(0, 0.06), scale: 0.7), t, pose, Look([key]))
        case .trim: SubArt.draw(b.at(Pt(0, 0.04), scale: 0.78), t, pose, Look([key]))
        case .topper:
            // Just the thing itself, moved from where it sits on the hull.
            let (mid, size): (Pt, Double) = switch key {
            case "flagtop": (Pt(-0.55, -1.57), 0.52)
            case "periscope": (Pt(0.36, -1.52), 0.52)
            case "duck": (Pt(0.68, -1.12), 0.42)
            case "palm": (Pt(-0.86, -1.28), 0.6)
            case let k where seaMiddles[k] != nil: seaMiddles[k] ?? (.zero, 1)
            default: (Pt(0.7, -1.3), 0.66)
            }
            let n = b.at(mid * (-0.92 / size), scale: 0.92 / size)
            topper(n, key, t, behind: true)
            topper(n, key, t, behind: false)
        case .lamp: lampIcon(b, Look([key]), t)
        default: break
        }
    }

    private static func lampIcon(_ b: Brush, _ look: Look, _ t: Double) {
        let c = lamp(look, t)
        if look[.lamp] == "rainbowlamp" {
            rainbow(b.at(Pt(0, -0.3)), top: 0.26, foot: 0.9, long: 1.25, 0, 0.62, t)
        } else {
            for i in 0..<6 {
                let w = 0.28 + 0.124 * Double(i)
                b.fill(.polygon([Pt(-0.26, -0.3), Pt(0.26, -0.3), Pt(w, 0.95), Pt(-w, 0.95)]), .linear([Stop(c.alpha(0.17), 0), Stop(c.alpha(0.08), 0.6), Stop(c.alpha(0), 1)], from: Pt(0, -0.3), to: Pt(0, 0.95)), glow: true)
            }
        }
        b.stroke(.arc(Pt(0, -0.8), 0.16, .pi, 2 * .pi), RGBA("#7F93AB"), 0.07)
        b.fill(.smooth([Pt(-0.4, -0.3), Pt(-0.34, -0.62), Pt(-0.16, -0.8), Pt(0.16, -0.8), Pt(0.34, -0.62), Pt(0.4, -0.3)], closed: true), .linear([Stop(RGBA("#8FA5BF"), 0), Stop(RGBA("#4A596D"), 0.45), Stop(RGBA("#1B222D"), 1)], from: Pt(-0.4, -0.8), to: Pt(0.4, -0.3)))
        b.fill(.ellipse(Pt(0, -0.3), 0.4, 0.1), RGBA("#39465A"))
        b.fill(.ellipse(Pt(0, -0.29), 0.32, 0.07), c.lighter(0.55))
        b.light(Pt(0, -0.28), 0.7, c.alpha(0.8))
    }

    // MARK: The lamp

    private static let wheel = ["#FF6F86", "#FFAE52", "#F2E765", "#6FE594", "#5FD0F0", "#7F94FF", "#CB82FF"].map { RGBA($0) }
    private static func hue(_ k: Double) -> RGBA {
        let x = (k - k.rounded(.down)) * Double(wheel.count), i = Int(x) % wheel.count
        return wheel[i].mix(wheel[(i + 1) % wheel.count], x - x.rounded(.down))
    }

    /// What colour the lamp burns.
    static func lamp(_ look: Look, _ t: Double) -> RGBA {
        switch look[.lamp] {
        case "roselamp": RGBA("#FF94B4")
        case "aqualamp": RGBA("#74E8EE")
        case "violetlamp": RGBA("#BC98FF")
        case "abysslamp": RGBA("#7DFFB4").mix(RGBA("#5FE8FF"), 0.5 + 0.5 * sin(t * 0.6))
        case "rainbowlamp": hue(t * 0.05)
        default: .lamp
        }
    }

    /// A beam that's come apart into its colours, side by side so that they don't add up to white again. From (0, 0) down.
    static func rainbow(_ b: Brush, top: Double, foot: Double, long: Double, _ sway: Double, _ k: Double, _ t: Double) {
        let n = 14
        for i in 0..<n {
            let u = Double(i) / Double(n) * 2 - 1, v = Double(i + 1) / Double(n) * 2 - 1, m = (u + v) / 2
            let ink = band((m + 1) / 2 + 0.04 * sin(t * 0.7)), a = k * (1 - 0.75 * m * m)
            b.fill(.polygon([Pt(u * top, 0), Pt(v * top, 0), Pt(v * foot + sway, long), Pt(u * foot + sway, long)]), .linear([Stop(ink.alpha(a), 0), Stop(ink.alpha(a * 0.42), 0.4), Stop(ink.alpha(0), 1)], from: .zero, to: Pt(sway, long)), glow: true)
        }
    }

    /// Red on one side through to violet on the other, and no way round.
    private static func band(_ k: Double) -> RGBA {
        let x = max(0, min(0.999, k)) * Double(wheel.count - 1), i = Int(x)
        return wheel[i].mix(wheel[i + 1], x - Double(i))
    }

    // MARK: Paint

    /// The propeller housings and the hatch take a little of the hull's colour.
    static func pod(_ paint: String?) -> RGBA? {
        switch paint {
        case "sunny": RGBA("#D9982B")
        case "coralpaint": RGBA("#D66A66")
        case "mint": RGBA("#5DA693")
        case "koi": RGBA("#E07A3C")
        case "starry": RGBA("#4A4C8C")
        case "goldhull": RGBA("#E9B548")
        default: nil
        }
    }

    static func hull(_ b: Brush, _ key: String, _ t: Double) {
        let base = switch key { case "sunny": RGBA("#FFC928"); case "coralpaint": RGBA("#F0807A"); case "mint": RGBA("#7CC8B2"); case "koi": RGBA("#F3EBDD"); case "starry": RGBA("#2C2F78"); default: RGBA("#E8AE3A") }
        b.fill(.circle(.zero, 1), base)
        switch key {
        case "koi":
            let orange = RGBA("#EC6B2D")
            b.fill(CabinRooms.all([
                .smooth([Pt(-0.95, -0.2), Pt(-0.78, -0.6), Pt(-0.42, -0.88), Pt(-0.16, -0.78), Pt(-0.28, -0.6), Pt(-0.6, -0.46), Pt(-0.66, -0.12), Pt(-0.84, 0)], closed: true),
                .smooth([Pt(0.52, -0.66), Pt(0.78, -0.5), Pt(0.93, -0.14), Pt(0.9, 0.2), Pt(0.74, 0.14), Pt(0.72, -0.16), Pt(0.54, -0.4)], closed: true),
                .smooth([Pt(-0.6, 0.5), Pt(-0.26, 0.68), Pt(0.12, 0.72), Pt(0.1, 0.92), Pt(-0.24, 0.95), Pt(-0.62, 0.74)], closed: true),
                .smooth([Pt(0.5, 0.62), Pt(0.66, 0.5), Pt(0.76, 0.56), Pt(0.6, 0.72)], closed: true)]), orange)
            b.fill(CabinRooms.all([.ellipse(Pt(0.3, -0.84), 0.12, 0.07), .ellipse(Pt(-0.84, 0.28), 0.06, 0.11), .ellipse(Pt(0.36, 0.84), 0.09, 0.05)]), RGBA("#2B2530"))
        case "starry":
            b.fill(.circle(.zero, 1), .linear([Stop(RGBA("#171A4A"), 0), Stop(RGBA("#3A3C94"), 0.55), Stop(RGBA("#8A5BB0"), 1)], from: Pt(0, -1), to: Pt(0, 1)))
            var s = Seed(12), small: [Outline] = [], big: [Outline] = []
            for i in 0..<34 {
                let p = Pt.polar(s.range(0...6.28), s.range(0.68...0.95)), r = s.range(0.009...0.02)
                if i % 6 == 0 { big.append(star(p, r * 3.4, 0.24)) } else { small.append(.circle(p, r)) }
            }
            b.fill(CabinRooms.all(small), RGBA("#F6F2FF", 0.9))
            b.fill(CabinRooms.all(big), RGBA("#FFE9A8", 0.75 + 0.25 * sin(t * 1.4)))
            // A crescent moon, up on the right.
            b.fill(.smooth([Pt(0.6, -0.74), Pt(0.7, -0.6), Pt(0.66, -0.45), Pt(0.53, -0.4), Pt(0.6, -0.5), Pt(0.61, -0.63)], closed: true), RGBA("#FFEFB8"))
        case "sunny", "mint", "coralpaint":
            // One lighter band round the middle, seen either side of the window.
            let c = key == "sunny" ? RGBA("#FFF3D0") : base.lighter(0.62)
            for s in [-1.0, 1] { b.fill(.smooth([Pt(s * 0.6, 0.2), Pt(s * 0.8, 0.17), Pt(s * 0.97, 0.12), Pt(s * 0.94, 0.3), Pt(s * 0.78, 0.36), Pt(s * 0.56, 0.4)], closed: true), c) }
        default:
            b.fill(.circle(.zero, 1), .linear([Stop(RGBA("#FFF6CF"), 0), Stop(RGBA("#E9AE36"), 0.2), Stop(RGBA("#8A4F10"), 0.4), Stop(RGBA("#D9962A"), 0.5), Stop(RGBA("#FFF3BE"), 0.62), Stop(RGBA("#C27E20"), 0.72), Stop(RGBA("#6A3B0C"), 1)], from: Pt(-0.7, -0.8), to: Pt(0.7, 0.85)))
        }
        // The same shape as bare steel: lit from up on the left, and lost in the dark at the far edge. Gold shines through more of it.
        let dark = key == "goldhull" ? 0.55 : 1.0
        b.fill(.circle(.zero, 1), .radial([Stop(RGBA.white.alpha(0.26), 0), Stop(RGBA.white.alpha(0), 0.3), Stop(RGBA("#050A18", 0.42 * dark), 0.66), Stop(RGBA("#04060C", 0.9), 1)], center: Pt(-0.36, -0.46), radius: 1.62))
        if key == "goldhull" {
            for (i, p) in [Pt(-0.62, -0.58), Pt(0.76, 0.3), Pt(0.42, -0.82)].enumerated() { ThingArt.glint(b, p, 0.2, ThingArt.wink(t, 4.5, Double(i) * 0.37 + 0.1)) }
        }
    }

    static func star(_ c: Pt, _ r: Double, _ waist: Double = 0.4, points: Int = 4, turn: Double = 0) -> Outline {
        let each = Double.pi / Double(points), from = turn - .pi / 2
        return .polygon((0..<points * 2).map { i -> Pt in c + Pt.polar(from + Double(i) * each, i % 2 == 0 ? r : r * waist) })
    }

    // MARK: Who's in the window

    /// The hat and glasses on the head in the window, all in the same ink. The head is round (0, 0), 0.135 by 0.15.
    static func dressed(_ b: Brush, _ ink: RGBA, _ look: Look, _ t: Double) {
        switch look[.hat] {
        case "beanie":
            b.fill(.smooth([Pt(-0.16, -0.06), Pt(-0.14, -0.17), Pt(0, -0.23), Pt(0.14, -0.17), Pt(0.16, -0.06)], closed: true), ink); b.fill(.circle(Pt(0, -0.24), 0.042), ink)
        case "partyhat": b.fill(.polygon([Pt(-0.1, -0.12), Pt(0.02, -0.38), Pt(0.12, -0.12)]), ink); b.fill(.circle(Pt(0.02, -0.38), 0.032), ink)
        case "buckethat": b.fill(.polygon([Pt(-0.23, -0.05), Pt(-0.12, -0.13), Pt(-0.1, -0.24), Pt(0.1, -0.24), Pt(0.12, -0.13), Pt(0.23, -0.05)]), ink)
        case "tophat": b.fill(.box(-0.1, -0.37, 0.2, 0.26, 0.015), ink); b.fill(.ellipse(Pt(0, -0.12), 0.2, 0.027), ink)
        case "jellyhat":
            b.fill(.smooth([Pt(-0.19, -0.11), Pt(-0.15, -0.25), Pt(0, -0.31), Pt(0.15, -0.25), Pt(0.19, -0.11), Pt(0.09, -0.14), Pt(0, -0.11), Pt(-0.09, -0.14)], closed: true), ink)
            for s in [-1.0, 1] { b.stroke(.smooth([Pt(s * 0.17, -0.12), Pt(s * 0.2 + 0.01 * sin(t * 1.6), -0.02), Pt(s * 0.18 + 0.02 * sin(t * 1.6 + 1), 0.09)]), ink, 0.022) }
        case "souwester": b.fill(.smooth([Pt(-0.27, 0.0), Pt(-0.15, -0.13), Pt(-0.1, -0.23), Pt(0.08, -0.24), Pt(0.14, -0.13), Pt(0.21, -0.07), Pt(0, -0.08)], closed: true), ink)
        case "kelpwreath":
            for i in 0..<7 { let a = .pi * (1.05 + 0.15 * Double(i)), p = Pt.polar(a, 0.15); b.at(p, angle: a + 0.5).fill(.ellipse(Pt(0.03, 0), 0.055, 0.02), ink) }
        case "tricorn": b.fill(.smooth([Pt(-0.27, -0.15), Pt(-0.13, -0.15), Pt(0, -0.3), Pt(0.13, -0.15), Pt(0.27, -0.15), Pt(0.15, -0.08), Pt(0, -0.06), Pt(-0.15, -0.08)], closed: true), ink)
        case "divehelm":
            b.stroke(.circle(Pt(0, -0.01), 0.21), ink, 0.045); b.fill(.box(-0.17, 0.15, 0.34, 0.06, 0.02), ink); b.fill(.box(-0.035, -0.28, 0.07, 0.07, 0.02), ink)
        default: if let k = look[.hat] { seaDressed(b, ink, k, t) }
        }
        // Ink on ink wouldn't show, so what's on the face catches the light.
        let shine = RGBA("#FFDFA0", 0.75)
        switch look[.face] {
        case "roundglasses": b.stroke(CabinRooms.all([.circle(Pt(-0.055, 0.01), 0.042), .circle(Pt(0.055, 0.01), 0.042)]), shine, 0.014)
        case "shades": b.fill(CabinRooms.all([.box(-0.108, -0.02, 0.095, 0.055, 0.02), .box(0.013, -0.02, 0.095, 0.055, 0.02)]), shine)
        case "moustache": b.fill(.smooth([Pt(0, 0.05), Pt(0.06, 0.045), Pt(0.12, 0.075), Pt(0.06, 0.09), Pt(0, 0.07), Pt(-0.06, 0.09), Pt(-0.12, 0.075), Pt(-0.06, 0.045)], closed: true), shine)
        case "snorkel": b.stroke(.box(-0.095, -0.03, 0.19, 0.075, 0.03), shine, 0.016); b.stroke(.smooth([Pt(0.12, 0.09), Pt(0.2, 0.06), Pt(0.22, -0.08), Pt(0.21, -0.27)]), ink, 0.032)
        case "eyepatch": b.stroke(CabinRooms.lines([(Pt(-0.12, -0.05), Pt(0.12, 0.02))]), shine, 0.012); b.fill(.circle(Pt(0.05, 0.01), 0.036), shine)
        case "monocle": b.stroke(.circle(Pt(0.055, 0.01), 0.046), shine, 0.015); b.stroke(.smooth([Pt(0.09, 0.04), Pt(0.12, 0.12), Pt(0.1, 0.2)]), shine, 0.009)
        default: break
        }
    }
}
