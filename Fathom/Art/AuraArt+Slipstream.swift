import Foundation

/// What the sub leaves behind: it hangs in the water where it was dropped, and streams upwards on the way down. The shoal is different, they
/// stay and swim after it.
struct Slipstream {
    private struct Bit { var at: Pt, speed: Pt, r: Double, hue: Double, age = 0.0, life: Double, spin: Double }
    private struct Fry { var at: Pt, speed = Pt.zero, way = 1.0, hue: Double, r: Double }
    private var key: String?
    private var bits: [Bit] = []
    private var shoal: [Fry] = []
    private var due = 0.0, strength = 1.0, side = -1.0

    mutating func step(to want: String?, from sub: Pt, _ scale: Double, speed: Pt, sinking: Bool, resting: Bool, _ dt: Double, _ t: Double, surface: Double, calm: Bool, _ dice: inout Seed) {
        if want != key { key = want; bits = []; shoal = [] }
        guard key != nil else { return }
        strength += ((resting ? 0.3 : sinking ? 0.6 : 1) - strength) * min(1, dt * 2)
        if key == "minifish" { return swim(sub, scale, speed, sinking, dt, t, calm, &dice) }
        let pace = speed.length
        for i in bits.indices {
            bits[i].age += dt
            bits[i].speed = bits[i].speed * (1 - min(1, dt * 1.5)) + Pt(0, (sinking ? -58 : -16) * min(1, dt * 1.5))
            bits[i].at = bits[i].at + (bits[i].speed + Pt(sin(t * 2.2 + bits[i].hue * 20) * 9, 0)) * dt
        }
        bits.removeAll { $0.age > $0.life || $0.at.y < surface + 6 }
        guard !calm, !resting else { return }
        // A few now and then when it hangs still, plenty when it's thrown about.
        due += dt * (sinking ? 4 : 1.3 + min(14, pace * 0.035))
        while due >= 1 {
            due -= 1
            guard bits.count < 24 else { continue }
            let s = dice.unit() < 0.5 ? -1.0 : 1
            let at = pace > 60 ? speed.unit * -0.9 + Pt(dice.range(-0.5...0.5), dice.range(-0.5...0.5)) : Pt(s * dice.range(0.85...1.5), dice.range(-0.75 ... -0.1))
            bits.append(Bit(at: sub + at * scale, speed: speed * 0.12 + Pt(dice.range(-12...12), dice.range(-14...2)), r: scale * dice.range(0.1...0.19), hue: dice.unit(), life: dice.range(1.5...2.5), spin: dice.range(-0.5...0.5)))
        }
    }

    /// They keep their places in a loose shoal, always a little late.
    private mutating func swim(_ sub: Pt, _ scale: Double, _ speed: Pt, _ sinking: Bool, _ dt: Double, _ t: Double, _ calm: Bool, _ dice: inout Seed) {
        if shoal.isEmpty { shoal = (0..<9).map { _ in Fry(at: sub + Pt(dice.range(-3 ... -1.6), dice.range(-0.8...0.8)) * scale, hue: dice.unit(), r: scale * dice.range(0.1...0.16)) } }
        if abs(speed.x) > 40 { side = speed.x < 0 ? 1 : -1 }
        for i in shoal.indices {
            let f = Double(i), sway = calm ? 0.0 : 1, a = t * 0.55 * sway + f * 0.7
            // Round and round above it on the way down, strung out behind it the rest of the time.
            let behind = Pt(side * (1.55 + 0.24 * Double(i % 5)) + 0.12 * sin(t * 0.8 + f) * sway, 0.42 * Double(i % 3) - 0.75 + 0.3 * Double(i / 5) + 0.09 * sin(t * 1.3 + f * 2) * sway)
            let spot = sinking ? Pt(cos(a) * 1.75, -0.55 + sin(a) * 0.5) : behind, k = 9.0 + 5 * shoal[i].hue
            shoal[i].speed = shoal[i].speed + ((sub + spot * scale - shoal[i].at) * k - shoal[i].speed * (2 * k.squareRoot() * 0.8)) * dt
            shoal[i].at = shoal[i].at + shoal[i].speed * dt
            // Facing where they're going, and the sub when they aren't going anywhere.
            let x = abs(shoal[i].speed.x) > 14 ? shoal[i].speed.x : sub.x - shoal[i].at.x
            shoal[i].way += ((x < 0 ? -1 : 1) - shoal[i].way) * min(1, dt * 6)
        }
    }

    func draw(_ b: Brush, _ t: Double) {
        guard let key else { return }
        for m in bits {
            let k = min(1, m.age * 5) * min(1, (m.life - m.age) * 1.6) * strength
            AuraArt.one(b.at(m.at, scale: m.r * (0.7 + 0.3 * min(1, m.age * 3)), angle: m.spin * sin(m.age * 2 + m.hue * 6)), key, m.hue, k, t)
        }
        for f in shoal {
            let back = f.way < 0, tip = max(-0.5, min(0.5, f.speed.y * 0.006))
            AuraArt.one(b.at(f.at, scale: f.r, angle: back ? -tip : tip, flip: back), key, f.hue, strength, t)
        }
    }
}
