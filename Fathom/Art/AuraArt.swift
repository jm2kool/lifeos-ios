import Foundation

/// The elements that go round the sub, and what it leaves behind it.
enum AuraArt {
    /// One on its own for the shop, about radius 1.
    static func icon(_ b: Brush, _ key: String, _ t: Double) {
        if Ware.named(key)?.slot == .trail { return trailIcon(b, key, t) }
        let n = b.at(Pt(0, 0.04), scale: 0.5)
        draw(n, key, t, front: false)
        SubArt.draw(n, t, .init(lamp: 0.6, cone: 0, simple: true))
        draw(n, key, t, front: true)
    }

    private static func trailIcon(_ b: Brush, _ key: String, _ t: Double) {
        for (i, p) in [(Pt(-0.52, 0.5), 0.24), (Pt(0.42, 0.42), 0.3), (Pt(-0.26, -0.1), 0.36), (Pt(0.5, -0.38), 0.22), (Pt(-0.5, -0.62), 0.18)].enumerated() {
            let f = Double(i)
            one(b.at(p.0 + Pt(0, 0.04 * sin(t * 1.6 + f)), scale: p.1, angle: key == "minifish" ? 0 : 0.2 * sin(f * 2.3)), key, (f * 0.4).truncatingRemainder(dividingBy: 1), 1, t)
        }
    }

    /// The same number between 0 and 1 for the same speck, every time.
    static func any(_ f: Double) -> Double { let x = sin(f * 12.9898 + 4.1) * 43758.5453; return x - x.rounded(.down) }

    // MARK: Round it

    /// Round a hull of radius 1 at (0, 0). Half of each goes behind the sub and half in front, and nothing in front covers the window for long.
    static func draw(_ b: Brush, _ key: String, _ t: Double, front: Bool) {
        switch key {
        case "bubblering": rings(b, t, front)
        case "ember": ember(b, t, front)
        case "frost": frost(b, t, front)
        case "storm": storm(b, t, front)
        case "blossom": blossom(b, t, front)
        case "aurora": aurora(b, t, front)
        case "galaxy": galaxy(b, t, front)
        case "whirlpool": whirlpool(b, t, front)
        default: break
        }
    }

    /// Smoke rings of air, sliding up over the sub and opening out.
    private static func rings(_ b: Brush, _ t: Double, _ front: Bool) {
        for i in 0..<3 {
            let q = (t * 0.13 + Double(i) / 3).truncatingRemainder(dividingBy: 1), k = pow(sin(.pi * q), 0.8)
            let rx = 1.3 + 0.55 * q, ry = rx * 0.24, y = 1.25 - 2.5 * q, from = front ? 0 : Double.pi
            // Thinner as it goes past your window.
            let clear = front ? 1 - 0.6 * max(0, 1 - abs(y + ry) / 0.65) : 1
            let n = b.at(Pt(0, y), angle: 0.13 * sin(t * 0.5 + Double(i) * 2), strength: clear)
            let o = Outline.smooth((0...12).map { j -> Pt in
                let a = from + .pi * Double(j) / 12, wob = 1 + 0.02 * sin(a * 6 + t * 2.4 + Double(i))
                return Pt(cos(a) * rx * wob, sin(a) * ry * wob)
            })
            n.stroke(o, RGBA("#8FDCFF", 0.2 * k), 0.24, glow: true)
            n.stroke(o, RGBA("#C9F0FF", 0.34 * k), 0.12, glow: true)
            n.stroke(o, RGBA("#FFFFFF", (front ? 0.8 : 0.4) * k), 0.028, glow: true)
            // Little ones that got left behind.
            let loose = (0..<4).map { j -> Outline in
                let f = Double(i * 7 + j), a = from + .pi * (Double(j) + any(f)) / 4
                return .circle(Pt(cos(a) * rx * 1.08, sin(a) * ry + 0.24 + 0.2 * any(f + 30)), 0.035 + 0.035 * any(f + 60))
            }
            n.stroke(CabinRooms.all(loose), RGBA("#DDF6FF", 0.7 * k), 0.018)
        }
    }

    private static func ember(_ b: Brush, _ t: Double, _ front: Bool) {
        if !front {
            b.light(Pt(0, -0.2), 2.3, RGBA("#FF6A2A", 0.42 + 0.05 * sin(t * 5)))
            // Three coats of flame, each shorter and hotter, all licking upwards off the hull.
            for (c, long, wide, seed) in [(RGBA("#D93A17", 0.75), 1.0, 0.3, 0.0), (RGBA("#FF8A2A", 0.85), 0.72, 0.24, 9.0), (RGBA("#FFD968", 0.95), 0.42, 0.18, 21.0)] {
                let tongues = (0..<15).map { i -> Outline in
                    let f = Double(i), out = Pt.polar(.pi * (0.82 + 1.36 * f / 14), 1), root = out * 0.93
                    let lick = long * (0.6 + 0.24 * sin(t * (3.1 + any(f + seed)) + f * 2.4 + seed) + 0.2 * any(f + seed * 2))
                    let bend = 0.12 * sin(t * 2.6 + f * 1.7 + seed)
                    let tip = root + Pt(out.x * lick * 0.5 + bend, out.y * lick * 0.35 - lick * 0.75), side = Pt(-out.y, out.x) * wide
                    let foot = root - out * 0.15, mid = root + (tip - root) * 0.4
                    return .smooth([foot + side, mid + side * 0.72, tip, mid - side * 0.72, foot - side], closed: true)
                }
                b.fill(CabinRooms.all(tongues), .radial([Stop(c, 0), Stop(c, 0.52), Stop(c.alpha(0.55), 0.76), Stop(c.alpha(0), 1)], center: Pt(0, -0.25), radius: 1.05 + long * 0.95))
            }
        }
        var hot: [Outline] = []
        for i in 0..<16 where (i % 2 == 0) == front {
            let f = Double(i), q = (t * (0.22 + 0.16 * any(f)) + any(f + 40)).truncatingRemainder(dividingBy: 1)
            let p = Pt((any(f + 80) - 0.5) * 2.5 + 0.14 * sin(t * 2 + f), 0.9 - 3.1 * q)
            guard !front || abs(p.x) > 0.7 || p.y < -0.75 else { continue }
            hot.append(.circle(p, 0.04 * (1 - q) + 0.008))
        }
        b.fill(CabinRooms.all(hot), RGBA("#FFC766", 0.95), glow: true)
    }

    private static func frost(_ b: Brush, _ t: Double, _ front: Bool) {
        if !front {
            b.light(.zero, 2.2, RGBA("#7CCBFF", 0.36))
            // A crown of crystals grown out of the hull. One side of each is in the light.
            var lit: [Outline] = [], dim: [Outline] = []
            for i in 0..<22 {
                let f = Double(i), long = 1.16 + 0.44 * any(f + 9) + 0.03 * sin(t * 0.8 + f), w = 0.075 + 0.05 * any(f + 30)
                let d = Pt.polar(f / 22 * 2 * .pi + 0.12 * (any(f) - 0.5), 1), e = Pt(-d.y, d.x), m = d * (long - 0.14)
                lit.append(.polygon([d * 0.9, m + e * w, d * long]))
                dim.append(.polygon([d * 0.9, m - e * w, d * long]))
            }
            b.fill(CabinRooms.all(dim), RGBA("#5FA9DA", 0.72)); b.fill(CabinRooms.all(lit), RGBA("#E2F7FF", 0.86))
        } else {
            // Rime on the hull itself.
            b.stroke(.arc(.zero, 0.93, .pi * 1.06, .pi * 1.94), RGBA("#F2FCFF", 0.4), 0.12)
            b.stroke(.arc(.zero, 0.97, .pi * 1.02, .pi * 1.98), RGBA("#FFFFFF", 0.65), 0.05)
        }
        for i in 0..<8 {
            let f = Double(i), a = t * (0.22 + 0.06 * any(f)) + f * 0.785
            guard (sin(a) > 0) == front else { continue }
            let near = 0.6 + 0.4 * sin(a), r = 1.75 + 0.35 * any(f + 3)
            let p = Pt(cos(a) * r, sin(a) * 0.55 + (any(f + 17) - 0.5) * 2 + 0.08 * sin(t + f))
            // These keep off your window.
            guard !front || (p - Pt(0, -0.02)).length > 0.72 else { continue }
            flake(b.at(p, scale: (0.11 + 0.08 * any(f + 5)) * (0.75 + 0.4 * near), angle: t * 0.3 + f), i, RGBA("#CDEFFF", 0.55 + 0.4 * near))
        }
    }

    /// Six arms, and no two flakes alike.
    private static func flake(_ b: Brush, _ n: Int, _ c: RGBA) {
        let barb = 0.36 + 0.28 * any(Double(n) + 60), at = 0.42 + 0.2 * any(Double(n) + 70)
        var l: [(Pt, Pt)] = []
        for i in 0..<6 {
            let a = Double(i) * .pi / 3, d = Pt.polar(a, 1)
            l += [(.zero, d), (d * at, d * at + .polar(a + 0.9, barb)), (d * at, d * at + .polar(a - 0.9, barb))]
            if n % 2 == 0 { l += [(d * 0.78, d * 0.78 + .polar(a + 0.9, 0.2)), (d * 0.78, d * 0.78 + .polar(a - 0.9, 0.2))] }
        }
        b.stroke(CabinRooms.lines(l), c, 0.13)
    }

    private static func storm(_ b: Brush, _ t: Double, _ front: Bool) {
        let c = RGBA("#8FC8FF"), violet = RGBA("#9A7BFF")
        if !front {
            b.light(.zero, 2.3, violet.alpha(0.42 + 0.08 * sin(t * 2.3)))
        }
        // Each bolt jumps, holds for a moment, and fades before it jumps again. Soft on purpose: nothing here ever flashes.
        for i in 0..<6 where (i % 2 == 0) == front {
            let f = Double(i), clock = t * 0.75 + f * 0.37, n = clock.rounded(.down), q = clock - n, k = min(1, q * 7) * pow(1 - q, 0.8)
            var s = Seed(UInt64(bitPattern: Int64(n) &* 31 &+ Int64(i)))
            let from = s.range(0...6.28), long = s.range(0.8...1.5) * (s.unit() < 0.5 ? -1 : 1), high = s.range(0.16...0.5)
            let p = (0...9).map { j -> Pt in
                let u = Double(j) / 9
                return .polar(from + long * u, 1.06 + high * sin(.pi * u) + (j == 0 || j == 9 ? 0 : s.range(-0.1...0.1)))
            }
            let m = p[4 + Int(s.unit() * 2)], out = m.unit, along = Pt(-out.y, out.x)
            let fork = [m, m + out * 0.18 + along * 0.13, m + out * 0.32 + along * 0.05, m + out * 0.52 + along * 0.16]
            let bolt = Outline([p, fork].flatMap { l in [.move(l[0])] + l.dropFirst().map { .line($0) } })
            b.stroke(bolt, violet.alpha(0.42 * k), 0.17, glow: true)
            b.stroke(bolt, c.alpha(0.8 * k), 0.065, glow: true)
            b.stroke(bolt, RGBA("#F4FAFF", k), 0.026)
        }
    }

    private static let leaf = Outline([.move(Pt(0, 1)), .curve(Pt(-0.95, 0.3), Pt(-0.75, -0.9), Pt(-0.14, -0.95)), .line(Pt(0, -0.72)), .line(Pt(0.14, -0.95)), .curve(Pt(0.75, -0.9), Pt(0.95, 0.3), Pt(0, 1)), .close])
    private static let pinks = ["#FFC2DA", "#FF9CC4", "#FFE3EE"].map { RGBA($0) }

    private static func blossom(_ b: Brush, _ t: Double, _ front: Bool) {
        if !front { b.light(.zero, 2.2, RGBA("#FF8FC0", 0.28)) }
        // A slow whirl of petals, tumbling as they go round.
        for i in 0..<26 {
            let f = Double(i), a = t * (0.32 + 0.14 * any(f)) + any(f + 20) * 6.28
            guard (sin(a) > 0) == front else { continue }
            let near = 0.5 + 0.5 * sin(a), r = 1.3 + 0.95 * any(f + 50), high = (any(f + 90) - 0.5) * 2.1
            let p = Pt(cos(a) * r, sin(a) * 0.5 + high - cos(a) * 0.3 + 0.07 * sin(t * 1.4 + f))
            // Petals don't drift across your window.
            guard !front || (p - Pt(0, -0.02)).length > 0.62 else { continue }
            b.at(p, scale: 0.09 + 0.055 * near, angle: t * 0.7 + f * 1.3, squash: 1 + 1.4 * pow(sin(t * 0.9 + f), 2)).fill(leaf, pinks[i % 3].darker(0.32 * (1 - near)).alpha(0.96))
        }
        // And whole flowers resting on the hull.
        guard front else { return }
        for (a, s) in [(-2.5, 0.19), (-2.18, 0.13), (0.72, 0.17), (0.98, 0.11)] {
            let n = b.at(.polar(a, 0.9), scale: s, angle: a + 0.08 * sin(t * 0.8 + a))
            for j in 0..<5 { let g = Double(j) * 2 * .pi / 5; n.at(.polar(g, 0.58), scale: 0.56, angle: g + .pi / 2).fill(leaf, pinks[j % 2 == 0 ? 2 : 0]) }
            n.fill(.circle(.zero, 0.2), RGBA("#F2C14E"))
        }
    }

    private static let sky = [RGBA("#5CF2B0"), RGBA("#4FD9E8"), RGBA("#9A7BFF"), RGBA("#F07BD0")]

    private static func aurora(_ b: Brush, _ t: Double, _ front: Bool) {
        // Curtains hung on a ring round the sub. The near side is short, so you can see in.
        for band in 0..<(front ? 1 : 2) {
            let g = Double(band), rx = 1.75 + 0.4 * g, ry = 0.42 + 0.1 * g, n = front ? 20 : 30 - 6 * band, from = front ? 0 : Double.pi
            func foot(_ j: Int) -> Pt {
                let a = from + .pi * Double(j) / Double(n)
                return Pt(cos(a) * (rx + 0.1 * sin(a * 5 + t * 0.6 + g)), sin(a) * ry + 0.62 - 0.2 * g + 0.1 * sin(a * 4 - t * 0.7 + g * 2))
            }
            // Each strip shares its edges with the next, so the hem and the top both run smoothly.
            func high(_ j: Int) -> Pt { let u = Double(j) / Double(n); return Pt(0, (front ? -0.55 : -1.9) * (0.66 + 0.34 * sin(u * 9 + t * 0.9 + g * 3))) }
            for j in 0..<n {
                let u = (Double(j) + 0.5) / Double(n), p = foot(j), q = foot(j + 1), up = high(j), next = high(j + 1), mid = (p + q) * 0.5
                let k = (front ? 0.36 : 0.74) * pow(sin(.pi * u), 0.7) * (0.74 + 0.26 * sin(u * 10 - t * 1.3 + g))
                let c = sky[band].mix(sky[band + 1], u), d = sky[2].mix(sky[3], u)
                // The colours lie along the hem, or every strip would start at a different height.
                let along = q - p, tall = (up + next) * 0.48, long = max(0.0001, along.x * along.x + along.y * along.y)
                let slip = (tall.x * along.x + tall.y * along.y) / long, top = tall - along * slip
                b.fill(.polygon([p, q, q + next, p + up]), .linear([Stop(c.alpha(0), 0), Stop(c.alpha(k * 0.6), 0.12), Stop(c.alpha(k), 0.25), Stop(d.alpha(k * 0.4), 0.58), Stop(d.alpha(0), 1)], from: mid, to: mid + top), glow: true)
            }
        }
    }

    private static func galaxy(_ b: Brush, _ t: Double, _ front: Bool) {
        let disc = b.at(.zero, angle: -0.32), flat = 0.36
        if !front { b.light(.zero, 2.5, RGBA("#8A63E8", 0.42)) }
        // Two arms winding out, all of it turning, the middle faster than the edge.
        var dots: [[Outline]] = [[], [], []]
        for i in 0..<130 {
            let f = Double(i), r = 1.2 + 1.3 * pow(any(f), 0.75), a = (i % 2 == 0 ? 0 : .pi) + r * 2.2 + (any(f + 200) - 0.5) * 1.3 - t * 0.34 / r.squareRoot()
            guard (sin(a) > 0) == front else { continue }
            dots[i % 3].append(.circle(Pt(cos(a) * r, sin(a) * r * flat + (any(f + 400) - 0.5) * 0.12), 0.012 + 0.022 * pow(any(f + 300), 3)))
        }
        for (d, c) in zip(dots, ["#FFFFFF", "#A9C4FF", "#FFB8E8"]) { disc.fill(CabinRooms.all(d), RGBA(c, 0.95), glow: true) }
        for i in 0..<5 {
            let f = Double(i), a = f * 1.26 + 0.4 - t * 0.2, r = 1.5 + 0.18 * f
            if (sin(a) > 0) == front { ThingArt.glint(disc, Pt(cos(a) * r, sin(a) * r * flat), 0.13 + 0.03 * sin(t * 1.7 + f * 2), 0.9) }
        }
        // One planet, with a ring of its own.
        let a = 2.4 - t * 0.17
        if (sin(a) > 0) == front {
            let n = disc.at(Pt(cos(a) * 2, sin(a) * 2 * flat), scale: 0.16)
            n.fill(.circle(.zero, 1), ThingArt.ball(RGBA("#FFB07A"), .zero, 1)); n.stroke(.ellipse(Pt(0, 0.05), 1.75, 0.42), RGBA("#FFE3C0", 0.9), 0.17)
        }
    }

    /// Water going round and round, wide at the top and narrow at the foot.
    private static func whirlpool(_ b: Brush, _ t: Double, _ front: Bool) {
        if !front { b.light(Pt(0, 0.1), 2.1, RGBA("#3FC6E8", 0.3)) }
        for i in 0..<7 {
            let f = Double(i), q = f / 6, rx = 1.95 - 1.15 * q, ry = rx * 0.2, y = -1.15 + 2.5 * q, spin = t * (1.1 + 0.9 * q) + f * 0.9
            // It goes thin across your window.
            let clear = front ? 1 - 0.7 * max(0, 1 - abs(y + ry) / 0.6) : 0.75
            let n = b.at(Pt(0.06 * sin(t * 0.9 + f * 0.7), y), strength: clear)
            for j in 0..<2 {
                let a = spin + Double(j) * .pi, long = 2.2
                let p = (0...8).map { m -> Pt in let s = a + long * Double(m) / 8; return Pt(cos(s) * rx, sin(s) * ry) }
                // Only the part of it on this side, fading out at both ends.
                for m in 0..<8 where (p[m].y + p[m + 1].y > 0) == front {
                    let k = sin(.pi * (Double(m) + 0.5) / 8)
                    n.stroke(CabinRooms.lines([(p[m], p[m + 1])]), RGBA("#7FE3F5", 0.5 * k), 0.1 * k + 0.02, glow: true)
                    n.stroke(CabinRooms.lines([(p[m], p[m + 1])]), RGBA("#F0FDFF", 0.85 * k), 0.026, glow: true)
                }
                let drop = p[8] + Pt(0, -0.07)
                if (drop.y > 0) == front { n.fill(.circle(drop, 0.032), RGBA("#FFFFFF", 0.85)) }
            }
        }
    }

    // MARK: Behind it

    private static let hearts = ["#FF7F9F", "#FFB0C4", "#FF6A86"].map { RGBA($0) }, dust = ["#FFE9A8", "#FFFFFF", "#9FD8FF"].map { RGBA($0) }
    private static let notes = ["#FFD27A", "#8FE9DC", "#C9B0FF"].map { RGBA($0) }, scales = ["#FF9A5C", "#FFD36A", "#7FDCF2"].map { RGBA($0) }

    /// One heart, star, note or fish, around (0, 0), about radius 1. `hue`, 0 to 1, picks which.
    static func one(_ b: Brush, _ key: String, _ hue: Double, _ k: Double, _ t: Double) {
        let i = Int(hue * 3) % 3
        switch key {
        case "hearts":
            let c = hearts[i]
            b.fill(SubDecor.heart, .radial([Stop(c.alpha(0.25 * k), 0), Stop(c.alpha(0.6 * k), 0.75), Stop(c.lighter(0.3).alpha(0.8 * k), 1)], center: Pt(0, -0.05), radius: 1.05))
            b.stroke(SubDecor.heart, c.lighter(0.55).alpha(0.9 * k), 0.09)
            b.fill(.ellipse(Pt(-0.48, -0.36), 0.13, 0.17), RGBA.white.alpha(0.9 * k))
        case "stardust":
            let c = dust[i], r = 0.75 + 0.25 * sin(t * 4 + hue * 40)
            b.light(.zero, 1.5, c.alpha(0.45 * k))
            b.fill(SubDecor.star(.zero, r, 0.2), c.lighter(0.3).alpha(k), glow: true)
        case "musicnotes":
            let c = notes[i].alpha(k)
            if i == 1 {
                b.fill(CabinRooms.all([.ellipse(Pt(-0.55, 0.62), 0.3, 0.22), .ellipse(Pt(0.5, 0.46), 0.3, 0.22)]), c)
                b.stroke(CabinRooms.lines([(Pt(-0.29, 0.6), Pt(-0.29, -0.66)), (Pt(0.76, 0.44), Pt(0.76, -0.82))]), c, 0.13)
                b.fill(.polygon([Pt(-0.355, -0.74), Pt(0.825, -0.92), Pt(0.825, -0.62), Pt(-0.355, -0.44)]), c)
            } else {
                b.fill(.ellipse(Pt(-0.2, 0.62), 0.36, 0.27), c)
                b.stroke(.smooth([Pt(0.12, 0.58), Pt(0.12, -0.9), Pt(0.42, -0.5), Pt(0.52, -0.08)]), c, 0.13)
            }
        case "goldtrail":
            // A coin, turning over.
            let w = max(0.14, abs(cos(t * 2.6 + hue * 21))), c = RGBA("#F2B93B").alpha(k)
            b.light(.zero, 1.5, RGBA("#FFC94F", 0.3 * k))
            b.fill(.ellipse(Pt(0.1, 0), 0.8 * w, 0.8), c.darker(0.45)); b.fill(.ellipse(.zero, 0.8 * w, 0.8), .linear([Stop(c.lighter(0.55), 0), Stop(c, 0.55), Stop(c.darker(0.3), 1)], from: Pt(-0.4, -0.8), to: Pt(0.4, 0.8)))
            b.stroke(.ellipse(.zero, 0.58 * w, 0.58), c.darker(0.3), 0.08)
        case "comet":
            let c = RGBA(["#BFF4FF", "#FFFFFF", "#9FB8FF"][i])
            b.light(.zero, 1.7, c.alpha(0.55 * k))
            b.fill(.smooth([Pt(-0.3, 0.12), Pt(-0.1, -0.9), Pt(0, -1.9), Pt(0.1, -0.9), Pt(0.3, 0.12), Pt(0, 0.36)], closed: true), .linear([Stop(c.alpha(0), 0), Stop(c.alpha(0.9 * k), 1)], from: Pt(0, -1.9), to: Pt(0, 0.2)), glow: true)
            b.fill(SubDecor.star(Pt(0, 0.08), 0.5 + 0.08 * sin(t * 5 + hue * 30), 0.22), c.lighter(0.5).alpha(k), glow: true)
        default:
            // A small fish, facing right.
            let c = scales[i], wag = 0.24 * sin(t * 9 + hue * 30)
            b.fill(.polygon([Pt(-0.5, 0), Pt(-1.02, -0.42 + wag), Pt(-0.86, wag * 0.6), Pt(-1.02, 0.42 + wag)]), c.darker(0.12).alpha(k))
            b.fill(.smooth([Pt(-0.62, 0), Pt(-0.1, -0.4), Pt(0.5, -0.32), Pt(0.86, 0.02), Pt(0.5, 0.32), Pt(-0.1, 0.38)], closed: true), .linear([Stop(c.lighter(0.35).alpha(k), 0), Stop(c.darker(0.2).alpha(k), 1)], from: Pt(0, -0.4), to: Pt(0, 0.4)))
            b.fill(.circle(Pt(0.5, -0.06), 0.1), RGBA("#14161C", k))
        }
    }
}
