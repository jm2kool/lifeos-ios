import Foundation

/// Getting comfortable in the aquarium: how you get down there, and how you are once you're there.
extension ReaderArt {
    /// Part way down, `q` from 0 to 1, from however you were standing. Each has its own few stops, and the last one is alive.
    static func down(_ l: Lounge, from s: Rig, _ t: Double, _ q: Double) -> Rig {
        let end = lies(l, t)
        let stops: [(at: Double, rig: Rig)] = switch l {
        case .tea: [(0, s), (1, end)]
        case .crossed, .knees, .slump, .ring: [(0, s), (0.42, squat(s, end)), (1, end)]
        case .back, .nap: [(0, s), (0.3, squat(s, end)), (0.6, sat(end)), (1, end)]
        case .tummy: [(0, s), (0.3, squat(s, end)), (0.62, kneel(end)), (1, end)]
        case .handstand: [(0, s), (0.36, plant(end)), (0.68, kick(end)), (1, end)]
        }
        guard let i = stops.firstIndex(where: { q <= $0.at }), i > 0 else { return q <= 0 ? s : end }
        let a = stops[i - 1], z = stops[i], k = (q - a.at) / (z.at - a.at)
        // Mostly eased, but never quite standing still between one stop and the next.
        return a.rig.mix(z.rig, 0.7 * k * k * (3 - 2 * k) + 0.3 * k)
    }

    // MARK: On the way

    private static func squat(_ s: Rig, _ e: Rig) -> Rig {
        var r = s
        r.turn = e.turn; r.look = .zero
        let w = r.way, side = r.side
        r.hip = Pt(-w * 0.12, -0.5); r.lean = w * 0.3; r.head = w * 0.06
        for i in 0..<2 {
            let o = i == 0 ? w : -w
            r.feet[i] = Pt(o * 0.2, -0.12); r.toes[i] = 0
            r.knees[i] = Pt(w * 0.28 * side + o * 0.34 * (1 - 0.6 * side), -0.5)
            r.hands[i] = Pt(w * 0.45 + o * 0.16, -0.72)
            r.elbows[i] = joint(r.shoulder(i), r.hands[i], 0.34, -w * 0.6)
        }
        return r
    }

    /// Down on the floor, leaning back on your hands.
    private static func sat(_ e: Rig) -> Rig {
        var r = e
        r.hip = Pt(e.hip.x * 0.6, -0.28); r.lean = -0.5; r.head = -0.2; r.nod = .zero; r.sleep = e.sleep * 0.4; r.armsUnder = 0
        r.knees = [Pt(0.62, -0.5), Pt(0.55, -0.46)]; r.feet = [Pt(0.98, -0.12), Pt(0.88, -0.12)]; r.toes = [0, 0]
        r.hands = [Pt(-0.5, -0.12), Pt(-0.62, -0.1)]
        for i in 0..<2 { r.elbows[i] = joint(r.shoulder(i), r.hands[i], 0.34, 0.5) }
        return r
    }

    /// On your hands and knees.
    private static func kneel(_ e: Rig) -> Rig {
        var r = e
        r.hip = Pt(-0.4, -0.55); r.lean = 1.1; r.head = 0.15; r.nod = Pt(0, -0.05)
        r.knees = [Pt(-0.36, -0.15), Pt(-0.42, -0.14)]; r.feet = [Pt(-0.8, -0.14), Pt(-0.86, -0.13)]; r.toes = [1.3, 1.3]
        r.hands = [Pt(0.62, -0.1), Pt(0.44, -0.08)]
        for i in 0..<2 { r.elbows[i] = joint(r.shoulder(i), r.hands[i], 0.34, -0.5) }
        return r
    }

    /// Hands on the floor.
    private static func plant(_ e: Rig) -> Rig {
        var r = e
        r.hip = Pt(-0.35, -0.92); r.lean = 1.75; r.head = 1.9; r.nod = Pt(-0.12, -0.12)
        r.feet = [Pt(-0.42, -0.12), Pt(-0.66, -0.12)]; r.toes = [0, 0]
        r.knees = [Pt(-0.3, -0.52), Pt(-0.52, -0.52)]
        r.hands = [Pt(0.5, -0.1), Pt(0.2, -0.1)]
        r.elbows = [Pt(0.42, -0.45), Pt(0.14, -0.45)]
        return r
    }

    /// One leg up, and the other on its way.
    private static func kick(_ e: Rig) -> Rig {
        var r = e
        r.hip = Pt(-0.16, -1.42); r.lean = 2.6; r.head = 2.75; r.nod = Pt(-0.05, -0.5)
        r.feet = [Pt(-0.62, -2.1), Pt(-0.96, -1.42)]; r.toes = [2.4, 1.6]
        r.knees = [Pt(-0.36, -1.78), Pt(-0.56, -1.44)]
        return r
    }

    // MARK: There

    /// Settled, and breathing. Fish go by, so your eyes don't keep still for long.
    static func lies(_ l: Lounge, _ t: Double) -> Rig {
        var r = Rig()
        let breath = sin(t * 1.5), glance = max(-1, min(1, sin(t * 0.43) + 0.5 * sin(t * 0.21 + 1)))
        r.look = Pt(glance, -0.5 + 0.3 * sin(t * 0.31))
        switch l {
        case .crossed:
            r.turn = 0.34 + 0.3 * glance
            r.hip = Pt(0, -0.27 - 0.008 * breath); r.lean = 0.04 * sin(t * 0.6); r.head = 0.09 * glance; r.legsOver = 1
            for (i, s) in [1.0, -1].enumerated() {
                r.knees[i] = Pt(s * 0.66, -0.2); r.feet[i] = Pt(s * -0.2, -0.1 + s * 0.015); r.toes[i] = s * 0.12
                r.hands[i] = Pt(s * 0.53, -0.4); r.elbows[i] = Pt(s * 0.56, -0.7 - 0.012 * breath)
            }
        case .back:
            // Hands behind your head, one foot up on the other knee.
            r.turn = 0.86
            r.hip = Pt(0.5, -0.27); r.lean = -1.46; r.head = -1.12 + 0.07 * glance; r.nod = Pt(0.02, -0.22 - 0.01 * breath)
            r.look = Pt(0.4 * glance, 0); r.armsUnder = 1; r.joy = 0.2
            let foot = 0.1 * sin(t * 2.3)
            r.knees = [Pt(0.92, -0.72), Pt(0.9, -0.78)]
            r.feet = [Pt(1.14, -0.13), Pt(1.34, -0.72 + foot * 0.6)]; r.toes = [0, -0.9 + foot * 2.4]
            r.hands = [Pt(-0.86, -0.72), Pt(-0.96, -0.2)]
            r.elbows = [Pt(-0.36, -0.9), Pt(-0.52, -0.1)]
        case .tummy:
            r.turn = 0.72 + 0.12 * glance
            r.hip = Pt(-0.42, -0.25); r.lean = 1.12 + 0.012 * breath; r.head = 0.1 + 0.09 * glance; r.nod = Pt(0.02, -0.13)
            r.knees = [Pt(-0.84, -0.17), Pt(-0.8, -0.15)]
            for i in 0..<2 {
                let a = -0.35 + 0.62 * sin(t * 2.1 + (i == 0 ? 0 : .pi))
                r.feet[i] = r.knees[i] + Pt(sin(a), -cos(a)) * 0.44; r.toes[i] = .pi + a
            }
            r.hands = [Pt(0.98, -0.52), Pt(0.6, -0.5)]
            r.elbows = [Pt(0.92, -0.1), Pt(0.5, -0.09)]
        case .slump:
            r.turn = 0.55 + 0.2 * glance
            r.hip = Pt(0.12, -0.36 - 0.008 * breath); r.lean = -0.66; r.head = -0.32 + 0.08 * glance; r.nod = Pt(0.02, 0.04)
            r.knees = [Pt(0.58, -0.6), Pt(0.5, -0.5)]
            r.feet = [Pt(1.02, -0.13), Pt(0.9, -0.12)]; r.toes = [-0.35 - max(0, sin(t * 2.6)) * 0.22, -0.2]
            r.hands = [Pt(0.2, -0.74 - 0.012 * breath), Pt(-0.62, -0.32)]
            r.elbows = [Pt(0.05, -0.62), Pt(-0.62, -0.7)]
        case .knees:
            r.turn = 0.66 + 0.16 * glance
            let rock = 0.05 * sin(t * 1.1)
            r.hip = Pt(-0.2, -0.27); r.lean = 0.2 + rock; r.head = 0.14 + rock * 0.6 + 0.06 * glance; r.nod = Pt(0.08, 0.1); r.legsOver = 1
            r.knees = [Pt(0.36 + rock * 0.5, -0.76), Pt(0.28 + rock * 0.5, -0.72)]; r.feet = [Pt(0.5, -0.12), Pt(0.4, -0.12)]
            r.hands = [Pt(0.58, -0.46), Pt(0.5, -0.42)]
            r.elbows = [Pt(0.3, -0.66), Pt(0.2, -0.52)]
        case .nap:
            r.turn = 0.22
            r.hip = Pt(0.42, -0.31 - 0.012 * breath); r.lean = -1.5; r.head = -1.36 + 0.015 * breath; r.nod = Pt(0.04, -0.24)
            r.look = .zero; r.sleep = 1
            r.knees = [Pt(0.86, -0.42), Pt(0.88, -0.24)]; r.feet = [Pt(1.24, -0.2), Pt(1.28, -0.14)]; r.toes = [-0.5, -0.4]
            r.hands = [Pt(-0.36, -0.5), Pt(-0.4, -0.2)]
            r.elbows = [Pt(-0.08, -0.62), Pt(-0.1, -0.16)]
        case .ring:
            r.turn = 0.36 + 0.26 * glance
            let roll = LoungeArt.roll(t)
            r.hip = Pt(roll * 0.5, -0.44 - 0.015 * sin(t * 1.9)); r.lean = roll; r.head = -roll * 0.5 + 0.08 * glance; r.legsOver = 1; r.joy = 0.3
            for (i, s) in [1.0, -1].enumerated() {
                let k = 0.05 * sin(t * 2.4 + s)
                r.knees[i] = Pt(s * 0.4 + roll * 0.4, -0.74); r.feet[i] = Pt(s * 0.52 + roll * 0.2, -0.3 + k); r.toes[i] = s * 0.25 + k * 2
                r.hands[i] = Pt(s * 0.86 + roll * 0.4, -0.6 + s * roll * 0.8); r.elbows[i] = Pt(s * 0.62 + roll * 0.6, -0.92)
            }
        case .handstand:
            r.turn = 0.16
            let sway = 0.05 * sin(t * 1.3) + 0.02 * sin(t * 3.1)
            r.hip = Pt(sway * 0.8, -1.68); r.lean = .pi - sway; r.head = .pi + sway * 0.4; r.nod = Pt(-sway * 0.6, -0.4)
            r.look = Pt(-glance, 0.3)
            // Legs that keep finding the middle again.
            r.feet = [Pt(-0.3 + sway * 3.4, -2.34 + 0.05 * sin(t * 1.7)), Pt(0.16 + sway * 3, -2.46)]; r.toes = [.pi - sway * 2 - 0.2, .pi - sway * 2]
            r.knees = [Pt(-0.32 + sway * 1.6, -1.98), Pt(0.14 + sway * 2, -2.05)]
            // You're the other way up, so your far hand is on the left.
            r.hands = [Pt(-0.8, -0.1), Pt(0.8, -0.1)]
            r.elbows = [Pt(-0.72, -0.62 + sway * 0.4), Pt(0.72, -0.62 - sway * 0.4)]
        case .tea:
            r.turn = 0.52 + 0.2 * glance
            let sip = LoungeArt.sip(t), mug = Pt(0.42 - 0.03 * sip, -1.1 - 0.48 * sip)
            r.hip = Pt(-0.06, -0.72); r.lean = 0.05 - 0.07 * sip; r.head = 0.05 * glance - 0.16 * sip; r.look.x *= 1 - sip; r.sleep = 0.9 * sip
            r.knees = [Pt(0.42, -0.66), Pt(0.34, -0.6)]; r.feet = [Pt(0.5, -0.12), Pt(0.34, -0.12)]; r.toes = [-0.12 * max(0, sin(t * 2.2)), 0]
            r.hands = [mug + Pt(0.12, 0.02), mug + Pt(-0.1, 0.05)]
            for i in 0..<2 { r.elbows[i] = joint(r.shoulder(i), r.hands[i], 0.34, -0.7) }
        }
        return r
    }
}
