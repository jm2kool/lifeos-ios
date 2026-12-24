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

    static let skin = RGBA("#D99A6C"), hair = RGBA("#2C1911"), cream = RGBA("#FFF0D2")

    /// Where every part of you is. Two of them can be mixed, which is how you get from standing up to lying down. The pairs are the
    /// side that's further away, then the nearer one.
    struct Rig {
        var hip = Pt(0, -0.86), lean = 0.0
        /// How the head is tipped, and how far it's moved from the top of the neck.
        var head = 0.0, nod = Pt.zero
        var turn = 0.0
        /// 1 is with your back to us.
        var away = 0.0
        var look = Pt.zero, joy = 0.0, read = 0.0, sleep = 0.0
        var feet = [Pt.zero, Pt.zero], knees = [Pt.zero, Pt.zero], hands = [Pt.zero, Pt.zero], elbows = [Pt.zero, Pt.zero]
        var toes = [0.0, 0.0]
        /// Legs in front of the jumper instead of coming out from under it, and arms behind the head instead of in front.
        var legsOver = 0.0, armsUnder = 0.0

        var way: Double { turn < 0 ? -1 : 1 }
        var side: Double { min(1, abs(turn)) }
        /// A place on the top half, wherever it's leaning.
        func up(_ v: Pt) -> Pt { hip + Pt(v.x * cos(lean) - v.y * sin(lean), v.x * sin(lean) + v.y * cos(lean)) }
        func shoulder(_ i: Int) -> Pt { up(Pt((i == 0 ? way : -way) * 0.35 * (1 - 0.45 * side) * (1 - 0.2 * away), -0.66)) }
        func thigh(_ i: Int) -> Pt {
            let x = (i == 0 ? way : -way) * 0.17 * (1 - 0.5 * side)
            return hip + Pt(x * cos(lean), 0.02 + x * sin(lean))
        }

        func mix(_ o: Rig, _ k: Double) -> Rig {
            guard k > 0 else { return self }
            func n(_ a: Double, _ b: Double) -> Double { a + (b - a) * k }
            func p(_ a: Pt, _ b: Pt) -> Pt { a + (b - a) * k }
            var r = self
            r.hip = p(hip, o.hip); r.lean = n(lean, o.lean); r.head = n(head, o.head); r.nod = p(nod, o.nod)
            r.turn = n(turn, o.turn); r.away = n(away, o.away); r.look = p(look, o.look)
            r.joy = n(joy, o.joy); r.read = n(read, o.read); r.sleep = n(sleep, o.sleep)
            for i in 0..<2 {
                r.feet[i] = p(feet[i], o.feet[i]); r.knees[i] = p(knees[i], o.knees[i]); r.toes[i] = n(toes[i], o.toes[i])
                r.hands[i] = p(hands[i], o.hands[i]); r.elbows[i] = p(elbows[i], o.elbows[i])
            }
            r.legsOver = n(legsOver, o.legsOver); r.armsUnder = n(armsUnder, o.armsUnder)
            return r
        }
    }

    static func draw(_ b: Brush, _ t: Double, _ p: Pose, _ look: Look = Look()) {
        let r = rig(p, t), wear = Outfit.of(look[.outfit]), breath = sin(t * 1.7) * 0.012 * (1 - p.pace), body = Outfit.angle(r)
        // Upside down, a hat stays on the floor next to you. Lying about, so does anything lumpy on your back.
        let rest = p.lounge == nil ? 0 : p.rest, upside = p.lounge == .handstand ? rest : 0
        let flat = [.back, .nap, .slump, .handstand].contains(p.lounge) ? rest : 0
        let hat = look[.hat], hatOn = max(0, 1 - upside * 4)
        let pack = look[.back], packOn = pack == "cape" ? max(0, 1 - upside * 3) : max(0, 1 - flat * 2.5)
        func carry(_ over: Bool) {
            guard let pack, packOn > 0.01, (cos(body) < 0) == over else { return }
            CostumeArt.back(b.at(r.hip, angle: r.lean, strength: packOn), pack, body, t, pace: p.pace, low: r.hip.y, lean: r.lean)
        }

        carry(false)
        if wear.key == "tuxedo", cos(body) > 0 { CostumeArt.tails(b.at(r.hip, angle: r.lean), body) }
        // Whichever side is further away goes first.
        for i in 0..<2 { leg(b, r, i, wear, t) }
        let hidden = r.away > 0.5 || r.armsUnder > 0.5
        arm(b, r, 0, wear, t)
        if hidden { arm(b, r, 1, wear, t) }
        torso(b, breath, r, wear, body, t)
        if p.lounge == .ring { LoungeArt.ringFront(b, t, rest) }
        if r.legsOver > 0.5 { for i in 0..<2 { leg(b, r, i, wear, t) } }
        carry(true)
        let top = r.up(Pt(r.way * r.side * 0.05, -1.28 - breath * 2)) + r.nod
        head(b.at(top, angle: r.head), t, r, p, hat: hat, hatOn: hatOn, face: look[.face])
        if let hat, hatOn < 1 {
            CostumeArt.hat(b.at(Pt(-1.62, 0.02 - 0.8 * CostumeArt.sits(hat)), scale: 0.8, strength: 1 - hatOn), hat, 0.25, t)
        }
        if r.read > 0.02 { book(b.at(r.up(Pt(r.way * r.side * 0.4, -0.42 + 0.3 * (1 - r.read))), scale: 0.4 + 0.6 * r.read), t) }
        if p.lounge == .tea { LoungeArt.mug(b.at((r.hands[0] + r.hands[1]) * 0.5 + Pt(0.02, -0.04), angle: LoungeArt.tip(t) * -0.5 * rest), t, rest) }
        if !hidden { arm(b, r, 1, wear, t) }
    }

    /// Two bones of the same length from `a` to `c`, bent towards `bend`.
    static func joint(_ a: Pt, _ c: Pt, _ bone: Double, _ bend: Double) -> Pt {
        let d = c - a, l = max(0.001, min(bone * 1.98, d.length)), h = max(0, bone * bone - l * l / 4).squareRoot()
        return (a + c) * 0.5 + Pt(-d.y, d.x) * (-bend * h / max(0.001, d.length))
    }

    // MARK: Standing, walking, sitting, climbing

    /// The whole pose. Getting comfortable starts from however you were standing.
    static func rig(_ p: Pose, _ t: Double) -> Rig {
        guard let l = p.lounge, p.rest > 0 else { return standing(p, t) }
        guard p.turn < 0 else { return down(l, from: standing(p, t), t, min(1, p.rest)) }
        // It's all laid out facing right, so you turn round first.
        let k = min(1, p.rest / 0.16)
        var q = p
        q.turn += (0.34 - p.turn) * k * k * (3 - 2 * k)
        return down(l, from: standing(q, t), t, max(0, min(1, (p.rest - 0.16) / 0.84)))
    }

    private static func standing(_ p: Pose, _ t: Double) -> Rig {
        var r = Rig()
        r.turn = p.turn; r.look = p.look; r.joy = max(p.joy, p.dance); r.read = p.read
        let way = r.way, side = r.side, step = 2 * .pi * p.gait, beat = t * 8.4, sway = sin(beat / 2)
        let bob = p.pace * 0.055 * abs(sin(step))
        r.hip.x = way * (0.02 * p.sit - 0.12 * p.dig - 0.16 * p.peer) + 0.1 * sway * p.dance
        r.hip.y = -0.86 - bob + 0.2 * p.sit + 0.2 * p.dig + (0.05 + 0.05 * cos(beat)) * p.dance + 0.06 * p.peer
        r.lean = way * (0.07 * p.pace + 0.62 * p.dig - 0.05 * p.sit) * side + way * 0.42 * p.peer - 0.13 * sway * p.dance
        r.head = way * (0.07 * p.pace + 0.62 * p.dig - 0.05 * p.sit) * side * 0.35 + 0.03 * sin(step) * p.pace + 0.1 * p.read * way * side
        r.head += 0.12 * sin(beat / 2 + 0.5) * p.dance + way * 0.14 * p.peer
        r.nod = Pt(way * 0.06 * p.peer, 0)
        for i in 0..<2 {
            let near = i == 1, s = near ? -way : way
            let k = (p.gait + (near ? 0 : 0.5)).truncatingRemainder(dividingBy: 1)
            // On the ground it goes straight back, then it swings forward through the air.
            let far = 0.42 * p.pace, air = k < 0.5 ? 0 : sin((k - 0.5) * 2 * .pi)
            let fore = k < 0.5 ? far * (1 - 4 * k) : far * -cos((k - 0.5) * 2 * .pi)
            var foot = Pt(s * 0.19 * (1 - 0.35 * side) + way * fore, -0.12 - air * 0.24 * p.pace)
            foot.x += way * p.sit * (0.44 * side + (near ? 0.1 : 0))
            // Whichever foot isn't on the beat taps.
            foot = foot + Pt(s * 0.12, -0.16 * max(0, s * sway)) * p.dance
            r.feet[i] = foot
            r.toes[i] = way * air * 0.5 * p.pace
            r.knees[i] = joint(r.thigh(i), foot, 0.42, way * max(p.pace, p.sit) + s * (0.25 + 0.5 * p.dance) * (1 - side))

            let shoulder = r.shoulder(i)
            let swing = sin(2 * .pi * p.gait + (near ? 0 : .pi)) * -0.75 * p.pace
            var hand = shoulder + Pt(way * sin(swing) * 0.6 + s * 0.1 * (1 - side * 0.6), cos(swing) * 0.62 - 0.05 * p.pace)
            func go(_ q: Pt, _ k: Double) { hand = hand + (q - hand) * k }
            go(r.up(Pt(way * side * 0.4 + s * 0.24 * (1 - 0.5 * side), -0.3)), p.read)
            go(r.up(Pt(way * (0.5 + 0.1 * sin(t * 13 + s)), -0.02 + 0.09 * sin(t * 15 + s * 2))), p.dig)
            go(r.up(Pt(s * 0.52, -1.95)), p.lift)
            // One arm up, then the other.
            let high = 0.5 + 0.5 * s * sway
            go(shoulder + Pt(s * (0.58 - 0.06 * high), 0.22 - 0.7 * high), p.dance)
            // A hand out, giving it a pat. Or one over your eyes and one on your knee.
            if near { go(shoulder + Pt(way * (0.8 + 0.04 * sin(t * 9)), -0.04 + 0.05 * sin(t * 18)), p.reach) }
            go(near ? r.knees[1] + Pt(way * 0.08, -0.08) : r.up(Pt(way * 0.66, -1.44)) + r.nod, p.peer)
            r.hands[i] = hand
            let bent = max(p.pace, p.read, p.dig, near ? p.reach : 0, p.peer)
            let fold = p.lift > 0.5 ? -s * 0.4 : -way * bent - s * 0.35 * (1 - bent)
            r.elbows[i] = joint(shoulder, hand, 0.34, fold * (1 - p.dance) + s * p.dance * (high - 0.6)) + Pt(s * 0.2 * p.lift, 0)
        }
        return p.climb > 0.001 ? r.mix(climbing(p, way), p.climb) : r
    }

    /// Hand over hand. A hand holds its rung while you go past it, then reaches for the next.
    private static func climbing(_ p: Pose, _ way: Double) -> Rig {
        var r = Rig()
        let sway = sin(2 * .pi * p.gait)
        r.turn = way * 0.02; r.away = 1
        r.hip = Pt(0.045 * sway, -0.9 - 0.03 * abs(sway)); r.lean = 0.05 * sway; r.head = -0.05 * sway; r.nod = Pt(0, 0.05)
        /// How far up it is, from -1 to 1, and how far off the ladder.
        func cycle(_ k: Double) -> (Double, Double) {
            let q = k - k.rounded(.down), a = (q - 0.62) / 0.38 * .pi
            return q < 0.62 ? (1 - 2 * q / 0.62, 0) : (-cos(a), sin(a))
        }
        for i in 0..<2 {
            let s = i == 0 ? way : -way, (h, off) = cycle(p.gait + (s > 0 ? 0 : 0.5)), (f, lift) = cycle(p.gait + (s > 0 ? 0.5 : 0))
            r.hands[i] = Pt(s * (0.56 + 0.1 * off), -2.08 - 0.5 * h)
            r.feet[i] = Pt(s * (0.29 + 0.03 * lift), -0.26 - 0.17 * f)
            r.elbows[i] = Pt(s * (0.7 - 0.04 * h), -1.62 - 0.34 * h)
            r.knees[i] = joint(r.thigh(i), r.feet[i], 0.42, s * 0.8)
        }
        return r
    }

    // MARK: Drawing

    private static func leg(_ b: Brush, _ r: Rig, _ i: Int, _ wear: Outfit, _ t: Double) {
        // From behind neither side is further away.
        let far = i == 1 ? 0 : 1 - r.away, top = r.thigh(i), knee = r.knees[i], foot = r.feet[i]
        b.fill(.ribbon([top, knee, foot], width: { 0.32 - 0.08 * $0 }), wear.legs.darker(0.28 * far))
        CostumeArt.legs(b, wear, top, knee, foot, far < 0.5, t)
        let side = r.side * (1 - r.away)
        let f = b.at(foot, angle: r.toes[i], flip: r.away > 0.5 ? (i == 0) != (r.way > 0) : r.way < 0), c = wear.boots.darker(0.3 * far), long = 0.12 + 0.13 * side
        f.fill(.smooth([Pt(-0.13, -0.12), Pt(0.12, -0.12), Pt(long * 0.4 + 0.1, -0.03), Pt(long + 0.1, 0.05), Pt(long + 0.08, 0.12), Pt(long * 0.6 - 0.1, 0.12), Pt(-0.15, 0.11)], closed: true), c)
        f.stroke(.smooth([Pt(-0.13, 0.115), Pt(long * 0.6, 0.12), Pt(long + 0.08, 0.11)]), wear.boots.darker(0.65), 0.035)
        if wear.tall {
            f.fill(.box(-0.14, -0.3, 0.28, 0.22, 0.05), c); f.fill(.box(-0.15, -0.32, 0.3, 0.06, 0.03), c.lighter(0.25))
        } else { f.fill(.box(-0.14, -0.17, 0.28, 0.1, 0.04), wear.socks.darker(0.08 + 0.27 * far)) }
    }

    static func torso(_ b: Brush, _ breath: Double, _ r: Rig, _ wear: Outfit, _ body: Double, _ t: Double, hung: Bool = false) {
        let w = 0.44 - 0.07 * r.side, top = wear.top
        let edge: [Pt] = [Pt(-0.16, -0.84 - breath), Pt(-w * 0.84, -0.74 - breath), Pt(-w, -0.36), Pt(-w * 1.02, 0.02), Pt(-w * 0.7, 0.13), Pt(0, 0.15),
                          Pt(w * 0.7, 0.13), Pt(w * 1.02, 0.02), Pt(w, -0.36), Pt(w * 0.84, -0.74 - breath), Pt(0.16, -0.84 - breath)]
        b.fill(.smooth(edge.map(r.up), closed: true), .radial([Stop(top.lighter(0.26 * wear.shine), 0), Stop(top, 0.45), Stop(top.darker(0.42), 1)], center: r.up(Pt(r.way * 0.14, -0.62)), radius: 1.05))
        CostumeArt.wear(b, wear, w, body, r, t, hung: hung)
    }

    private static func arm(_ b: Brush, _ r: Rig, _ i: Int, _ wear: Outfit, _ t: Double) {
        let far = i == 1 ? 0 : 1 - r.away, shoulder = r.shoulder(i), elbow = r.elbows[i], hand = r.hands[i], c = wear.sleeves.darker(0.3 * far)
        b.fill(.ribbon([shoulder, elbow, hand], width: { 0.27 - 0.06 * $0 }), .linear([Stop(c.lighter(0.14 * (1 - far)), 0), Stop(c.darker(0.2), 1)], from: shoulder, to: hand))
        CostumeArt.sleeve(b, wear, shoulder, elbow, hand, far < 0.5, t)
        let out = (hand - elbow).unit
        b.fill(.circle(hand - out * 0.01, 0.115), wear.cuffs.darker(0.3 * far))
        b.fill(.circle(hand + out * 0.06, 0.1), skin.darker(0.24 * far))
    }

    private static func head(_ b: Brush, _ t: Double, _ r: Rig, _ p: Pose, hat: String?, hatOn: Double, face: String?) {
        // A ball with a face on it: everything sits at an angle round it, so it turns properly.
        let turn = (r.turn * 0.74 + r.look.x * 0.16) * (1 - r.away) + r.way * .pi * r.away
        func on(_ a: Double, _ y: Double) -> (Pt, Double) { (Pt(0.54 * sin(a + turn), y), cos(a + turn)) }
        // `seen` is how much of a face there is: none at all from behind.
        let helmet = hat == "divehelm" ? hatOn : 0, seen = max(0, min(1, (cos(turn) + 0.1) / 0.5))
        let ears = [on(-.pi / 2, 0.04), on(.pi / 2, 0.04)], phones = b.at(.zero, strength: 1 - helmet), fore = b.at(.zero, strength: seen)
        if helmet > 0 { CostumeArt.helmetBack(b.at(.zero, strength: helmet)) }
        if let hat, hatOn > 0 { CostumeArt.behindHat(b.at(.zero, strength: hatOn), hat, turn, t) }
        for (i, e) in ears.enumerated() where e.1 < -0.05 && helmet < 1 { band(phones, turn, i == 0 ? -1 : 1); cup(phones, e.0, 0.3, far: true) }
        b.fill(.smooth([Pt(-0.57, 0.06), Pt(-0.58, -0.26), Pt(-0.32, -0.6), Pt(0.05, -0.68), Pt(0.4, -0.55), Pt(0.6, -0.2), Pt(0.57, 0.1), Pt(0.4, 0.4), Pt(-0.4, 0.4)], closed: true), hair)
        let f = sin(turn) * 0.16, bounce = 0.02 * sin(4 * .pi * p.gait) * p.pace
        if seen > 0.01 {
            let x = sin(turn) * 0.13, z = sin(turn) * 0.1, lit = Pt(sin(turn) * 0.3 + 0.12, -0.12)
            fore.fill(.smooth([Pt(x - 0.47, -0.05), Pt(x - 0.42, 0.27), Pt(z - 0.16, 0.48), Pt(z + 0.16, 0.48), Pt(x + 0.42, 0.27), Pt(x + 0.47, -0.05), Pt(z + 0.3, -0.42), Pt(z - 0.3, -0.42)], closed: true),
                      .radial([Stop(skin.lighter(0.26), 0), Stop(skin, 0.55), Stop(skin.darker(0.28), 1)], center: lit, radius: 0.95))
            features(fore, t, r, on)
            // A fringe that never quite does what it's told.
            fore.fill(.smooth([Pt(-0.57, 0.0), Pt(-0.52, -0.42), Pt(-0.2, -0.67), Pt(0.18, -0.69), Pt(0.51, -0.44), Pt(0.57, 0.0), Pt(0.48 + f * 0.4, -0.16), Pt(0.34 + f, -0.13 + bounce), Pt(0.24 + f, -0.25), Pt(0.08 + f, -0.12 + bounce),
                               Pt(-0.04 + f, -0.26), Pt(-0.2 + f, -0.11 + bounce), Pt(-0.32 + f, -0.24), Pt(-0.46 + f * 0.5, -0.06)], closed: true),
                      .linear([Stop(hair.lighter(0.2), 0), Stop(hair, 0.6)], from: Pt(0.2, -0.7), to: Pt(0, -0.1)))
        }
        if seen < 0.99 { nape(b.at(.zero, strength: 1 - seen)) }
        if let face, seen > 0.01 { CostumeArt.face(fore, face, turn, t) }
        let bare = hat == nil ? 1 : 1 - hatOn
        if bare > 0.01 { b.at(.zero, strength: bare).stroke(.smooth([Pt(-0.02, -0.66), Pt(0.07, -0.82 + bounce), Pt(0.2, -0.84 + bounce * 2)]), hair.lighter(0.06), 0.075) }
        // The headband goes under a hat, and the cups go over it.
        for (i, e) in ears.enumerated() where e.1 >= -0.05 && helmet < 1 { band(phones, turn, i == 0 ? -1 : 1) }
        if let hat, hatOn > 0 { CostumeArt.hat(b.at(.zero, strength: hatOn), hat, turn, t) }
        for e in ears where e.1 >= -0.05 && helmet < 1 { cup(phones, e.0, max(0.3, e.1), far: false) }
    }

    private static func features(_ b: Brush, _ t: Double, _ r: Rig, _ on: (Double, Double) -> (Pt, Double)) {
        let blink = (t * 0.23).truncatingRemainder(dividingBy: 1) > 0.965, happy = r.joy > 0.5
        let down = r.read * 0.05, open = (blink ? 0.1 : 1 - 0.35 * r.read) * (1 - 0.9 * r.sleep)
        for s in [-1.0, 1.0] {
            let (e, near) = on(s * 0.38, 0.08 + down + r.look.y * 0.04)
            guard near > 0.2 else { continue }
            if r.sleep > 0.7 {
                b.stroke(.smooth([e + Pt(-0.08 * near, -0.01), e + Pt(0, 0.045), e + Pt(0.08 * near, -0.01)]), hair, 0.045)
            } else if happy {
                b.stroke(.smooth([e + Pt(-0.075 * near, 0.02), e + Pt(0, -0.06), e + Pt(0.075 * near, 0.02)]), hair, 0.05)
            } else {
                b.fill(.ellipse(e, 0.062 * near + 0.012, 0.088 * open), hair.darker(0.4))
                if !blink, r.sleep < 0.3 { b.fill(.circle(e + Pt(-0.012, -0.034), 0.024), .white) }
            }
            let (c, k) = on(s * 0.62, 0.23)
            b.fill(.ellipse(c, 0.1 * max(0.3, k), 0.055), RGBA("#F0634A", 0.3 + 0.2 * r.joy))
        }
        let (m, k) = on(0, 0.27)
        guard k > 0.1 else { return }
        if happy {
            b.fill(.smooth([m + Pt(-0.1 * k, -0.02), m + Pt(0, 0), m + Pt(0.1 * k, -0.02), m + Pt(0.05, 0.09), m + Pt(-0.05, 0.09)], closed: true), RGBA("#6B2018"))
        } else {
            b.stroke(.smooth([m + Pt(-0.055 * k, 0), m + Pt(0, 0.025), m + Pt(0.06 * k, -0.005)]), RGBA("#7A3A22"), 0.032)
        }
    }

    /// The back of your head: all hair, and a bit that sticks out.
    private static func nape(_ b: Brush) {
        b.fill(.smooth([Pt(-0.57, 0.02), Pt(-0.53, -0.4), Pt(-0.22, -0.66), Pt(0.18, -0.68), Pt(0.52, -0.42), Pt(0.57, 0.02), Pt(0.5, 0.3), Pt(0.32, 0.46), Pt(0.2, 0.4), Pt(0.08, 0.5), Pt(-0.06, 0.41), Pt(-0.2, 0.49), Pt(-0.34, 0.43), Pt(-0.5, 0.3)], closed: true),
               .linear([Stop(hair.lighter(0.22), 0), Stop(hair, 0.6)], from: Pt(0.2, -0.7), to: Pt(0, 0.1)))
        for (x, w) in [(-0.3, -0.06), (0.02, 0.02), (0.3, 0.08)] { b.stroke(.smooth([Pt(x * 0.4, -0.5), Pt(x + w, -0.1), Pt(x + w * 0.4, 0.28)]), hair.lighter(0.12).alpha(0.7), 0.035) }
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

    private static func book(_ b: Brush, _ t: Double) {
        // One page every so often.
        let q = (t / 7).truncatingRemainder(dividingBy: 1), flip = q > 0.9 ? (q - 0.9) * 10 : 0
        for s in [-1.0, 1.0] {
            b.fill(.polygon([Pt(0, 0.05), Pt(s * 0.36, -0.03), Pt(s * 0.36, 0.33), Pt(0, 0.4)]), RGBA("#9C3F35").darker(s < 0 ? 0.2 : 0))
            b.fill(.polygon([Pt(0, 0.02), Pt(s * 0.32, -0.06), Pt(s * 0.32, -0.02), Pt(0, 0.06)]), s < 0 ? cream : cream.darker(0.1))
        }
        if flip > 0 { b.fill(.polygon([Pt(0, 0.03), Pt(cos(.pi * flip) * 0.3, -0.05 - sin(.pi * flip) * 0.22), Pt(cos(.pi * flip) * 0.3, -0.01 - sin(.pi * flip) * 0.22), Pt(0, 0.07)]), .white) }
    }
}
