import SwiftUI

/// What's on, what's next, and one way to start.
struct NowScreen: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    /// The night you asked to see everything on.
    @AppStorage("eveHidden") private var hidden = ""

    var body: some View {
        let found = store.eve, eve = found?.key(.current) == hidden ? nil : found
        ZStack {
            SeaTouch(canPlay: true).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 0) {
                        Gauge()
                        if eve == nil { NextReward(quiet: true) }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 14) {
                        Button { ship.showsSettings = true } label: {
                            Image(systemName: "slider.horizontal.3").font(.system(size: 16, weight: .medium)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
                        }
                        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                        .accessibilityLabel("Settings")
                        AirLeft()
                    }
                }
                if let eve {
                    EveCard(eve: eve) { withAnimation(.smooth) { hidden = eve.key(.current) } }
                        .padding(.top, 10)
                        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { ship.world.words = $0 }
                        .layoutPriority(1)
                    // The sub hangs at about two thirds of the way down, so this much is its own.
                    Spacer(minLength: max(200, ship.world.size.y * 0.32))
                    Below(quiet: true)
                } else {
                    VStack(spacing: 14) {
                        Briefing().allowsHitTesting(false)
                        Notices()
                        if let found { EveBack(eve: found) { withAnimation(.smooth) { hidden = "" } } }
                    }
                    .padding(.top, 10)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { ship.world.words = $0 }
                    Spacer(minLength: 200)
                    Below()
                }
            }
            .padding(.horizontal, 22).padding(.top, 4).padding(.bottom, 18)
        }
        .task(id: store.partyDue?.id) { if store.partyDue != nil { await ship.partyWhenQuiet() } }
        .accessibilityElement(children: .contain)
        .accessibilityRotor("Strays") {
            ForEach(store.sea.strays) { AccessibilityRotorEntry("\($0.name), \(store.title($0.block))", id: $0.id) }
        }
    }
}

/// How deep you are, and what's holding you up.
struct Gauge: View {
    @Environment(Store.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(store.sea.depth, format: .number).font(.dial(40)).foregroundStyle(Color.foam).contentTransition(.numericText(value: Double(store.sea.depth)))
                Text("m").font(.dial(17)).foregroundStyle(Color.haze)
            }
            .animation(.smooth(duration: 0.9), value: store.sea.depth)
            Text(store.sea.zone.name).label()
            if store.sea.lift > 0 { Text("held up \(store.sea.lift) m").font(.caption).foregroundStyle(Color.deep).padding(.top, 1) }
        }
        .shadow(color: .black.opacity(0.5), radius: 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Depth \(store.sea.depth) metres, \(store.sea.zone.name)\(store.sea.lift > 0 ? ", held up \(store.sea.lift) metres by strays" : "")")
    }
}

/// What it's about, at the top where it has room.
private struct Briefing: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    private struct Lines { var label: String; var title: String; var detail: String?; var color: Color? }

    var body: some View {
        let l = lines
        VStack(spacing: 6) {
            HStack(spacing: 7) {
                if let c = l.color { Circle().fill(c).frame(width: 7, height: 7).shadow(color: c, radius: 5) }
                Text(l.label).label()
            }
            Text(l.title).font(.story(31, .medium)).foregroundStyle(Color.foam).lineLimit(3).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
            if let d = l.detail { Text(d).font(.subheadline).foregroundStyle(Color.foam.opacity(0.78)).fixedSize(horizontal: false, vertical: true) }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .shadow(color: .black.opacity(0.5), radius: 8)
        .contentTransition(.opacity)
        .animation(.smooth, value: l.title)
        .accessibilityElement(children: .combine)
    }

    private var lines: Lines {
        if ship.pointing, let s = store.sea.strays.first { return Lines(label: "Ahem", title: Voice.pointing(s), detail: "It's the button. It always is.", color: store.color(s.block.subjectId)) }
        if let id = store.chosen, let b = store.block(id) {
            let subject = store.color(b.subjectId)
            if let s = store.sea.strays.first(where: { $0.id == id }) { return Lines(label: s.name, title: store.title(b), detail: "\(Voice.stray(s)) Do it and you drop \(s.lift + Rules.plunge(pushes: s.stage)) m.", color: subject) }
            return Lines(label: when(b), title: store.title(b), detail: context(b), color: subject)
        }
        if let c = store.chapter(store.again) {
            return Lines(label: "Once more", title: c.name, detail: "\(Voice.howLongAgo(c, at: store.now)). \(Voice.howLong(c))", color: store.color(c.subjectId))
        }
        switch store.focus {
        case .current(let b): return Lines(label: "Now · until \(Words.time(b.endAt))", title: store.title(b), detail: context(b), color: store.color(b.subjectId))
        case .meal(let m, _): return Lines(label: "\(m.name) · until \(Words.time(m.span.end))", title: "Eat something.", detail: "The sea keeps. Nothing's timed right now.", color: nil)
        case .loose(let b):
            let stage = Strays.stage(of: b, at: store.now)
            return Lines(label: "Slipped by · still here", title: store.title(b), detail: "Do it now and you drop an extra \(Rules.lift(pushes: stage) + Rules.plunge(pushes: stage)) m.", color: store.color(b.subjectId))
        case .next(let b): return Lines(label: "Next · \(when(b))", title: store.title(b), detail: context(b) ?? "Start early if you like.", color: store.color(b.subjectId))
        case .open: return Lines(label: "Open water", title: Voice.open(minutesToday: store.sea.minutesToday, hour: Calendar.current.component(.hour, from: store.now)), detail: today, color: nil)
        }
    }

    private var today: String? { store.sea.minutesToday > 0 ? "\(Words.minutes(store.sea.minutesToday)) down today." : nil }

    private func when(_ b: Block) -> String {
        let m = Int(b.startAt.timeIntervalSince(store.now) / 60)
        return m >= 0 && m < 60 ? "in \(m + 1) min" : Words.time(b.startAt)
    }

    private func context(_ b: Block) -> String? {
        var bits: [String] = []
        if let s = store.subject(b.subjectId), s.name != store.title(b) { bits.append(s.name) }
        if let c = store.covers(b) { bits.append(c) } else if b.chapters.count == 1, let n = store.chapter(b.chapterId)?.number { bits.append("Chapter \(n)") }
        if let t = store.exams.first(where: { $0.id == b.testId }) { bits.append("for \(t.title)") }
        if b.chapters.count == 1, store.revision(b) != nil, let c = store.chapter(b.chapterId) {
            let n = c.daysSince(at: store.now, .current)
            bits.append(n < 1 ? "going over it again" : "\(n == 1 ? "a day" : "\(n) days") since last time")
        }
        if b.pushCount > 0 { bits.append(Words.pushes(b.pushCount)) }
        return bits.isEmpty ? nil : bits.joined(separator: " · ")
    }
}

/// One quiet thing above the dock: who just swam off, a subject to pick when nothing's planned, or what comes next.
private struct Below: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    /// The night before a test: only who swam past, or the stray you touched.
    var quiet = false

    var body: some View {
        Group {
            if let s = ship.spotted {
                lines("Just passing", s.name, Color(hex: s.color))
            } else if quiet {
                if let b = store.block(store.chosen) { lines("Lined up", store.title(b), .foam.opacity(0.85)) }
            } else if let c = store.chapter(store.again) {
                HStack(spacing: 8) {
                    if (store.left(c) ?? 1) <= 0 { chip("Not today") { ship.notToday(c) } }
                    chip("Something else") { withAnimation(.snappy) { store.again = nil } }
                }
            } else if store.target == nil, !store.subjects.isEmpty {
                SubjectPicker()
            } else if let b = next {
                lines("Then · \(Words.time(b.startAt))", store.title(b), .foam.opacity(0.85))
            }
        }
        .transition(.opacity)
    }

    private func chip(_ name: String, _ act: @escaping () -> Void) -> some View {
        Button { Feel.tick(); act() } label: {
            Text(name).font(.subheadline.weight(.medium)).foregroundStyle(Color.foam).padding(.horizontal, 15).frame(height: 44).contentShape(Capsule())
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
    }

    private func lines(_ label: String, _ text: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(label).label(.deep)
            Text(text).font(.subheadline).foregroundStyle(color).lineLimit(1).truncationMode(.tail)
        }
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("below")
    }

    private var next: Block? {
        if ship.pointing { return nil }
        // At a meal the words at the top are about eating, so what's next is still news.
        if case .meal(_, let b?) = store.focus, store.chosen == nil { return b }
        let b = Now.after(store.focus, blocks: store.blocks, now: store.now, calendar: .current)
        return b?.id == store.chosen ? nil : b
    }
}

/// Nothing planned: pick a subject and go, or just go.
private struct SubjectPicker: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.subjects) { s in
                    Button { Feel.tick(); ship.choose(subject: s.id) } label: {
                        HStack(spacing: 7) {
                            Circle().fill(Color(hex: s.color)).frame(width: 7, height: 7)
                            Text(s.name).font(.subheadline.weight(.medium)).foregroundStyle(Color.foam)
                        }
                        .padding(.horizontal, 14).frame(height: 38).contentShape(Capsule())
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
                    .accessibilityHint("Asks how deep")
                }
            }
            .padding(.horizontal, 22)
        }
        .padding(.horizontal, -22)
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollClipDisabled()
    }
}
