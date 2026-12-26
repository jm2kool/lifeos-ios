import Foundation

/// The animals that only live in one subject's sea, in the same glowing glass as `SpeciesArt`: facing right round (0, 0), about radius 1.
enum NativeArt {
    static func draw(_ b: Brush, _ name: String, _ c: RGBA, _ t: Double, glow: Double) {
        b.light(.zero, 2, c.alpha(0.16 * glow))
        switch name {
        case "Narwhal": narwhal(b, c, t)
        case "Sperm whale": spermWhale(b, c, t)
        case "Humpback whale": humpback(b, c, t)
        case "Bottlenose dolphin": dolphin(b, c, t)
        case "Pistol shrimp": pistolShrimp(b, c, t)
        case "Peacock mantis shrimp": mantisShrimp(b, c, t)
        case "Horseshoe crab": horseshoeCrab(b, c, t)
        case "Olive ridley turtle": oliveRidley(b, c, t)
        case "Green turtle": greenTurtle(b, c, t)
        case "Chambered nautilus": nautilus(b, c, t)
        case "Blue-ringed octopus": blueRinged(b, c, t)
        case "Cuttlefish": cuttlefish(b, c, t)
        case "Blue sea dragon": blueDragon(b, c, t)
        case "Sunflower sea star": sunflowerStar(b, c, t)
        case "Immortal jellyfish": immortalJelly(b, c, t)
        case "Archerfish": archerfish(b, c, t)
        case "Torpedo ray": torpedoRay(b, c, t)
        case "Leafy seadragon": leafySeadragon(b, c, t)
        case "Whale shark": whaleShark(b, c, t)
        case "Coelacanth": coelacanth(b, c, t)
        default: glass(b, .circle(.zero, 0.7), c); eye(b, Pt(0.3, -0.1), 0.14)
        }
    }

    // MARK: Shared bits

    static let ink = RGBA("#080D16")

    static func glass(_ b: Brush, _ o: Outline, _ c: RGBA, center: Pt = Pt(0.1, -0.4), radius: Double = 1.6, solid: Double = 0.92, rim: Double = 0.03) {
        let stops: [Stop] = [Stop(c.lighter(0.42).alpha(solid), 0), Stop(c.darker(0.1).alpha(solid * 0.85), 0.42), Stop(c.darker(0.6).alpha(solid * 0.9), 1)]
        b.fill(o, .radial(stops, center: center, radius: radius))
        b.stroke(o, c.lighter(0.5).alpha(0.6), rim, glow: true)
    }

    /// Many little lights that share a paint: two calls however many there are.
    static func dots(_ b: Brush, _ p: [Pt], _ r: Double, _ c: RGBA, _ k: Double = 1) {
        b.fill(CabinRooms.all(p.map { .circle($0, r * 2.3) }), c.alpha(0.22 * k), glow: true)
        b.fill(CabinRooms.all(p.map { .circle($0, r) }), c.lighter(0.6).alpha(0.35 + 0.6 * k))
    }

    static func eye(_ b: Brush, _ p: Pt, _ r: Double) {
        b.fill(.circle(p, r), RGBA("#EAF6FF"))
        b.fill(.circle(p + Pt(r * 0.22, 0), r * 0.64), ink)
        b.fill(.circle(p + Pt(r * 0.02, -r * 0.24), r * 0.24), .white)
    }

    static func trail(_ n: Int, _ at: (Double) -> Pt) -> [Pt] { (0..<n).map { at(Double($0) / Double(n - 1)) } }

    static func turn(_ p: Pt, _ a: Double) -> Pt { Pt(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)) }

    /// A leaf, finger or fin that starts at `p` and points along `a`. `belly` says how far along it's widest.
    static func petal(_ p: Pt, _ a: Double, _ long: Double, _ wide: Double, belly: Double = 0.65) -> Outline {
        let m = long * belly, w = wide / 2
        let raw: [Pt] = [.zero, Pt(m * 0.5, -w * 0.75), Pt(m, -w), Pt((m + long) / 2, -w * 0.72), Pt(long, 0), Pt((m + long) / 2, w * 0.72), Pt(m, w), Pt(m * 0.5, w * 0.75)]
        return .smooth(raw.map { p + turn($0, a) }, closed: true)
    }

    /// A shape that's the same above and below the middle, for anyone seen from the top. Give it the upper edge from front to back.
    static func both(_ half: [Pt]) -> Outline {
        .smooth(half + half.reversed().filter { abs($0.y) > 1e-6 }.map { Pt($0.x, -$0.y) }, closed: true)
    }

    /// A swimmer's side view: where its back and belly are at each x, tail first, and how it bends. Marks can then follow the body.
    struct Body {
        var ribs: [(x: Double, top: Double, low: Double)]
        var bend: (Double) -> Double = { _ in 0 }

        var outline: Outline {
            let up = ribs.map { Pt($0.x, $0.top + bend($0.x)) }
            let down = ribs.reversed().map { Pt($0.x, $0.low + bend($0.x)) }
            return .smooth(up + down, closed: true)
        }

        /// `f` runs from 0 on the back to 1 on the belly.
        func at(_ x: Double, _ f: Double) -> Pt {
            let n = ribs.count
            let i = max(0, min(n - 2, (ribs.lastIndex { $0.x <= x }) ?? 0))
            let a = ribs[i], b = ribs[i + 1], w = b.x - a.x
            let k = max(0, min(1, (x - a.x) / w))
            func edge(_ v: (Int) -> Double) -> Double {
                let i0 = max(0, i - 1), i3 = min(n - 1, i + 2)
                let m0 = (v(i + 1) - v(i0)) / (ribs[i + 1].x - ribs[i0].x) * w
                let m1 = (v(i3) - v(i)) / (ribs[i3].x - ribs[i].x) * w
                let k2 = k * k, k3 = k2 * k
                let near = (2 * k3 - 3 * k2 + 1) * v(i) + (k3 - 2 * k2 + k) * m0
                return near + (3 * k2 - 2 * k3) * v(i + 1) + (k3 - k2) * m1
            }
            let top = edge { ribs[$0].top }, low = edge { ribs[$0].low }
            return Pt(x, top + (low - top) * f + bend(x))
        }

        /// A line along the body.
        func along(_ x0: Double, _ x1: Double, _ f: Double, n: Int = 9) -> [Pt] { (0..<n).map { at(x0 + (x1 - x0) * Double($0) / Double(n - 1), f) } }

        /// A patch along the body.
        func patch(_ x0: Double, _ x1: Double, _ f0: Double, _ f1: Double) -> Outline { .smooth(along(x0, x1, f0) + along(x1, x0, f1), closed: true) }

        /// A bar across it, `lean` further back at the belly and narrowing to `tip`.
        func bar(_ x: Double, _ w: Double, _ f0: Double = 0.02, _ f1: Double = 0.98, lean: Double = 0, tip: Double = 0.5) -> Outline {
            var left: [Pt] = [], right: [Pt] = []
            for i in 0...5 {
                let q = Double(i) / 5, f = f0 + (f1 - f0) * q
                let mid = x - lean * q, h = w / 2 * (1 - (1 - tip) * q)
                left.append(at(mid - h, f)); right.append(at(mid + h, f))
            }
            return .smooth(left + right.reversed(), closed: true)
        }
    }
}
