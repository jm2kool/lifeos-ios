import SwiftUI

/// What's on, what's next, and one way to start.
struct NowScreen: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    var body: some View {
        ZStack {
            SeaTouch(canDive: true).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Gauge()
                    Spacer()
                    Button { ship.showsSettings = true } label: {
                        Image(systemName: "slider.horizontal.3").font(.system(size: 16, weight: .medium)).foregroundStyle(Color.haze).frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("Settings")
                }
                Notices().padding(.top, 14)
                Spacer(minLength: 200)
                Briefing().allowsHitTesting(true)
            }
            .padding(.horizontal, 22).padding(.top, 4).padding(.bottom, 20)
        }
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

/// The words above the Dive button.
private struct Briefing: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    private struct Lines { var label: String; var title: String; var detail: String?; var color: Color? }

    var body: some View {
        let l = lines
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                if let c = l.color { Circle().fill(c).frame(width: 7, height: 7).shadow(color: c, radius: 5) }
                Text(l.label).label()
            }
            Text(l.title).font(.story(33, .medium)).foregroundStyle(Color.foam).lineLimit(3).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
            if let d = l.detail { Text(d).font(.subheadline).foregroundStyle(Color.haze).fixedSize(horizontal: false, vertical: true) }
            if let n = next { Text(n).font(.subheadline).foregroundStyle(Color.deep) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentTransition(.opacity)
        .animation(.smooth, value: l.title)
        if store.target == nil, store.again == nil, !store.subjects.isEmpty { SubjectPicker().padding(.top, 14) }
        if store.goingOver != nil {
            let m = store.diveMinutes
            // As long as it needs, so there's nothing to dial.
            VStack(alignment: .leading, spacing: 11) {
                Text("\(Words.minutes(m)), then a \(Rules.breakMinutes(seconds: m * 60)) min break.").font(.footnote).foregroundStyle(Color.haze)
                if let c = store.chapter(store.again) {
                    HStack(spacing: 8) {
                        if (c.daysLeft(at: store.now, .current) ?? 1) <= 0 { chip("Not today") { ship.notToday(c) } }
                        chip("Something else") { withAnimation(.snappy) { store.again = nil } }
                    }
                }
            }
            .padding(.top, 14)
        } else {
            LengthDial().padding(.top, 16)
        }
    }

    private func chip(_ name: String, _ act: @escaping () -> Void) -> some View {
        Button { Feel.tick(); act() } label: {
            Text(name).font(.subheadline.weight(.medium)).foregroundStyle(Color.foam).padding(.horizontal, 15).frame(height: 44).contentShape(Capsule())
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
    }

    private var lines: Lines {
        if ship.pointing, let s = store.sea.strays.first { return Lines(label: "Ahem", title: Voice.pointing(s), detail: "It's the button. It always is.", color: store.color(s.block.subjectId)) }
        if let id = store.chosen, let b = store.block(id) {
            let subject = store.color(b.subjectId)
            if let s = store.sea.strays.first(where: { $0.id == id }) { return Lines(label: s.name, title: store.title(b), detail: "\(Voice.stray(s)) Do it and you drop \(s.lift + Rules.plunge(pushes: s.stage)) m.", color: subject) }
            return Lines(label: when(b), title: store.title(b), detail: context(b), color: subject)
        }
        if let c = store.chapter(store.again) {
            return Lines(label: "Once more", title: c.name, detail: "\(Voice.beenAWhile(c, at: store.now)). \(Voice.howLong(c))", color: store.color(c.subjectId))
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

    private var next: String? {
        guard !ship.pointing, let b = Now.after(store.again == nil ? store.focus : .open, blocks: store.blocks, now: store.now, calendar: .current), b.id != store.chosen else { return nil }
        return "Then \(store.title(b)) at \(Words.time(b.startAt))"
    }

    private func when(_ b: Block) -> String {
        let m = Int(b.startAt.timeIntervalSince(store.now) / 60)
        return m >= 0 && m < 60 ? "in \(m + 1) min" : Words.time(b.startAt)
    }

    private func context(_ b: Block) -> String? {
        var bits: [String] = []
        if let s = store.subject(b.subjectId), s.name != store.title(b) { bits.append(s.name) }
        if let n = store.chapter(b.chapterId)?.number, store.chapter(b.chapterId)?.title == store.title(b) { bits.append("Chapter \(n)") }
        if let t = store.exams.first(where: { $0.id == b.testId }) { bits.append("for \(t.title)") }
        if store.revision(b) != nil, let c = store.chapter(b.chapterId) {
            let n = c.daysSince(at: store.now, .current)
            bits.append(n < 1 ? "going over it again" : "\(n == 1 ? "a day" : "\(n) days") since last time")
        }
        if b.pushCount > 0 { bits.append(Words.pushes(b.pushCount)) }
        return bits.isEmpty ? nil : bits.joined(separator: " · ")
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
                    Button { ship.dive(subject: s.id) } label: {
                        HStack(spacing: 7) {
                            Circle().fill(Color(hex: s.color)).frame(width: 7, height: 7)
                            Text(s.name).font(.subheadline.weight(.medium)).foregroundStyle(Color.foam)
                        }
                        .padding(.horizontal, 14).frame(height: 38)
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
                    .accessibilityHint("Starts a dive")
                }
            }
            .padding(.horizontal, 22)
        }
        .padding(.horizontal, -22)
        .scrollClipDisabled()
    }
}
