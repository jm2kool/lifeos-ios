import SwiftUI

/// The surface: days, tests and chapters.
struct PlanScreen: View {
    enum Page: String, CaseIterable, Identifiable { case days = "Days", tests = "Tests", chapters = "Chapters"; var id: Self { self } }
    enum Sheet: Identifiable {
        case block(Block, new: Bool), exam(Exam, new: Bool), chapter(Chapter, new: Bool)
        var id: UUID { switch self { case .block(let b, _): b.id; case .exam(let e, _): e.id; case .chapter(let c, _): c.id } }
    }

    @Environment(Store.self) private var store
    @State private var page = Page.days
    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var sheet: Sheet?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("Show", selection: $page) { ForEach(Page.allCases) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.segmented).glassEffect(.regular, in: Capsule())
                Button { add() } label: { Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.lamp).frame(width: 44, height: 44) }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel(page == .days ? "Add a block" : page == .tests ? "Add a test" : "Add a chapter")
                    .accessibilityIdentifier("add")
            }
            .padding(.horizontal, 18).padding(.top, 4).padding(.bottom, 10)
            switch page {
            case .days: DaysView(day: $day) { sheet = .block($0, new: false) }
            case .tests: TestsView { sheet = .exam($0, new: false) }
            case .chapters: ChaptersView(plan: plan) { sheet = .chapter($0, new: false) }
            }
        }
        .animation(.smooth(duration: 0.3), value: page)
        .sheet(item: $sheet) { s in
            switch s {
            case .block(let b, let new): BlockSheet(block: b, isNew: new)
            case .exam(let e, let new): ExamSheet(exam: e, isNew: new)
            case .chapter(let c, let new): ChapterSheet(chapter: c, isNew: new)
            }
        }
    }

    private func add() {
        Feel.tick()
        switch page {
        case .days: plan(subject: nil, chapter: nil)
        case .tests: sheet = .exam(Exam(subjectId: nil, heldAt: store.schedule.time("09:00", on: Date().addingTimeInterval(7 * 86_400))), new: true)
        case .chapters: if let s = store.subjects.first { sheet = .chapter(Chapter(subjectId: s.id, number: (store.chapters(of: s.id).compactMap(\.number).max() ?? 0) + 1), new: true) }
        }
    }

    /// A new block already sits in the next free gap of the day you're looking at.
    private func plan(subject: UUID?, chapter: UUID?) {
        let long = Double(store.settings.focusMinutes * 60), now = Date(), busy = store.busy()
        let from = max(now, day)
        let start = store.schedule.free(on: day, length: long, busy: busy, from: now).first?.start
            ?? store.schedule.firstOpening(after: from, length: long, busy: busy) ?? store.schedule.roundUp(from)
        sheet = .block(Block(subjectId: subject, chapterId: chapter, startAt: start, endAt: start.addingTimeInterval(long)), new: true)
    }
}

/// One day as a stretch of water you can drag blocks through.
struct DaysView: View {
    @Environment(Store.self) private var store
    @Binding var day: Date
    var open: (Block) -> Void

    @State private var drag: Drag?
    @State private var chips: [Date: CGRect] = [:]
    static let hour: CGFloat = 66

    struct Drag: Equatable {
        var block: Block
        var grip: CGFloat
        var y: CGFloat
        var start: Date
        var fits: Bool
    }

    private var span: Span { store.schedule.waking(on: day) }

    var body: some View {
        VStack(spacing: 8) {
            DayStrip(day: $day, chips: $chips, over: drag == nil ? nil : day)
            ScrollViewReader { reader in
                ScrollView {
                    timeline.padding(.top, 8).padding(.bottom, 40)
                }
                .scrollDisabled(drag != nil)
                .scrollIndicators(.hidden)
                .onAppear { jump(reader) }
                .onChange(of: day) { if drag == nil { jump(reader) } }
            }
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.025), .init(color: .black, location: 0.93), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        }
        .coordinateSpace(.named("days"))
    }

    private func jump(_ r: ScrollViewProxy) {
        let cal = Calendar.current
        let first = cal.isDate(day, inSameDayAs: store.now) ? store.now : store.blocks(on: day).first?.startAt ?? store.schedule.time("08:30", on: day)
        r.scrollTo(max(cal.component(.hour, from: span.start), cal.component(.hour, from: first) - 1), anchor: .top)
    }

    private func y(_ d: Date) -> CGFloat { CGFloat(d.timeIntervalSince(span.start) / 3600) * Self.hour }
    private func height(_ s: TimeInterval) -> CGFloat { CGFloat(s / 3600) * Self.hour }

    private var hours: [Date] { stride(from: 0, through: max(0, span.length), by: 3600).map { span.start.addingTimeInterval($0) } }

    private var timeline: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(hours, id: \.self) { h in
                    HStack(alignment: .top, spacing: 10) {
                        Text(h.formatted(.dateTime.hour())).font(.system(size: 11, weight: .medium)).monospacedDigit().foregroundStyle(Color.deep).frame(width: 46, alignment: .trailing).offset(y: -7)
                        Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.5)
                    }
                    .frame(height: Self.hour, alignment: .top)
                    .id(Calendar.current.component(.hour, from: h))
                }
            }
            GeometryReader { g in
                let left: CGFloat = 58, wide = g.size.width - left - 16
                ForEach(store.schedule.meals(on: day)) { m in
                    HStack(spacing: 7) {
                        Image(systemName: "fork.knife").font(.system(size: 11))
                        Text(m.name).font(.story(14)).italic()
                    }
                    .foregroundStyle(Color.haze.opacity(0.75))
                    .frame(width: wide, height: height(m.span.length))
                    .background(Stripes().stroke(Color.white.opacity(drag?.fits == false ? 0.14 : 0.05), lineWidth: 1).clipShape(RoundedRectangle(cornerRadius: 14)))
                    .offset(x: left, y: y(m.span.start))
                }
                ForEach(store.events(on: day).filter { !$0.allDay }) { e in
                    Text(e.title).font(.footnote.weight(.medium)).foregroundStyle(Color.haze).lineLimit(1)
                        .padding(.horizontal, 12).padding(.top, 8)
                        .frame(width: wide, height: max(20, height(e.endAt.timeIntervalSince(e.startAt))), alignment: .topLeading)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                        .offset(x: left, y: y(e.startAt))
                }
                ForEach(store.blocks(on: day)) { b in
                    BlockTile(block: b, tall: height(b.duration), growing: nil)
                        .frame(width: wide, height: max(34, height(b.duration) - 3))
                        .opacity(drag?.block.id == b.id ? 0.22 : 1)
                        .offset(x: left, y: y(b.startAt))
                        .onTapGesture { Feel.tick(); open(b) }
                        .gesture(lift(b), isEnabled: b.status == .planned)
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction(named: "Put off an hour") { nudge(b, 3600) }
                        .accessibilityAction(named: "Move an hour earlier") { nudge(b, -3600) }
                }
                if let d = drag {
                    BlockTile(block: d.block, tall: height(d.block.duration), growing: d.start.timeIntervalSince(d.block.startAt) >= 60 ? d.block.pushCount + 1 : nil, at: d.start)
                        .frame(width: wide, height: max(34, height(d.block.duration) - 3))
                        .scaleEffect(1.035)
                        .shadow(color: store.color(d.block.subjectId).opacity(0.5), radius: 24)
                        .offset(x: left, y: y(d.start))
                        .animation(.snappy(duration: 0.16), value: d.start)
                        .zIndex(3)
                }
                if Calendar.current.isDate(day, inSameDayAs: store.now), span.contains(store.now) {
                    HStack(spacing: 0) {
                        Circle().fill(Color.lamp).frame(width: 8, height: 8).shadow(color: .lamp, radius: 7)
                        Rectangle().fill(LinearGradient(colors: [.lamp, .lamp.opacity(0)], startPoint: .leading, endPoint: .trailing)).frame(height: 1.5)
                    }
                    .offset(x: left - 5, y: y(store.now) - 4)
                    .allowsHitTesting(false)
                }
            }
        }
    }

    // MARK: Dragging

    private func lift(_ b: Block) -> some Gesture {
        LongPressGesture(minimumDuration: 0.22)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .named("days")))
            .onChanged { v in
                guard case .second(true, let g) = v else { return }
                if drag == nil {
                    drag = Drag(block: b, grip: 0, y: y(b.startAt), start: b.startAt, fits: true)
                    Feel.tug()
                }
                guard let g, var d = drag else { return }
                if let over = chips.first(where: { $0.value.contains(g.location) })?.key, !Calendar.current.isDate(over, inSameDayAs: day) {
                    withAnimation(.snappy) { day = over }
                    Feel.tick()
                }
                let old = d.start
                let cal = Calendar.current
                let base = cal.startOfDay(for: day).addingTimeInterval(b.startAt.timeIntervalSince(cal.startOfDay(for: b.startAt)))
                let wanted = base.addingTimeInterval(Double(g.translation.height / Self.hour) * 3600)
                // It slides around meals and other blocks by itself, and never lands on one.
                if let s = store.schedule.nearestStart(to: wanted, length: b.duration, busy: store.busy(except: b.id), from: store.now) {
                    d.start = s
                    d.fits = abs(s.timeIntervalSince(wanted)) < 1200
                }
                if d.start != old { Feel.tick() }
                drag = d
            }
            .onEnded { _ in
                guard let d = drag else { return }
                let later = d.start.timeIntervalSince(d.block.startAt) >= 60
                withAnimation(.snappy) {
                    store.move(d.block, to: d.start)
                    drag = nil
                }
                if later { Feel.plunge(1) } else { Feel.tap() }
            }
    }

    private func nudge(_ b: Block, _ by: TimeInterval) {
        guard let s = store.schedule.nearestStart(to: b.startAt.addingTimeInterval(by), length: b.duration, busy: store.busy(except: b.id), from: store.now) else { return }
        withAnimation(.snappy) { store.move(b, to: s) }
    }
}

private struct Stripes: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        for x in stride(from: -r.height, to: r.width, by: 9) {
            p.move(to: CGPoint(x: x, y: r.height))
            p.addLine(to: CGPoint(x: x + r.height, y: 0))
        }
        return p
    }
}

/// Two weeks of days. Drop a block on one to move it there.
struct DayStrip: View {
    @Environment(Store.self) private var store
    @Binding var day: Date
    @Binding var chips: [Date: CGRect]
    var over: Date?

    private var days: [Date] {
        let today = Calendar.current.startOfDay(for: store.now)
        return (-3..<18).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }
    }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(days, id: \.self) { d in chip(d).id(d) }
                }
                .padding(.horizontal, 14)
            }
            .onAppear { reader.scrollTo(day, anchor: .center) }
            .onChange(of: day) { withAnimation(.smooth) { reader.scrollTo(day, anchor: .center) } }
        }
        .sensoryFeedback(.selection, trigger: day)
    }

    private func chip(_ d: Date) -> some View {
        let on = Calendar.current.isDate(d, inSameDayAs: day), today = Calendar.current.isDate(d, inSameDayAs: store.now)
        let blocks = store.blocks(on: d)
        let test = store.exams.contains { Calendar.current.isDate($0.heldAt, inSameDayAs: d) }
        return Button { withAnimation(.snappy) { day = d } } label: {
            VStack(spacing: 4) {
                Text(d.formatted(.dateTime.weekday(.narrow))).font(.system(size: 11, weight: .medium)).foregroundStyle(today ? Color.lamp : .deep)
                Text(d.formatted(.dateTime.day())).font(.system(size: 18, weight: on ? .semibold : .regular)).monospacedDigit().foregroundStyle(on ? Color.foam : .haze)
                HStack(spacing: 2.5) {
                    if test { Image(systemName: "flag.fill").font(.system(size: 7)).foregroundStyle(Color.lamp) }
                    ForEach(blocks.prefix(test ? 3 : 4)) { b in Circle().fill(store.color(b.subjectId).opacity(b.status == .done ? 0.35 : 1)).frame(width: 4.5, height: 4.5) }
                }
                .frame(height: 7)
            }
            .frame(width: 43, height: 62)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background { if on { Color.clear.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18)) } }
        .overlay { if over != nil { RoundedRectangle(cornerRadius: 18).strokeBorder(Color.white.opacity(0.12), style: .init(lineWidth: 1, dash: [3, 3])) } }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("days")) } action: { chips[d] = $0 }
        .accessibilityLabel("\(Words.day(d)), \(blocks.count) blocks\(test ? ", a test" : "")")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// A block on the timeline. If it's been put off, its stray sits on it.
struct BlockTile: View {
    @Environment(Store.self) private var store
    var block: Block
    var tall: CGFloat
    /// While being dragged later: the push count it would get.
    var growing: Int?
    var at: Date?

    var body: some View {
        let c = store.color(block.subjectId)
        let stage = min(3, growing ?? Strays.stage(of: block, at: store.now))
        let done = block.status == .done
        HStack(alignment: tall < 50 ? .center : .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 2).fill(c).frame(width: 3.5).padding(.vertical, 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(store.title(block)).font(.system(size: 16, weight: .semibold)).foregroundStyle(done ? Color.haze : .foam).strikethrough(done, color: .haze).lineLimit(1)
                if tall >= 44 {
                    Text(detail).font(.caption).foregroundStyle(growing == nil ? Color.haze : .lamp).lineLimit(1).contentTransition(.numericText())
                }
            }
            Spacer(minLength: 0)
            if done {
                Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(c)
            } else if stage > 0 {
                CreatureView(kind: .stray(StrayLook(id: block.id, stage: stage, color: store.colorHex(block.subjectId)), joy: 0), size: min(54, max(36, tall)), moves: growing != nil)
                    .padding(.vertical, -6).transition(.scale.combined(with: .opacity)).id(stage)
            }
        }
        .padding(.horizontal, 11).padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: 16).fill(LinearGradient(colors: [c.opacity(done ? 0.07 : 0.26), c.opacity(done ? 0.03 : 0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 16))
        }
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(c.opacity(done ? 0.12 : 0.38), lineWidth: 0.7))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .animation(.bouncy, value: stage)
    }

    private var detail: String {
        let start = at ?? block.startAt
        let time = "\(Words.time(start)) – \(Words.time(start.addingTimeInterval(block.duration)))"
        if let g = growing { return "\(time) · \(Words.ordinal(g)) push" }
        var bits = [time]
        if let s = store.subject(block.subjectId), s.name != store.title(block) { bits.append(s.name) }
        if block.pushCount > 0 { bits.append(Words.pushes(block.pushCount)) } else if Strays.slipped(block, at: store.now) { bits.append("slipped by") }
        return bits.joined(separator: " · ")
    }
}
