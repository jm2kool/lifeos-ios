import Foundation

/// The little bathysphere: dark steel, one warm window, and you inside, reading.
enum SubArt {
    struct Pose: Sendable {
        /// How brightly the lamp burns, 0 to 1.
        var lamp = 1.0
        /// How hard the propellers are working, 0 to 1.
        var thrust = 0.0
        /// 0 is a closed book, 1 is reading.
        var reading = 1.0
        var cone = 1.0
        /// Where the lamp points: 0 is straight down, going clockwise. `focus` draws the beam in, 0 to 1.
        var aim = 0.0
        var focus = 0.0
        /// Small, for the launch icon and thumbnails: no fine lines.
        var simple = false
    }

    /// Drawn around (0, 0) with a hull of radius 1. The line ties on at `ring`.
    static let ring = Pt(0, -1.34)

    static func draw(_ b: Brush, _ t: Double, _ pose: Pose = Pose(), _ look: Look = Look()) {
        let lamp = SubDecor.lamp(look, t), paint = look[.paint]
        let flicker = 0.97 + 0.03 * sin(t * 7.3) * sin(t * 2.1)
        let glow = pose.lamp * flicker

        if pose.cone > 0 { cone(b.at(Pt(0, 1.06), angle: pose.aim), t, glow * pose.cone, pose.focus, look) }
        b.light(.zero, 2.9, lamp.alpha(0.34 * glow))

        for side in [-1.0, 1.0] { propeller(b.at(Pt(side * 1.06, 0.12)), side: side, t: t, thrust: pose.thrust, simple: pose.simple, SubDecor.pod(paint)) }

        // skids
        if !pose.simple {
            for side in [-1.0, 1.0] {
                b.stroke(.smooth([Pt(side * 0.42, 0.86), Pt(side * 0.5, 1.08), Pt(side * 0.56, 1.16)]), RGBA("#2A3340"), 0.07)
                b.stroke(.smooth([Pt(side * 0.3, 1.18), Pt(side * 0.56, 1.17), Pt(side * 0.78, 1.12)]), RGBA("#39465A"), 0.08)
            }
        }

        if let k = look[.topper] { SubDecor.topper(b, k, t, behind: true) }
        // hatch and ring
        b.stroke(.circle(Pt(0, -1.3), 0.1), RGBA("#7F93AB"), 0.05)
        b.fill(.box(-0.3, -1.2, 0.6, 0.36, 0.1), .linear([Stop(SubDecor.pod(paint) ?? RGBA("#55657A"), 0), Stop(SubDecor.pod(paint)?.darker(0.68) ?? RGBA("#1B222D"), 1)], from: Pt(-0.3, -1.2), to: Pt(0.3, -0.9)))
        b.stroke(.smooth([Pt(-0.22, -1.17), Pt(0.2, -1.17)]), RGBA("#A9BED6", 0.6), 0.025)

        // hull
        if let k = paint {
            SubDecor.hull(b, k, t)
        } else {
            b.fill(.circle(.zero, 1), .radial([Stop(RGBA("#4C5B70"), 0), Stop(RGBA("#2B3544"), 0.36), Stop(RGBA("#131922"), 0.72), Stop(RGBA("#07090D"), 1)],
                                              center: Pt(-0.36, -0.46), radius: 1.62))
        }
        if !pose.simple {
            for k in [0.34, 0.74] {
                b.stroke(.smooth([Pt(-k * 0.5, -0.94 + k * 0.08), Pt(-k * 1.08, -0.4), Pt(-k * 1.08, 0.4), Pt(-k * 0.5, 0.94 - k * 0.08)]), RGBA.black.alpha(0.32), 0.024)
                b.stroke(.smooth([Pt(k * 0.5, -0.94 + k * 0.08), Pt(k * 1.08, -0.4), Pt(k * 1.08, 0.4), Pt(k * 0.5, 0.94 - k * 0.08)]), RGBA.black.alpha(0.32), 0.024)
            }
        }
        // cold light from above, warm light from your own lamp below
        b.stroke(.arc(.zero, 0.975, .pi * 1.08, .pi * 1.72), .linear([Stop(RGBA("#CFE4FA", 0), 0), Stop(RGBA("#CFE4FA", 0.85), 0.45), Stop(RGBA("#CFE4FA", 0), 1)],
                                                                  from: Pt(-0.95, -0.2), to: Pt(0.6, -0.75)), 0.045)
        b.stroke(.arc(.zero, 0.97, .pi * 0.2, .pi * 0.8), .linear([Stop(lamp.alpha(0), 0), Stop(lamp.alpha(0.75 * glow), 0.5), Stop(lamp.alpha(0), 1)],
                                                                from: Pt(0.8, 0.6), to: Pt(-0.8, 0.6)), 0.05)
        if let k = look[.trim] { SubDecor.trim(b, k, t) }
        if let k = look[.topper] { SubDecor.topper(b, k, t, behind: false) }
        // headlamp
        b.fill(.box(-0.2, 0.9, 0.4, 0.17, 0.07), RGBA("#39465A"))
        b.fill(.ellipse(Pt(0, 1.06), 0.17, 0.045), lamp.lighter(0.5).alpha(0.35 + 0.65 * glow))
        b.light(Pt(0, 1.06), 0.5, lamp.alpha(0.8 * glow))

        window(b, t, glow, pose, look, lamp)
    }

    private static func cone(_ b: Brush, _ t: Double, _ k: Double, _ focus: Double, _ look: Look) {
        let sway = sin(t * 0.6) * 0.12 * (1 - focus), k = k * (1 + 0.9 * focus)
        if look[.lamp] == "rainbowlamp" { return SubDecor.rainbow(b, top: 0.15, foot: 2.3 * (1 - 0.32 * focus), long: 6.14 + focus, sway * 3, 0.55 * k, t) }
        let c = SubDecor.lamp(look, t)
        for i in 0..<9 {
            let q = Double(i) / 8
            let w = (0.45 + 2.3 * q) * (1 - 0.32 * focus)
            let from = Pt(0, -0.01), to = Pt(sway * 3, 5.94 + focus)
            let shade = [Stop(c.alpha(0.055 * k), 0), Stop(c.alpha(0.024 * k), 0.4), Stop(c.alpha(0), 1)]
            b.fill(.polygon([Pt(-0.15, 0), Pt(0.15, 0), Pt(w + sway * 3, 6.14 + focus), Pt(-w + sway * 3, 6.14 + focus)]), .linear(shade, from: from, to: to), glow: true)
        }
    }

    private static func propeller(_ b: Brush, side: Double, t: Double, thrust: Double, simple: Bool, _ tint: RGBA?) {
        b.fill(.box(min(0, side * 0.24) - 0.02, -0.15, 0.28, 0.3, 0.1), .linear([Stop(tint?.darker(0.12) ?? RGBA("#4A596D"), 0), Stop(tint?.darker(0.76) ?? RGBA("#141A23"), 1)], from: Pt(0, -0.15), to: Pt(0, 0.15)))
        guard !simple else { return }
        let c = Pt(side * 0.31, 0)
        let spin = t * (1.4 + thrust * 24)
        for i in 0..<3 {
            let k = sin(spin + Double(i) * 2 * .pi / 3)
            b.fill(.ellipse(c + Pt(0, k * 0.17), 0.04, 0.17 * abs(k) + 0.02), RGBA("#8FA5BF", 0.75 - thrust * 0.35))
        }
        if thrust > 0.05 { b.fill(.ellipse(c, 0.055, 0.36), RGBA("#B9CEE6", 0.16 * thrust), glow: true) }
        b.fill(.circle(c, 0.05), RGBA("#C7D6E6"))
    }

    private static func window(_ b: Brush, _ t: Double, _ glow: Double, _ pose: Pose, _ look: Look, _ lamp: RGBA) {
        let w = Pt(0, -0.02), r = 0.5
        let warm = 0.28 + 0.72 * glow
        b.fill(.circle(w, r + 0.13), .linear([Stop(RGBA("#8295AC"), 0), Stop(RGBA("#2B3543"), 0.5), Stop(RGBA("#11161E"), 1)], from: Pt(-0.5, -0.55), to: Pt(0.5, 0.55)))
        b.fill(.circle(w, r + 0.03), RGBA("#0B0704"))
        // Another colour of lamp only tints it: inside it's always a warm room.
        let own = look[.lamp] == nil ? 0 : look[.lamp] == "rainbowlamp" ? 0.16 : 0.42
        func room(_ hex: String, _ dark: Double) -> RGBA { RGBA(hex).mix(lamp.darker(dark), own).darker(1 - warm) }
        b.fill(.circle(w, r), .radial([Stop(room("#FFF0C9", 0), 0), Stop(room("#FFCB73", 0.08), 0.38), Stop(room("#E58A35", 0.35), 0.8), Stop(room("#8E4413", 0.65), 1)],
                                      center: Pt(0.14, -0.2), radius: 0.74))
        if !pose.simple {
            for i in 0..<8 {
                let p = w + .polar(Double(i) * .pi / 4 + .pi / 8, r + 0.08)
                b.fill(.circle(p, 0.022), RGBA("#C3D2E2", 0.7))
            }
        }
        reader(b, w, r, t, pose, look)
        b.stroke(.arc(w, r * 0.84, .pi * 1.08, .pi * 1.42), RGBA.white.alpha(0.6), 0.045)
        b.stroke(.arc(w, r * 0.84, .pi * 1.48, .pi * 1.55), RGBA.white.alpha(0.5), 0.045)
        b.light(w, 1.25, lamp.alpha(0.28 * glow))
    }

    /// You, seen through the window: shoulders, a head that nods along, and a book.
    private static func reader(_ b: Brush, _ w: Pt, _ r: Double, _ t: Double, _ pose: Pose, _ look: Look) {
        let ink = RGBA("#2A1206", 0.94)
        let nod = sin(t * 0.9) * 0.012 * pose.reading
        var body: [Pt] = stride(from: 0.10, through: 0.90, by: 0.1).map { w + .polar(.pi * $0, r * 0.985) }
        body += [w + Pt(-0.27, 0.18), w + Pt(-0.12, 0.11), w + Pt(0, 0.095), w + Pt(0.12, 0.11), w + Pt(0.27, 0.18)]
        b.fill(.smooth(body, closed: true), ink)
        b.fill(.ellipse(w + Pt(0, -0.05 + nod), 0.135, 0.15), ink)
        // headphones on
        let head = w + Pt(0, -0.05 + nod)
        b.stroke(.arc(head, 0.175, .pi * 1.06, .pi * 1.94), ink, 0.035)
        for side in [-1.0, 1.0] { b.fill(.ellipse(head + Pt(side * 0.165, 0.02), 0.045, 0.07), ink) }
        SubDecor.dressed(b.at(head), ink, look, t)
        guard pose.reading > 0.02 else { return }
        let y = 0.3 + (1 - pose.reading) * 0.25
        let page = sin(t * 0.35) > 0.985 ? 0.05 : 0
        for side in [-1.0, 1.0] {
            b.fill(.polygon([w + Pt(0, y + 0.02), w + Pt(side * 0.21, y - 0.05 - page), w + Pt(side * 0.21, y + 0.09), w + Pt(0, y + 0.15)]),
                   side < 0 ? RGBA("#FFF3D6") : RGBA("#F1DDB4"))
        }
    }
}
