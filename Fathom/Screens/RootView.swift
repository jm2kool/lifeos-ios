import SwiftUI

struct RootView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View { if FX.contains("bare") { ProbeList() } else if FX.contains("barenav") { NavigationStack { ProbeList() } } else if FX.contains("alone") { PlanScreen().background(Color.black) } else { whole } }
    @ViewBuilder var whole: some View {
        @Bindable var ship = ship
        ZStack {
            if !FX.contains("sea") { OceanView(world: ship.world, paused: covered || ((ship.still || FX.contains("pause")) && ship.place == .plan), tips: phase == .active && ship.place == .now && ship.rating == nil && captain.dive == nil && !ship.aboard, slow: captain.dive?.isUnderway == true || ship.place != .now, hatch: inside ? ship.hatch : Hatch()) }
            Group {
                switch captain.dive?.phase {
                // The plan, mid-dive. The sea and the sub are still there behind it.
                case let p? where p != .resting && ship.place == .plan:
                    PlanScreen().background { Color.black.opacity(0.55).ignoresSafeArea() }.transition(passage(.top))
                case .down, .paused, .adrift: DiveScreen()
                case .arrived: LandingScreen()
                case .resting where ship.place == .now: BreakScreen()
                default:
                    switch ship.place {
                    case .plan: PlanScreen().transition(passage(.top))
                    case .now: if ship.choice == nil { NowScreen() } else { LengthScreen() }
                    case .log: LogScreen().transition(passage(.bottom))
                    }
                }
            }
            .transition(.opacity)
            // Nothing written on the water while the water comes closer.
            .opacity(inside ? 0 : 1).allowsHitTesting(!inside).accessibilityHidden(inside)
            if !FX.contains("door") { HatchDoor() }
            if ship.leafing {
                Color.clear.contentShape(Rectangle()).ignoresSafeArea().onTapGesture { ship.leafing = false }.accessibilityHidden(true)
            }
            if inside { CabinScreen().transition(.asymmetric(insertion: .identity, removal: .opacity)).zIndex(1) }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if !inside && !ship.writing && !(FX.contains("dock") && ship.place == .plan) { Dock().padding(.horizontal, 16).padding(.bottom, 6) } }
        .overlay(alignment: .top) { ToastView() }
        // Never on a dive, nor over a landing.
        .overlay(alignment: .top) { if let u = ship.update, captain.dive == nil, !ship.aboard { UpdateCard(update: u) } }
        .animation(calm ? .easeInOut(duration: 0.25) : .smooth(duration: 0.55), value: ship.place)
        .animation(.smooth(duration: 0.6), value: captain.dive?.phase)
        .animation(.smooth(duration: 0.35), value: inside)
        .sheet(isPresented: $ship.showsSettings) { SettingsScreen() }
        .sheet(item: $ship.asking) { AskSheet(clash: $0.clash, revise: $0.revise) }
        .sheet(item: $ship.debriefing, onDismiss: { ship.debriefed() }) { DebriefSheet(exam: $0) }
        .sheet(isPresented: $ship.showsRewards) { RewardsScreen().presentationDetents([.large]).presentationDragIndicator(.visible) }
        .sheet(isPresented: $ship.showsAir) { AirSheet() }
        .sheet(isPresented: $ship.showsShop) { ShopScreen() }
        .sheet(isPresented: $ship.showsWardrobe) { WardrobeScreen { ship.showsShop = true } }
        .fullScreenCover(isPresented: $ship.showsYear) { YearScreen() }
        .fullScreenCover(item: $ship.exploring) { WreckScreen(exam: $0) }
        .fullScreenCover(item: $ship.partying) { PartyScreen(exam: $0) }
        .fullScreenCover(item: $ship.calming) { BreatheScreen(calm: $0) }
        .fullScreenCover(item: $ship.rating) { DepthScreen(rating: $0) }
        .onChange(of: captain.landing) { _, l in if let l { ship.landed(l) } }
        .onChange(of: captain.dive?.phase) { ship.leafing = false; ship.updateSea() }
        // The screen stays on while the clock's running. Paused or landed, it can sleep again.
        .onChange(of: captain.dive?.phase == .down && phase == .active, initial: true) { _, on in UIApplication.shared.isIdleTimerDisabled = on }
        .onChange(of: ship.place) { ship.updateSea() }
        .onChange(of: store.sea) { ship.updateSea() }
        .onChange(of: store.look) { ship.updateSea(); ship.cabin.look = store.look }
        .onChange(of: store.chosen) { ship.updateSea() }
        .onChange(of: store.again) { ship.updateSea() }
        .onChange(of: ship.berth) { ship.updateSea() }
        .onChange(of: captain.dive?.subjectId) { ship.updateSea() }
        .task {
            // Blocks start, slip and swim off by themselves, so look at the clock now and then.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(captain.dive == nil ? 15 : 2))
                store.refresh()
                captain.mind()
                ship.updateSea()
            }
        }
    }

    /// Nobody can see the sea, so it can hold still.
    private var covered: Bool {
        if phase == .background || ship.within || ship.showsYear { return true }
        if captain.dive?.phase == .resting && ship.place == .now { return true }
        if ship.rating != nil || ship.calming != nil { return true }
        return ship.exploring != nil || ship.partying != nil
    }

    private var inside: Bool { ship.aboard && captain.dive == nil }

    private func passage(_ edge: Edge) -> AnyTransition { calm ? .opacity : .move(edge: edge).combined(with: .opacity) }
}

/// What just happened, with a way back.
struct ToastView: View {
    @Environment(Store.self) private var store

    var body: some View {
        if let t = store.toast {
            HStack(spacing: 14) {
                Text(t.text).font(.subheadline).foregroundStyle(Color.foam).fixedSize(horizontal: false, vertical: true).allowsHitTesting(false)
                if let undo = t.undo {
                    Button("Undo") { undo(); Feel.tap(); withAnimation(.snappy) { store.toast = nil } }
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp)
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 13)
            // It lies over the buttons at the top, so only Undo takes a tap. From iOS 27 glass takes them all if it's let.
            .background { Color.clear.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24)).allowsHitTesting(false) }
            .padding(.horizontal, 20).padding(.top, 6)
            .transition(.move(edge: .top).combined(with: .opacity))
            .task(id: t.id) {
                try? await Task.sleep(for: .seconds(t.undo == nil ? 4 : 7))
                withAnimation(.snappy) { if store.toast?.id == t.id { store.toast = nil } }
            }
            .id(t.id)
        }
    }
}
