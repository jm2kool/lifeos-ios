import Foundation

/// The surface of the sea. It's out of sight above you, until you choose how deep to go: then the water over the sub
/// is the dive, and it moves like water.
struct Swell {
    /// Where the surface is, in points from the top of the screen.
    private(set) var at = away
    private var speed = 0.0
    private var chop = 5.0
    static let away = -110.0

    static func y(_ level: Double, _ height: Double) -> Double { height * (0.6 - 0.3 * level) }
    static func level(_ y: Double, _ height: Double) -> Double { (0.6 - y / height) / 0.3 }

    var shows: Bool { at > -60 }

    mutating func step(to goal: Double?, held: Bool, _ dt: Double, calm: Bool) {
        let to = goal ?? Self.away, stiff = held ? 260.0 : 46
        speed += ((to - at) * stiff - speed * 2 * stiff.squareRoot() * (held || calm ? 1 : 0.62)) * dt
        at += speed * dt
        let want = calm ? 2 : 5 + min(17, abs(speed) * 0.05)
        chop += (want - chop) * min(1, dt * (want > chop ? 9 : 1.6))
    }

    /// How high the water stands at x.
    func wave(_ x: Double, _ t: Double) -> Double {
        at + (sin(x * 0.017 + t * 1.25) * 0.55 + sin(x * 0.032 - t * 1.9 + 1) * 0.32 + sin(x * 0.071 + t * 3.1) * 0.13) * chop
    }

    private func crest(_ width: Double, _ t: Double) -> [Pt] { stride(from: -20.0, through: width + 40, by: 20).map { Pt($0, wave($0, t)) } }

    private func body(_ top: [Pt], _ height: Double) -> Outline {
        var o = Outline.smooth(top)
        o.steps += [.line(Pt(top.last!.x, height + 20)), .line(Pt(top[0].x, height + 20)), .close]
        return o
    }

    /// What's above the water, and the swell behind.
    func sky(_ b: Brush, _ size: Pt, _ t: Double, daylight: Double, warm: Double = 0, moon: Double = 0, water: RGBA) {
        let night = 1 - daylight
        let high = RGBA("#09202F").mix(RGBA("#02060C"), night), low = RGBA("#558FAB").mix(RGBA("#14324A"), night).mix(RGBA("#F0A08A"), warm * 0.62)
        b.fill(.box(0, 0, size.x, max(1, at + 40), 0), .linear([Stop(high, 0), Stop(high.mix(low, 0.45), 0.62), Stop(low, 1)], from: .zero, to: Pt(0, max(1, at))))
        if night > 0.3 {
            for i in 0..<34 {
                let p = Pt((Double(i) * 0.618).truncatingRemainder(dividingBy: 1) * size.x, (Double(i * i) * 0.137).truncatingRemainder(dividingBy: 1) * size.y * 0.52)
                if p.y < at - 24 { b.fill(.circle(p, i % 5 == 0 ? 1.1 : 0.7), RGBA("#DCEBFA", (night - 0.3) * (0.45 + 0.3 * sin(t * 1.4 + Double(i)))), glow: true) }
            }
        }
        if moon > 0.02 {
            let m = Pt(size.x * 0.8, size.y * 0.235)
            if m.y < at - 26 {
                b.light(m, 74, RGBA("#BFD2FF", 0.3 * moon))
                b.fill(.circle(m, 11), RGBA("#EEF3FF", 0.92 * moon))
                for (x, y, r) in [(-3.5, -2.0, 2.6), (3, 3.5, 1.8), (4, -4, 1.4)] { b.fill(.circle(m + Pt(x, y), r), RGBA("#B9C6E2", 0.5 * moon)) }
            }
        }
        let behind = crest(size.x, t * 0.8 + 40).map { $0 + Pt(0, -7 - chop * 0.35) }
        b.fill(body(behind, at + 60), water.mix(low, 0.45))
    }

    /// The water itself, over everything below it.
    func water(_ b: Brush, _ size: Pt, _ t: Double, _ paint: Paint, daylight: Double) {
        let top = crest(size.x, t)
        b.fill(body(top, size.y), paint)
        let foam = RGBA("#D9F1FC", 0.35 + 0.4 * daylight)
        b.fill(body(top, at + 46), .linear([Stop(foam.alpha(0.3), 0), Stop(foam.alpha(0), 1)], from: Pt(0, at - chop), to: Pt(0, at + 46)), glow: true)
        b.stroke(.smooth(top), foam, 1.6)
        // Light sliding about just under the surface.
        for i in 0..<5 {
            let f = Double(i), x = (f * 0.23 + 0.08 + sin(t * 0.3 + f * 2) * 0.05) * size.x, long = 26 + 18 * sin(t * 0.7 + f)
            let y = wave(x, t) + 12 + f.truncatingRemainder(dividingBy: 3) * 7
            b.stroke(.smooth([Pt(x - long, y), Pt(x, y + 2.5), Pt(x + long, y)]), foam.alpha(0.28), 1.2, glow: true)
        }
    }

    /// The little boat that holds the other end of the line.
    func boat(_ b: Brush, _ x: Double, _ t: Double) {
        let slope = (wave(x + 16, t) - wave(x - 16, t)) / 32
        let b = b.at(Pt(x, wave(x, t) - 2), angle: atan(slope))
        b.stroke(Outline([.move(Pt(11, -6)), .line(Pt(11, -27))]), RGBA("#8FA5BF"), 1.4)
        b.fill(.box(-13, -17, 18, 12, 3), .linear([Stop(RGBA("#55657A"), 0), Stop(RGBA("#232D3A"), 1)], from: Pt(0, -17), to: Pt(0, -5)))
        b.fill(.box(-9, -14, 5, 5, 1.2), .lamp)
        b.fill(.box(-1.5, -14, 4, 5, 1.2), .lamp)
        b.fill(Outline([.move(Pt(-27, -7)), .line(Pt(27, -7)), .curve(Pt(25, 3), Pt(19, 9), Pt(12, 9)), .line(Pt(-13, 9)), .curve(Pt(-20, 9), Pt(-25, 3), Pt(-27, -7)), .close]),
               .linear([Stop(RGBA("#4A596D"), 0), Stop(RGBA("#10161E"), 1)], from: Pt(0, -7), to: Pt(0, 9)))
        b.stroke(Outline([.move(Pt(-27, -7)), .line(Pt(27, -7))]), RGBA("#C7D6E6", 0.8), 1.2)
        b.light(Pt(-3, -11), 30, RGBA.lamp.alpha(0.4))
        b.fill(.circle(Pt(11, -28), 1.8), RGBA.lamp.lighter(0.4))
        b.light(Pt(11, -28), 15, RGBA.lamp.alpha(0.7))
    }
}
