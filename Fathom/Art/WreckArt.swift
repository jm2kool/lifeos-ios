import Foundation

/// A lamp in the dark. Everything in the wreck is painted with it, so what the beam touches comes up out of the black.
struct Torch {
    var at: Pt
    var radius: Double
    /// How much there is to see without it, 0 to 1.
    var dusk: Double
    static let ink = RGBA("#020A12"), warm = RGBA("#FFD9A0")

    func paint(_ c: RGBA, _ k: Double = 1) -> Paint {
        let far = Torch.ink.mix(c, 0.06 + 0.54 * dusk * k)
        let near = c.mix(Torch.warm, 0.2).lighter(0.06)
        return .radial([Stop(near.alpha(c.a), 0), Stop(near.mix(far, 0.3).alpha(c.a), 0.4), Stop(near.mix(far, 0.8).alpha(c.a), 0.75), Stop(far.alpha(c.a), 1)], center: at, radius: radius)
    }

    func color(_ c: RGBA, at p: Pt) -> RGBA {
        let k = max(0, 1 - (p - at).length / radius)
        return Torch.ink.mix(c, 0.06 + 0.54 * dusk).mix(c.lighter(0.1), min(1, k * 1.7)).alpha(c.a)
    }
}

/// A sunken ship, made up from a test's id: the same test always sank the same one.
/// About two across, around (0, 0) where the deck is, lying on its keel at y = 0.42.
struct WreckArt {
    enum Kind: Int, CaseIterable { case galleon, steamer, schooner }
    struct Mast { var u: Double, high: Double, lean: Double, yards: Int, sail: Bool, nest: Bool }
    struct Lamp { var at: Pt, port: Bool }

    let kind: Kind
    let tilt: Double, flip: Bool
    let paint: RGBA, trim: RGBA, growth: RGBA
    let masts: [Mast]
    let hole: Pt
    let lamps: [Lamp]
    /// Where the keepsake is.
    let glint: Pt
    /// The board with the test's name on it, in the middle of the hull.
    let plate = Pt(0.02, 0.135)
    private static let tears: [Double] = [0.95, 0.5, 0.86, 0.62, 1, 0.34, 0.78, 0.46, 0.9]
    private let jag: [Double], crust: [(Pt, Double, Bool)]

    init(_ id: UUID) {
        var s = Seed(id)
        let kind = s.pick(Kind.allCases)
        self.kind = kind
        flip = s.unit() < 0.5
        tilt = s.range(0.05...0.15) * (s.unit() < 0.5 ? -1 : 1)
        let coats: [Kind: [(String, String)]] = [
            .galleon: [("#8A5F3C", "#D9A95B"), ("#7A4A3A", "#C98F6A"), ("#6E6242", "#D2BE7A")],
            .steamer: [("#5F7F86", "#C8634A"), ("#8C4A3C", "#E0C48A"), ("#4F6A8C", "#D8D2BE")],
            .schooner: [("#4E8577", "#E6D8B0"), ("#6C6F96", "#E4B08A"), ("#9A6A54", "#CFE0D4")],
        ]
        let coat = s.pick(coats[kind]!)
        paint = RGBA(coat.0); trim = RGBA(coat.1)
        growth = RGBA(s.pick(["#FF8E7C", "#7CE0C4", "#E9A0FF", "#FFC27A"]))
        let holeU = (s.unit() < 0.5 ? -1 : 1) * s.range(0.52...0.6)
        hole = Self.place(holeU, 0.52, kind)
        switch kind {
        case .galleon:
            let snapped = Int(s.next() % 3)
            masts = [(-0.5, 0.95), (0.02, 1.2), (0.5, 0.9)].enumerated().map { i, m in
                Mast(u: m.0 + s.range(-0.04...0.04), high: m.1 * (i == snapped ? 0.42 : s.range(0.88...1.05)), lean: s.range(-0.1...0.1), yards: i == snapped ? 0 : 2, sail: i != snapped, nest: i == 1 && snapped != 1)
            }
        case .steamer:
            masts = [Mast(u: -0.72, high: s.range(0.6...0.8), lean: s.range(-0.12...0.05), yards: 0, sail: false, nest: false), Mast(u: 0.66, high: s.range(0.8...1.0), lean: s.range(-0.05...0.14), yards: 1, sail: false, nest: true)]
        case .schooner:
            masts = [Mast(u: -0.3, high: s.range(1.0...1.2), lean: s.range(-0.08...0.04), yards: 1, sail: true, nest: false), Mast(u: 0.36, high: s.range(0.55...1.1), lean: s.range(-0.02...0.12), yards: 1, sail: true, nest: false)]
        }
        jag = (0..<13).map { _ in s.range(0.7...1.15) }
        // Portholes, then a lantern or two up where the crew hung them.
        var lights: [Lamp] = []
        for u in stride(from: -0.8, through: 0.84, by: 0.2) where abs(u - holeU) > 0.17 && abs(u - 0.02) > 0.32 { lights.append(Lamp(at: Self.place(u, 0.3, kind), port: true)) }
        for m in masts where m.high > 0.6 { lights.append(Lamp(at: Pt(m.u + m.lean * m.high * 0.62 + 0.07, Self.deck(m.u, kind) - m.high * 0.62 + 0.08), port: false)) }
        lights.append(Lamp(at: Pt(-0.9, Self.deck(-0.9, kind) - (kind == .galleon ? 0.42 : 0.12)), port: false))
        lamps = lights.sorted { $0.at.x < $1.at.x }
        let out = holeU < 0 ? 1.0 : -1.0
        let nooks = [hole + Pt(0, 0.03), Pt(out * s.range(0.24...0.32), Self.deck(out * 0.28, kind) - 0.045), Pt(out * 0.8, Self.deck(out * 0.8, kind) - 0.04), Pt(out * s.range(0.5...0.66), 0.47), Pt(-out * 0.2, 0.49)]
        glint = s.pick(nooks)
        crust = (0..<26).map { _ in (Self.place(s.range(-0.94...0.94), s.range(0.45...0.97), kind), s.range(0.008...0.026), s.unit() < 0.4) }
    }

    // MARK: Shape

    /// The deck line, higher at the ends.
    private static func deck(_ u: Double, _ k: Kind) -> Double {
        switch k { case .galleon: -0.17 * u * u - (u > 0 ? 0.05 * u : 0); case .steamer: -0.07 * u * u - (u > 0 ? 0.08 * u * u : 0); case .schooner: -0.12 * u * u - (u > 0 ? 0.1 * u : 0) }
    }
    /// A place on the hull: along it from the stern (-1) to the bow (1), and down it from the deck (0) to the keel (1).
    private static func place(_ u: Double, _ v: Double, _ k: Kind) -> Pt {
        let (stern, bow) = switch k { case .galleon: (0.14, 0.34); case .steamer: (0.12, 0.1); case .schooner: (0.3, 0.5) }
        let long = u < 0 ? 1 - stern * pow(v, 1.6) : 1 - bow * pow(v, 1.3)
        let keel = 0.42 - 0.1 * pow(abs(u), 5), top = deck(u, k)
        return Pt(u * long, top + (keel - top) * v)
    }
    private func on(_ u: Double, _ v: Double) -> Pt { Self.place(u, v, kind) }
    private func deck(_ u: Double) -> Double { Self.deck(u, kind) }
    private func along(_ v: Double, _ from: Double = -1, _ to: Double = 1, _ n: Int = 12) -> [Pt] { (0...n).map { on(from + (to - from) * Double($0) / Double(n), v) } }

    // MARK: Drawing

    /// `on` is how far along the lamps have come, counted in lamps.
    func draw(_ b: Brush, _ torch: Torch, lit on: Double, _ t: Double, calm: Bool) {
        let sway = calm ? 0 : sin(t * 0.6)
        for m in masts { mast(b, torch, m, t, sway) }
        rigging(b, torch, sway)
        if kind != .galleon { house(b, torch) }
        castle(b, torch)
        hull(b, torch, on, t)
        for (i, l) in lamps.enumerated() { lamp(b, torch, l, max(0, min(1, on - Double(i))), t + Double(i) * 2.3, sway) }
    }

    private func hull(_ b: Brush, _ torch: Torch, _ lit: Double, _ t: Double) {
        var side = along(0)
        for i in 1...4 { side.append(self.on(1, Double(i) / 5)) }
        side += along(1, 1, -1)
        for i in 1...4 { side.append(self.on(-1, 1 - Double(i) / 5)) }
        let body = Outline.polygon(side)
        b.fill(body, torch.paint(paint))
        // Darker underneath, so it's round.
        b.fill(body, .linear([Stop(RGBA.black.alpha(0), 0), Stop(RGBA.black.alpha(0.2), 0.5), Stop(RGBA.black.alpha(0.62), 1)], from: Pt(0, 0), to: Pt(0, 0.44)))
        if kind == .steamer {
            // Plates and a painted waterline.
            b.fill(.polygon(along(0.62) + along(1, 1, -1)), torch.paint(trim.darker(0.35).alpha(0.75)))
            for u in stride(from: -0.8, through: 0.8, by: 0.2) { b.stroke(.smooth([self.on(u, 0.04), self.on(u, 0.5), self.on(u, 0.95)]), RGBA.black.alpha(0.22), 0.008) }
            for v in [0.16, 0.44] { b.stroke(.smooth(along(v)), RGBA.black.alpha(0.25), 0.008) }
        } else {
            for v in [0.16, 0.3, 0.44, 0.58, 0.72, 0.86] { b.stroke(.smooth(along(v)), RGBA.black.alpha(0.3), 0.01) }
            for i in 0..<5 {
                let v = 0.23 + 0.14 * Double(i), start = i % 2 == 0 ? -0.78 : -0.61
                for j in 0..<5 {
                    let u = start + Double(j) * 0.36
                    if u <= 0.8 { b.stroke(Outline([.move(self.on(u, v - 0.06)), .line(self.on(u, v + 0.06))]), RGBA.black.alpha(0.26), 0.007) }
                }
            }
        }
        b.stroke(.smooth(along(0.02)), torch.paint(trim), 0.036)
        b.stroke(.smooth(along(0.1)), torch.paint(trim.darker(0.4)), 0.012)

        // The hole, with its ribs, and whatever light is on in there.
        let n = jag.count
        let rim = (0..<n).map { i -> Pt in
            let a = Double(i) / Double(n) * 2 * .pi, x = cos(a) * 0.15 * jag[i], y = sin(a) * 0.105 * jag[(i * 5) % n]
            return hole + Pt(x, y)
        }
        b.fill(.polygon(rim), RGBA("#010306"))
        let inside = min(1, max(0, lit - Double(lamps.count) * 0.5))
        if inside > 0 { b.fill(.polygon(rim), .radial([Stop(RGBA("#FFB65A", 0.75 * inside), 0), Stop(RGBA("#A8541C", 0.4 * inside), 0.6), Stop(RGBA("#A8541C", 0), 1)], center: hole + Pt(0, 0.07), radius: 0.17)) }
        for i in 0..<3 {
            let x = hole.x - 0.075 + Double(i) * 0.075
            b.stroke(.smooth([Pt(x + 0.012, hole.y - 0.085), Pt(x - 0.014, hole.y), Pt(x + 0.01, hole.y + 0.085)]), torch.paint(paint.darker(0.35)), 0.016)
        }
        b.stroke(.polygon(rim), torch.paint(paint.lighter(0.25)), 0.012)

        for (p, r, bright) in crust where (p - hole).length > 0.17 && ((p - plate).length > 0.3 || p.y > 0.28) {
            b.fill(.circle(p, r), torch.paint(bright ? growth : RGBA("#B9C4B4")))
            if r > 0.017 { b.fill(.circle(p, r * 0.42), RGBA.black.alpha(0.4)) }
        }
        // The board the name is on.
        let board = Outline.box(plate.x - 0.31, plate.y - 0.052, 0.62, 0.104, 0.018)
        b.fill(board, torch.paint(trim.darker(0.62)))
        b.stroke(board, torch.paint(trim), 0.011)
        for x in [-0.285, 0.285] { b.fill(.circle(plate + Pt(x, 0), 0.008), torch.paint(trim.lighter(0.3))) }
    }

    /// The raised ends of a galleon, the stub of a bowsprit, and a rail along the rest.
    private func castle(_ b: Brush, _ torch: Torch) {
        let rail = paint.mix(trim, 0.35)
        if kind == .galleon {
            let stern = Outline([.move(Pt(-1.04, deck(-1) - 0.34)), .line(Pt(-0.66, deck(-0.66) - 0.25)), .line(Pt(-0.6, deck(-0.6) + 0.02)), .line(Pt(-1, deck(-1) + 0.02)), .close])
            b.fill(stern, torch.paint(paint.lighter(0.08)))
            b.stroke(Outline([.move(Pt(-1.06, deck(-1) - 0.35)), .line(Pt(-0.64, deck(-0.66) - 0.26))]), torch.paint(trim), 0.03)
            b.stroke(Outline([.move(Pt(-1.02, deck(-1) - 0.14)), .line(Pt(-0.62, deck(-0.62) - 0.1))]), torch.paint(trim.darker(0.3)), 0.014)
            for x in [-0.94, -0.84, -0.74] {
                b.fill(.box(x - 0.028, deck(x) - 0.235 + (x + 0.94) * 0.2, 0.056, 0.075, 0.02), RGBA("#020509"))
                b.stroke(.box(x - 0.028, deck(x) - 0.235 + (x + 0.94) * 0.2, 0.056, 0.075, 0.02), torch.paint(trim), 0.009)
            }
            let fore = Outline([.move(Pt(0.62, deck(0.62) - 0.13)), .line(Pt(1.0, deck(1) - 0.12)), .line(Pt(1.0, deck(1) + 0.02)), .line(Pt(0.62, deck(0.62) + 0.02)), .close])
            b.fill(fore, torch.paint(paint.lighter(0.08)))
            b.stroke(Outline([.move(Pt(0.6, deck(0.62) - 0.135)), .line(Pt(1.02, deck(1) - 0.125))]), torch.paint(trim), 0.026)
        }
        if kind != .steamer {
            let tip = Pt(1.32, deck(1) - (kind == .galleon ? 0.3 : 0.16))
            b.fill(.polygon([Pt(0.94, deck(1) - 0.05), Pt(0.94, deck(1) + 0.01), tip + Pt(0, 0.018), tip]), torch.paint(rail))
        }
        // A rail with some of it missing.
        let from = kind == .galleon ? -0.52 : -0.95, to = kind == .galleon ? 0.56 : 0.95, n = 14
        for i in 0..<n where i % 5 != 3 {
            let u = from + (to - from) * (Double(i) + 0.5) / Double(n), v = u + (to - from) / Double(n)
            b.stroke(Outline([.move(Pt(u, deck(u))), .line(Pt(u, deck(u) - 0.06))]), torch.paint(rail), 0.011)
            if i % 5 != 2, i < n - 1 { b.stroke(Outline([.move(Pt(u, deck(u) - 0.06)), .line(Pt(v, deck(v) - 0.06))]), torch.paint(rail), 0.013) }
        }
    }

    /// Where they steered from, and a steamer's leaning funnels.
    private func house(_ b: Brush, _ torch: Torch) {
        let white = trim.mix(RGBA("#D8DCD2"), 0.55), high = kind == .steamer ? 0.2 : 0.17, a = kind == .steamer ? -0.42 : -0.86, z = kind == .steamer ? 0.34 : -0.52
        let y = min(deck(a), deck(z))
        if kind == .steamer {
            for (x, lean, tall) in [(-0.22, 0.12, 0.42), (0.1, -0.05, 0.36)] {
                let f = b.at(Pt(x, y - high + 0.02), angle: lean)
                f.fill(.polygon([Pt(-0.066, 0), Pt(-0.058, -tall), Pt(0.058, -tall + 0.02), Pt(0.066, 0)]), turn(torch, Pt(x, y - high + 0.02), lean).paint(trim))
                f.fill(.box(-0.061, -tall + 0.045, 0.122, 0.07, 0.004), turn(torch, Pt(x, y - high + 0.02), lean).paint(RGBA("#2B2E33")))
                f.fill(.ellipse(Pt(0, -tall + 0.01), 0.058, 0.017), RGBA("#010306"))
            }
            b.fill(.box(-0.2, y - high - 0.1, 0.36, 0.11, 0.012), torch.paint(white.darker(0.1)))
            b.fill(.box(-0.23, y - high - 0.12, 0.42, 0.026, 0.01), torch.paint(trim))
        }
        b.fill(.box(a, y - high, z - a, high + 0.07, 0.014), torch.paint(white))
        b.fill(.box(a - 0.03, y - high - 0.02, z - a + 0.06, 0.032, 0.012), torch.paint(trim))
        let n = kind == .steamer ? 5 : 2
        for i in 0..<n {
            let w = (z - a) / Double(n), x = a + w * (Double(i) + 0.5)
            b.fill(.box(x - w * 0.27, y - high + 0.05, w * 0.54, 0.07, 0.014), RGBA("#020509"))
            b.stroke(.box(x - w * 0.27, y - high + 0.05, w * 0.54, 0.07, 0.014), torch.paint(white.darker(0.35)), 0.009)
        }
    }

    /// The lamp, seen from something that's been turned and moved.
    private func turn(_ t: Torch, _ p: Pt, _ angle: Double) -> Torch {
        let d = t.at - p
        var n = t
        n.at = Pt(d.x * cos(angle) + d.y * sin(angle), -d.x * sin(angle) + d.y * cos(angle))
        return n
    }

    private func tip(_ m: Mast) -> Pt { Pt(m.u + sin(m.lean) * m.high, deck(m.u) - cos(m.lean) * m.high) }

    private func mast(_ b: Brush, _ torch: Torch, _ m: Mast, _ t: Double, _ sway: Double) {
        let foot = Pt(m.u, deck(m.u) + 0.02), b = b.at(foot, angle: m.lean), torch = turn(torch, foot, m.lean), wood = paint.mix(RGBA("#A98B66"), 0.6)
        b.fill(.polygon([Pt(-0.026, 0), Pt(-0.015, -m.high), Pt(-0.004, -m.high - 0.035), Pt(0.004, -m.high + 0.012), Pt(0.014, -m.high - 0.012), Pt(0.026, 0)]), torch.paint(wood))
        for i in 0..<m.yards {
            let y = -m.high * (i == 0 ? 0.88 : 0.5), w = (i == 0 ? 0.2 : 0.27) * min(1, m.high), a = i == 0 ? 0.1 : -0.07
            let left = Pt(-w, y - w * a), right = Pt(w, y + w * a)
            if m.sail {
                // What's left of the sail, stirring.
                let drop = m.high * (i == 0 ? 0.27 : 0.32), n = 8
                let hem = (0...n).map { j -> Pt in
                    let q = Double(j) / Double(n), torn = Self.tears[(j + i * 3 + Int(m.high * 100)) % 9]
                    return Pt(right.x + (left.x - right.x) * q + sway * 0.022 * torn, right.y + (left.y - right.y) * q + drop * torn)
                }
                b.fill(.polygon([left, right] + hem), torch.paint(RGBA("#CFC4A6", 0.8), 0.7))
                for q in [0.3, 0.62] { b.stroke(Outline([.move(Pt(left.x + (right.x - left.x) * q, left.y + (right.y - left.y) * q)), .line(Pt(left.x + (right.x - left.x) * q + sway * 0.012, left.y + drop * 0.4))]), RGBA.black.alpha(0.2), 0.007) }
            }
            b.fill(.ribbon([left, Pt(0, y), right]) { 0.012 + 0.018 * sin(.pi * $0) }, torch.paint(wood.lighter(0.1)))
        }
        if m.nest {
            let y = -m.high * 0.72
            b.fill(.polygon([Pt(-0.066, y - 0.075), Pt(0.066, y - 0.075), Pt(0.048, y), Pt(-0.048, y)]), torch.paint(wood.darker(0.1)))
            b.stroke(Outline([.move(Pt(-0.072, y - 0.075)), .line(Pt(0.072, y - 0.075))]), torch.paint(trim), 0.014)
        }
    }

    private func rigging(_ b: Brush, _ torch: Torch, _ sway: Double) {
        let rope = RGBA("#9FA88F", 0.75)
        var ends = [Pt(-0.98, deck(-1) - (kind == .galleon ? 0.32 : 0.04))]
        ends += masts.map(tip) + [Pt(kind == .steamer ? 0.98 : 1.26, deck(1) - (kind == .galleon ? 0.27 : 0.12))]
        for i in 1..<ends.count {
            let p = ends[i - 1], q = ends[i], mid = (p + q) * 0.5 + Pt(sway * 0.02, 0.06 + 0.1 * abs(p.x - q.x) * 0.5)
            b.stroke(.smooth([p, mid, q]), torch.paint(rope), 0.007)
        }
        for m in masts where m.high > 0.6 { for s in [-1.0, 1.0] { b.stroke(Outline([.move(tip(m) + Pt(0, 0.08)), .line(Pt(m.u + s * 0.17, deck(m.u + s * 0.17)))]), torch.paint(rope), 0.006) } }
        // One end came loose long ago.
        if let m = masts.last { let p = tip(m); b.stroke(.smooth([p, p + Pt(0.05 + sway * 0.02, 0.14), p + Pt(0.03 + sway * 0.05, 0.3), p + Pt(0.07 + sway * 0.08, 0.42)]), torch.paint(rope), 0.007) }
    }

    private func lamp(_ b: Brush, _ torch: Torch, _ l: Lamp, _ k: Double, _ t: Double, _ sway: Double) {
        let burn = k * (0.92 + 0.08 * sin(t * 5.1) * sin(t * 1.7)), pop = sin(.pi * min(1, k)) * 0.5
        let p = l.port ? l.at : l.at + Pt(sway * 0.012, 0)
        if l.port {
            b.fill(.circle(p, 0.043), torch.paint(trim))
            b.fill(.circle(p, 0.03), RGBA("#030608"))
            if k > 0 { b.fill(.circle(p, 0.03), .radial([Stop(RGBA("#FFF0C9", burn), 0), Stop(RGBA("#FFC46B", burn), 0.55), Stop(RGBA("#C06A24", burn), 1)], center: p + Pt(0, 0.008), radius: 0.034)) }
            b.stroke(Outline([.move(p + Pt(-0.03, 0)), .line(p + Pt(0.03, 0))]), torch.paint(trim.darker(0.4)), 0.006)
        } else {
            b.stroke(Outline([.move(p + Pt(0, -0.09)), .line(p + Pt(0, -0.04))]), torch.paint(trim), 0.008)
            b.fill(.box(p.x - 0.022, p.y - 0.034, 0.044, 0.062, 0.012), RGBA("#0A0D10"))
            if k > 0 { b.fill(.box(p.x - 0.018, p.y - 0.03, 0.036, 0.054, 0.01), RGBA("#FFE0A0", burn)) }
            b.stroke(.box(p.x - 0.022, p.y - 0.034, 0.044, 0.062, 0.012), torch.paint(trim), 0.009)
            b.fill(.polygon([p + Pt(-0.03, -0.034), p + Pt(0, -0.056), p + Pt(0.03, -0.034)]), torch.paint(trim))
        }
        guard k > 0 else { return }
        b.light(p, (l.port ? 0.2 : 0.34) * (1 + pop), RGBA.lamp.alpha(0.42 * burn))
        b.light(p, l.port ? 0.07 : 0.1, RGBA("#FFE9BE", 0.7 * burn))
    }
}
