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
                    VStack(alignment: .trailing, spacing: 8) {
                        HStack(spacing: 10) {
                            if eve == nil, let found { EveBack(eve: found) { withAnimation(.smooth) { hidden = "" } } }
                            Button { ship.showsSettings = true } label: {
                                Image(systemName: "slider.horizontal.3").font(.system(size: 16, weight: .medium)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
                            }
                            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                            .accessibilityLabel("Settings")
                        }
                        AirLeft()
                    }
                }
                if eve == nil, store.seas.count > 1 { SeaStrip().padding(.top, 2) }
                if let eve {
                    StillUp().padding(.top, 8)
                    EveCard(eve: eve) { withAnimation(.smooth) { hidden = eve.key(.current) } }
                        .padding(.top, 10)
                        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { ship.world.words = $0 }
                        .layoutPriority(1)
                    // The sub hangs at about two thirds of the way down, so this much is its own.
                    Spacer(minLength: max(200, ship.world.size.y * 0.32))
                    Below(quiet: true)
                } else {
                    VStack(spacing: 14) {
                        Briefing().allowsHitTesting(false).opacity(ship.sailing ? 0 : 1)
                        StillUp()
                        Notices()
                    }
                    .padding(.top, 10)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { ship.world.words = $0 }
                    Spacer(minLength: 200)
                    Below().opacity(ship.sailing ? 0 : 1)
                }
            }
            .padding(.horizontal, 22).padding(.top, 4).padding(.bottom, 18)
        }
        .task(id: store.partyDue?.id) { if store.partyDue != nil { await ship.partyWhenQuiet() } }
        .accessibilityElement(children: .contain)
        .accessibilityRotor("Strays") {
            ForEach(ship.strays) { AccessibilityRotorEntry("\($0.name), \(store.title($0.block))", id: $0.id) }
        }
    }
}

/// How deep you are in this sea. The sea's name is on its button, and the total is in the logbook. VoiceOver says all of it.
struct Gauge: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    var body: some View {
        let here = ship.berth, depth = store.sea.depth(in: here), lift = store.sea.lift(in: here), total = store.sea.reached
        let name = [store.realm(here)?.name, Zone.at(depth).name].compactMap { $0 }.joined(separator: " · ")
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(depth, format: .number).font(.dial(40)).foregroundStyle(Color.foam).contentTransition(.numericText(value: Double(depth)))
                Text("m").font(.dial(17)).foregroundStyle(Color.haze)
            }
            .animation(.smooth(duration: 0.9), value: depth)
            Text(Zone.at(depth).name).label().lineLimit(1)
        }
        .shadow(color: .black.opacity(0.5), radius: 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Depth \(depth) metres, \(name)\(lift > 0 ? ", held up \(lift) metres by strays" : ""), \(total) metres in all your seas")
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
        if ship.pointing, let s = ship.strays.first { return Lines(label: "Ahem", title: Voice.pointing(s), detail: "It's the button. It always is.", color: store.color(s.block.subjectId)) }
        if case .meal = store.focus, ship.visited == nil, store.chosen == nil, store.again == nil {} else if ship.isVisiting { return visiting }
        if let id = store.chosen, let b = store.block(id) {
            let subject = store.color(b.subjectId)
            if let s = store.sea.strays.first(where: { $0.id == id }) { return Lines(label: s.name, title: store.title(b), detail: "\(Voice.stray(s)) \(s.owed > 0 ? Voice.worth(b, s.stage, owed: s.owed) : "Do it and you drop \(s.worth) m.")", color: subject) }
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
            return Lines(label: "Slipped by · still here", title: store.title(b), detail: Voice.worth(b, stage, owed: store.owed(b) ?? 0), color: store.color(b.subjectId))
        case .next(let b): return Lines(label: "Next · \(when(b))", title: store.title(b), detail: context(b) ?? "Start early if you like.", color: store.color(b.subjectId))
        case .open: return Lines(label: "Open water", title: Voice.open(minutesToday: store.sea.minutesToday, hour: Calendar.current.component(.hour, from: store.now)), detail: today, color: nil)
        }
    }

    /// Another subject's sea: the first thing waiting there, or the subject.
    private var visiting: Lines {
        let p = ship.resting, name = store.seaName(p.subject), list = store.waitingList.filter { $0.block.subjectId == p.subject }.count
        guard p.block != nil else { return Lines(label: store.realm(p.subject)?.name ?? "Open water", title: name, detail: list == 0 && p.subject != nil ? "Nothing on your list here. Dive for any of it." : today, color: p.subject == nil ? nil : store.color(p.subject)) }
        return Lines(label: "On your list", title: store.title(p), detail: list > 1 ? "\(name) · \(list - 1) more here" : name, color: store.color(p.subject))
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
            } else if let c = store.chapter(store.again), !ship.isVisiting {
                HStack(spacing: 8) {
                    if (store.left(c) ?? 1) <= 0 { chip("Not today") { ship.notToday(c) } }
                    chip("Something else") { withAnimation(.snappy) { store.again = nil } }
                }
            } else if ship.isVisiting, let b = store.target {
                lines("Planned · \(Words.time(b.startAt))", store.title(b), .foam.opacity(0.85))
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

/// Every sea and how deep you are in it. A tap goes there, and so does a swipe across the water.
struct SeaStrip: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    var body: some View {
        let here = ship.berth
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) { ForEach(store.seas, id: \.self) { s in berth(s, on: s == here).id(s) } }.padding(.horizontal, 22)
            }
            .padding(.horizontal, -22).scrollClipDisabled()
            .onChange(of: here, initial: true) { _, s in withAnimation(.smooth) { reader.scrollTo(s, anchor: .center) } }
        }
    }

    /// Apart from its button, and in small steps, because the newest compiler gives up on all of it at once.
    private func berthLabel(_ name: String, depth: Int, strays n: Int, color: Color, on: Bool) -> some View {
        let ink: Color = on ? Color.foam : Color.haze
        let fill: Color = on ? color.opacity(0.34) : Color.black.opacity(0.2)
        let edge: Color = on ? color : Color.white.opacity(0.1)
        let wide: CGFloat = on ? 1.2 : 0.7
        return HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(name).font(.caption.weight(.semibold)).foregroundStyle(ink)
            Text("\(depth.formatted()) m").font(.caption.weight(.medium)).monospacedDigit().foregroundStyle(ink).contentTransition(.numericText(value: Double(depth)))
            if n > 0 { Text("\(n)").font(.system(size: 10, weight: .bold)).foregroundStyle(Color.black.opacity(0.8)).frame(minWidth: 15, minHeight: 15).background(Color.coral, in: Capsule()) }
        }
        .padding(.horizontal, 11).frame(height: 30)
        .background(fill, in: Capsule())
        .background(Color.black.opacity(0.4), in: Capsule())
        .overlay(Capsule().strokeBorder(edge, lineWidth: wide))
        // Small to look at, easy to hit.
        .frame(height: 44).contentShape(Rectangle())
    }

    private func berth(_ s: UUID?, on: Bool) -> some View {
        let depth = store.sea.depth(in: s), n = store.sea.strays(in: s).count, name = store.seaName(s)
        let color: Color = s == nil ? Color.deep : store.color(s)
        return Button { ship.sail(to: s) } label: { berthLabel(name, depth: depth, strays: n, color: color, on: on) }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name), \(depth) metres\(n > 0 ? ", \(n) stray\(n == 1 ? "" : "s")" : "")")
        .accessibilityHint(on ? "" : "Goes to this sea").accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("sea-\(name)")
    }
}
