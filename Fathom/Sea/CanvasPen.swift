import SwiftUI

/// The drawing kit's SwiftUI end.
struct CanvasPen: Pen {
    private let plain: GraphicsContext
    private let light: GraphicsContext

    init(_ c: GraphicsContext) {
        plain = c
        var l = c
        l.blendMode = .plusLighter
        light = l
    }

    func fill(_ o: Outline, _ p: Paint, glow: Bool) { (glow ? light : plain).fill(path(o), with: shading(p)) }
    func stroke(_ o: Outline, _ p: Paint, width: Double, glow: Bool) {
        (glow ? light : plain).stroke(path(o), with: shading(p), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    private func path(_ o: Outline) -> Path {
        var p = Path()
        for s in o.steps {
            switch s {
            case .move(let a): p.move(to: point(a))
            case .line(let a): p.addLine(to: point(a))
            case .curve(let a, let b, let c): p.addCurve(to: point(c), control1: point(a), control2: point(b))
            case .close: p.closeSubpath()
            }
        }
        return p
    }

    private func shading(_ p: Paint) -> GraphicsContext.Shading {
        switch p {
        case .flat(let c): .color(Color(c))
        case .radial(let s, let center, let r): .radialGradient(gradient(s), center: point(center), startRadius: 0, endRadius: r)
        case .linear(let s, let a, let b): .linearGradient(gradient(s), startPoint: point(a), endPoint: point(b))
        }
    }

    private func point(_ p: Pt) -> CGPoint { CGPoint(x: p.x, y: p.y) }
    private func gradient(_ s: [Stop]) -> Gradient { Gradient(stops: s.map { .init(color: Color($0.color), location: $0.at) }) }
}

/// A still or gently moving drawing of one creature, for lists and cards.
struct CreatureView: View {
    enum Kind: Equatable { case stray(StrayLook, joy: Double), species(Species) }
    var kind: Kind
    var size: CGFloat
    var moves = true
    var strength = 1.0
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !moves || calm)) { tl in
            Canvas { c, s in
                let t = moves && !calm ? tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000) : 2.2
                let b = Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2), scale: size * 0.3, strength: strength)
                switch kind {
                case .stray(let l, let joy): StrayArt.draw(b, l, t, .init(look: Pt(0, 0.2), joy: joy))
                case .species(let sp): SpeciesArt.draw(b.at(Pt(sp.plan == .eel ? 0.55 : 0, sp.plan == .jelly || sp.plan == .squid ? -0.35 : 0)), sp, t)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
