import SwiftUI

/// Tests are wrecks, lying as deep as you'll be if you keep to the plan.
struct TestsView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    var open: (Exam) -> Void

    var body: some View {
        let ahead = store.exams.filter { !$0.isFinished(at: store.now) }, asked = store.toDebrief
        let behind = store.exams.filter { e in e.isFinished(at: store.now) && !asked.contains { $0.id == e.id } }.suffix(12).reversed()
        ScrollView {
            ForEach(asked) { e in
                NoticeLine(symbol: "flag.checkered", color: store.color(e.subjectId), text: "\(e.title) is over. How did it go?", button: "Say", id: "debrief-\(e.title)") { ship.debriefing = e }
                    .padding(.horizontal, 18).padding(.vertical, 5)
            }
            if ahead.isEmpty {
                VStack(spacing: 8) {
                    Text("No wrecks on the chart.").font(.story(24)).foregroundStyle(Color.foam)
                    Text("Add a test and it settles on the seabed, as deep as your plan will take you.").font(.subheadline).foregroundStyle(Color.haze).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 40).padding(.top, 120)
                if let e = store.partyAgain {
                    Button { Feel.tick(); ship.partying = e } label: {
                        Label("The party, once more", systemImage: "sparkles").font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp).padding(.horizontal, 18).frame(height: 46).contentShape(Capsule())
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).padding(.top, 22)
                    .accessibilityIdentifier("party")
                }
            }
            VStack(spacing: 34) {
                ForEach(ahead) { e in
                    Button { Feel.tick(); open(e) } label: { row(e) }.buttonStyle(.plain)
                        .swipes(e.id.uuidString, right: [Swipe(title: "It's over", symbol: "flag.checkered", color: Color(hex: "#2E8B62")) { over(e) }], full: false,
                                left: [.delete { remove(e) }, .change { store.exam(e.id).map(open) }])
                }
            }
            .padding(.horizontal, 22).padding(.top, 26).padding(.bottom, 40)
            if !behind.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Behind you").label(.deep).padding(.bottom, 4)
                    ForEach(Array(behind)) { e in
                        HStack(spacing: 2) {
                            Button { Feel.tick(); ship.debriefing = e } label: {
                                HStack {
                                    Text(e.title).foregroundStyle(Color.haze).multilineTextAlignment(.leading)
                                    Spacer(minLength: 10)
                                    Text(Mark.words(e.score, e.outOf) ?? Words.day(e.heldAt)).monospacedDigit().foregroundStyle(e.score == nil ? Color.deep : .foam)
                                }
                                .font(.subheadline).frame(minHeight: 44).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).accessibilityHint("Change the score")
                            WreckMark(exam: e)
                        }
                        .swipes(e.id.uuidString, left: [.delete { remove(e) }, Swipe(title: "Score", symbol: "pencil", color: Color(hex: "#3D6FA8")) { ship.debriefing = store.exam(e.id) }])
                    }
                }
                .padding(.horizontal, 22).padding(.bottom, 40)
            }
        }
        .scrollIndicators(.hidden)
        .holdsSwipes()
    }

    private func over(_ e: Exam) {
        guard var e = store.exam(e.id) else { return }
        e.doneAt = Date()
        store.put(e)
        ship.debriefing = e
    }

    private func remove(_ e: Exam) {
        guard let old = store.exam(e.id) else { return }
        withAnimation(.snappy) { store.delete(old) }
        store.toast = .init(text: "Deleted \(old.title).") { store.put(old) }
    }

    private func row(_ e: Exam) -> some View {
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: store.now), to: Calendar.current.startOfDay(for: e.heldAt)).day ?? 0
        let depth = store.sea.wreckDepth(of: e, blocks: store.blocks, now: store.now)
        let planned = store.blocks.filter { $0.status == .planned && $0.endAt > store.now && $0.startAt < e.heldAt && ($0.testId == e.id || $0.chapters.contains(where: e.chapterIds.contains)) }.count
        let hard = e.chapterIds.filter { store.chapter($0)?.felt == .hard }.count, unknown = e.chapterIds.filter { store.chapter($0)?.isUnknown == true }.count
        return HStack(alignment: .top, spacing: 18) {
            VStack(spacing: 0) {
                Text("\(max(0, days))").font(.dial(38)).foregroundStyle(days <= 3 ? Color.lamp : .foam)
                Text(days == 1 ? "day" : "days").label()
            }
            .frame(width: 70)
            VStack(alignment: .leading, spacing: 5) {
                Text(e.title).font(.story(24, .medium)).foregroundStyle(Color.foam).multilineTextAlignment(.leading)
                Text("\(e.heldAt.formatted(.dateTime.weekday(.wide).day().month(.wide))) · \(Words.time(e.heldAt))").font(.subheadline).foregroundStyle(Color.haze)
                if !e.chapterIds.isEmpty {
                    HStack(spacing: 5) {
                        ForEach(e.chapterIds, id: \.self) { id in
                            Capsule().fill(store.chapter(id)?.felt.map { Color($0) } ?? Color.white.opacity(0.14)).frame(height: 5)
                        }
                    }
                    .padding(.vertical, 5)
                }
                Text(summary(e, hard: hard, unknown: unknown, planned: planned, depth: depth)).font(.footnote).foregroundStyle(Color.deep)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func summary(_ e: Exam, hard: Int, unknown: Int, planned: Int, depth: Int) -> String {
        var bits: [String] = []
        if !e.chapterIds.isEmpty { bits.append("\(e.chapterIds.count) chapter\(e.chapterIds.count == 1 ? "" : "s")\(unknown > 0 ? ", \(unknown) you don't know" : "")\(hard > 0 ? ", \(hard) hard" : "")") }
        bits.append(planned == 0 ? "no blocks for it yet" : "\(planned) block\(planned == 1 ? "" : "s") to go")
        if let p = store.papers(for: e).first(where: { $0.score != nil }), let s = Mark.words(p.score, p.outOf) { bits.append("last paper \(s)") }
        bits.append("lies at \(depth.formatted()) m")
        return bits.joined(separator: " · ")
    }
}

/// Every chapter, one subject at a time or all together, and only the hard ones if you like. E, M, H and ? say how
/// hard each one is and colour it in. Tap its name for the rest.
struct ChaptersView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    var edit: (Chapter) -> Void
    /// Finds it a time.
    var plan: (Chapter) -> Void
    @AppStorage("chapters.subject") private var chosen = ""
    /// Only the ones that were this hard. Forgotten when you leave, so nothing stays hidden.
    @State private var only: Effort?
    @State private var reef = ReefVisit()
    private let everything = "all"

    var body: some View {
        let all = chosen == everything && store.subjects.count > 1
        let subject = all ? nil : store.subjects.first { $0.id.uuidString == chosen } ?? store.subjects.first
        let shown = all ? store.subjects : [subject].compactMap { $0 }
        let chapters = shown.flatMap { store.chapters(of: $0.id) }
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if store.subjects.count > 1 { tab("All", nil, on: all, everything).accessibilityIdentifier("everything") }
                    ForEach(store.subjects) { s in tab(s.name, s.color, on: subject?.id == s.id, s.id.uuidString) }
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 8)
            if !chapters.isEmpty { hardness(chapters).padding(.horizontal, 18).padding(.bottom, 8) }
            ScrollView {
                if store.subjects.isEmpty {
                    Text("Subjects arrive when you sign in, or when Claude adds them.").font(.story(20)).foregroundStyle(Color.haze).multilineTextAlignment(.center).padding(.horizontal, 40).padding(.top, 120)
                }
                if !shown.isEmpty { ReefBand(subjects: shown, only: only, visit: $reef) }
                let again = store.toPlan(subject?.id, only)
                if !again.isEmpty {
                    NoticeLine(symbol: "arrow.counterclockwise", color: .lamp, text: "\(again.count) to go over again. Claude can find the times.", button: "Plan", id: "plan-revision") { ship.asking = .init(revise: again) }
                        .padding(.horizontal, 18).padding(.vertical, 6)
                }
                LazyVStack(spacing: 0) {
                    ForEach(shown) { s in
                        let list = store.chapters(of: s.id).filter { only == nil || $0.felt == only }
                        if !list.isEmpty {
                            if all { header(s) }
                            ForEach(list) { c in
                                let on = store.todo.first { $0.chapter == c.id }
                                VStack(spacing: 0) {
                                    row(c).swipes("\(c.id)\(on.map { $0.id + "\($0.done)" } ?? "")", right: [first(c, on)], full: on != nil, left: [.delete { remove(c) }, .change { store.chapter(c.id).map(edit) }])
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 12).padding(.bottom, 40)
                if let only, !chapters.contains(where: { $0.felt == only }) {
                    VStack(spacing: 8) {
                        Text(Voice.none(only, in: subject?.name)).font(.story(24)).foregroundStyle(Color.foam)
                        Text("Tap E, M or H next to a chapter to say how hard it is, or ? if you don't know it.").font(.subheadline).foregroundStyle(Color.haze)
                    }
                    .multilineTextAlignment(.center).padding(.horizontal, 40).padding(.top, 60)
                }
            }
            .scrollIndicators(.hidden)
            .holdsSwipes()
        }
        .visitsReef($reef, open: edit)
    }

    private func tab(_ name: String, _ color: String?, on: Bool, _ key: String) -> some View {
        Button { withAnimation(.snappy) { chosen = key }; Feel.tick() } label: {
            HStack(spacing: 7) {
                if let color { Circle().fill(Color(hex: color)).frame(width: 7, height: 7) }
                Text(name).font(.subheadline.weight(.medium)).foregroundStyle(on ? Color.foam : .haze)
            }
            .padding(.horizontal, 14).frame(height: 38).contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .background { if on { Color.clear.glassEffect(.regular, in: Capsule()) } }
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// How hard they were. Tap one to see only those, and again to see them all.
    private func hardness(_ chapters: [Chapter]) -> some View {
        HStack(spacing: 6) {
            ForEach([Effort.unknown, .hard, .medium, .easy], id: \.self) { e in
                let on = only == e, n = chapters.filter { $0.felt == e }.count
                Button { withAnimation(.snappy(duration: 0.25)) { only = on ? nil : e }; Feel.tick() } label: {
                    HStack(spacing: 4) {
                        // The longest name needs the room.
                        if e != .unknown { Circle().fill(Color(e)).frame(width: 8, height: 8).overlay(Circle().strokeBorder(Color.black.opacity(on ? 0.35 : 0), lineWidth: 1)) }
                        Text(Voice.name(e)).foregroundStyle(on ? Color(hex: "#241503") : n == 0 ? .haze : e == .unknown ? Color(e) : .foam)
                        Text("\(n)").monospacedDigit().foregroundStyle(on ? Color(hex: "#241503").opacity(0.7) : .haze)
                    }
                    .font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.65)
                    .padding(.horizontal, 9).frame(maxWidth: .infinity, minHeight: 44).key(!on)
                }
                .buttonStyle(.plain).lampGlass(on)
                .accessibilityLabel("\(Voice.name(e)), \(n)").accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("only-\(e.rawValue)")
            }
        }
    }

    private func header(_ s: Subject) -> some View {
        HStack(spacing: 8) {
            Circle().fill(Color(hex: s.color)).frame(width: 7, height: 7)
            Text(s.name).label(.haze)
            Spacer()
        }
        .padding(.top, 20).padding(.bottom, 4)
        .accessibilityAddTraits(.isHeader)
    }

    /// Ticked here too when it's on today's list. Otherwise it can be given a time.
    private func first(_ c: Chapter, _ on: Todo.Item?) -> Swipe {
        guard let on else { return Swipe(title: "Plan", symbol: "calendar.badge.plus", color: Color(hex: "#2E8B62")) { store.chapter(c.id).map(plan) } }
        return on.done ? .notDone { store.fresh(on).map(ship.untick) } : .done { store.fresh(on).map(ship.tick) }
    }

    private func remove(_ c: Chapter) {
        guard let old = store.chapter(c.id) else { return }
        withAnimation(.snappy) { store.delete(old) }
        store.toast = .init(text: "Deleted \(old.name).") { store.put(old) }
    }

    private func row(_ c: Chapter) -> some View {
        let next = store.blocks.filter { $0.chapters.contains(c.id) && $0.status == .planned && $0.endAt > store.now }.min { $0.startAt < $1.startAt }
        let left = store.left(c)
        return HStack(spacing: 12) {
            Button { edit(c) } label: {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 2).fill(Color(c.felt)).frame(width: 4).padding(.vertical, 9)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.name).font(.system(size: 17)).foregroundStyle(Color.foam).multilineTextAlignment(.leading)
                        if let b = next { Text("\(Words.day(b.startAt)), \(Words.time(b.startAt))").font(.caption).foregroundStyle(Color.lamp) }
                        else if let left { Text(left > 0 ? "Again \(Words.again(left)), for \(Words.minutes(c.minutes))" : Voice.howLongAgo(c, at: store.now)).font(.caption).foregroundStyle(left > 0 ? Color.haze : .lamp) }
                        else if c.felt != nil { Text(Voice.resting(c, store.exams, at: store.now)).font(.caption).foregroundStyle(Color.haze) }
                        else if let n = c.number { Text("Chapter \(n)").font(.caption).foregroundStyle(Color.deep) }
                    }
                    .padding(.vertical, 8)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 56).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityIdentifier("chapter-\(c.name)")
            EffortKeys(chapter: c)
        }
        .padding(.horizontal, 10)
        .background(Color(c.felt).opacity(c.felt == nil ? 0 : 0.09), in: RoundedRectangle(cornerRadius: 14))
        .padding(.vertical, 2)
    }
}
