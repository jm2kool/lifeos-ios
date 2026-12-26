import Foundation

/// The animals you meet. Six body plans, drawn as thin glowing glass, each facing right around (0, 0) at about radius 1.
enum SpeciesArt {
    static func draw(_ b: Brush, _ s: Species, _ t: Double, glow: Double = 1) {
        if s.sea != nil { return NativeArt.draw(b, s.name, RGBA(s.color), t, glow: glow) }
        let c = RGBA(s.color)
        var seed = Seed(UInt64(s.name.unicodeScalars.reduce(7) { $0 &* 31 &+ Int($1.value) } & 0xFFFFFF))
        let v = seed.unit()
        b.light(.zero, 2, c.alpha(0.16 * glow))
        switch s.plan {
        case .jelly: jelly(b, c, t, v)
        case .fish: fish(b, c, t, v, s.name)
        case .eel: eel(b, c, t, v, s.name)
        case .octopus: octopus(b, c, t, v, s.name)
        case .ray: ray(b, c, t, v)
        case .squid: squid(b, c, t, v, s.name)
        }
    }

    private static func glass(_ b: Brush, _ o: Outline, _ c: RGBA, center: Pt = Pt(-0.2, -0.4), radius: Double = 1.5, solid: Double = 0.9) {
        b.fill(o, .radial([Stop(c.lighter(0.45).alpha(solid), 0), Stop(c.darker(0.12).alpha(solid * 0.75), 0.4), Stop(c.darker(0.66).alpha(solid * 0.85), 1)], center: center, radius: radius))
        b.stroke(o, c.lighter(0.5).alpha(0.6), 0.035, glow: true)
    }

    private static func trail(_ n: Int, _ at: (Double) -> Pt) -> [Pt] { (0..<n).map { at(Double($0)) } }

    private static func dot(_ b: Brush, _ p: Pt, _ r: Double, _ c: RGBA, _ k: Double = 1) {
        b.light(p, r * 4, c.alpha(0.5 * k))
        b.fill(.circle(p, r), c.lighter(0.7).alpha(0.4 + 0.6 * k))
    }

    private static func eye(_ b: Brush, _ p: Pt, _ r: Double) {
        b.fill(.circle(p, r), RGBA("#EAF6FF"))
        b.fill(.circle(p + Pt(r * 0.22, 0), r * 0.62), RGBA("#080B11"))
        b.fill(.circle(p + Pt(r * 0.02, -r * 0.24), r * 0.22), .white)
    }

    private static func jelly(_ b: Brush, _ c: RGBA, _ t: Double, _ v: Double) {
        let pulse = sin(t * 1.5), w = 1 + 0.09 * pulse, h = 0.86 - 0.07 * pulse
        for i in 0..<9 {
            let x = (Double(i) - 4) * 0.19 * w, long = 1.5 + 0.8 * sin(Double(i) * 2.3 + v * 6)
            let p = trail(8) { k in Pt(x + sin(t * 1.3 - k * 0.65 + Double(i)) * 0.035 * k, 0.12 + long * k / 7) }
            b.stroke(.smooth(p), .linear([Stop(c.lighter(0.4).alpha(0.65), 0), Stop(c.alpha(0), 1)], from: Pt(0, 0), to: Pt(0, 0.12 + long)), 0.03, glow: true)
        }
        for i in 0..<4 {
            let x = (Double(i) - 1.5) * 0.24
            let p = trail(7) { k in Pt(x + sin(t * 1.1 - k * 0.8 + Double(i) * 1.7) * 0.035 * k, 0.1 + 0.15 * k) }
            b.fill(.ribbon(p, width: { 0.17 * (1 - $0) + 0.02 }), c.lighter(0.25).alpha(0.4), glow: true)
        }
        let dome: [Pt] = [Pt(-w, 0.12), Pt(-0.93 * w, -0.34 * h), Pt(-0.55 * w, -0.86 * h), Pt(0, -1.02 * h), Pt(0.55 * w, -0.86 * h), Pt(0.93 * w, -0.34 * h), Pt(w, 0.12)]
        let hem: [Pt] = [Pt(0.72 * w, 0.03), Pt(0.5 * w, 0.17), Pt(0.25 * w, 0.05), Pt(0, 0.18), Pt(-0.25 * w, 0.05), Pt(-0.5 * w, 0.17), Pt(-0.72 * w, 0.03)]
        let bell = Outline.smooth(dome + hem, closed: true)
        glass(b, bell, c, solid: 0.6)
        for i in 0..<4 {
            let p = Pt((Double(i) - 1.5) * 0.3, -0.36 - 0.1 * cos((Double(i) - 1.5) * 1.1))
            b.stroke(.ellipse(p, 0.12, 0.09), c.lighter(0.6).alpha(0.75), 0.04, glow: true)
        }
        for i in 0..<9 { dot(b, Pt((Double(i) - 4) * 0.225 * w, 0.09), 0.028, c, 0.5 + 0.5 * sin(t * 3 - Double(i) * 0.8)) }
    }

    /// Long point lists are typed and split up like this so the compiler doesn't choke on them.
    private static func fish(_ b: Brush, _ c: RGBA, _ t: Double, _ v: Double, _ name: String) {
        let deep = name == "Hatchetfish" ? 0.86 : name == "Anglerfish" ? 0.8 : name == "Abyssal grenadier" ? 0.44 : 0.4 + v * 0.18
        let long = name == "Abyssal grenadier" ? 1.55 : 1.0
        let wag = sin(t * 4) * 0.13
        // tail
        glass(b, .smooth([Pt(-0.78 * long, 0), Pt(-1.24 * long, -0.36 + wag), Pt(-1.08 * long, wag), Pt(-1.24 * long, 0.36 + wag)], closed: true), c, center: Pt(-0.8 * long, 0), radius: 0.7, solid: 0.55)
        // fins
        glass(b, .smooth([Pt(0.15, -deep * 0.8), Pt(-0.25, -deep - 0.3), Pt(-0.62, -deep * 0.4)], closed: true), c, solid: 0.5)
        if name == "Tripod fish" {
            for (x, l) in [(-0.7, 1.5), (0.25, 1.45), (0.4, 1.5)] { b.stroke(.smooth([Pt(x, 0.2), Pt(x - 0.12, 0.8), Pt(x - 0.2, l)]), c.lighter(0.3).alpha(0.7), 0.035) }
        }
        let body = Outline.smooth([Pt(1.0, 0.03), Pt(0.76, -deep * 0.62), Pt(0.25, -deep), Pt(-0.4, -deep * 0.6), Pt(-0.86 * long, -0.08), Pt(-0.86 * long, 0.08), Pt(-0.35, deep * 0.62),
                                   Pt(0.28, deep), Pt(0.78, deep * 0.62)], closed: true)
        glass(b, body, c)
        glass(b, .smooth([Pt(0.2, 0.08), Pt(-0.16, 0.34 + wag * 0.6), Pt(-0.24, 0.1)], closed: true), c.lighter(0.2), solid: 0.6)
        for i in 0..<6 { dot(b, Pt(0.6 - Double(i) * 0.22, deep * (0.7 - 0.09 * Double(i))), 0.032, c, 0.6 + 0.4 * sin(t * 2.2 - Double(i))) }
        if name == "Barreleye" {
            b.fill(.ellipse(Pt(0.58, -0.3), 0.36, 0.28), RGBA("#D9FFF0", 0.22))
            b.stroke(.ellipse(Pt(0.58, -0.3), 0.36, 0.28), RGBA("#E9FFF6", 0.7), 0.03, glow: true)
            for x in [0.47, 0.7] { b.fill(.ellipse(Pt(x, -0.3), 0.1, 0.13), RGBA("#5BE8A0")); b.fill(.ellipse(Pt(x, -0.38), 0.07, 0.04), RGBA("#0A2A1A")) }
        } else {
            eye(b, Pt(0.58, -0.1), name == "Anglerfish" ? 0.1 : 0.15)
        }
        if name == "Anglerfish" {
            let tip = Pt(1.28 + 0.05 * sin(t * 1.4), -0.62 + 0.06 * cos(t * 1.8))
            b.stroke(.smooth([Pt(0.42, -0.68), Pt(0.72, -1.12), Pt(1.14, -1.04), tip]), c.darker(0.3), 0.045)
            b.light(tip, 0.9, RGBA.lamp.alpha(0.85))
            b.fill(.circle(tip, 0.095), RGBA("#FFF3CF"))
            b.stroke(.smooth([Pt(1.0, 0.1), Pt(0.7, 0.3), Pt(0.36, 0.28)]), RGBA("#1B0E06"), 0.05)
            for i in 0..<5 { let x = 0.92 - Double(i) * 0.12; b.fill(.polygon([Pt(x, 0.18), Pt(x - 0.07, 0.2), Pt(x - 0.03, 0.02)]), RGBA("#FFF6E2", 0.9)) }
        } else {
            b.stroke(.smooth([Pt(0.98, 0.1), Pt(0.84, 0.17), Pt(0.74, 0.13)]), RGBA("#0B1118", 0.7), 0.03)
        }
    }

    private static func eel(_ b: Brush, _ c: RGBA, _ t: Double, _ v: Double, _ name: String) {
        let p = trail(14) { i in
            let k = i / 13
            return Pt(0.9 - k * 2.9, sin(t * 2 - k * 6.2) * (0.05 + 0.3 * k))
        }
        let gulper = name == "Gulper eel"
        glass(b, .ribbon(p, width: { k in (gulper ? 0.5 : 0.36) * (1 - k * 0.94) * (k < 0.06 ? 0.75 : 1) }), c, center: Pt(0.6, -0.1), radius: 2.6)
        for i in stride(from: 1, to: 13, by: 1) { dot(b, p[i] + Pt(0, 0.02), 0.026, c, 0.5 + 0.5 * sin(t * 3 - Double(i) * 0.7)) }
        let h = p[0]
        if gulper {
            let gape = 0.42 + 0.12 * sin(t * 0.8)
            b.fill(.smooth([h + Pt(0.5, -0.12), h + Pt(0.05, -0.26), h + Pt(-0.4, 0), h + Pt(-0.05, gape + 0.18), h + Pt(0.42, gape)], closed: true), RGBA("#120A20", 0.95))
            glass(b, .smooth([h + Pt(0.56, -0.1), h + Pt(0.1, -0.28), h + Pt(-0.45, -0.05), h + Pt(-0.1, gape + 0.24), h + Pt(0.46, gape), h + Pt(0.02, gape - 0.02), h + Pt(-0.2, 0.06)], closed: true), c)
            eye(b, h + Pt(0.34, -0.13), 0.06)
        } else {
            glass(b, .smooth([h + Pt(0.42, 0.03), h + Pt(0.16, -0.21), h + Pt(-0.28, -0.17), h + Pt(-0.28, 0.17), h + Pt(0.16, 0.2)], closed: true), c)
            eye(b, h + Pt(0.12, -0.05), 0.08)
            if name == "Stoplight loosejaw" { dot(b, h + Pt(0.08, 0.1), 0.055, RGBA("#FF3B2F")) }
        }
    }

    private static func octopus(_ b: Brush, _ c: RGBA, _ t: Double, _ v: Double, _ name: String) {
        let pulse = 0.5 + 0.5 * sin(t * 1.4)
        let webbed = name == "Vampire squid" || name == "Dumbo octopus"
        let arms = (0..<7).map { i -> [Pt] in
            let k = Double(i) - 3, spread = 0.24 + 0.13 * pulse
            let long = 1.12 - 0.22 * pulse - abs(k) * 0.09
            return trail(7) { j in
                let q = j / 6
                let x = k * (0.13 + spread * q) + sin(t * 1.7 - q * 3 + k) * 0.09 * q
                return Pt(x, 0.22 + q * long)
            }
        }
        if webbed {
            let hem = arms.map { $0[4] }
            var skirt = [Pt(-0.5, 0.05)]
            for (i, h) in hem.enumerated() { skirt.append(h); if i < hem.count - 1 { skirt.append((h + hem[i + 1]) * 0.5 + Pt(0, -0.13)) } }
            glass(b, .smooth(skirt + [Pt(0.5, 0.05)], closed: true), c.darker(0.12), center: Pt(0, 0.1), radius: 1.2, solid: 0.7)
        }
        for a in arms { b.fill(.ribbon(a, width: { 0.2 * (1 - $0) + 0.03 }), .linear([Stop(c.lighter(0.1).alpha(0.85), 0), Stop(c.lighter(0.4).alpha(0.4), 1)], from: Pt(0, 0.2), to: Pt(0, 1.3))) }
        if name == "Dumbo octopus" || name == "Unnamed, round" {
            for s in [-1.0, 1.0] {
                let f = b.at(Pt(s * 0.52, -0.55), angle: s * (-0.35 + 0.5 * sin(t * 2.2)), flip: s < 0)
                glass(f, .smooth([Pt(0, -0.14), Pt(0.4, -0.3), Pt(0.62, 0), Pt(0.36, 0.2), Pt(0, 0.12)], closed: true), c.lighter(0.1), center: Pt(0.1, 0), radius: 0.7)
            }
        }
        glass(b, .smooth([Pt(-0.56, 0.22), Pt(-0.7, -0.28), Pt(-0.42, -0.86), Pt(0, -1.0), Pt(0.42, -0.86), Pt(0.7, -0.28), Pt(0.56, 0.22), Pt(0, 0.4)], closed: true), c, solid: name == "Glass octopus" ? 0.45 : 0.92)
        for s in [-1.0, 1.0] { eye(b, Pt(s * 0.3, -0.06), 0.15) }
        for i in 0..<6 { dot(b, Pt(cos(Double(i) * 1.05) * 0.38, -0.52 + sin(Double(i) * 1.05) * 0.2), 0.026, c, 0.5 + 0.5 * sin(t * 2.4 + Double(i))) }
    }

    private static func ray(_ b: Brush, _ c: RGBA, _ t: Double, _ v: Double) {
        let f = sin(t * 1.5) * 0.36, g = sin(t * 1.5 - 0.7) * 0.26
        let tail = trail(7) { i in Pt(-0.8 - i * 0.2, 0.05 + sin(t * 1.5 - i * 0.5) * 0.04 * i) }
        b.stroke(.smooth(tail), c.lighter(0.2).alpha(0.8), 0.05)
        glass(b, .smooth([Pt(0.95, 0), Pt(0.5, -0.24 - g * 0.3), Pt(0.05, -0.92 - f), Pt(-0.36, -1.12 - f * 1.3), Pt(-0.4, -0.5 - g), Pt(-0.86, 0), Pt(-0.4, 0.42 + g * 0.5), Pt(-0.2, 0.74 + f * 0.6),
                          Pt(0.12, 0.6 + f * 0.5), Pt(0.5, 0.22)], closed: true), c, center: Pt(0.2, -0.1), radius: 1.4)
        for i in 0..<7 { dot(b, Pt(0.55 - Double(i) * 0.18, -0.02), 0.026, c, 0.5 + 0.5 * sin(t * 2.4 - Double(i) * 0.7)) }
        eye(b, Pt(0.62, -0.1), 0.07)
    }

    private static func squid(_ b: Brush, _ c: RGBA, _ t: Double, _ v: Double, _ name: String) {
        // swims upright, arms trailing below
        let long = name == "Bigfin squid" ? 2.9 : 1.25
        for i in 0..<8 {
            let k = Double(i) - 3.5
            let reach = long * (0.8 + 0.2 * abs(sin(k * 2)))
            let p = trail(9) { j in
                let q = j / 8
                let elbow = name == "Bigfin squid" ? min(1, q * 5) * 0.2 * k : 0.09 * k * (1 + q)
                return Pt(elbow + sin(t * 1.5 - q * 4 + k) * 0.08 * q, 0.42 + q * reach)
            }
            b.stroke(.smooth(p), .linear([Stop(c.lighter(0.2).alpha(0.9), 0), Stop(c.lighter(0.4).alpha(0.25), 1)], from: Pt(0, 0.4), to: Pt(0, 0.4 + long)), 0.055)
            if name != "Bigfin squid" { dot(b, p[8], 0.045, c, 0.6 + 0.4 * sin(t * 3 + k)) }
        }
        let flap = 0.1 * sin(t * 2.8)
        let wing = name == "Bigfin squid" ? 0.85 : 0.52
        for s in [-1.0, 1.0] {
            glass(b, .smooth([Pt(s * 0.16, -1.02), Pt(s * wing, -0.86 + flap), Pt(s * (wing * 0.8), -0.4 - flap), Pt(s * 0.24, -0.34)], closed: true), c.lighter(0.1), center: Pt(0, -0.7), radius: 0.9, solid: 0.65)
        }
        glass(b, .smooth([Pt(0, -1.2), Pt(0.27, -0.8), Pt(0.33, -0.2), Pt(0.26, 0.24), Pt(0.2, 0.46), Pt(-0.2, 0.46), Pt(-0.26, 0.24), Pt(-0.33, -0.2), Pt(-0.27, -0.8)], closed: true), c)
        eye(b, Pt(-0.2, 0.28), name == "Strawberry squid" ? 0.17 : 0.11)
        eye(b, Pt(0.2, 0.28), name == "Strawberry squid" ? 0.08 : 0.11)
        for i in 0..<5 { dot(b, Pt(sin(Double(i) * 2.4) * 0.14, -0.85 + Double(i) * 0.2), 0.026, c, 0.5 + 0.5 * sin(t * 2 + Double(i))) }
    }
}
