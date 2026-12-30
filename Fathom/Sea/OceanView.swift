import SwiftUI

/// The sea behind everything. One view for the whole app, so moving between screens is moving through water.
struct OceanView: View {
    let world: World
    var paused: Bool
    /// Whether tipping the phone does anything right now.
    var tips = false
    /// Studying, or behind a list. Nothing moves fast then, and half the rate is kinder to the battery and to scrolling.
    var slow = false
    /// The way into the sub, if someone's in it.
    var hatch = Hatch()
    @State private var tilt = Tilt()
    /// The simulator draws without a graphics chip, and at full speed it leaves the checks no time to tap anything.
    #if DEBUG
    private static let beat = Demo.on ? 1.0 / 15 : 1.0 / 60
    #else
    private static let beat = 1.0 / 60
    #endif
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: calm || slow ? max(1 / 30, Self.beat) : Self.beat, paused: paused)) { tl in
            Canvas(opaque: true) { c, size in
                world.size = Pt(size.width, size.height)
                world.calm = calm
                world.lean = tilt.lean
                world.boarding = hatch.at(tl.date.timeIntervalSinceReferenceDate).sea
                world.advance(to: tl.date.timeIntervalSinceReferenceDate)
                world.draw(Brush(CanvasPen(c)))
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .onChange(of: tips && !calm, initial: true) { _, on in tilt.listen(on) }
    }
}

/// Touching the sea. A tap on the sub opens it, it goes where you drag it and swings when you let go, the lamp points at your finger, the
/// strays can be thrown about, whoever is swimming past can be startled, and a tap on the water is a ping.
struct SeaTouch: View {
    @Environment(Ship.self) private var ship
    /// Down there only the strays and the ping answer: it's for studying.
    var canPlay: Bool
    @State private var hit: World.Hit?
    @State private var grip = Pt.zero
    @State private var notch = 0
    @State private var began: Date?
    @GestureState private var touching = false

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .updating($touching) { _, s, _ in s = true }
                    .onChanged { g in
                        let p = Pt(g.location.x, g.location.y), start = Pt(g.startLocation.x, g.startLocation.y)
                        if hit == nil {
                            hit = ship.world.hit(start)
                            grip = ship.world.sub - start
                            began = g.time
                        }
                        ship.played()
                        let moved = (p - start).length > 6
                        switch hit {
                        case .stray(let id): if moved { ship.world.hold(id, at: p) }
                        case .sub where canPlay: if moved || notch != 0 { ship.world.grab(p + grip); ratchet((p - start).length) }
                        case .water where canPlay, .visitor where canPlay: ship.world.shine = p
                        default: break
                        }
                    }
                    .onEnded { g in
                        let p = Pt(g.location.x, g.location.y), tapped = hypot(g.translation.width, g.translation.height) < 10
                        // Down there, a swipe up parks a thought. Not with a stray in your hand.
                        let up = !canPlay && g.translation.height < -60 && abs(g.translation.width) < -g.translation.height * 0.7
                        if up, hit == .sub || hit == .water { ship.write() }
                        // A quick swipe across the water goes to the next sea. The lamp is slower than that.
                        let quick = began.map { g.time.timeIntervalSince($0) < 0.45 } ?? false, wide = abs(g.translation.width)
                        if canPlay, quick, wide > 70, wide > abs(g.translation.height) * 2 {
                            switch hit {
                            case .water, .visitor: ship.sail(by: g.translation.width < 0 ? 1 : -1)
                            default: break
                            }
                        }
                        switch hit {
                        case .stray(let id):
                            ship.world.hold(id, at: nil)
                            if tapped { ship.touch(id) } else { Feel.tug() }
                        case .sub where tapped && canPlay && ship.canBoard: ship.goAboard()
                        case .pet(let id) where tapped: ship.greet(id)
                        case .sub where tapped: ship.world.shake(); Feel.tug()
                        // Pulled all the way down, it wants to dive.
                        case .sub where canPlay: if p.y > ship.world.size.y * 0.8 { ship.choose() } else { Feel.tug() }
                        case .visitor(let id) where tapped: ship.spot(id)
                        case .water where tapped: ship.world.puff(p); ship.ping()
                        default: break
                        }
                        letGo()
                    }
            )
            .onChange(of: touching) { _, on in if !on { letGo() } }
            .onDisappear { letGo() }
            .accessibilityHidden(true)
    }

    /// Also when the system takes the touch away, or nothing would ever drop what it's holding.
    private func letGo() {
        if case .stray(let id) = hit { ship.world.hold(id, at: nil) }
        ship.world.grab(nil)
        ship.world.shine = nil
        hit = nil
        began = nil
        notch = 0
    }

    /// The line pays out in clicks.
    private func ratchet(_ far: Double) {
        let n = 1 + Int(far / 26)
        guard n != notch else { return }
        notch = n
        Feel.tick()
    }
}
