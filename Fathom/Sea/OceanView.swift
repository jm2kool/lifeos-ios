import SwiftUI

/// The sea behind everything. One view for the whole app, so moving between screens is moving through water.
struct OceanView: View {
    let world: World
    var paused: Bool
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: calm ? 1 / 30 : 1 / 60, paused: paused)) { tl in
            Canvas(opaque: true) { c, size in
                world.size = Pt(size.width, size.height)
                world.calm = calm
                world.advance(to: tl.date.timeIntervalSinceReferenceDate)
                world.draw(Brush(CanvasPen(c)))
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Touching the sea: poke and drag the strays, pull the sub down to dive, tap the water for a ping.
struct SeaTouch: View {
    @Environment(Ship.self) private var ship
    var canDive: Bool
    @State private var hit: World.Hit?
    @State private var notch = 0
    static let far = 118.0

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { g in
                        let p = Pt(g.location.x, g.location.y)
                        if hit == nil { hit = ship.world.hit(Pt(g.startLocation.x, g.startLocation.y)); ship.played() }
                        switch hit {
                        case .stray(let id): if hypot(g.translation.width, g.translation.height) > 6 { ship.world.hold(id, at: p) }
                        case .sub where canDive: pull(max(0, g.translation.height))
                        default: break
                        }
                    }
                    .onEnded { g in
                        let tapped = hypot(g.translation.width, g.translation.height) < 10
                        switch hit {
                        case .stray(let id):
                            ship.world.hold(id, at: nil)
                            if tapped { ship.touch(id) } else { Feel.tug() }
                        case .sub:
                            let go = ship.world.pull >= Self.far && canDive
                            ship.world.pull = 0
                            if go { ship.dive() } else if tapped { ship.world.shake(); Feel.tug() }
                        case .water, nil: if tapped { ship.ping() }
                        }
                        hit = nil
                        notch = 0
                    }
            )
            .accessibilityHidden(true)
    }

    private func pull(_ d: Double) {
        ship.world.pull = d < Self.far ? d : Self.far + (d - Self.far) * 0.35
        let n = d >= Self.far ? 100 : Int(d / 14)
        guard n != notch else { return }
        if n == 100 { Feel.tap(1) } else { Feel.tick() }
        notch = n
    }
}
