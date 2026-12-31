import SwiftUI
import CoreMotion

/// Which way is down, from how the phone is held
@MainActor final class Tilt {
    static let shared = Tilt()
    private let motion = CMMotionManager()
    private var users = 0
    func start() {
        users += 1
        guard users == 1, motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1 / 60
        motion.startDeviceMotionUpdates()
    }
    func stop() { users = max(0, users - 1); if users == 0 { motion.stopDeviceMotionUpdates() } }
    /// x to the right, y down the screen. Straight down when there's no sensor.
    var down: CGVector {
        guard let g = motion.deviceMotion?.gravity else { return CGVector(dx: 0, dy: 1) }
        return CGVector(dx: g.x, dy: -g.y)
    }
}

struct Bubble: Identifiable {
    let id: Int
    var radius: CGFloat
    /// Where it drifts back to, as a part of the space
    var home: UnitPoint = .center
    var tint: Color?
}

/// Moves the bubbles. Drifting ones are tied to a spot by a soft spring; piling ones fall whichever way the phone tips.
@MainActor final class BubbleWorld {
    struct Body { var p: CGPoint; var v = CGVector.zero; var r: CGFloat; var home: UnitPoint; var squash: CGFloat = 0 }
    var bodies: [Body] = []
    let piles: Bool
    private var last: Date?
    private var size = CGSize.zero
    var held: Int?
    var finger = CGPoint.zero

    init(_ bubbles: [Bubble], piles: Bool) {
        self.piles = piles
        bodies = bubbles.map { Body(p: .zero, r: $0.radius, home: $0.home) }
    }

    func step(to now: Date, in s: CGSize, still: Bool) {
        guard s.width > 10, s.height > 10 else { return }
        if size == .zero {
            for i in bodies.indices {
                let b = bodies[i]
                bodies[i].p = piles && !still
                    ? CGPoint(x: s.width * (0.2 + 0.6 * CGFloat((i * 37) % 10) / 10), y: -b.r - CGFloat(i) * 110)
                    : CGPoint(x: s.width * b.home.x, y: s.height * b.home.y)
            }
            if still, piles { size = s; for _ in 0..<900 { move(1 / 60, down: CGVector(dx: 0, dy: 1), t: 0) } }
        }
        size = s
        defer { last = now }
        guard !still, let last else { return }
        let dt = min(1 / 20, now.timeIntervalSince(last))
        guard dt > 0 else { return }
        let d = Tilt.shared.down
        for _ in 0..<2 { move(dt / 2, down: d, t: now.timeIntervalSinceReferenceDate) }
    }

    private func move(_ dt: CGFloat, down: CGVector, t: Double) {
        for i in bodies.indices {
            var b = bodies[i]
            if held == i {
                let to = CGVector(dx: finger.x - b.p.x, dy: finger.y - b.p.y)
                b.v = CGVector(dx: to.dx * 14, dy: to.dy * 14)
            } else if piles {
                b.v.dx += down.dx * 1500 * dt; b.v.dy += down.dy * 1500 * dt
                b.v.dx *= 1 - 0.7 * dt; b.v.dy *= 1 - 0.7 * dt
            } else {
                let k = Double(i)
                let hx = size.width * b.home.x + sin(t * 0.5 + k * 1.9) * 16 + down.dx * 34
                let hy = size.height * b.home.y + cos(t * 0.42 + k * 2.3) * 20 + (down.dy - 0.8) * 20
                b.v.dx += (hx - b.p.x) * 3.2 * dt; b.v.dy += (hy - b.p.y) * 3.2 * dt
                b.v.dx *= 1 - 1.5 * dt; b.v.dy *= 1 - 1.5 * dt
            }
            b.p.x += b.v.dx * dt; b.p.y += b.v.dy * dt
            b.squash *= 1 - 6 * dt
            bodies[i] = b
        }
        for _ in 0..<3 {
            for i in bodies.indices { for j in bodies.indices where j > i { bump(i, j) } }
            for i in bodies.indices { wall(i) }
        }
    }

    private func bump(_ i: Int, _ j: Int) {
        let a = bodies[i], b = bodies[j]
        var dx = b.p.x - a.p.x, dy = b.p.y - a.p.y
        var d = hypot(dx, dy)
        let gap = a.r + b.r + 2
        guard d < gap else { return }
        if d < 0.01 { dx = 0.1; dy = 1; d = 1 }
        dx /= d; dy /= d
        let ma = a.r * a.r, mb = b.r * b.r, push = gap - d
        let sa = held == i ? 0 : held == j ? 1 : mb / (ma + mb), sb = 1 - sa
        bodies[i].p.x -= dx * push * sa; bodies[i].p.y -= dy * push * sa
        bodies[j].p.x += dx * push * sb; bodies[j].p.y += dy * push * sb
        let closing = (b.v.dx - a.v.dx) * dx + (b.v.dy - a.v.dy) * dy
        guard closing < 0 else { return }
        let hit = -closing * 1.35
        bodies[i].v.dx -= dx * hit * sa; bodies[i].v.dy -= dy * hit * sa
        bodies[j].v.dx += dx * hit * sb; bodies[j].v.dy += dy * hit * sb
        let q = min(0.12, -closing / 4000)
        bodies[i].squash = max(bodies[i].squash, q); bodies[j].squash = max(bodies[j].squash, q)
    }

    private func wall(_ i: Int) {
        var b = bodies[i]
        let give: CGFloat = piles ? 0 : b.r * 0.6
        let lo = b.r - give, x1 = size.width - b.r + give, y1 = size.height - b.r + give
        if b.p.x < lo { b.p.x = lo; b.v.dx = abs(b.v.dx) * 0.35 }
        if b.p.x > x1 { b.p.x = x1; b.v.dx = -abs(b.v.dx) * 0.35 }
        if b.p.y > y1 { b.p.y = y1; b.v.dy = -abs(b.v.dy) * 0.35 }
        // piling ones drop in from above, so there's only a ceiling once they're inside
        if b.p.y < lo, !piles || Tilt.shared.down.dy < 0 { b.p.y = lo; b.v.dy = abs(b.v.dy) * 0.35 }
        bodies[i] = b
    }
}

/// Real Liquid Glass bubbles: they bend whatever is behind them, run together when they get close, and can be thrown.
struct BubbleField<Label: View>: View {
    let bubbles: [Bubble]
    var piles = false
    /// How near two have to be before they run together
    var merge: CGFloat = 18
    @ViewBuilder let label: (Int) -> Label
    @State private var world: BubbleWorld?
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        GeometryReader { g in
            if let world {
                TimelineView(.animation(paused: reduce)) { c in
                    let _ = world.step(to: c.date, in: g.size, still: reduce || Shot.on)
                    GlassEffectContainer(spacing: merge) {
                        ZStack {
                            ForEach(Array(bubbles.enumerated()), id: \.element.id) { i, b in
                                let s = world.bodies[i]
                                label(b.id)
                                    .frame(width: b.radius * 2, height: b.radius * 2)
                                    .glassEffect(b.tint.map { .clear.tint($0) } ?? .clear, in: .circle)
                                    .overlay { Shine() }
                                    .scaleEffect(x: 1 + s.squash, y: 1 - s.squash)
                                    .contentShape(.circle)
                                    .position(s.p)
                                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("field"))
                                        .onChanged { v in world.held = i; world.finger = v.location }
                                        .onEnded { v in
                                            world.held = nil
                                            world.bodies[i].v = CGVector(dx: v.velocity.width * 0.8, dy: v.velocity.height * 0.8)
                                        })
                            }
                        }
                        .frame(width: g.size.width, height: g.size.height)
                    }
                }
                .coordinateSpace(.named("field"))
            }
        }
        .onAppear { if world == nil { world = BubbleWorld(bubbles, piles: piles) }; Tilt.shared.start() }
        .onDisappear { Tilt.shared.stop() }
    }
}

/// The soap-film edge and the window reflection that make a glass circle read as a bubble
struct Shine: View {
    var body: some View {
        GeometryReader { g in
            let d = min(g.size.width, g.size.height)
            ZStack {
                Circle().strokeBorder(AngularGradient(colors: [
                    .white.opacity(0.95), Color(0x9BF6FF).opacity(0.5), .white.opacity(0.08), Color(0xFFADF0).opacity(0.55),
                    .white.opacity(0.7), Color(0xFFE79B).opacity(0.45), .white.opacity(0.08), .white.opacity(0.95),
                ], center: .center, angle: .degrees(-130)), lineWidth: max(1, d * 0.012))
                Circle().fill(RadialGradient(colors: [.clear, .clear, .white.opacity(0.16)], center: .center, startRadius: 0, endRadius: d / 2))
                Ellipse().fill(.white.opacity(0.55)).frame(width: d * 0.2, height: d * 0.09).blur(radius: d * 0.018)
                    .rotationEffect(.degrees(-38)).offset(x: -d * 0.24, y: -d * 0.3)
                Circle().fill(.white.opacity(0.45)).frame(width: d * 0.05).blur(radius: d * 0.008).offset(x: d * 0.27, y: d * 0.28)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .allowsHitTesting(false)
    }
}
