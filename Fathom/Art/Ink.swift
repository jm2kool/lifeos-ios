import Foundation

/// The drawing kit. The sub and the creatures are drawn with this instead of SwiftUI directly, so the same art runs
/// in the app, the widgets, the Live Activity, and a preview tool that needs no Mac.
struct RGBA: Equatable, Sendable {
    var r: Double, g: Double, b: Double, a: Double = 1

    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) { self.r = r; self.g = g; self.b = b; self.a = a }

    init(_ hex: String, _ a: Double = 1) {
        let v = UInt32(hex.drop { $0 == "#" }, radix: 16) ?? 0x7FD6FF
        self.init(Double(v >> 16 & 255) / 255, Double(v >> 8 & 255) / 255, Double(v & 255) / 255, a)
    }

    func alpha(_ x: Double) -> RGBA { RGBA(r, g, b, a * x) }
    func mix(_ o: RGBA, _ k: Double) -> RGBA { RGBA(r + (o.r - r) * k, g + (o.g - g) * k, b + (o.b - b) * k, a + (o.a - a) * k) }
    func lighter(_ k: Double) -> RGBA { mix(RGBA(1, 1, 1, a), k) }
    func darker(_ k: Double) -> RGBA { mix(RGBA(0, 0, 0, a), k) }

    static let white = RGBA(1, 1, 1), black = RGBA(0, 0, 0)
    /// The only warm light in the sea: yours.
    static let lamp = RGBA("#FFC46B")
}

struct Pt: Equatable, Sendable {
    var x: Double, y: Double
    init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
    static let zero = Pt(0, 0)
    static func + (a: Pt, b: Pt) -> Pt { Pt(a.x + b.x, a.y + b.y) }
    static func - (a: Pt, b: Pt) -> Pt { Pt(a.x - b.x, a.y - b.y) }
    static func * (a: Pt, k: Double) -> Pt { Pt(a.x * k, a.y * k) }
    var length: Double { (x * x + y * y).squareRoot() }
    var unit: Pt { length < 1e-6 ? .zero : self * (1 / length) }
    static func polar(_ angle: Double, _ r: Double) -> Pt { Pt(cos(angle) * r, sin(angle) * r) }
}

struct Outline: Sendable {
    enum Step: Sendable { case move(Pt), line(Pt), curve(Pt, Pt, Pt), close }
    var steps: [Step] = []

    init(_ steps: [Step] = []) { self.steps = steps }

    static func ellipse(_ c: Pt, _ rx: Double, _ ry: Double) -> Outline {
        let k = 0.5522847498
        return Outline([
            .move(Pt(c.x + rx, c.y)),
            .curve(Pt(c.x + rx, c.y + ry * k), Pt(c.x + rx * k, c.y + ry), Pt(c.x, c.y + ry)),
            .curve(Pt(c.x - rx * k, c.y + ry), Pt(c.x - rx, c.y + ry * k), Pt(c.x - rx, c.y)),
            .curve(Pt(c.x - rx, c.y - ry * k), Pt(c.x - rx * k, c.y - ry), Pt(c.x, c.y - ry)),
            .curve(Pt(c.x + rx * k, c.y - ry), Pt(c.x + rx, c.y - ry * k), Pt(c.x + rx, c.y)), .close,
        ])
    }

    static func circle(_ c: Pt, _ r: Double) -> Outline { ellipse(c, r, r) }

    static func polygon(_ p: [Pt]) -> Outline { Outline([.move(p[0])] + p.dropFirst().map { .line($0) } + [.close]) }

    static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Outline {
        let k = r * 0.4477
        return Outline([
            .move(Pt(x + r, y)), .line(Pt(x + w - r, y)), .curve(Pt(x + w - k, y), Pt(x + w, y + k), Pt(x + w, y + r)),
            .line(Pt(x + w, y + h - r)), .curve(Pt(x + w, y + h - k), Pt(x + w - k, y + h), Pt(x + w - r, y + h)),
            .line(Pt(x + r, y + h)), .curve(Pt(x + k, y + h), Pt(x, y + h - k), Pt(x, y + h - r)),
            .line(Pt(x, y + r)), .curve(Pt(x, y + k), Pt(x + k, y), Pt(x + r, y)), .close,
        ])
    }

    /// A smooth line through the points.
    static func smooth(_ p: [Pt], closed: Bool = false) -> Outline {
        guard p.count > 1 else { return Outline() }
        let n = p.count
        func at(_ i: Int) -> Pt { closed ? p[(i % n + n) % n] : p[max(0, min(n - 1, i))] }
        var s: [Step] = [.move(p[0])]
        for i in 0..<(closed ? n : n - 1) {
            let a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2)
            s.append(.curve(b + (c - a) * (1 / 6), c - (d - b) * (1 / 6), c))
        }
        if closed { s.append(.close) }
        return Outline(s)
    }

    /// A ribbon that follows the points, as wide as `width` says at each step from 0 to 1.
    static func ribbon(_ p: [Pt], width: (Double) -> Double) -> Outline {
        guard p.count > 1 else { return Outline() }
        var left: [Pt] = [], right: [Pt] = []
        for i in p.indices {
            let d = (p[min(p.count - 1, i + 1)] - p[max(0, i - 1)]).unit
            let w = width(Double(i) / Double(p.count - 1)) / 2
            left.append(p[i] + Pt(-d.y, d.x) * w)
            right.append(p[i] + Pt(d.y, -d.x) * w)
        }
        return smooth(left + right.reversed(), closed: true)
    }

    static func arc(_ c: Pt, _ r: Double, _ from: Double, _ to: Double) -> Outline {
        smooth((0...10).map { c + .polar(from + (to - from) * Double($0) / 10, r) })
    }
}

struct Stop: Sendable {
    var color: RGBA, at: Double
    init(_ c: RGBA, _ at: Double) { color = c; self.at = at }
}

enum Paint: Sendable {
    case flat(RGBA)
    case radial([Stop], center: Pt, radius: Double)
    case linear([Stop], from: Pt, to: Pt)

    static func fade(_ c: RGBA, center: Pt, radius: Double) -> Paint {
        .radial([Stop(c, 0), Stop(c.alpha(0.45), 0.35), Stop(c.alpha(0.12), 0.7), Stop(c.alpha(0), 1)], center: center, radius: radius)
    }
}

/// Somewhere to draw. `glow` adds light instead of covering what's underneath.
protocol Pen {
    func fill(_ o: Outline, _ p: Paint, glow: Bool)
    func stroke(_ o: Outline, _ p: Paint, width: Double, glow: Bool)
}

/// A pen with a position, scale, angle and strength.
struct Brush {
    var pen: any Pen
    var a = 1.0, b = 0.0, c = 0.0, d = 1.0, tx = 0.0, ty = 0.0
    var strength = 1.0

    init(_ pen: any Pen) { self.pen = pen }

    func at(_ p: Pt, scale: Double = 1, angle: Double = 0, flip: Bool = false, squash: Double = 1, strength k: Double = 1) -> Brush {
        var n = self
        let co = cos(angle), si = sin(angle), sx = scale * (flip ? -1 : 1) / squash.squareRoot(), sy = scale * squash.squareRoot()
        let la = co * sx, lb = si * sx, lc = -si * sy, ld = co * sy
        n.a = a * la + c * lb; n.b = b * la + d * lb
        n.c = a * lc + c * ld; n.d = b * lc + d * ld
        n.tx = a * p.x + c * p.y + tx; n.ty = b * p.x + d * p.y + ty
        n.strength *= k
        return n
    }

    func point(_ p: Pt) -> Pt { Pt(a * p.x + c * p.y + tx, b * p.x + d * p.y + ty) }
    var scale: Double { abs(a * d - b * c).squareRoot() }

    func fill(_ o: Outline, _ p: Paint, glow: Bool = false) { pen.fill(map(o), map(p), glow: glow) }
    func fill(_ o: Outline, _ c: RGBA, glow: Bool = false) { fill(o, .flat(c), glow: glow) }
    func stroke(_ o: Outline, _ c: RGBA, _ w: Double, glow: Bool = false) { pen.stroke(map(o), map(.flat(c)), width: w * scale, glow: glow) }
    func stroke(_ o: Outline, _ p: Paint, _ w: Double, glow: Bool = false) { pen.stroke(map(o), map(p), width: w * scale, glow: glow) }
    /// A soft ball of light.
    func light(_ c: Pt, _ r: Double, _ color: RGBA) { fill(.circle(c, r), .fade(color, center: c, radius: r), glow: true) }

    private func map(_ o: Outline) -> Outline {
        Outline(o.steps.map {
            switch $0 {
            case .move(let p): .move(point(p))
            case .line(let p): .line(point(p))
            case .curve(let p, let q, let r): .curve(point(p), point(q), point(r))
            case .close: .close
            }
        })
    }

    private func map(_ p: Paint) -> Paint {
        func dim(_ s: [Stop]) -> [Stop] { strength == 1 ? s : s.map { Stop($0.color.alpha(strength), $0.at) } }
        switch p {
        case .flat(let c): return .flat(c.alpha(strength))
        case .radial(let s, let center, let r): return .radial(dim(s), center: point(center), radius: r * scale)
        case .linear(let s, let from, let to): return .linear(dim(s), from: point(from), to: point(to))
        }
    }
}
