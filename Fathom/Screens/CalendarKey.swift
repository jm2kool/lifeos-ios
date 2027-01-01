import SwiftUI

extension Ship {
    /// Straight to one page of the plan, from anywhere, a dive included.
    func leaf(to p: PlanScreen.Page) {
        place = .plan
        page = p
    }
}

/// The calendar button. A tap opens the plan. Held, or tapped twice, the glass it's made of rises and opens into the plan's pages,
/// to go straight to one. On a dive a tap does that too, and the clock runs on.
struct CalendarKey: View {
    @Environment(Ship.self) private var ship
    @Environment(Captain.self) private var captain
    @Environment(\.accessibilityReduceMotion) private var calm
    var glass: Namespace.ID
    @State private var soon: Task<Void, Never>?
    @State private var openedAt = Date.distantPast

    private static let side: CGFloat = 60, row: CGFloat = 50
    /// How long a tap waits to see whether there's another.
    private static let twice = 0.25
    /// Most taps are over in 0.15, so this is as soon as it can be told from one.
    private static let long = 0.2

    /// A finger on it, since when, and whether that has opened it already.
    @GestureState private var pressed = false
    @State private var since: Date?
    @State private var holding: Task<Void, Never>?
    @State private var held = false
    @State private var lastTap = Date.distantPast

    private var diving: Bool { captain.dive.map { $0.phase != .resting } ?? false }

    var body: some View {
        let open = ship.leafing, choosing = ship.choice != nil, pages = PlanScreen.Page.allCases
        ZStack {
            // What's left where the button was.
            if open {
                Button { shut() } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .medium)).foregroundStyle(Color.haze).frame(width: Self.side, height: Self.side).contentShape(Circle())
                }
                .buttonStyle(.plain).transition(.opacity).accessibilityLabel("Close").accessibilityIdentifier("leaf-close")
            }
        }
        .frame(width: Self.side, height: Self.side)
        .overlay(alignment: .bottomLeading) {
            ZStack(alignment: .bottomLeading) {
                key(choosing).opacity(open ? 0 : 1).allowsHitTesting(!open).accessibilityHidden(open)
                if open {
                    VStack(spacing: 0) { ForEach(pages) { row($0) } }
                        .padding(.vertical, 8).frame(width: 200)
                        .transition(.opacity.combined(with: .scale(scale: calm ? 1 : 0.7, anchor: .bottomLeading)))
                }
            }
            .frame(width: open ? 200 : Self.side, height: open ? CGFloat(pages.count) * Self.row + 16 : Self.side, alignment: .bottomLeading)
            .clipShape(RoundedRectangle(cornerRadius: Self.side / 2))
            // One piece of glass all the way: a circle at this size, a card once it has grown.
            .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: Self.side / 2))
            .glassEffectID("left", in: glass)
            .offset(y: open ? -(Self.side + 18) : 0)
        }
        .animation(calm ? .easeInOut(duration: 0.2) : .bouncy(duration: 0.3, extraBounce: 0.08), value: open)
        .zIndex(1)
        .onDisappear { soon?.cancel(); letGo() }
    }

    private func key(_ choosing: Bool) -> some View {
        let on = ship.place == .plan
        return Image(systemName: choosing ? "xmark" : "calendar").font(.system(size: 20, weight: .medium)).foregroundStyle(on ? Color.lamp : .foam)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: Self.side, height: Self.side).contentShape(Circle())
            .gesture(press)
            .onChange(of: pressed) { _, now in if !now { Task { letGo() } } }
            .accessibilityElement()
            .accessibilityLabel(choosing ? "Back" : "Plan")
            .accessibilityHint(choosing ? "" : "Hold or tap twice for its pages")
            .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { act() }
            .accessibilityAction(named: "Choose a page") { open() }
    }

    private func row(_ p: PlanScreen.Page) -> some View {
        let on = ship.place == .plan && ship.page == p
        return Button { Feel.tick(); ship.leaf(to: p) } label: {
            HStack(spacing: 14) {
                Image(systemName: p.symbol).font(.system(size: 17, weight: .medium)).foregroundStyle(on ? Color.lamp : .haze).frame(width: 24)
                Text(p.rawValue).font(.system(size: 17, weight: on ? .semibold : .medium)).foregroundStyle(Color.foam)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20).frame(height: Self.row).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("leaf-\(p.rawValue.lowercased())")
    }

    /// Goes by when the finger really came and went. A tap and a hold as two gestures can mistake one for the other when the phone is busy.
    private var press: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($pressed) { _, s, _ in s = true }
            .onChanged { v in
                guard since == nil else { return }
                since = v.time
                guard ship.choice == nil else { return }
                holding = Task {
                    try? await Task.sleep(for: .seconds(Self.long))
                    guard !Task.isCancelled, since != nil, !held else { return }
                    held = true
                    opened()
                }
            }
            .onEnded { v in
                let down = since.map { v.time.timeIntervalSince($0) } ?? 0, done = held
                letGo()
                guard !done, hypot(v.translation.width, v.translation.height) < 40 else { return }
                if down >= Self.long, ship.choice == nil { opened() } else { tapped(at: v.time) }
            }
    }

    private func letGo() {
        holding?.cancel()
        (holding, since, held) = (nil, nil, false)
    }

    private func opened() {
        soon?.cancel()
        open()
    }

    /// One tap waits a moment for a second one. Nothing else is worth waiting for: Back goes straight back.
    private func tapped(at time: Date) {
        guard ship.choice == nil, !diving else { return act() }
        let again = time.timeIntervalSince(lastTap) < Self.twice + 0.1
        lastTap = again ? .distantPast : time
        if again { return opened() }
        soon?.cancel()
        soon = Task {
            try? await Task.sleep(for: .seconds(Self.twice))
            guard !Task.isCancelled else { return }
            act()
        }
    }

    private func act() {
        Feel.tick()
        if ship.choice != nil { ship.stopChoosing() } else if diving { open() } else { ship.toggle(.plan) }
    }

    private func open() {
        guard !ship.leafing else { return }
        Feel.latch()
        openedAt = Date()
        ship.leafing = true
    }

    /// Two quick taps on a dive are still one wish to open it.
    private func shut() {
        guard Date().timeIntervalSince(openedAt) > 0.5 else { return }
        Feel.tick()
        ship.leafing = false
    }
}
