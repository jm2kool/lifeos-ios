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
                case .arrived: landed
                case .resting where ship.place == .now: resting
                default: idle
                }
            }
            .frame(height: 60)
        }
        .animation(.bouncy(duration: 0.5, extraBounce: 0.05), value: ship.place)
        .animation(.bouncy(duration: 0.5, extraBounce: 0.05), value: captain.dive?.phase)
    }

    // MARK: Nothing going on

    /// At mealtimes the lamp doesn't call you to work, though diving still works.
    private var eating: Bool { if case .meal = store.focus { store.chosen == nil && store.again == nil } else { false } }

    @ViewBuilder private var idle: some View {
        round("calendar", "Plan", on: ship.place == .plan) { ship.toggle(.plan) }.glassEffectID("left", in: glass)
        if ship.place == .now {
            wide(lit: !eating) { ship.dive() } label: {
                HStack(spacing: 8) {
                    Text("Dive").font(.system(size: 21, weight: .bold)).fontWidth(.expanded)
                    Text(store.diveMinutes == 0 ? "no limit" : "\(store.diveMinutes) min").font(.system(size: 15, weight: .medium)).opacity(0.62)
                        .contentTransition(.numericText(value: Double(store.diveMinutes))).animation(.snappy(duration: 0.25), value: store.diveMinutes)
                }
            }
            .glassEffectID("main", in: glass)
            .accessibilityLabel("Dive")
            .accessibilityHint((store.target.map(store.title) ?? store.chapter(store.again)?.name).map { "Starts \($0)" } ?? "Starts a focus session")
            .accessibilityIdentifier("dive")
        } else {
            wide(lit: false) { ship.place = .now } label: {
                HStack(spacing: 9) {
                    Circle().fill(Color.lamp).frame(width: 9, height: 9).shadow(color: .lamp, radius: 6)
                    Text("Now").font(.system(size: 17, weight: .semibold)).fontWidth(.expanded).foregroundStyle(Color.foam)
                }
            }
            .glassEffectID("main", in: glass)
        }
        round("water.waves.and.arrow.down", "Logbook", on: ship.place == .log) { ship.toggle(.log) }.glassEffectID("right", in: glass)
    }

    // MARK: Down there

    @ViewBuilder private var diving: some View {
        let paused = captain.dive?.phase != .down
        round(paused ? "play.fill" : "pause.fill", paused ? "Carry on" : "Pause", on: paused) { paused ? captain.resume() : captain.pause() }
            .glassEffectID("left", in: glass)
        HoldButton(title: "Hold to come up") { captain.surface() }
            .glassEffectID("main", in: glass)
    }

    @ViewBuilder private var landed: some View {
        if captain.dive?.blockId != nil || captain.dive?.chapterId != nil {
            wide(lit: false) { captain.finish(.more) } label: { Text("Another go").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam) }
                .glassEffectID("left", in: glass)
            wide(lit: true) { captain.finish(.done) } label: { Text("Finished it").font(.system(size: 17, weight: .bold)) }
                .glassEffectID("main", in: glass)
                .accessibilityIdentifier("finished")
        } else {
            wide(lit: true) { captain.finish(.done) } label: { Text("Take your break").font(.system(size: 17, weight: .bold)) }
                .glassEffectID("main", in: glass)
                .accessibilityIdentifier("finished")
        }
    }

    @ViewBuilder private var resting: some View {
        round("calendar", "Plan", on: false) { ship.toggle(.plan) }.glassEffectID("left", in: glass)
        wide(lit: false) { captain.endBreak() } label: { Text("Break's over").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam) }
            .glassEffectID("main", in: glass)
            .accessibilityIdentifier("endbreak")
        round("water.waves.and.arrow.down", "Logbook", on: false) { ship.toggle(.log) }.glassEffectID("right", in: glass)
    }

    // MARK: Pieces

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
