import SwiftUI

/// Everything that's yours to put on: you, the sub and the dive. Shown as a sheet.
struct WardrobeScreen: View {
    /// Shows the shop. Called once the wardrobe has shut itself.
    var toShop: () -> Void = {}
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var aisle = Ware.Aisle.costume
    @State private var joy = 0.0
    @State private var leaving = false

    var body: some View {
        GeometryReader { g in
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Text("Wardrobe").font(.story(24, .medium)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    ShutButton()
                }
                TryOn(aisle: aisle, look: store.look, joy: joy).frame(height: min(320, max(170, g.size.height * 0.38)))
                kit
                AislePicker(aisles: [.costume, .sub, .dive], picked: $aisle)
                rails
            }
            .padding(.horizontal, 18).padding(.top, 18)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { foot.padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 8).background { ShelfShade() } }
        .background(LinearGradient(colors: [Color(hex: "#0A2236"), Color(hex: "#040D16")], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .presentationDragIndicator(.visible)
        // Two sheets can't be up at once.
        .onDisappear { if leaving { toShop() } }
        .accessibilityElement(children: .contain).accessibilityIdentifier("wardrobe")
    }

    /// What it all does together.
    private var kit: some View {
        let k = store.kit, set = Gear.set(Set(k.worn))
        return VStack(spacing: 3) {
            Text(k.parts.isEmpty ? "Nothing on that helps a dive yet" : k.parts.map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }.joined(separator: " · ")).font(.subheadline.weight(.semibold)).foregroundStyle(k.parts.isEmpty ? Color.haze : .lamp)
                .lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
            if let set { Text("\(set.name) set: +\(Gear.matched)% metres and sand dollars").font(.footnote).foregroundStyle(Color.foam) }
        }
        .multilineTextAlignment(.center).frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine).accessibilityIdentifier("kit")
    }

    /// What you own that can be put on.
    private var mine: [Ware] {
        let owned = store.owned
        return Ware.all.filter { $0.slot != .room && owned.contains($0.key) }
    }

    private var rails: some View {
        let mine = mine, slots = Ware.Slot.allCases.filter { s in s.aisle == aisle && mine.contains { $0.slot == s } }
        return ScrollView {
            if slots.isEmpty {
                VStack(spacing: 6) {
                    Text("Nothing on this rail yet").font(.story(20, .medium)).foregroundStyle(Color.foam)
                    Text(aisle == .dive ? "Pinch sells things for the dive." : "Pinch sells things, and dives of 15 minutes or more sometimes bring one in.").font(.subheadline).foregroundStyle(Color.haze)
                }
                .multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.top, 28).padding(.horizontal, 20)
            }
            VStack(alignment: .leading, spacing: 16) {
                ForEach(slots, id: \.self) { s in
                    VStack(alignment: .leading, spacing: 8) {
                        Text([s.name, Gear.perk(s)?.name].compactMap { $0 }.joined(separator: " · ")).label().accessibilityAddTraits(.isHeader)
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                nothing(s)
                                ForEach(mine.filter { $0.slot == s }) { w in
                                    let on = store.look.has(w.key)
                                    WareCell(ware: w, mark: on ? .on : .yours, picked: on, level: Gear.perk(s) == nil ? nil : store.level(w)) { tap(w, on) }.frame(width: 82)
                                }
                            }
                        }
                        .scrollIndicators(.hidden).scrollClipDisabled()
                    }
                }
            }
            .padding(.top, 4).padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
        .id(aisle)
    }

    private func nothing(_ s: Ware.Slot) -> some View {
        let on = store.look[s] == nil, shape = RoundedRectangle(cornerRadius: 18)
        return Button {
            guard !on else { return }
            Feel.tick()
            withAnimation(.snappy(duration: 0.2)) { store.takeOff(s) }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: "circle.slash").font(.system(size: 24, weight: .light)).foregroundStyle(on ? Color.lamp : .deep).frame(width: 56, height: 56)
                Text("Nothing").font(.footnote.weight(.semibold)).foregroundStyle(on ? Color.lamp : .haze).lineLimit(1).minimumScaleFactor(0.7).frame(height: 18)
            }
            .padding(.top, 10).padding(.bottom, 8).frame(width: 82)
            .background(shape.fill(Color.white.opacity(on ? 0.13 : 0.06)))
            .overlay(shape.strokeBorder(on ? Color.lamp : .white.opacity(0.07), lineWidth: on ? 1.5 : 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Nothing, \(s.name.lowercased())").accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("nothing-\(s.rawValue)")
    }

    private func tap(_ w: Ware, _ on: Bool) {
        Feel.latch()
        withAnimation(.snappy(duration: 0.2)) { if on { store.takeOff(w.slot) } else { store.wear(w.key) } }
        if !on { cheer() }
    }

    @ViewBuilder private var foot: some View {
        HStack(spacing: 10) {
            if !mine.isEmpty { WareButton(title: "Surprise me", lit: true) { surprise() }.accessibilityIdentifier("surprise") }
            WareButton(title: mine.isEmpty ? "Go to Pinch's shop" : "Shop", lit: mine.isEmpty) { Feel.tick(); leaving = true; dismiss() }
                .frame(maxWidth: mine.isEmpty ? .infinity : 120).accessibilityIdentifier("to-shop")
        }
    }

    /// Anything you own, in any mix, but never what you've got on already.
    private func surprise() {
        let was = store.look
        var next = was
        for _ in 0..<12 {
            next = Look()
            for s in Ware.Slot.allCases {
                let rail = mine.filter { $0.slot == s }
                // Now and then a place is left empty, or it all gets a bit much.
                if let w = rail.randomElement(), Double.random(in: 0..<1) < 0.75 { next.put(on: w.key) }
            }
            if next != was { break }
        }
        Feel.bloom()
        withAnimation(.snappy) { store.wear(next) }
        cheer()
    }

    private func cheer() {
        joy = 1
        Task { try? await Task.sleep(for: .seconds(1.2)); joy = 0 }
    }
}
