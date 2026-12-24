import Foundation

/// A minute of breathing with somebody: when to breathe, and the petals that open and close round them.
enum CabinBreath {
    enum Step: Equatable { case still, breatheIn, breatheOut, done }

    static let still = 5.0, up = 4.0, down = 4.5, breaths = 7
    static var each: Double { up + down }
    static var length: Double { still + each * Double(breaths) }

    /// What to do this many seconds in, and how far open the petals are, 0 to 1.
    static func at(_ t: Double) -> (step: Step, open: Double) {
        guard t >= still else { return (.still, 0) }
        guard t < length else { return (.done, 0) }
        let q = (t - still).truncatingRemainder(dividingBy: each)
        if q < up { return (.breatheIn, soft(q / up)) }
        return (.breatheOut, 1 - soft((q - up) / down))
    }

    private static func soft(_ q: Double) -> Double { 0.5 - 0.5 * cos(.pi * max(0, min(1, q))) }

    struct Petal: Equatable { var at: Pt, r: Double }
    /// Six circles that start as one and slide apart as they turn. All of it fits in a circle of radius 1.
    static func petals(_ open: Double, turn: Double = 0) -> [Petal] {
        let far = 0.04 + 0.46 * open, r = 0.24 + 0.26 * open
        return (0..<6).map { i in Petal(at: .polar(Double(i) * .pi / 3 + turn + open * .pi * 0.7, far), r: r) }
    }

    static func ink(_ who: Cabin.Who) -> RGBA {
        switch who {
        case .pet(let l): l.color
        case .animal(let s): RGBA(s.color)
        }
    }

    /// Around (0, 0), no wider than radius 1. `swell` false keeps every size still and only the light breathes.
    static func draw(_ b: Brush, _ who: Cabin.Who, open: Double, _ t: Double, swell: Bool = true) {
        let c = ink(who), k = swell ? open : 0.8, light = swell ? 0.24 + 0.76 * open : 0.3 + 0.7 * open
        let cool = c.mix(RGBA("#4FE0D0"), 0.55), warm = c.mix(RGBA("#7F8CFF"), 0.4)
        b.light(.zero, 0.5 + 0.5 * k, c.alpha(0.3 * light))
        for (i, p) in petals(k, turn: swell ? t * 0.05 : 0).enumerated() {
            let ink = i % 2 == 0 ? cool : warm
            b.fill(.circle(p.at, p.r), .radial([Stop(ink.alpha(0.16 * light), 0), Stop(ink.alpha(0.26 * light), 0.8), Stop(ink.alpha(0.36 * light), 1)], center: p.at, radius: p.r), glow: true)
            b.stroke(.circle(p.at, p.r), ink.lighter(0.4).alpha(0.3 * light), 0.006, glow: true)
        }
        // A softer flower inside, a little behind the big one.
        for p in petals(k * 0.55, turn: -t * 0.04 - 0.4) { b.fill(.circle(p.at, p.r * 0.8), .fade(c.lighter(0.3).alpha(0.16 * light), center: p.at, radius: p.r * 0.8), glow: true) }
        let n = b.at(.zero, scale: 0.14 + 0.09 * k)
        switch who {
        case .pet(let l): StrayArt.draw(n, l, t, .init(look: Pt(0, 0.1), joy: 0.45, sleepy: 0.35 + 0.3 * open, glow: 0.8 + 0.6 * open))
        case .animal(let s):
            let f = Cabin.fit(s)
            SpeciesArt.draw(n.at(f.shift * 1, scale: f.scale * 1.75), s, t, glow: 0.8 + 0.8 * open)
        }
    }
}

/// The way in and back out. It runs on the clock, so the sea and the cabin always agree about how far it is.
struct Hatch: Equatable, Sendable {
    static let long = 1.7
    var from = 0.0, to = 0.0
    /// Seconds since the reference date.
    var began = 0.0
    var calm = false

    var length: Double { calm ? 0.5 : (to > from ? Self.long : Self.long * 0.8) }

    struct Moment: Equatable {
        /// 0 is outside, 1 is in.
        var p: Double
        var calm: Bool
        private func part(_ a: Double, _ z: Double) -> Double { let q = max(0, min(1, (p - a) / (z - a))); return q * q * q * (q * (q * 6 - 15) + 10) }
        /// How close the sea has come, for `World.boarding`.
        var sea: Double { calm ? 0 : part(0, 0.66) }
        /// How much of the cabin you see.
        var cabin: Double { calm ? p : part(0.36, 0.6) }
        /// And how far into it you are, for `Cabin.inside`.
        var inside: Double { calm ? 1 : part(0.3, 1) }
    }

    func at(_ t: Double) -> Moment {
        let q = max(0, min(1, (t - began) / length))
        return Moment(p: from + (to - from) * q, calm: calm)
    }
    func isOver(at t: Double) -> Bool { t >= began + length }

    /// Turns round from wherever it is now.
    mutating func go(_ target: Double, at t: Double, calm: Bool) {
        from = at(t).p
        to = target
        began = t
        self.calm = calm
    }
}
