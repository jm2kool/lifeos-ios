import Foundation

/// You, out of your chair. The same round head and headphones as in the sub's window, with the lamp on.
enum ReaderArt {
    struct Pose: Sendable {
        /// Which way you face: -1 is left, 0 is out of the screen, 1 is right.
        var turn = 0.3
        /// Where in a step you are, 0 to 1, and how much of a step it is.
        var gait = 0.0, pace = 0.0
        var sit = 0.0, read = 0.0
        /// Bent over, both arms in a crate.
        var dig = 0.0
        /// Holding something up over your head.
        var lift = 0.0
        /// Where the eyes go, each way from -1 to 1.
        var look = Pt.zero
        var joy = 0.0
        /// On a ladder with your back to us, `gait` moving hand over hand.
        var climb = 0.0
        /// A hand out to something at shoulder height; bent forward to look into something; dancing.
        var reach = 0.0, peer = 0.0, dance = 0.0
        /// How you're settled in the aquarium, and how far into it you are: 0 is still standing, 1 is comfortable.
        var lounge: Lounge?
        var rest = 0.0
    }

    /// Feet at (0, 0), and up is up: the hair ends at about -2.8.
    static let height = 2.8
    /// Where something held up in both hands is.
    static let overhead = Pt(0, -3.35)

    private static let skin = RGBA("#D99A6C"), hair = RGBA("#2C1911"), wool = RGBA("#EDAA45"), cream = RGBA("#FFF0D2"), denim = RGBA("#2E4259"), boot = RGBA("#7A3F26")

    static func draw(_ b: Brush, _ t: Double, _ p: Pose, _ look: Look = Look()) {
        let way = p.turn < 0 ? -1.0 : 1.0, side = min(1, abs(p.turn))
        let breath = sin(t * 1.7) * 0.012 * (1 - p.pace)
        let step = 2 * .pi * p.gait
        let bob = p.pace * 0.055 * abs(sin(step))
        let hip = Pt(way * (0.02 * p.sit - 0.12 * p.dig), -0.86 - bob + 0.2 * p.sit + 0.2 * p.dig)
        let lean = way * (0.07 * p.pace + 0.62 * p.dig - 0.05 * p.sit) * side
        func up(_ v: Pt) -> Pt { hip + Pt(v.x * cos(lean) - v.y * sin(lean), v.x * sin(lean) + v.y * cos(lean)) }

        // Whichever side is further away goes first.
        for near in [false, true] {
            let s = near ? -way : way
            leg(b, p, hip: hip, s: s, way: way, side: side, near: near)
        }
        arm(b, p, t, s: way, way: way, side: side, near: false, up: up)
        torso(b, breath, p, up, way, side)
        head(b.at(up(Pt(way * side * 0.05, -1.28 - breath * 2)), angle: lean * 0.35 + 0.03 * sin(step) * p.pace + 0.1 * p.read * way * side), t, p)
        if p.read > 0.02 { book(b.at(up(Pt(way * side * 0.4, -0.42 + 0.3 * (1 - p.read))), scale: 0.4 + 0.6 * p.read), t, p) }
        arm(b, p, t, s: -way, way: way, side: side, near: true, up: up)
    }

    /// Two bones of the same length from `a` to `c`, bent towards `bend`.
    private static func joint(_ a: Pt, _ c: Pt, _ bone: Double, _ bend: Double) -> Pt {
        let d = c - a, l = max(0.001, min(bone * 1.98, d.length)), h = max(0, bone * bone - l * l / 4).squareRoot()
        return (a + c) * 0.5 + Pt(-d.y, d.x) * (-bend * h / max(0.001, d.length))
    }

    private static func leg(_ b: Brush, _ p: Pose, hip: Pt, s: Double, way: Double, side: Double, near: Bool) {
        let top = hip + Pt(s * 0.17 * (1 - 0.5 * side), 0.02)
        let k = (p.gait + (near ? 0 : 0.5)).truncatingRemainder(dividingBy: 1)
        // On the ground it goes straight back, then it swings forward through the air.
        let reach = 0.42 * p.pace
        let fore = k < 0.5 ? reach * (1 - 4 * k) : reach * -cos((k - 0.5) * 2 * .pi)
        let high = k < 0.5 ? 0 : sin((k - 0.5) * 2 * .pi) * 0.24 * p.pace
        var foot = Pt(s * 0.19 * (1 - 0.35 * side) + way * fore, -0.12 - high)
        foot.x += way * p.sit * (0.44 * side + (near ? 0.1 : 0))
        let knee = joint(top, foot, 0.42, way * max(p.pace, p.sit) + s * 0.25 * (1 - side))
        b.fill(.ribbon([top, knee, foot], width: { 0.32 - 0.08 * $0 }), (near ? denim : denim.darker(0.28)))
        let tip = k < 0.5 ? 0 : sin((k - 0.5) * 2 * .pi) * 0.5 * p.pace
        let f = b.at(foot, angle: way * tip, flip: way < 0), c = near ? boot : boot.darker(0.3), long = 0.12 + 0.13 * side
        f.fill(.smooth([Pt(-0.13, -0.12), Pt(0.12, -0.12), Pt(long * 0.4 + 0.1, -0.03), Pt(long + 0.1, 0.05), Pt(long + 0.08, 0.12), Pt(long * 0.6 - 0.1, 0.12), Pt(-0.15, 0.11)], closed: true), c)
        f.stroke(.smooth([Pt(-0.13, 0.115), Pt(long * 0.6, 0.12), Pt(long + 0.08, 0.11)]), RGBA("#2A150C"), 0.035)
        f.fill(.box(-0.14, -0.17, 0.28, 0.1, 0.04), cream.darker(near ? 0.08 : 0.35))
    }

    private static func torso(_ b: Brush, _ breath: Double, _ p: Pose, _ up: (Pt) -> Pt, _ way: Double, _ side: Double) {
        let w = 0.44 - 0.07 * side
        let o = Outline.smooth([Pt(-0.16, -0.84 - breath), Pt(-w * 0.84, -0.74 - breath), Pt(-w, -0.36), Pt(-w * 1.02, 0.02), Pt(-w * 0.7, 0.13), Pt(0, 0.15), Pt(w * 0.7, 0.13), Pt(w * 1.02, 0.02), Pt(w, -0.36), Pt(w * 0.84, -0.74 - breath), Pt(0.16, -0.84 - breath)].map(up), closed: true)
        b.fill(o, .radial([Stop(wool.lighter(0.26), 0), Stop(wool, 0.45), Stop(wool.darker(0.42), 1)], center: up(Pt(way * 0.14, -0.62)), radius: 1.05))
        for y in [-0.3, -0.17] { b.stroke(.smooth([up(Pt(-w * 0.97, y - 0.03)), up(Pt(0, y + 0.03)), up(Pt(w * 0.97, y - 0.03))]), cream.alpha(0.88), 0.055) }
        b.stroke(.smooth([up(Pt(-w * 0.88, 0.07)), up(Pt(0, 0.11)), up(Pt(w * 0.88, 0.07))]), wool.darker(0.3), 0.07)
        b.fill(.smooth([up(Pt(-0.24, -0.84)), up(Pt(0, -0.77)), up(Pt(0.24, -0.84)), up(Pt(0.2, -0.93)), up(Pt(-0.2, -0.93))], closed: true), wool.darker(0.16))
    }

    private static func arm(_ b: Brush, _ p: Pose, _ t: Double, s: Double, way: Double, side: Double, near: Bool, up: (Pt) -> Pt) {
        let shoulder = up(Pt(s * 0.35 * (1 - 0.45 * side), -0.66))
        let swing = sin(2 * .pi * p.gait + (near ? 0 : .pi)) * -0.75 * p.pace
        var hand = shoulder + Pt(way * sin(swing) * 0.6 + s * 0.1 * (1 - side * 0.6), cos(swing) * 0.62 - 0.05 * p.pace)
        func go(_ q: Pt, _ k: Double) { hand = hand + (q - hand) * k }
        go(up(Pt(way * side * 0.4 + s * 0.24 * (1 - 0.5 * side), -0.3)), p.read)
        go(up(Pt(way * (0.5 + 0.1 * sin(t * 13 + s)), -0.02 + 0.09 * sin(t * 15 + s * 2))), p.dig)
        go(up(Pt(s * 0.52, -1.95)), p.lift)
        let bent = max(p.pace, p.read, p.dig)
        let elbow = joint(shoulder, hand, 0.34, p.lift > 0.5 ? -s * 0.4 : -way * bent - s * 0.35 * (1 - bent))
        let c = near ? wool : wool.darker(0.3)
        b.fill(.ribbon([shoulder, elbow, hand], width: { 0.27 - 0.06 * $0 }), .linear([Stop(c.lighter(near ? 0.14 : 0), 0), Stop(c.darker(0.2), 1)], from: shoulder, to: hand))
        let out = (hand - elbow).unit
        b.fill(.circle(hand - out * 0.01, 0.115), c.darker(0.3))
        b.fill(.circle(hand + out * 0.06, 0.1), near ? skin : skin.darker(0.24))
    }

    private static func head(_ b: Brush, _ t: Double, _ p: Pose) {
        // A ball with a face on it: everything sits at an angle round it, so it turns properly.
        let turn = p.turn * 0.74 + p.look.x * 0.16
        func on(_ a: Double, _ y: Double) -> (Pt, Double) { (Pt(0.54 * sin(a + turn), y), cos(a + turn)) }
        let ears = [on(-.pi / 2, 0.04), on(.pi / 2, 0.04)]
        for (i, e) in ears.enumerated() where e.1 < -0.05 { band(b, turn, i == 0 ? -1 : 1); cup(b, e.0, 0.3, far: true) }
        b.fill(.smooth([Pt(-0.57, 0.06), Pt(-0.58, -0.26), Pt(-0.32, -0.6), Pt(0.05, -0.68), Pt(0.4, -0.55), Pt(0.6, -0.2), Pt(0.57, 0.1), Pt(0.4, 0.4), Pt(-0.4, 0.4)], closed: true), hair)
        let lit = Pt(sin(turn) * 0.3 + 0.12, -0.12)
        b.fill(.smooth([Pt(sin(turn) * 0.13 - 0.47, -0.05), Pt(sin(turn) * 0.13 - 0.42, 0.27), Pt(sin(turn) * 0.1 - 0.16, 0.48), Pt(sin(turn) * 0.1 + 0.16, 0.48), Pt(sin(turn) * 0.13 + 0.42, 0.27), Pt(sin(turn) * 0.13 + 0.47, -0.05), Pt(sin(turn) * 0.1 + 0.3, -0.42), Pt(sin(turn) * 0.1 - 0.3, -0.42)], closed: true),
               .radial([Stop(skin.lighter(0.26), 0), Stop(skin, 0.55), Stop(skin.darker(0.28), 1)], center: lit, radius: 0.95))
        let blink = (t * 0.23).truncatingRemainder(dividingBy: 1) > 0.965
        let down = p.read * 0.05, open = blink ? 0.1 : 1 - 0.35 * p.read
        for s in [-1.0, 1.0] {
            let (e, near) = on(s * 0.38, 0.08 + down + p.look.y * 0.04)
            guard near > 0.2 else { continue }
            if p.joy > 0.5 {
                b.stroke(.smooth([e + Pt(-0.075 * near, 0.02), e + Pt(0, -0.06), e + Pt(0.075 * near, 0.02)]), hair, 0.05)
            } else {
                b.fill(.ellipse(e, 0.062 * near + 0.012, 0.088 * open), hair.darker(0.4))
                if !blink { b.fill(.circle(e + Pt(-0.012, -0.034), 0.024), .white) }
            }
            let (c, k) = on(s * 0.62, 0.23)
            b.fill(.ellipse(c, 0.1 * max(0.3, k), 0.055), RGBA("#F0634A", 0.3 + 0.2 * p.joy))
        }
        let (m, k) = on(0, 0.27)
        if p.joy > 0.5 {
            b.fill(.smooth([m + Pt(-0.1 * k, -0.02), m + Pt(0, 0), m + Pt(0.1 * k, -0.02), m + Pt(0.05, 0.09), m + Pt(-0.05, 0.09)], closed: true), RGBA("#6B2018"))
        } else {
            b.stroke(.smooth([m + Pt(-0.055 * k, 0), m + Pt(0, 0.025), m + Pt(0.06 * k, -0.005)]), RGBA("#7A3A22"), 0.032)
        }
        // A fringe that never quite does what it's told.
        let f = sin(turn) * 0.16, bounce = 0.02 * sin(4 * .pi * p.gait) * p.pace
        b.fill(.smooth([Pt(-0.57, 0.0), Pt(-0.52, -0.42), Pt(-0.2, -0.67), Pt(0.18, -0.69), Pt(0.51, -0.44), Pt(0.57, 0.0), Pt(0.48 + f * 0.4, -0.16), Pt(0.34 + f, -0.13 + bounce), Pt(0.24 + f, -0.25), Pt(0.08 + f, -0.12 + bounce),
                        Pt(-0.04 + f, -0.26), Pt(-0.2 + f, -0.11 + bounce), Pt(-0.32 + f, -0.24), Pt(-0.46 + f * 0.5, -0.06)], closed: true),
               .linear([Stop(hair.lighter(0.2), 0), Stop(hair, 0.6)], from: Pt(0.2, -0.7), to: Pt(0, -0.1)))
        b.stroke(.smooth([Pt(-0.02, -0.66), Pt(0.07, -0.82 + bounce), Pt(0.2, -0.84 + bounce * 2)]), hair.lighter(0.06), 0.075)
        for (i, e) in ears.enumerated() where e.1 >= -0.05 { band(b, turn, i == 0 ? -1 : 1) }
        for e in ears where e.1 >= -0.05 { cup(b, e.0, max(0.3, e.1), far: false) }
    }

    /// Half of the headband, from one ear to the top. The far half goes on before the head does.
    private static func band(_ b: Brush, _ turn: Double, _ s: Double) {
        let o = Outline.smooth((0...6).map { i in
            let a = Double(i) / 6 * .pi / 2
            return Pt(s * 0.6 * cos(a) * cos(turn), 0.02 - 0.73 * sin(a))
        })
        b.stroke(o, cream.darker(0.35), 0.125)
        b.stroke(o, cream, 0.075)
    }

    private static func cup(_ b: Brush, _ c: Pt, _ face: Double, far: Bool) {
        let red = RGBA("#D9573F").darker(far ? 0.35 : 0)
        b.fill(.ellipse(c, 0.09 + 0.11 * face, 0.22), RGBA("#3A2019"))
        b.fill(.ellipse(c, 0.06 + 0.1 * face, 0.185), .linear([Stop(red.lighter(0.3), 0), Stop(red.darker(0.25), 1)], from: c + Pt(0, -0.19), to: c + Pt(0, 0.19)))
        b.fill(.ellipse(c, 0.02 + 0.055 * face, 0.09), cream.darker(far ? 0.4 : 0.1))
    }

    private static func book(_ b: Brush, _ t: Double, _ p: Pose) {
        // One page every so often.
        let q = (t / 7).truncatingRemainder(dividingBy: 1), flip = q > 0.9 ? (q - 0.9) * 10 : 0
        for s in [-1.0, 1.0] {
            b.fill(.polygon([Pt(0, 0.05), Pt(s * 0.36, -0.03), Pt(s * 0.36, 0.33), Pt(0, 0.4)]), RGBA("#9C3F35").darker(s < 0 ? 0.2 : 0))
            b.fill(.polygon([Pt(0, 0.02), Pt(s * 0.32, -0.06), Pt(s * 0.32, -0.02), Pt(0, 0.06)]), s < 0 ? cream : cream.darker(0.1))
        }
        if flip > 0 { b.fill(.polygon([Pt(0, 0.03), Pt(cos(.pi * flip) * 0.3, -0.05 - sin(.pi * flip) * 0.22), Pt(cos(.pi * flip) * 0.3, -0.01 - sin(.pi * flip) * 0.22), Pt(0, 0.07)]), .white) }
    }
}
