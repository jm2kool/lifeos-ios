import SwiftUI

/// One day as a stretch of water you can drag blocks through. Pinch to look closer.
struct DaysView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Binding var day: Date
    var open: (Block) -> Void

    @State private var drag: Drag?
    @State private var pinch: Pinch?
    @State private var chips = DayStrip.Places()
    @State private var position = ScrollPosition()
    @State private var view = Viewport()
    /// Your own zoom, in points an hour. 0 lets each day choose.
    @AppStorage("dayScale") private var zoom = 0.0
    @GestureState private var pinching = false
    private static let head: CGFloat = 14, foot: CGFloat = 46, left: CGFloat = 58

    struct Drag: Equatable {
        var block: Block
        var start: Date
        var fits = true
        /// It's over another block: what has to move for it to take that one's place.
        var swap: [Reorder.Move]?
        /// Where the day had been scrolled to when you picked it up.
        var from: CGFloat
        var finger = CGPoint.zero
        var moved = CGSize.zero
        /// -1 or 1 while it's held at the top or bottom edge, and the day slides along.
        var pull = 0
    }

    private struct Pinch { var from: Double; var scale: Double; var hour: Double; var at: CGFloat }

    /// Where the scroll view is. Not observed, or the whole day would redraw for every frame of a scroll.
    private final class Viewport { var y: CGFloat = 0; var room: CGFloat = 0; var frame = CGRect.zero; var dropped = Date.distantPast }

    var body: some View {
        VStack(spacing: 8) {
            DayStrip(day: $day, chips: chips, over: drag == nil ? nil : day)
            Notices(day: day).padding(.horizontal, 16)
            ScrollView {
                timeline.padding(.top, Self.head).padding(.bottom, Self.foot)
            }
            .scrollPosition($position)
            .scrollDisabled(drag != nil || pinching)
            .scrollIndicators(.hidden)
            .holdsSwipes()
            .onScrollGeometryChange(for: [CGFloat].self) { [$0.contentOffset.y, $0.containerSize.height - $0.contentInsets.bottom] } action: { _, g in
                let first = view.room == 0
                view.y = g[0]
                view.room = g[1]
                if first { jump() }
            }
            // The sea holds still while the day moves over it, so scrolling has the phone to itself.
            .onScrollPhaseChange { _, p in if ship.still != p.isScrolling { ship.still = p.isScrolling } }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("days")) } action: { view.frame = $0 }
            .simultaneousGesture(magnify)
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.025), .init(color: .black, location: 0.93), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .bottomTrailing) { fit }
        }
        .coordinateSpace(.named("days"))
        .onAppear { jump() }
        .onDisappear { ship.still = false }
        .onChange(of: day) { if drag == nil { jump() } }
        .onChange(of: pinching) { _, on in if !on { settle() } }
        .task(id: drag?.pull) {
            while let d = drag, d.pull != 0, !Task.isCancelled {
                scroll(to: view.y + CGFloat(d.pull) * 6)
                follow()
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    // MARK: What's on the day

    private var events: [CalendarEvent] { store.events(on: day).filter { !$0.allDay } }

    /// The day's blocks, and the one in your hand wherever it came from: taking it off screen would drop it.
    private var shown: [Block] {
        let here = store.blocks(on: day)
        guard let held = drag?.block, !here.contains(where: { $0.id == held.id }) else { return here }
        return here + [held]
    }

    /// Everything with a time, including meals, so a clash shows as two things side by side.
    private struct Plan {
        var window: Span
        var meals: [MealSpan]
        var slots: [String: DayLayout.Slot]
        var natural: Double
    }

    private var plan: Plan {
        let cal = Calendar.current, midnight = cal.startOfDay(for: day)
        let whole = Span(start: midnight, end: cal.date(byAdding: .day, value: 1, to: midnight) ?? midnight.addingTimeInterval(86_400))
        let meals = store.schedule.meals(on: day)
        let things = events.map { (id: $0.id.uuidString, span: $0.span) } + store.blocks(on: day).map { (id: $0.id.uuidString, span: $0.span) }
        return Plan(window: DayLayout.window(store.schedule.waking(on: day), things.map(\.span) + meals.map(\.span), day: whole, calendar: cal), meals: meals,
                    slots: DayLayout.columns(things + meals.map { (id: $0.name, span: $0.span) }), natural: DayLayout.scale(things.map(\.span.length)))
    }

    private func scale(_ p: Plan) -> CGFloat { CGFloat(pinch?.scale ?? (zoom > 0 ? zoom : p.natural)) }

    // MARK: Drawing it

    private var timeline: some View {
        let p = plan, size = scale(p)
        return VStack(spacing: 0) {
            ForEach(0..<Int((p.window.length / 3600).rounded()), id: \.self) { i in
                HourRow(hour: p.window.start.addingTimeInterval(Double(i) * 3600), scale: size).frame(height: size, alignment: .top)
            }
        }
        .overlay(alignment: .topLeading) {
            GeometryReader { g in
                let wide = g.size.width - Self.left - 16
                meals(p, size, wide)
                calendar(p, size, wide)
                blocks(p, size, wide)
                if let d = drag { inHand(d, p, size, wide) }
                if Calendar.current.isDate(day, inSameDayAs: store.now), p.window.contains(store.now) { nowLine.offset(x: Self.left - 5, y: y(store.now, p, size) - 4) }
            }
        }
    }

    private func meals(_ p: Plan, _ scale: CGFloat, _ wide: CGFloat) -> some View {
        ForEach(p.meals) { m in
            let clash = store.clashes(on: day).first { $0.meal.name == m.name }
            MealTile(meal: m, tall: tall(m.span, scale), clash: clash != nil, bright: drag?.fits == false)
                .onTapGesture { if let clash { Feel.tick(); ship.asking = .init(clash: clash) } }
                .modifier(place(m.name, m.span, p, scale, wide))
        }
    }

    private func calendar(_ p: Plan, _ scale: CGFloat, _ wide: CGFloat) -> some View {
        ForEach(events) { e in
            EventTile(event: e, tall: tall(e.span, scale))
                .onTapGesture { look(e.span, p, scale) { store.toast = .init(text: "\(e.title), \(Words.span(e.span))") } }
                .modifier(place(e.id.uuidString, e.span, p, scale, wide))
        }
    }

    private func blocks(_ p: Plan, _ scale: CGFloat, _ wide: CGFloat) -> some View {
        ForEach(shown) { b in
            BlockTile(block: b, tall: tall(b.span, scale), growing: nil)
                .opacity(drag?.block.id != b.id ? 1 : Calendar.current.isDate(b.startAt, inSameDayAs: day) ? 0.22 : 0.001)
                .onTapGesture { look(b.span, p, scale) { open(b) } }
                .gesture(lift(b))
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(named: "Put off an hour") { nudge(b, 3600) }
                .accessibilityAction(named: "Move an hour earlier") { nudge(b, -3600) }
                .swipes("\(b.id)\(b.status)\(today(b))", right: tick(b), left: tall(b.span, scale) < 20 ? [] : [.delete { remove(b) }, .change { store.block(b.id).map(open) }])
                .modifier(place(b.id.uuidString, b.span, p, scale, wide))
        }
    }

    private func today(_ b: Block) -> Bool { Calendar.current.isDate(b.startAt, inSameDayAs: store.now) }

    /// Only what's on today can be completed, the same as everywhere else.
    private func tick(_ b: Block) -> [Swipe] {
        if b.status == .done { return [.notDone { ship.reopen(b) }] }
        return today(b) ? [.done { ship.complete(b) }] : []
    }

    private func remove(_ b: Block) {
        guard let old = store.block(b.id) else { return }
        withAnimation(.snappy) { store.delete(old) }
        store.toast = .init(text: "Deleted \(store.title(old)).") { store.put(old) }
    }

    private func inHand(_ d: Drag, _ p: Plan, _ scale: CGFloat, _ wide: CGFloat) -> some View {
        let high = max(40, tall(d.block.span, scale)), price = store.price(d.block, to: d.start)
        return BlockTile(block: d.block, tall: high, growing: price.counts ? d.block.pushCount + 1 : nil,
                         price: store.left(d.block).flatMap { Voice.price(price, $0) }, at: d.start)
            .frame(width: wide, height: high)
            .scaleEffect(1.035)
            .shadow(color: store.color(d.block.subjectId).opacity(0.5), radius: 24)
            .offset(x: Self.left, y: y(d.start, p, scale))
            .animation(.snappy(duration: 0.16), value: d.start)
            .zIndex(3)
    }

    private var nowLine: some View {
        HStack(spacing: 0) {
            Circle().fill(Color.lamp).frame(width: 8, height: 8).shadow(color: .lamp, radius: 7)
            Rectangle().fill(LinearGradient(colors: [.lamp, .lamp.opacity(0)], startPoint: .leading, endPoint: .trailing)).frame(height: 1.5)
        }
        .allowsHitTesting(false)
    }

    private func y(_ d: Date, _ p: Plan, _ scale: CGFloat) -> CGFloat { CGFloat(d.timeIntervalSince(p.window.start) / 3600) * scale }
    /// Never taller than the time it takes, so it can't cover what's after it.
    private func tall(_ s: Span, _ scale: CGFloat) -> CGFloat { max(3, CGFloat(s.length / 3600) * scale - 2) }

    private func place(_ id: String, _ s: Span, _ p: Plan, _ scale: CGFloat, _ wide: CGFloat) -> Placed {
        let slot = p.slots[id] ?? .init(), gap: CGFloat = 4
        let width = (wide - gap * CGFloat(slot.of - 1)) / CGFloat(slot.of)
        let cut = max(s.start, p.window.start)
        return Placed(x: Self.left + CGFloat(slot.column) * (width + gap), y: y(cut, p, scale), width: width, height: tall(Span(start: cut, end: min(s.end, p.window.end)), scale))
    }

    // MARK: Looking closer

    private var magnify: some Gesture {
        MagnifyGesture(minimumScaleDelta: 0.02)
            .updating($pinching) { _, on, _ in on = true }
            .onChanged { v in
                if pinch == nil {
                    // A finger resting on a block before the second one lands isn't picking it up.
                    if let d = drag { guard d.start == d.block.startAt else { return }; drag = nil }
                    let s = scale(plan)
                    pinch = Pinch(from: Double(s), scale: Double(s), hour: Double((view.y + v.startLocation.y - Self.head) / s), at: v.startLocation.y)
                }
                guard var n = pinch else { return }
                let grid = DayLayout.grid(n.scale)
                n.scale = min(max(n.from * v.magnification, DayLayout.scales.lowerBound), DayLayout.scales.upperBound)
                if DayLayout.grid(n.scale) != grid { Feel.tick() }
                pinch = n
                // The time between your fingers stays between your fingers.
                scroll(to: CGFloat(n.hour * n.scale) + Self.head - n.at)
            }
            .onEnded { _ in settle() }
    }

    private func settle() {
        guard let n = pinch else { return }
        zoom = n.scale
        pinch = nil
    }

    /// Opens something, or moves in on it first when it's too small to read.
    private func look(_ s: Span, _ p: Plan, _ scale: CGFloat, _ act: () -> Void) {
        // Letting go of one that was held isn't a tap on it.
        guard drag == nil, Date().timeIntervalSince(view.dropped) > 0.3 else { return }
        Feel.tick()
        guard tall(s, scale) < 20 else { return act() }
        let closer = min(DayLayout.scales.upperBound, 46 / (s.length / 3600))
        withAnimation(.smooth(duration: 0.45)) {
            zoom = closer
            scroll(to: y(s.start, p, CGFloat(closer)) - view.room / 3)
        }
    }

    @ViewBuilder private var fit: some View {
        if zoom > 0, drag == nil {
            Button {
                Feel.tick()
                withAnimation(.smooth(duration: 0.45)) { zoom = 0; jump() }
            } label: {
                Label("Fit", systemImage: "arrow.down.and.line.horizontal.and.arrow.up").font(.footnote.weight(.semibold)).foregroundStyle(Color.foam).padding(.horizontal, 14).frame(height: 36).contentShape(Capsule())
            }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
            .padding(.trailing, 16).padding(.bottom, 12)
            .transition(.scale(scale: 0.8).combined(with: .opacity))
            .accessibilityLabel("Zoom back out").accessibilityIdentifier("fit")
        }
    }

    // MARK: Scrolling

    private func jump() {
        let p = plan
        let first = Calendar.current.isDate(day, inSameDayAs: store.now) ? store.now
            : (store.blocks(on: day).map(\.startAt) + events.map(\.startAt)).min() ?? store.schedule.time("08:30", on: day)
        scroll(to: y(max(first, p.window.start), p, scale(p)) - 70)
    }

    private func scroll(to y: CGFloat) {
        let p = plan
        let most = view.room > 0 ? CGFloat(p.window.length / 3600) * scale(p) + Self.head + Self.foot - view.room : .greatestFiniteMagnitude
        let at = max(0, min(y, most))
        position.scrollTo(y: at)
        view.y = at
    }

    // MARK: Dragging

    private func lift(_ b: Block) -> Lift {
        Lift(on: b.status == .planned, space: "days") {
            guard pinch == nil, drag == nil else { return }
            drag = Drag(block: b, start: b.startAt, from: view.y)
            Feel.tug()
        } moved: { finger, by in
            guard pinch == nil, drag?.block.id == b.id else { return }
            drag?.finger = finger
            drag?.moved = by
            let f = view.frame, y = finger.y
            let pull = f.height < 200 || abs(by.height) < 24 ? 0 : y > f.maxY - 56 ? 1 : y > f.minY && y < f.minY + 44 ? -1 : 0
            if drag?.pull != pull { drag?.pull = pull }
            follow()
        } dropped: { done in
            view.dropped = Date()
            guard let d = drag, d.block.id == b.id else { return }
            // If the system took the touch away part way, things go back where they were.
            guard done else { return withAnimation(.snappy) { drag = nil } }
            let later = store.price(d.block, to: d.start).counts
            withAnimation(.snappy) {
                if let moves = d.swap { ship.swap(d.block, moves: moves) } else { ship.move(d.block, to: d.start) }
                drag = nil
            }
            if later { Feel.plunge(1) } else { Feel.tap() }
        }
    }

    /// Puts the block in your hand where your finger is, or as near as the day allows.
    private func follow() {
        guard var d = drag else { return }
        let b = d.block, cal = Calendar.current
        // Picking one up and putting it straight back changes nothing.
        guard d.start != b.startAt || hypot(d.moved.width, d.moved.height) > 8 else { return }
        if let over = chips.at.first(where: { $0.value.contains(d.finger) })?.key, !cal.isDate(over, inSameDayAs: day) {
            withAnimation(.snappy) { day = over }
            Feel.tick()
        }
        let old = d.start
        let base = cal.startOfDay(for: day).addingTimeInterval(b.startAt.timeIntervalSince(cal.startOfDay(for: b.startAt)))
        let wanted = base.addingTimeInterval(Double((d.moved.height + view.y - d.from) / scale(plan)) * 3600)
        // Over another block it takes that one's place. Otherwise it slides around meals and blocks by itself, and never lands on one.
        d.swap = nil
        let here = store.blocks(on: day)
        if let other = Reorder.under(b.id, at: wanted.addingTimeInterval(b.duration / 2), blocks: here, now: store.now),
           let moves = Reorder.moves(b.id, onto: other.id, blocks: here, events: events.map(\.span), schedule: store.schedule, now: store.now),
           let own = moves.first(where: { $0.block.id == b.id }) {
            d.start = own.to
            d.fits = true
            d.swap = moves
        } else if let s = store.schedule.nearestStart(to: wanted, length: b.duration, busy: store.busy(except: b.id), from: store.now) {
            d.start = s
            d.fits = abs(s.timeIntervalSince(wanted)) < 1200
        }
        if d.start != old { Feel.tick() }
        drag = d
    }

    private func nudge(_ b: Block, _ by: TimeInterval) {
        guard let s = store.schedule.nearestStart(to: b.startAt.addingTimeInterval(by), length: b.duration, busy: store.busy(except: b.id), from: store.now) else { return }
        withAnimation(.snappy) { ship.move(b, to: s) }
    }
}

private struct Placed: ViewModifier {
    var x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat
    func body(content: Content) -> some View { content.frame(width: width, height: height).offset(x: x, y: y) }
}
