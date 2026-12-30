import SwiftUI

// What the shop and the wardrobe share.

extension Ware.Aisle {
    var name: String {
        switch self {
        case .costume: "Costume"
        case .sub: "Outside"
        case .dive: "The dive"
        case .room: "Inside"
        }
    }
}

extension Ware.Slot {
    var name: String {
        switch self {
        case .hat: "Head"
        case .face: "Face"
        case .outfit: "Body"
        case .back: "Back"
        case .paint: "Hull"
        case .topper: "On top"
        case .trim: "Round the hull"
        case .aura: "Around you"
        case .trail: "Behind you"
        case .lamp: "Lamp"
        case .room: "On the decks"
        }
    }
}

extension Gear.Perk {
    /// Next to the name of the slot.
    var name: String {
        switch self {
        case .sink: "Sink faster"
        case .coins: "More sand dollars"
        case .air: "Longer breaks"
        case .calm: "Strays pull less"
        case .luck: "More animals and finds"
        case .deep: "Long dives go deeper"
        }
    }
}

extension Gear.Kit {
    /// Everything it adds up to, shortest first. Empty with nothing useful on.
    var parts: [String] {
        [sink > 0 ? "+\(sink)% metres" : nil, deep > 0 ? "+\(deep)% after 30 min" : nil, coins > 0 ? "+\(coins)% sand dollars" : nil,
         air > 0 ? "+\(air) min breaks" : nil, calm > 0 ? "strays −\(calm)%" : nil, luck > 0 ? "finds +\(luck)%" : nil].compactMap { $0 }
    }
}

extension Ware {
    /// What it does for a dive, if anything.
    func perk(level: Int = 1) -> String? {
        guard let p = Gear.perk(slot) else { return nil }
        let n = Gear.power(self, level: level)
        return switch p {
        case .sink: "+\(n)% metres on every dive"
        case .coins: "+\(n)% sand dollars"
        case .air: "+\(n) min on breaks, from 15 min dives"
        case .calm: "Strays pull \(min(Gear.calmest, n))% less"
        case .luck: "Finds \(n)% more often, animals from 10 min dives"
        case .deep: "+\(n)% metres after the first 30 min"
        }
    }

    /// Where to look for something that isn't sold, when you've sunk this far.
    @MainActor func hint(_ store: Store) -> String {
        if let long { return from <= store.sea.reached ? "Rare. Any dive of \(long) minutes or more might bring it in." : "Rare. Below \(from.formatted()) m, on dives of \(long) minutes or more." }
        if let sea {
            guard let s = store.subjects.first(where: { store.realm($0.id) == sea }) else { return "Only drifts by in the \(sea.name)." }
            return from <= store.sea.reached(in: s.id) ? "Out there now, in the \(sea.name). Any 15 minutes of \(s.name) might bring it in." : "Only in the \(sea.name): \(s.name), below \(from.formatted()) m."
        }
        return from <= store.sea.reached ? "Out there now. Any dive of 15 minutes might bring it in." : "Drifts by somewhere below \(from.formatted()) m."
    }
}

/// One sand dollar, for next to a number.
struct SandDollar: View {
    var size: CGFloat = 16

    var body: some View {
        Canvas { c, s in WareArt.sandDollar(Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2), scale: s.width * 0.46), 1.7) }
            .frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// Something from the shop, on its own and holding still.
struct WareIcon: View {
    var ware: Ware
    var size: CGFloat

    var body: some View {
        Canvas { c, s in WareArt.draw(Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2), scale: s.height * 0.42), ware.key, 1.7) }
            .frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// What you have to spend.
struct PurseView: View {
    @Environment(Store.self) private var store

    var body: some View {
        let n = store.sandDollars
        HStack(spacing: 6) {
            SandDollar(size: 20)
            Text(n, format: .number).font(.system(size: 17, weight: .semibold)).monospacedDigit().foregroundStyle(Color.foam).contentTransition(.numericText(value: Double(n)))
        }
        .animation(.smooth(duration: 0.6), value: n)
        .padding(.leading, 10).padding(.trailing, 14).frame(height: 44).glassEffect(.regular, in: Capsule())
        .accessibilityElement(children: .ignore).accessibilityLabel("\(n) sand dollar\(n == 1 ? "" : "s")").accessibilityIdentifier("sand-dollars")
    }
}

struct ShutButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle()).accessibilityLabel("Close")
    }
}

/// The aisles, side by side on one piece of glass.
struct AislePicker: View {
    var aisles: [Ware.Aisle] = Ware.Aisle.allCases
    @Binding var picked: Ware.Aisle
    @Namespace private var glass

    var body: some View {
        HStack(spacing: 0) {
            ForEach(aisles, id: \.self) { a in
                let on = a == picked
                Button {
                    guard !on else { return }
                    Feel.tick()
                    withAnimation(.snappy(duration: 0.3)) { picked = a }
                } label: {
                    Text(a.name).font(.subheadline.weight(on ? .semibold : .medium)).foregroundStyle(on ? Color.lamp : .haze).lineLimit(1).minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background { if on { Capsule().fill(Color.lamp.opacity(0.16)).matchedGeometryEffect(id: "on", in: glass).padding(4) } }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("aisle-\(a.rawValue)")
            }
        }
        .glassEffect(.regular, in: Capsule())
    }
}

/// The big picture on top: you, the sub with everything round it, or one thing for the cabin. The only part that moves.
struct TryOn: View {
    var aisle: Ware.Aisle
    var look: Look
    /// For the cabin aisle, what's being looked at.
    var thing: String?
    /// Just bought or just put on.
    var joy = 0.0
    @State private var world = World()
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.scenePhase) private var phase

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26)
        TimelineView(.animation(minimumInterval: calm ? 1 / 30 : 1 / 60, paused: phase == .background)) { tl in
            Canvas(opaque: true) { c, size in
                let now = tl.date.timeIntervalSinceReferenceDate, t = calm ? 1.7 : now.truncatingRemainder(dividingBy: 10_000)
                let b = Brush(CanvasPen(c)), s = Pt(size.width, size.height)
                switch aisle {
                case .costume: StageArt.figure(b, s, calm ? 1 : t, look, joy: joy)
                case .room: StageArt.thing(b, s, t, thing ?? "beanbag")
                case .sub, .dive:
                    world.size = s
                    world.calm = calm
                    world.look = look
                    world.advance(to: now)
                    // Closer for the paint, further off for what goes round it. The sub sits a little above the middle.
                    let k = aisle == .sub ? 1.5 : 1.12
                    world.draw(b.at(Pt(-s.x * (k - 1) / 2, s.y * (0.5 - 0.47 * k)), scale: k))
                }
            }
        }
        .clipShape(shape).overlay(shape.strokeBorder(Color.white.opacity(0.1)))
        .accessibilityHidden(true)
        .onAppear {
            world.mode = .diving
            world.depth = 700
            world.size = Pt(345, 230)
            world.look = look
            world.settle()
        }
    }
}

/// One thing on a shelf.
struct WareCell: View {
    enum Mark: Equatable { case price(short: Bool), yours, on, lost }
    var ware: Ware
    var mark: Mark
    var picked: Bool
    /// For gear that's yours.
    var level: Int?
    var tap: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18), lost = mark == .lost
        Button(action: tap) {
            VStack(spacing: 4) {
                if lost {
                    WareIcon(ware: ware, size: 56).colorMultiply(.black).opacity(0.75).shadow(color: Color.haze.opacity(0.45), radius: 5)
                } else { WareIcon(ware: ware, size: 56) }
                foot.font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7).frame(height: 18)
            }
            .padding(.top, 10).padding(.bottom, 8).padding(.horizontal, 4).frame(maxWidth: .infinity)
            .background(shape.fill(Color.white.opacity(picked ? 0.13 : 0.06)))
            .overlay(shape.strokeBorder(picked ? Color.lamp : .white.opacity(0.07), lineWidth: picked ? 1.5 : 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(lost ? "Something not found yet" : ware.name).accessibilityValue(value)
        .accessibilityAddTraits(picked ? .isSelected : []).accessibilityIdentifier("ware-\(ware.key)")
    }

    @ViewBuilder private var foot: some View {
        switch mark {
        case .price(let short): HStack(spacing: 4) { SandDollar(size: 13); Text("\(ware.price)").monospacedDigit() }.foregroundStyle(short ? Color.haze : .foam)
        case .yours: Text(level.map { "Level \($0)" } ?? "Yours").foregroundStyle(Color.haze)
        case .on: Label(level.map { "Level \($0)" } ?? "On", systemImage: "checkmark").labelStyle(.titleAndIcon).foregroundStyle(Color.lamp)
        case .lost: Text(ware.isRare ? "Rare" : "Find it").foregroundStyle(ware.isRare ? Color.lamp.opacity(0.8) : .deep)
        }
    }

    private var value: String {
        switch mark {
        case .price: "\(ware.price) sand dollars"
        case .yours: "Yours" + (level.map { ", level \($0)" } ?? "")
        case .on: "On" + (level.map { ", level \($0)" } ?? "")
        case .lost: "Can't be bought"
        }
    }
}

/// The one button at the bottom. Lit when it's the way forward.
struct WareButton: View {
    var title: String
    var lit = false
    var price: Int?
    var act: () -> Void

    var body: some View {
        Button(action: act) {
            HStack(spacing: 8) {
                Text(title).lineLimit(1).minimumScaleFactor(0.7)
                if let price { SandDollar(size: 20); Text("\(price)").monospacedDigit() }
            }
            .font(.system(size: 17, weight: .bold)).foregroundStyle(lit ? Color(hex: "#241503") : .foam)
            .padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 54).contentShape(Capsule())
        }
        .buttonStyle(.plain).lampGlass(lit)
    }
}

/// What's on the shelves goes dark before it gets to the counter, so the words and buttons there can be read.
struct ShelfShade: View {
    var body: some View {
        let dark = Color(hex: "#040D16")
        LinearGradient(stops: [.init(color: dark.opacity(0), location: 0), .init(color: dark, location: 0.3), .init(color: dark, location: 1)], startPoint: .top, endPoint: .bottom)
            .padding(.top, -20).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}
