import Foundation

/// The water you slide to say how hard a chapter was. The sub sits on the bottom and a float rides the surface: the
/// higher you pull it, the deeper it was down there. Like `World`, it knows nothing about SwiftUI.
final class Tide {
    var size = Pt(393, 852)
    /// Where the surface is wanted, from 0 (you could stand up) to 1 (well out of your depth).
    var level = 0.5
    var calm = false
    var held = false

    private(set) var time = 0.0
    /// Where the surface is. It starts below the screen and runs in.
    private(set) var shown = -0.75
    private var speed = 0.0
    private var slosh = 0.5
    private var bubbles: [(x: Double, y: Double, r: Double, drift: Double)] = []
    private var dice = Seed(17)
    private var last: Double?

    init() { bubbles = (0..<22).map { _ in (dice.unit(), dice.unit(), dice.range(0.8...3.2), dice.range(0...6.28)) } }

    // MARK: Where things are

    /// The highest and lowest the surface goes, down the screen from 0 to 1.
    static let top = 0.37, bottom = 0.71
    /// Where easy, medium, hard and don't know sit.
    static let stops = [1.0 / 12, 4.0 / 12, 8.0 / 12, 11.0 / 12]
    static func y(_ level: Double, in height: Double) -> Double { height * (bottom + (top - bottom) * level) }

    private var floatX: Double { size.x * 0.7 }
    private var hull: Double { min(44, size.x * 0.112) }
    private var sub: Pt { Pt(floatX, size.y * 0.77) }

    func y(_ level: Double) -> Double { Tide.y(level, in: size.y) }
    func level(at y: Double) -> Double { max(0, min(1, (y / size.y - Tide.bottom) / (Tide.top - Tide.bottom))) }

    /// The surface at a point across the screen.
    private func surface(_ x: Double, _ layer: Double = 0) -> Double {
        let k = calm ? 0 : 1 + slosh * 5
        let q = x / size.x
        return y(shown) - layer * 9
            + sin(q * 7 + time * (1.5 + layer * 0.3) + layer * 2.1) * 2.6 * k
            + sin(q * 13 - time * 2.1 + layer) * 1.2 * k
            + (calm ? 0 : sin(time * 5.2) * (q - 0.5) * slosh * 30)
    }

    // MARK: Moving

    func advance(to t: Double) {
        let dt = last.map { min(0.1, max(0, t - $0)) } ?? 0
        last = t
        let n = max(1, Int((dt * 60).rounded(.up)))
        for _ in 0..<n { step(dt / Double(n)) }
    }

    func step(_ dt: Double) {
        time += dt
        let stiff = held ? 260.0 : 70
        speed += ((level - shown) * stiff - speed * 2 * stiff.squareRoot() * (calm ? 1 : 0.62)) * dt
        shown += speed * dt
        slosh += (min(1, abs(speed) * 0.55) - slosh) * min(1, dt * (abs(speed) * 0.55 > slosh ? 9 : 1.5))
        for i in bubbles.indices {
            bubbles[i].y -= dt * (0.05 + bubbles[i].r * 0.03) * (1 + slosh * 3) * (calm ? 0.4 : 1)
            if bubbles[i].y < 0 { bubbles[i].y = 1; bubbles[i].x = dice.unit() }
        }
    }

    func settle() { for _ in 0..<400 { step(1 / 60) } }

    // MARK: Drawing

    func draw(_ b: Brush) {
        let W = size.x, H = size.y, at = y(shown)
        b.fill(.box(0, 0, W, H, 0), .linear([Stop(RGBA("#050B14"), 0), Stop(RGBA("#0A1B2B"), 0.55), Stop(RGBA("#0D2436"), 1)], from: .zero, to: Pt(0, H)))
        for (layer, a) in [(2.0, 0.16), (1.0, 0.3)] { b.fill(body(layer), RGBA("#2C86AE", a)) }
        // Colour goes with the depth of water overhead, so pulling it up makes the bottom darker.
        b.fill(body(0), .linear([Stop(RGBA("#2487B0"), 0), Stop(RGBA("#125A80"), 0.18), Stop(RGBA("#07304C"), 0.45), Stop(RGBA("#031524"), 0.75), Stop(RGBA("#01060C"), 1)], from: Pt(0, at), to: Pt(0, at + H * 0.5)))
        shafts(b, at)
        for q in bubbles {
            let p = Pt(q.x * W + sin(time * 1.4 + q.drift) * 5, at + 16 + q.y * (H - at))
            b.stroke(.circle(p, q.r), RGBA("#CFF1FF", 0.34 * min(1, (p.y - at) / 60)), 0.8, glow: true)
        }
        marks(b)
        let float = Pt(floatX, surface(floatX) - 3), ring = sub + Pt(0, SubArt.ring.y * hull)
        // How dark it is down there is how bright the lamp looks.
        let depth = max(0, min(1, shown))
        if float.y < ring.y - 6 {
            let slack = (1 - depth) * 14, mid = (float + ring) * 0.5
            b.stroke(.smooth([ring, mid + Pt(sin(time * 0.9) * 4 + slack, 0), float]), RGBA("#A9C4DA", 0.55), 1.3)
        }
        SubArt.draw(b.at(sub, scale: hull, angle: calm ? 0 : sin(time * 0.8) * 0.02), time, .init(lamp: 0.55 + depth * 0.45, thrust: 0, cone: 0.35 + depth * 0.65))
        let line = Outline.smooth(stride(from: -10.0, through: W + 10, by: W / 24).map { Pt($0, surface($0)) })
        b.stroke(line, RGBA("#7FD6FF", 0.22), 7, glow: true)
        b.stroke(line, RGBA("#E6F8FF", 0.8), 1.6, glow: true)
        buoy(b, float)
    }

    private func body(_ layer: Double) -> Outline {
        let line = Outline.smooth(stride(from: -10.0, through: size.x + 10, by: size.x / 24).map { Pt($0, surface($0, layer)) })
        return Outline(line.steps + [.line(Pt(size.x + 10, size.y + 10)), .line(Pt(-10, size.y + 10)), .close])
    }

    private func shafts(_ b: Brush, _ at: Double) {
        for i in 0..<5 {
            let f = Double(i), x = size.x * (0.06 + f * 0.2) + (calm ? 0 : sin(time * 0.3 + f * 1.7) * 14), w = 12 + 12 * abs(sin(f * 2.1)), long = 150 + 60 * abs(sin(f * 1.3))
            for (wide, a) in [(1.7, 0.026), (1.2, 0.03), (0.75, 0.034), (0.35, 0.034)] {
                let g = w * wide
                b.fill(.polygon([Pt(x - g, surface(x - g)), Pt(x + g, surface(x + g)), Pt(x + g * 1.8 + 40, at + long), Pt(x - g * 1.2 + 40, at + long)]),
                       .linear([Stop(RGBA("#BFEBFF", a), 0), Stop(RGBA("#BFEBFF", a * 0.4), 0.5), Stop(RGBA("#BFEBFF", 0), 1)], from: Pt(x, at), to: Pt(x + 40, at + long)), glow: true)
            }
        }
    }

    /// A gauge down the side, with a longer mark at each of the answers.
    private func marks(_ b: Brush) {
        for i in 0...12 {
            let l = Double(i) / 12, big = Tide.stops.contains { abs($0 - l) < 0.001 }, under = y(l) > y(shown)
            b.stroke(Outline([.move(Pt(size.x - 14, y(l))), .line(Pt(size.x - (big ? 34 : 22), y(l)))]), RGBA("#EAF4FB", (big ? 0.75 : 0.28) * (under ? 1 : 0.6)), big ? 2 : 1.2)
        }
    }

    private func buoy(_ b: Brush, _ p: Pt) {
        let tilt = calm ? 0 : max(-0.4, min(0.4, (surface(p.x + 12) - surface(p.x - 12)) / 24)), big = held ? 1.16 : 1
        let c = b.at(p, scale: 17 * big, angle: tilt)
        c.light(.zero, held ? 4.4 : 3.2, RGBA.lamp.alpha(0.5))
        c.fill(.circle(.zero, 1), .radial([Stop(RGBA("#FFE3AE"), 0), Stop(.lamp, 0.45), Stop(RGBA("#B96F24"), 1)], center: Pt(-0.3, -0.4), radius: 1.5))
        c.fill(.box(-1.02, -0.17, 2.04, 0.36, 0.1), RGBA("#FFF6E2"))
        c.stroke(.circle(Pt(0, -1.2), 0.2), RGBA("#FFE3AE"), 0.12)
        // Which way it can go, fading out where there's nowhere left.
        for s in [-1.0, 1.0] {
            let room = max(0, min(1, ((s < 0 ? 1 - shown : shown) - 0.12) * 6))
            let y = s * (2.25 + (calm || held ? 0 : 0.16 * sin(time * 3)))
            c.stroke(Outline([.move(Pt(-0.42, y)), .line(Pt(0, y + s * 0.36)), .line(Pt(0.42, y))]), RGBA("#FFF6E2", (held ? 0.25 : 0.7) * room), 0.15)
        }
    }
}
