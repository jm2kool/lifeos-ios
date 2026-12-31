import SwiftUI

/// The bar at the bottom. Whatever is going on, the next thing to do is the wide button in the middle.
struct Dock: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    @Namespace private var glass

    var body: some View {
        GlassEffectContainer(spacing: 14) {
            HStack(spacing: 10) {
                switch captain.dive?.phase {
                case .down, .paused, .adrift: diving
                case .arrived where ship.place == .plan: waiting
                case .arrived: landed
                case .resting where ship.place == .now: resting
                default: idle
                }
            }
            .frame(height: 60)
        }
        .animation(.bouncy(duration: 0.5, extraBounce: 0.05), value: ship.place)
        .animation(.bouncy(duration: 0.5, extraBounce: 0.05), value: captain.dive?.phase)
        .animation(.bouncy(duration: 0.5, extraBounce: 0.05), value: captain.dive?.asksIfDone)
        .animation(.bouncy(duration: 0.5, extraBounce: 0.05), value: ship.choice != nil)
    }

    // MARK: Nothing going on

    /// At mealtimes the lamp doesn't call you to work, though diving still works.
    private var eating: Bool { if case .meal = store.focus { store.chosen == nil && store.again == nil } else { false } }

    @ViewBuilder private var idle: some View {
        // The same three buttons while you choose how deep to go, so nothing jumps.
        let choosing = ship.choice != nil
        CalendarKey(glass: glass)
        if ship.place == .now {
            DiveButton(minutes: choosing ? ship.actual : nil, about: ship.aim == .open ? nil : store.title(ship.aim), lit: choosing || !eating) {
                choosing ? ship.go() : ship.choose()
            } hold: {
                ship.go(minutes: Length.free)
            } almost: {
                ship.almost()
            }
                .glassEffectID("main", in: glass)
        } else {
            wide(lit: false) { ship.place = .now } label: {
                HStack(spacing: 9) {
                    Circle().fill(Color.lamp).frame(width: 9, height: 9).shadow(color: .lamp, radius: 6)
                    Text("Now").font(.system(size: 17, weight: .semibold)).fontWidth(.expanded).foregroundStyle(Color.foam)
                }
            }
            .glassEffectID("main", in: glass)
        }
        round(choosing ? "infinity" : "water.waves.and.arrow.down", choosing ? "No limit" : "Logbook", on: choosing ? ship.length == Length.free : ship.place == .log) { choosing ? ship.toggleLimit() : ship.toggle(.log) }
            .glassEffectID("right", in: glass)
    }

    // MARK: Down there

    @ViewBuilder private var diving: some View {
        let paused = captain.dive?.phase != .down
        CalendarKey(glass: glass)
        if ship.place == .plan {
            // Looking something up. The clock runs on, and this is the way back to it.
            wide(lit: false) { Feel.tick(); ship.place = .now } label: {
                HStack(spacing: 9) {
                    if let d = captain.dive {
                        Text(Words.clock(d.free ? d.focused(at: captain.now) : d.remaining(at: captain.now), up: d.free)).font(.dial(17)).foregroundStyle(Color.lamp).fixedSize()
                    }
                    Text("Back to it").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 10)
            }
            .glassEffectID("main", in: glass)
            .accessibilityLabel("Back to the dive").accessibilityIdentifier("back-to-dive")
        } else {
            HoldButton(title: "Hold to come up") { captain.surface() }
                .overlay { if captain.dive?.free == true { GlimmerRim().opacity(paused ? 0.3 : 0.8) } }
                .glassEffectID("main", in: glass)
        }
        round(paused ? "play.fill" : "pause.fill", paused ? "Carry on" : "Pause", on: paused) { paused ? captain.resume() : captain.pause() }
            .glassEffectID("right", in: glass)
    }

    /// It landed while you were in the plan. Whatever you were doing there isn't cut short.
    private var waiting: some View {
        wide(lit: true) { ship.place = .now } label: { Text("You've landed. Come and see").font(.system(size: 17, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 10) }
            .glassEffectID("main", in: glass)
            .accessibilityIdentifier("see-landing")
    }

    @ViewBuilder private var landed: some View {
        if captain.dive?.asksIfDone == true {
            wide(lit: false) { captain.finish(.more) } label: { Text("Another go").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam) }
                .glassEffectID("left", in: glass)
            wide(lit: true) { captain.finish(.done) } label: { Text("Finished it").font(.system(size: 17, weight: .bold)) }
                .glassEffectID("main", in: glass)
                .accessibilityIdentifier("finished")
        } else {
            choice(captain.longest > 0 ? "Save it" : "Stop here", "break-save", lit: false) { withAnimation(.smooth(duration: 0.6)) { captain.saveBreak() } }.glassEffectID("left", in: glass)
            if captain.longest > 0 { choice("Break now", "break-now", lit: true) { captain.rest() }.glassEffectID("main", in: glass) }
            choice("Keep going", "keep-going", lit: captain.longest == 0) { ship.carryOn() }.glassEffectID("right", in: glass)
        }
    }

    @ViewBuilder private var resting: some View {
        CalendarKey(glass: glass)
        wide(lit: false) { captain.endBreak() } label: { Text("Break's over").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam) }
            .glassEffectID("main", in: glass)
            .accessibilityIdentifier("endbreak")
        round("water.waves.and.arrow.down", "Logbook", on: false) { ship.toggle(.log) }.glassEffectID("right", in: glass)
    }

    // MARK: Pieces

    private func choice(_ name: String, _ id: String, lit: Bool, _ act: @escaping () -> Void) -> some View {
        wide(lit: lit, act) { Text(name).font(.system(size: 16, weight: lit ? .bold : .semibold)).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 8) }
            .accessibilityIdentifier(id)
    }

    private func round(_ symbol: String, _ name: String, on: Bool, _ act: @escaping () -> Void) -> some View {
        Button { Feel.tick(); act() } label: {
            Image(systemName: symbol).font(.system(size: 20, weight: .medium)).foregroundStyle(on ? Color.lamp : .foam)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 60, height: 60).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Circle())
        .accessibilityLabel(name)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func wide(lit: Bool, _ act: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        Button(action: act) {
            label().foregroundStyle(lit ? Color(hex: "#241503") : .foam).frame(maxWidth: .infinity, minHeight: 60).contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .lampGlass(lit)
        .shadow(color: lit ? .lamp.opacity(0.35) : .clear, radius: 22, y: 4)
    }
}

/// Coming up is easy, but not by accident: it fills while you hold.
struct HoldButton: View {
    var title: String
    var done: () -> Void
    @State private var filled = false
    @State private var steps: Task<Void, Never>?
    private let long = 1.1

    var body: some View {
        Text(title)
            .font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(alignment: .leading) {
                GeometryReader { g in
                    Rectangle().fill(Color.lamp.opacity(0.5)).frame(width: filled ? g.size.width : 0)
                }
            }
            .clipShape(Capsule())
            .contentShape(Capsule())
            .glassEffect(.regular.interactive(), in: Capsule())
            .onLongPressGesture(minimumDuration: long, maximumDistance: 60) {
                steps?.cancel()
                done()
            } onPressingChanged: { down in
                steps?.cancel()
                withAnimation(down ? .linear(duration: long) : .spring(duration: 0.35)) { filled = down }
                guard down else { return }
                steps = Task {
                    for i in 1...7 {
                        Feel.tap(CGFloat(i) / 8)
                        try? await Task.sleep(for: .seconds(long / 7))
                        if Task.isCancelled { return }
                    }
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Come up")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { done() }
            .accessibilityIdentifier("surface")
    }
}
