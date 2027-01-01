import SwiftUI

extension Ship {
    /// Straight to one page of the plan, from anywhere, a dive included.
    func leaf(to p: PlanScreen.Page) {
        place = .plan
        page = p
    }
}

/// The calendar button. A tap opens the plan. Held, or tapped twice, the glass it's made of rises and opens into the plan's pages,
/// to go straight to one. The finger that held it can slide up onto a page and let go there. On a dive a tap does that too, and the clock runs on.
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
    /// It came down before the tap before it had done anything.
    @State private var second = false
    /// Where the button is on the screen, and the page the finger has slid onto.
    @State private var home = CGRect.zero
    @State private var over: PlanScreen.Page?

    @State private var trace = ""
    private func note(_ w: String) { trace += "\(w)@\(Int(Date().timeIntervalSinceReferenceDate * 1000) % 1_000_000) " }
    private static let t2 = ProcessInfo.processInfo.environment["FATHOM_T2"] != nil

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
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { home = $0 }
        .overlay(alignment: .bottomLeading) {
            ZStack(alignment: .bottomLeading) {
                key(choosing).opacity(open ? 0 : 1).allowsHitTesting(!open || held).accessibilityHidden(open)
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
            .simultaneousGesture(TapGesture(count: 2).onEnded { note("T2") }, isEnabled: Self.t2)
            .accessibilityValue(trace)
            .onChange(of: pressed) { _, now in note(now ? "P" : "p"); if !now { Task { if !pressed { letGo() } } } }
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
            .background { Capsule().fill(Color.white.opacity(over == p ? 0.16 : 0)).padding(.horizontal, 8).animation(.easeOut(duration: 0.12), value: over) }
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("leaf-\(p.rawValue.lowercased())")
    }

    /// Goes by when the finger really came and went. A tap and a hold as two gestures can mistake one for the other when the phone is busy.
    private var press: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($pressed) { _, s, _ in s = true }
            .onChanged { v in
                guard since == nil else {
                    let p = held ? page(at: v.location) : nil
                    if p != over { over = p; if p != nil { Feel.tick() } }
                    return
                }
                since = v.time
                note("down(\(Int(v.time.timeIntervalSinceReferenceDate * 1000) % 1_000_000))")
                if soon != nil { second = true; soon?.cancel(); soon = nil }
                guard ship.choice == nil else { return }
                holding = Task {
                    try? await Task.sleep(for: .seconds(Self.long))
                    guard !Task.isCancelled, since != nil, !held else { return }
                    held = true
                    opened()
                }
            }
            .onEnded { v in
                note("up(\(Int(v.time.timeIntervalSinceReferenceDate * 1000) % 1_000_000))")
                let down = since.map { v.time.timeIntervalSince($0) } ?? 0, done = held, twice = second
                letGo()
                // Let go on a page, and that's the one. Anywhere else, they stay open to tap.
                if done, ship.leafing, let p = page(at: v.location) { Feel.tick(); return ship.leaf(to: p) }
                guard !done, hypot(v.translation.width, v.translation.height) < 40 else { return }
                if down >= Self.long, ship.choice == nil { opened() } else { tapped(again: twice) }
            }
    }

    private func letGo() {
        holding?.cancel()
        (holding, since, held, over, second) = (nil, nil, false, nil, false)
    }

    /// Worked out from where the button is, so it's right while the pages are still growing out of it. A finger may stray a little to the sides.
    private func page(at p: CGPoint) -> PlanScreen.Page? {
        let all = PlanScreen.Page.allCases, up = home.maxY - (Self.side + 18) - 8 - p.y
        guard up >= 0, up < CGFloat(all.count) * Self.row, p.x > home.minX - 30, p.x < home.minX + 240 else { return nil }
        return all[all.count - 1 - Int(up / Self.row)]
    }

    private func opened() {
        soon?.cancel()
        soon = nil
        open()
    }

    /// One tap waits a moment for a second one. Nothing else is worth waiting for: Back goes straight back.
    private func tapped(again: Bool) {
        guard ship.choice == nil, !diving else { return act() }
        if again { return opened() }
        soon = Task {
            try? await Task.sleep(for: .seconds(Self.twice))
            guard !Task.isCancelled else { return }
            soon = nil
            act()
        }
    }

    private func act() {
        note("act")
        Feel.tick()
        if ship.choice != nil { ship.stopChoosing() } else if diving { open() } else { ship.toggle(.plan) }
    }

    private func open() {
        note("open")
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
