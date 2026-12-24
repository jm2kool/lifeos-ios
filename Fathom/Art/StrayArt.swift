import Foundation

/// A block you've put off, alive. It starts as a blob with eyes and gets more pleased with itself each time.
struct StrayLook: Equatable, Sendable {
    var color: RGBA
    var stage: Int
    var wide: Double, square: Double, wavy: Double
    var eyes: Int, eyeSize: Double, eyeGap: Double
    var hat: Int, spots: Int, fin: Int
    var phase: Double

    init(id: UUID, stage: Int, color: String) {
        var s = Seed(id)
        self.stage = max(1, min(3, stage))
        self.color = RGBA(color)
        wide = s.range(0.88...1.16)
        square = s.range(2.0...2.9)
        wavy = s.unit() < 0.35 ? s.range(0.05...0.085) : 0
        let e = s.unit()
        eyes = e < 0.13 ? 1 : e < 0.86 ? 2 : 3
        eyeSize = eyes == 1 ? s.range(0.34...0.4) : s.range(0.2...0.28)
        eyeGap = s.range(0.27...0.36)
        hat = Int(s.next() % 6)
        spots = Int(s.next() % 4) + 3
        fin = Int(s.next() % 3)
        phase = s.range(0...10)
    }
}

enum StrayArt {
    struct Mood: Sendable {
        /// Where it's looking, each way from -1 to 1.
        var look = Pt.zero
        /// 0 is caught out, 1 is delighted.
        var joy = 0.0
        var sleepy = 0.0
        /// Being held or poked: goes wide-eyed.
        var startled = 0.0
        /// Strength of the glow.
        var glow = 1.0
    }

    /// Drawn around (0, 0) with a body of about radius 1. It holds the line at `hands`.
    static let hands = Pt(0, 1.06)

    static func draw(_ b: Brush, _ look: StrayLook, _ time: Double, _ mood: Mood = Mood()) {
        let t = time + look.phase
        let c = look.color
        b.light(.zero, 2.1, c.alpha(0.24 * mood.glow))
        if look.stage >= 2 { feelers(b, look, t, c, mood); fins(b, look, t, c) }
        tail(b, look, t, c)
        body(b, look, t, c, mood)
        face(b, look, t, c, mood)
        if look.stage >= 3 { hat(b.at(Pt(0, -0.93), angle: sin(t * 1.3) * 0.05 - 0.1), look) }
    }

    private static func shape(_ l: StrayLook, _ t: Double, inset: Double = 0) -> Outline {
        let n = 30
        return .smooth((0..<n).map { i in
            let a = Double(i) / Double(n) * 2 * .pi
            let ca = cos(a), sa = sin(a)
            var r = pow(pow(abs(ca), l.square) + pow(abs(sa), l.square), -1 / l.square)
            // a hem that ripples, for the ghostly ones
            if sa > 0 { r += l.wavy * sin(a * 9 + t * 2.4) * sa }
            r += 0.018 * sin(a * 3 + t * 1.7) + 0.012 * sin(a * 5 - t * 1.1)
            return Pt(ca * (r - inset) * l.wide, sa * (r - inset))
        }, closed: true)
    }

    private static func body(_ b: Brush, _ l: StrayLook, _ t: Double, _ c: RGBA, _ m: Mood) {
        let o = shape(l, t)
        b.fill(o, .radial([Stop(c.lighter(0.42), 0), Stop(c.lighter(0.08), 0.3), Stop(c.darker(0.36), 0.68), Stop(c.darker(0.72), 1)], center: Pt(-0.28, -0.38), radius: 1.75))
        // light coming through from inside
        b.fill(shape(l, t, inset: 0.05), .radial([Stop(c.lighter(0.3).alpha(0.5 * m.glow), 0), Stop(c.alpha(0.15), 0.6), Stop(c.alpha(0), 1)], center: Pt(0.1, 0.55), radius: 0.95), glow: true)
        b.stroke(shape(l, t, inset: 0.03), c.lighter(0.45).alpha(0.55), 0.045, glow: true)
        if l.stage >= 2 {
            var s = Seed(UInt64(l.phase * 1e6))
            for _ in 0..<(l.spots * (l.stage - 1)) {
                let p = Pt(s.range(-0.68...0.68) * l.wide, s.range(0.28...0.76))
                guard p.length < 0.88 else { continue }
                let k = 0.55 + 0.45 * sin(t * 1.8 + p.x * 9)
                b.fill(.circle(p, s.range(0.03...0.06)), c.lighter(0.7).alpha(0.35 + 0.5 * k), glow: true)
            }
        }
        // glassy highlight
        b.fill(.ellipse(Pt(-0.4 * l.wide, -0.6), 0.2, 0.1), RGBA.white.alpha(0.5))
        b.fill(.circle(Pt(-0.66 * l.wide, -0.38), 0.045), RGBA.white.alpha(0.42))
    }

    private static func face(_ b: Brush, _ l: StrayLook, _ t: Double, _ c: RGBA, _ m: Mood) {
        let blink = (t * 0.27).truncatingRemainder(dividingBy: 1) > 0.965 && m.startled < 0.3
        let open = blink ? 0.06 : max(0.06, 1 - m.sleepy * 0.8)
        let size = l.eyeSize * (1 + 0.16 * m.startled)
        let xs: [Double] = l.eyes == 1 ? [0] : l.eyes == 2 ? [-l.eyeGap, l.eyeGap] : [-l.eyeGap * 1.45, 0, l.eyeGap * 1.45]
        for (i, x) in xs.enumerated() {
            let e = Pt(x * l.wide, -0.14 - (l.eyes == 3 && i == 1 ? 0.2 : 0))
            b.fill(.ellipse(e, size, size * open * 1.06), RGBA("#F6FBFF"))
            guard open > 0.2 else { continue }
            let p = e + Pt(m.look.x * size * 0.36, m.look.y * size * 0.34 * open)
            let pupil = size * (0.56 - 0.14 * m.startled + 0.08 * m.joy)
            b.fill(.ellipse(p, pupil, min(pupil, size * open)), RGBA("#0A0D14"))
            b.fill(.circle(p + Pt(-pupil * 0.32, -pupil * 0.38), pupil * 0.3), RGBA.white)
            // half-lids: it knows what it did
            let lid = (1 - m.joy) * (1 - m.startled) * 0.36 * open
            if lid > 0.05 {
                let y = e.y - size * 1.1, h = size * 2 * lid
                b.fill(.smooth([Pt(e.x - size * 1.08, y + h), Pt(e.x - size * 0.8, y + h * 0.3), Pt(e.x, y - size * 0.05), Pt(e.x + size * 0.8, y + h * 0.3), Pt(e.x + size * 1.08, y + h),
                                Pt(e.x, y + h * 1.04)], closed: true), c.darker(0.22))
            }
        }
        let y = l.eyes == 1 ? 0.42 : 0.3
        if m.joy > 0.5 {
            b.fill(.smooth([Pt(-0.17, y), Pt(0, y + 0.03), Pt(0.17, y), Pt(0.1, y + 0.16), Pt(0, y + 0.2), Pt(-0.1, y + 0.16)], closed: true), RGBA("#1A0B12"))
            b.fill(.ellipse(Pt(0, y + 0.145), 0.06, 0.04), RGBA("#FF8FA0"))
        } else if m.startled > 0.5 {
            b.fill(.ellipse(Pt(0, y + 0.06), 0.06, 0.08), RGBA("#1A0B12"))
        } else {
            b.stroke(.smooth([Pt(-0.11, y + 0.03), Pt(-0.03, y + 0.07), Pt(0.05, y + 0.05), Pt(0.12, y - 0.01)]), RGBA("#120910", 0.85), 0.045)
        }
        // cheeks
        for s in [-1.0, 1.0] { b.fill(.ellipse(Pt(s * (l.eyeGap + 0.3) * l.wide, 0.18), 0.12, 0.07), RGBA("#FF9FB2", 0.22 + 0.25 * m.joy), glow: true) }
    }

    private static func tail(_ b: Brush, _ l: StrayLook, _ t: Double, _ c: RGBA) {
        let p: [Pt] = (0...5).map { n in
            let i = Double(n)
            return Pt(sin(t * 2.1 - i * 0.7) * 0.06 * i, 0.86 + i * 0.09)
        }
        b.fill(.ribbon(p, width: { 0.26 * (1 - $0) + 0.05 }), c.darker(0.3))
    }

    private static func fins(_ b: Brush, _ l: StrayLook, _ t: Double, _ c: RGBA) {
        for s in [-1.0, 1.0] {
            let f = b.at(Pt(s * 0.88 * l.wide, 0.16), angle: s * (0.25 + 0.3 * sin(t * 3.2)), flip: s < 0)
            let o: Outline = switch l.fin {
            case 0: .smooth([Pt(0, -0.16), Pt(0.42, -0.28), Pt(0.58, 0.02), Pt(0.36, 0.22), Pt(0, 0.14)], closed: true)
            case 1: .smooth([Pt(0, -0.12), Pt(0.36, -0.34), Pt(0.34, -0.06), Pt(0.56, 0), Pt(0.32, 0.1), Pt(0.3, 0.32), Pt(0, 0.14)], closed: true)
            default: .smooth([Pt(0, -0.1), Pt(0.5, -0.12), Pt(0.62, 0.08), Pt(0.44, 0.2), Pt(0, 0.12)], closed: true)
            }
            f.fill(o, .linear([Stop(c.darker(0.32), 0), Stop(c.lighter(0.18).alpha(0.75), 1)], from: Pt(0, 0), to: Pt(0.55, 0)))
            f.stroke(o, c.lighter(0.5).alpha(0.4), 0.025, glow: true)
        }
    }

    private static func feelers(_ b: Brush, _ l: StrayLook, _ t: Double, _ c: RGBA, _ m: Mood) {
        for s in [-1.0, 1.0] {
            let sway = sin(t * 1.6 + s) * 0.12
            let tip = Pt(s * (0.62 + 0.05 * l.wide) + sway, -1.52 - 0.08 * cos(t * 1.3 + s))
            b.stroke(.smooth([Pt(s * 0.34, -0.84), Pt(s * 0.4, -1.18), Pt(s * 0.52 + sway * 0.5, -1.42), tip]), c.darker(0.1), 0.055)
            let k = 0.7 + 0.3 * sin(t * 2.6 + s * 2)
            b.light(tip, 0.4, c.lighter(0.4).alpha(0.7 * k * m.glow))
            b.fill(.circle(tip, 0.085), c.lighter(0.72))
        }
    }

    private static func hat(_ b: Brush, _ l: StrayLook) {
        switch l.hat {
        case 0: // party hat
            b.fill(.polygon([Pt(-0.32, 0.04), Pt(0.02, -0.82), Pt(0.32, 0.04)]), .linear([Stop(RGBA("#FF7AA8"), 0), Stop(RGBA("#B63A78"), 1)], from: Pt(-0.3, 0), to: Pt(0.3, 0)))
            for (x, y) in [(-0.1, -0.12), (0.1, -0.28), (-0.02, -0.48)] { b.fill(.circle(Pt(x, y), 0.055), RGBA("#FFE9A8")) }
            b.fill(.circle(Pt(0.02, -0.84), 0.11), RGBA("#FFF4CF"))
        case 1: // top hat
            b.fill(.box(-0.27, -0.62, 0.54, 0.64, 0.06), .linear([Stop(RGBA("#4A5163"), 0), Stop(RGBA("#161A24"), 1)], from: Pt(-0.27, 0), to: Pt(0.27, 0)))
            b.fill(.box(-0.27, -0.16, 0.54, 0.12, 0.01), RGBA("#E45B6B"))
            b.fill(.ellipse(Pt(0, 0.02), 0.5, 0.085), RGBA("#262C39"))
        case 2: // crown
            b.fill(.polygon([Pt(-0.4, 0.05), Pt(-0.44, -0.44), Pt(-0.19, -0.2), Pt(0, -0.56), Pt(0.19, -0.2), Pt(0.44, -0.44), Pt(0.4, 0.05)]),
                   .linear([Stop(RGBA("#FFE59A"), 0), Stop(RGBA("#D89A2B"), 1)], from: Pt(0, -0.5), to: Pt(0, 0.05)))
            for (x, y, c) in [(-0.44, -0.46, "#FF8DA1"), (0, -0.58, "#8DE3FF"), (0.44, -0.46, "#FF8DA1")] { b.fill(.circle(Pt(x, y), 0.065), RGBA(c)) }
        case 3: // woolly hat
            b.fill(.smooth([Pt(-0.46, 0.02), Pt(-0.4, -0.34), Pt(0, -0.56), Pt(0.4, -0.34), Pt(0.46, 0.02)], closed: true), RGBA("#4E9F8D"))
            b.fill(.box(-0.5, -0.1, 1.0, 0.18, 0.08), RGBA("#F3EBDC"))
            b.fill(.circle(Pt(0, -0.6), 0.13), RGBA("#F3EBDC"))
        case 4: // sailor's cap
            b.fill(.smooth([Pt(-0.5, -0.24), Pt(-0.2, -0.46), Pt(0.26, -0.45), Pt(0.52, -0.22), Pt(0, -0.12)], closed: true), RGBA("#F4F7FB"))
            b.fill(.box(-0.38, -0.2, 0.76, 0.22, 0.05), RGBA("#23314F"))
            b.fill(.circle(Pt(0, -0.09), 0.065), RGBA("#FFD27A"))
        default: // paper boat
            b.fill(.polygon([Pt(-0.58, -0.14), Pt(0.58, -0.14), Pt(0.36, 0.08), Pt(-0.36, 0.08)]), RGBA("#E9F1F8"))
            b.fill(.polygon([Pt(-0.3, -0.14), Pt(0, -0.62), Pt(0.3, -0.14)]), .linear([Stop(RGBA("#FFFFFF"), 0), Stop(RGBA("#B9CADB"), 1)], from: Pt(-0.2, -0.3), to: Pt(0.3, -0.2)))
            b.stroke(.smooth([Pt(0, -0.6), Pt(0, -0.15)]), RGBA("#9FB3C7"), 0.02)
        }
    }
}
