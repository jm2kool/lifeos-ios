import SwiftUI

/// Pinch's shop. Tap something to try it on; it's only yours once it's paid for. Shown as a sheet.
struct ShopScreen: View {
    @Environment(Store.self) private var store
    @State private var aisle: Ware.Aisle
    @State private var picked: Ware?
    /// What Pinch says after a sale, until you look at something else.
    @State private var thanks: String?
    @State private var joy = 0.0

    init(aisle: Ware.Aisle = .costume) { _aisle = State(initialValue: aisle) }

    var body: some View {
        GeometryReader { g in
            VStack(spacing: 12) {
                header
                TryOn(aisle: aisle, look: trying, thing: picked?.key, joy: joy).frame(height: min(270, max(150, g.size.height * 0.31)))
                words
                AislePicker(picked: $aisle)
                shelves
            }
            .padding(.horizontal, 18).padding(.top, 18)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { till.padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 8).background { ShelfShade() } }
        .background(LinearGradient(colors: [Color(hex: "#0A2236"), Color(hex: "#040D16")], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .presentationDragIndicator(.visible)
        .onChange(of: aisle, initial: true) { _, a in
            thanks = nil
            // There's always something standing in the light.
            picked = a == .room ? Ware.all.first { $0.slot == .room && !store.owned.contains($0.key) } ?? Ware.all.first { $0.slot == .room } : nil
        }
        .accessibilityElement(children: .contain).accessibilityIdentifier("shop")
    }

    /// What you've got on, with the thing you're looking at over it.
    private var trying: Look {
        var l = store.look
        if let w = picked, !lost(w) { l.put(on: w.key) }
        return l
    }

    private func lost(_ w: Ware) -> Bool { w.isFound && !store.owned.contains(w.key) }

    private var header: some View {
        HStack(spacing: 10) {
            Pinch(joy: joy).frame(width: 50, height: 46)
            VStack(alignment: .leading, spacing: 1) {
                Text("Pinch's shop").font(.story(20, .medium)).foregroundStyle(Color.foam).accessibilityAddTraits(.isHeader)
                Text("1 sand dollar for every 10 m").font(.caption).foregroundStyle(Color.haze)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            PurseView()
            ShutButton()
        }
    }

    private var words: some View {
        VStack(spacing: 3) {
            Text(picked.map { lost($0) ? "Not found yet" : $0.name } ?? "Have a look round").font(.story(20, .medium)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.7)
            Text(perk ?? " ").font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp).lineLimit(1).minimumScaleFactor(0.7).accessibilityIdentifier("perk")
            Text(line).font(.subheadline).foregroundStyle(Color.haze).lineLimit(2, reservesSpace: true).minimumScaleFactor(0.8)
        }
        .multilineTextAlignment(.center).frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine).accessibilityIdentifier("shop-words")
    }

    /// What it would do for you, at the level you've got it to.
    private var perk: String? { picked.flatMap { w in lost(w) && !w.isRare ? nil : w.perk(level: store.level(w)) } }

    private var line: String {
        if let thanks { return thanks }
        guard let w = picked else { return "Tap anything to try it on. Pinch doesn't mind." }
        return lost(w) ? w.hint(store) : w.line
    }

    private var shelves: some View {
        let slots = Ware.Slot.allCases.filter { $0.aisle == aisle }
        return ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), alignment: .leading, spacing: 8) {
                ForEach(slots, id: \.self) { s in
                    Section {
                        ForEach(Ware.all.filter { $0.slot == s }) { w in WareCell(ware: w, mark: mark(w), picked: picked == w, level: store.owned.contains(w.key) && Gear.perk(w.slot) != nil ? store.level(w) : nil) { pick(w) } }
                    } header: {
                        if slots.count > 1 { Text([s.name, Gear.perk(s)?.name].compactMap { $0 }.joined(separator: " · ")).label().padding(.top, 6).accessibilityAddTraits(.isHeader) }
                    }
                }
            }
            .padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
        .id(aisle)
    }

    private func mark(_ w: Ware) -> WareCell.Mark {
        if store.owned.contains(w.key) { return store.look.has(w.key) ? .on : .yours }
        return w.isFound ? .lost : .price(short: store.sandDollars < w.price)
    }

    private func pick(_ w: Ware) {
        Feel.tick()
        withAnimation(.snappy(duration: 0.2)) {
            thanks = nil
            // A second tap puts it back on the shelf.
            picked = picked == w && aisle != .room ? nil : w
        }
    }

    @ViewBuilder private var till: some View {
        if let w = picked {
            if store.owned.contains(w.key) {
                if w.slot == .room { quiet("Yours, and in the sub") } else {
                    let on = store.look.has(w.key)
                    WareButton(title: on ? "Take it off" : "Put it on", lit: !on) {
                        Feel.latch()
                        withAnimation(.snappy) {
                            if on { store.takeOff(w.slot); picked = nil } else { store.wear(w.key); cheer() }
                            thanks = nil
                        }
                    }
                    .accessibilityIdentifier("wear")
                }
            } else if w.isFound {
                quiet("Can't be bought, only found")
            } else {
                let short = w.price - store.sandDollars
                if short > 0 { quiet("\(short) more to go · \(store.metres(until: w).formatted()) m").accessibilityIdentifier("buy") } else {
                    WareButton(title: "Buy", lit: true, price: w.price) { buy(w) }
                        .accessibilityLabel("Buy \(w.name) for \(w.price) sand dollars").accessibilityIdentifier("buy")
                }
            }
        } else { quiet("Gear gets better the more you dive in it") }
    }

    private func quiet(_ text: String) -> some View {
        Text(text).font(.subheadline.weight(.medium)).foregroundStyle(Color.haze).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 54)
    }

    private func buy(_ w: Ware) {
        guard store.buy(w) else { return Feel.tug() }
        Feel.bloom()
        withAnimation(.snappy) { thanks = w.slot == .room ? "It's aboard already. Go and find it." : "Suits you. It's on already." }
        cheer()
    }

    private func cheer() {
        joy = 1
        Task { try? await Task.sleep(for: .seconds(1.6)); joy = 0 }
    }
}

/// Behind the counter.
private struct Pinch: View {
    var joy: Double
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        // Twenty a second is plenty for a crab.
        TimelineView(.animation(minimumInterval: 1 / 20, paused: calm)) { tl in
            Canvas { c, s in
                let t = calm ? 1.7 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                PinchArt.draw(Brush(CanvasPen(c)).at(Pt(s.width * 0.46, s.height * 0.52), scale: s.height * 0.44), t, joy: joy)
            }
        }
        .accessibilityHidden(true)
    }
}
