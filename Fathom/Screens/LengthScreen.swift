import SwiftUI

/// How deep? The water over the sub is the dive: slide it up to stay longer, and right over the top for no limit.
struct LengthScreen: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @State private var from: Double?
    @GestureState private var touching = false
    @State private var picking = false

    private var free: Bool { ship.length == Length.free }

    var body: some View {
        ZStack(alignment: .top) {
            GeometryReader { g in
                ZStack(alignment: .topLeading) {
                    Color.clear.contentShape(Rectangle()).gesture(slide(g.size.height))
                    scale(g.size)
                    float(g.size)
                }
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)
            VStack(spacing: 2) {
                PickPill(title: title, color: color) { picking = true }
                heading.allowsHitTesting(false)
            }
            .padding(.horizontal, 24)
        }
        .sheet(isPresented: $picking) { PickSheet(current: ship.aim) { ship.take($0) } }
        // If the system takes the touch away, the water still has to come to rest.
        .onChange(of: touching) { _, on in if !on, from != nil { from = nil; ship.settle() } }
        .onDisappear { ship.world.sliding = false }
    }

    // MARK: The words

    private var heading: some View {
        VStack(spacing: 3) {
            ZStack {
                if free {
                    GlimmerText(text: "No limit", font: .dial(44, .regular), lift: 3).transition(.scale(scale: 0.8).combined(with: .opacity))
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(ship.length)").font(.dial(60)).foregroundStyle(Color.foam).contentTransition(.numericText(value: Double(ship.length)))
                        Text("min").font(.dial(18)).foregroundStyle(Color.haze)
                    }
                    .transition(.scale(scale: 1.15).combined(with: .opacity))
                }
            }
            .frame(height: 68)
            Text(caption).font(.footnote.weight(.medium)).foregroundStyle(Color.foam.opacity(0.85)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
        .shadow(color: .black.opacity(0.45), radius: 8)
        .animation(.snappy(duration: 0.3), value: ship.length)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("How deep, for \(title)")
        .accessibilityValue(free ? "No limit" : "\(ship.length) minutes")
        .accessibilityHint(caption)
        .accessibilityAdjustableAction { ship.pick(Length.step(ship.length, longer: $0 == .increment)) }
        .accessibilityIdentifier("length")
    }

    private var title: String { store.title(ship.aim) }
    private var color: Color? { ship.aim.subject == nil ? nil : store.color(ship.aim.subject) }

    private var caption: String {
        if free { return "No line to hold you. You fall faster the longer you stay, and a light follows you home." }
        let m = ship.actual
        if m < ship.length, let meal = store.schedule.nextMeal(after: store.now) { return "\(meal.name) is at \(Words.time(meal.span.start)), so you'll be up after \(m) min." }
        let kit = store.kit, down = Rules.metres(seconds: m * 60) + kit.metres(seconds: m * 60) - (store.air < 0 ? Air.drag(seconds: m * 60) : 0) - Delay.slower(m * 60, owed: store.isPart(ship.aim) ? 0 : store.owed(store.block(ship.aim.block)) ?? 0), here = ship.aim.subject, there = Zone.at(store.sea.reached(in: here) + down)
        let into = there == Zone.at(store.sea.depth(in: here)) ? "" : ", into \(there.name.replacingOccurrences(of: "The ", with: "the "))"
        return "\(down) m deeper\(into), then a \(Rules.breakMinutes(seconds: m * 60) + kit.minutes(seconds: m * 60)) min break."
    }

    // MARK: The water

    private func slide(_ height: Double) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($touching) { _, s, _ in s = true }
            .onChanged { g in
                let start = from ?? Length.level(ship.length)
                if from == nil { from = start }
                guard abs(g.translation.height) > 4 || ship.world.sliding else { return }
                ship.slide(to: start - g.translation.height / (height * 0.3))
            }
            .onEnded { g in
                let start = from ?? Length.level(ship.length)
                from = nil
                if hypot(g.translation.width, g.translation.height) < 8 {
                    // A tap brings the water to your finger.
                    let l = Swell.level(g.location.y, height)
                    if (-0.1...1.06).contains(l) { ship.slide(to: min(1, max(0, l))) }
                } else {
                    // A flick carries on a little, so one good push goes all the way up.
                    let extra = (g.predictedEndTranslation.height - g.translation.height) * 0.35
                    ship.slide(to: start - (g.translation.height + extra) / (height * 0.3))
                }
                ship.settle()
            }
    }

    /// Lengths up the side, each where the water would stand.
    private func scale(_ size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Length.stops, id: \.self) { m in
                let big = Length.marks.contains(m), under = !free && m <= ship.length
                HStack(spacing: 8) {
                    if big { Text(name(m)).font(.system(size: 12, weight: m == ship.length ? .bold : .medium)).monospacedDigit() }
                    Capsule().frame(width: big ? 16 : 8, height: 1.5)
                }
                .foregroundStyle(m == ship.length ? Color.lamp : .foam).opacity(m == ship.length ? 1 : under ? 0.8 : big ? 0.5 : 0.28)
                .frame(width: 90, height: 14, alignment: .trailing)
                .position(x: size.width - 20 - 45, y: Swell.y(Length.level(m), size.height))
            }
            Group {
                if free { GlimmerText(text: "No limit", font: .system(size: 12, weight: .bold)) } else { Text("No limit").font(.system(size: 12, weight: .medium)).foregroundStyle(Color.foam.opacity(0.5)) }
            }
            .frame(width: 90, height: 14, alignment: .trailing)
            .position(x: size.width - 20 - 45, y: Swell.y(Length.over, size.height))
        }
        .shadow(color: .black.opacity(0.5), radius: 4)
        .animation(.snappy(duration: 0.2), value: ship.length)
        .allowsHitTesting(false)
    }

    private func name(_ m: Int) -> String { m < 60 ? "\(m) min" : m % 60 == 0 ? "\(m / 60) h" : "\(m / 60)½ h" }

    /// How far down that is, floating on the waves.
    private func float(_ size: CGSize) -> some View {
        TimelineView(.animation) { _ in
            let w = ship.world, y = w.swell.wave(62, w.time)
            HStack(spacing: 6) {
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 10, weight: .bold)).foregroundStyle(Color.lamp)
                Text("\(Rules.metres(seconds: ship.length * 60)) m").font(.system(size: 13, weight: .semibold).width(.expanded)).monospacedDigit().foregroundStyle(Color.foam)
            }
            .padding(.horizontal, 11).frame(height: 28)
            .background(Color(hex: "#071A28").opacity(0.72), in: Capsule())
            .fixedSize()
            .frame(width: 110, alignment: .leading)
            .position(x: 20 + 55, y: y - 21)
            .opacity(free || !w.swell.shows ? 0 : 1)
        }
        .allowsHitTesting(false)
    }
}
