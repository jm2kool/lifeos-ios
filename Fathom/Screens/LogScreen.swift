import SwiftUI

/// The way down so far, and everyone you've met on it. Scroll down to go deeper.
struct LogScreen: View {
    @Environment(Store.self) private var store
    @Environment(Ship.self) private var ship
    @State private var card: Sea.Entry?

    private enum Row: Identifiable {
        case zone(Zone), entry(Sea.Entry), quiet([Sea.Entry]), sign(Landmark)
        var id: String {
            switch self {
            case .zone(let z): z.name
            case .entry(let e): e.id.uuidString
            case .quiet(let q): "q" + q[0].id.uuidString
            case .sign(let l): "sign\(l.depth)"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Week().padding(.horizontal, 22).padding(.top, 14).padding(.bottom, 20)
                Journal().padding(.horizontal, 22).padding(.bottom, 26)
                Lights()
                if !store.sea.log.isEmpty { BestTime().padding(.horizontal, 22).padding(.bottom, 24) }
                NextReward().frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.bottom, 24)
                YearRow()
                ForEach(rows) { r in
                    switch r {
                    case .zone(let z): zone(z)
                    case .entry(let e): Button { Feel.tick(); card = e } label: { entry(e) }.buttonStyle(.plain)
                    case .quiet(let q): quiet(q)
                    case .sign(let l): sign(l)
                    }
                }
                here
                ahead
            }
            .padding(.bottom, 60)
        }
        .scrollIndicators(.hidden)
        .sheet(item: $card) { SightingCard(entry: $0) }
    }

    /// Dives in order, with a sign wherever a new zone begins. Dives where nobody turned up are folded together.
    private var rows: [Row] {
        var out: [Row] = [], zones = 0, plain: [Sea.Entry] = [], signs = Landmarks.passed(from: 0, to: store.sea.reached)[...]
        func flush() { if !plain.isEmpty { out.append(.quiet(plain)); plain = [] } }
        // Folded dives stay folded: what they passed comes after them.
        func pass(_ depth: Int) { flush(); while let s = signs.first, s.depth <= depth { out.append(.sign(s)); signs = signs.dropFirst() } }
        for e in store.sea.log {
            while zones < Zone.all.count, Zone.all[zones].top <= e.from { pass(Zone.all[zones].top - 1); out.append(.zone(Zone.all[zones])); zones += 1 }
            if e.firstSighting || e.tamed != nil { pass(e.from); out.append(.entry(e)) } else { plain.append(e) }
        }
        flush()
        while zones < Zone.all.count, Zone.all[zones].top <= store.sea.reached { pass(Zone.all[zones].top - 1); out.append(.zone(Zone.all[zones])); zones += 1 }
        pass(store.sea.reached)
        return out
    }

    private func zone(_ z: Zone) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(z.name).font(.story(30, .medium)).foregroundStyle(Color.foam)
                Spacer()
                Text("\(z.top.formatted()) m").font(.dial(13)).foregroundStyle(Color.haze)
            }
            Text(z.line).font(.story(15)).italic().foregroundStyle(Color.haze)
        }
        .padding(.horizontal, 22).padding(.vertical, 26)
        .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
    }

    /// Something real you've passed. Much smaller than a zone, just a sign on a post.
    private func sign(_ l: Landmark) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(l.depth.formatted()) m").font(.dial(11)).foregroundStyle(Color.haze).lineLimit(1).frame(width: 66, alignment: .trailing)
            VStack(alignment: .leading, spacing: 2) {
                Text(l.name.capitalizedFirst).font(.story(14)).foregroundStyle(Color.haze)
                Text(l.line).font(.caption).foregroundStyle(Color.deep)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.vertical, 7)
        .accessibilityElement(children: .combine)
    }

    private func entry(_ e: Sea.Entry) -> some View {
        let right = Seed(e.id).value % 2 == 0
        return HStack(spacing: 14) {
            if right { words(e, .trailing) }
            ZStack {
                if let s = e.sighting, e.firstSighting { CreatureView(kind: .species(s), size: 126) }
                else if let id = e.tamed { CreatureView(kind: .stray(StrayLook(id: id, stage: e.session.strayPushes, color: store.colorHex(e.session.subjectId)), joy: 1), size: 104) }
            }
            .frame(width: 126, height: 126)
            if !right { words(e, .leading) }
        }
        .padding(.horizontal, 22).padding(.vertical, 6).contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func words(_ e: Sea.Entry, _ side: HorizontalAlignment) -> some View {
        VStack(alignment: side, spacing: 4) {
            Text("\(e.to.formatted()) m").font(.dial(13)).foregroundStyle(Color.lamp)
            Text(e.firstSighting ? e.sighting?.name ?? "" : e.tamed.map { Strays.name(for: $0) } ?? "").font(.story(21, .medium)).foregroundStyle(Color.foam)
            Text("\(e.session.title), \(Words.day(e.session.startedAt).lowercased())").font(.caption).foregroundStyle(Color.haze)
        }
        .multilineTextAlignment(side == .trailing ? .trailing : .leading)
        .frame(maxWidth: .infinity, alignment: side == .trailing ? .trailing : .leading)
    }

    private func quiet(_ q: [Sea.Entry]) -> some View {
        HStack(spacing: 9) {
            ForEach(q.suffix(14)) { e in Circle().fill(store.color(e.session.subjectId).opacity(0.75)).frame(width: 5 + CGFloat(min(45, e.session.minutes)) / 9, height: 5 + CGFloat(min(45, e.session.minutes)) / 9) }
            Text("\(q.count) quiet dive\(q.count == 1 ? "" : "s")").font(.caption).foregroundStyle(Color.deep)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 18).accessibilityElement(children: .combine)
    }

    private var here: some View {
        VStack(spacing: 6) {
            Rectangle().fill(LinearGradient(colors: [.clear, .lamp], startPoint: .top, endPoint: .bottom)).frame(width: 1.5, height: 50)
            Circle().fill(Color.lamp).frame(width: 11, height: 11).shadow(color: .lamp, radius: 12)
            Text("You, \(store.sea.depth.formatted()) m").font(.story(19)).foregroundStyle(Color.lamp).padding(.top, 4)
            if store.sea.log.isEmpty { Text("The first dive puts something here.").font(.subheadline).foregroundStyle(Color.haze) }
        }
        .padding(.top, 14)
    }

    /// Below you: the next wreck and the next zone, still in the dark.
    private var ahead: some View {
        VStack(spacing: 22) {
            ForEach(store.exams.filter { $0.heldAt > store.now && $0.doneAt == nil }.prefix(2)) { e in
                VStack(spacing: 2) {
                    Text("\(store.sea.wreckDepth(of: e, blocks: store.blocks, now: store.now).formatted()) m").font(.dial(12)).foregroundStyle(Color.deep)
                    Text(e.title).font(.story(18)).foregroundStyle(Color.haze)
                    Text(Words.day(e.heldAt)).font(.caption).foregroundStyle(Color.deep)
                }
            }
            if let z = Zone.all.first(where: { $0.top > store.sea.reached }) { Text("\(z.name) begins at \(z.top.formatted()) m").font(.story(16)).italic().foregroundStyle(Color.deep) }
        }
        .padding(.top, 60)
    }
}

/// The last seven days as lines let down from the surface: the longer you focused, the deeper it hangs.
private struct Week: View {
    @Environment(Store.self) private var store
    @State private var down = false

    var body: some View {
        let cal = Calendar.current, today = cal.startOfDay(for: store.now)
        let days: [(Date, Int)] = (0..<7).reversed().compactMap { n in
            guard let d = cal.date(byAdding: .day, value: -n, to: today) else { return nil }
            return (d, store.sea.log.filter { cal.isDate($0.session.startedAt, inSameDayAs: d) }.reduce(0) { $0 + $1.session.focusedSeconds } / 60)
        }
        let most = CGFloat(max(60, days.map(\.1).max() ?? 0))
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(Words.minutes(store.sea.minutesThisWeek)).font(.dial(28)).foregroundStyle(Color.foam)
                Text("this week").label()
            }
            HStack(alignment: .top, spacing: 0) {
                ForEach(days, id: \.0) { d, m in
                    let now = d == today
                    VStack(spacing: 6) {
                        Text(d.formatted(.dateTime.weekday(.narrow))).font(.system(size: 11, weight: .medium)).foregroundStyle(now ? Color.lamp : .deep)
                        VStack(spacing: 0) {
                            Rectangle().fill(LinearGradient(colors: [.white.opacity(0.12), (now ? Color.lamp : .haze).opacity(0.8)], startPoint: .top, endPoint: .bottom))
                                .frame(width: 1.5, height: down ? max(3, 78 * CGFloat(m) / most) : 3)
                            Circle().fill(m == 0 ? Color.white.opacity(0.18) : now ? .lamp : .foam).frame(width: m == 0 ? 4 : 8, height: m == 0 ? 4 : 8).shadow(color: m == 0 ? .clear : now ? .lamp : .foam.opacity(0.7), radius: 6)
                            if m > 0 { Text("\(m)").font(.system(size: 10, weight: .medium)).monospacedDigit().foregroundStyle(Color.haze).padding(.top, 5) }
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement().accessibilityLabel("\(Words.day(d)), \(m) minutes")
                }
            }
            .frame(height: 126)
        }
        .onAppear { withAnimation(.spring(duration: 1.1, bounce: 0.35).delay(0.2)) { down = true } }
    }
}

/// When in the day dives go best.
private struct BestTime: View {
    @Environment(Store.self) private var store

    var body: some View {
        let r = Rhythm(store.book.sessions, now: store.now, calendar: .current), best = r.best?.part
        VStack(alignment: .leading, spacing: 10) {
            Text(Voice.rhythm(r)).font(.story(17)).foregroundStyle(Color.foam).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                ForEach(r.tallies, id: \.part) { t in
                    VStack(alignment: .leading, spacing: 5) {
                        Capsule().fill(Color.white.opacity(0.12)).frame(height: 4)
                            .overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(t.part == best ? Color.lamp : .haze).frame(width: t.known ? g.size.width * t.share : 0) } }
                        Text(Voice.part(t.part)).font(.caption2.weight(.medium)).foregroundStyle(t.part == best ? Color.lamp : .haze).lineLimit(1).minimumScaleFactor(0.8)
                        Text(t.dives == 0 ? "–" : "\(t.clean) of \(t.dives)").font(.caption2).monospacedDigit().foregroundStyle(Color.deep)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .accessibilityElement(children: .combine).accessibilityIdentifier("best-time")
    }
}

struct SightingCard: View {
    @Environment(Store.self) private var store
    var entry: Sea.Entry

    var body: some View {
        VStack(spacing: 10) {
            if entry.firstSighting, let s = entry.sighting {
                CreatureView(kind: .species(s), size: 210)
                Text(s.name).font(.story(32, .medium)).foregroundStyle(Color(hex: s.color))
                Text(s.fact).font(.story(18)).italic().foregroundStyle(Color.foam).multilineTextAlignment(.center)
                Text("Lives between \(s.from.formatted()) and \(s.to == .max ? "who knows how many" : s.to.formatted()) m").font(.footnote).foregroundStyle(Color.deep)
            } else if let id = entry.tamed {
                CreatureView(kind: .stray(StrayLook(id: id, stage: entry.session.strayPushes, color: store.colorHex(entry.session.subjectId)), joy: 1), size: 190)
                Text(Strays.name(for: id)).font(.story(32, .medium)).foregroundStyle(store.color(entry.session.subjectId))
                Text("Held on through \(Words.minutes(max(1, entry.session.minutes))) of \(entry.session.title), then let go. No hard feelings.").font(.story(18)).italic().foregroundStyle(Color.foam).multilineTextAlignment(.center)
            }
            Text("Met on \(entry.session.startedAt.formatted(date: .long, time: .shortened)), at \(entry.to.formatted()) m, during \(entry.session.title).").font(.footnote).foregroundStyle(Color.haze).multilineTextAlignment(.center).padding(.top, 8)
        }
        .padding(.horizontal, 32).padding(.top, 20)
        .presentationDetents([.medium]).presentationDragIndicator(.visible)
    }
}
