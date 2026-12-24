import SwiftUI

/// Tests are wrecks, lying as deep as you'll be if you keep to the plan.
struct TestsView: View {
    @Environment(Store.self) private var store
    var open: (Exam) -> Void

    var body: some View {
        let ahead = store.exams.filter { $0.heldAt > store.now.addingTimeInterval(-86_400) && $0.doneAt == nil }
        ScrollView {
            if ahead.isEmpty {
                VStack(spacing: 8) {
                    Text("No wrecks on the chart.").font(.story(24)).foregroundStyle(Color.foam)
                    Text("Add a test and it settles on the seabed, as deep as your plan will take you.").font(.subheadline).foregroundStyle(Color.haze).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 40).padding(.top, 120)
            }
            VStack(spacing: 34) {
                ForEach(ahead) { e in
                    Button { Feel.tick(); open(e) } label: { row(e) }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 22).padding(.top, 26).padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
    }

    private func row(_ e: Exam) -> some View {
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: store.now), to: Calendar.current.startOfDay(for: e.heldAt)).day ?? 0
        let depth = store.sea.wreckDepth(of: e, blocks: store.blocks, now: store.now)
        let planned = store.blocks.filter { $0.status == .planned && $0.endAt > store.now && $0.startAt < e.heldAt && ($0.testId == e.id || ($0.chapterId.map(e.chapterIds.contains) ?? false)) }.count
        let done = e.chapterIds.filter { store.chapter($0)?.doneAt != nil }.count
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
                            Capsule().fill(store.chapter(id)?.doneAt == nil ? Color.white.opacity(0.14) : store.color(e.subjectId)).frame(height: 5)
                        }
                    }
                    .padding(.vertical, 5)
                }
                Text(summary(e, done: done, planned: planned, depth: depth)).font(.footnote).foregroundStyle(Color.deep)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func summary(_ e: Exam, done: Int, planned: Int, depth: Int) -> String {
        var bits: [String] = []
        if !e.chapterIds.isEmpty { bits.append("\(done) of \(e.chapterIds.count) chapters") }
        bits.append(planned == 0 ? "no blocks for it yet" : "\(planned) block\(planned == 1 ? "" : "s") to go")
        bits.append("lies at \(depth.formatted()) m")
        return bits.joined(separator: " · ")
    }
}

/// Every chapter, one subject at a time or all together, and only the hard ones if you like. Tap to tick, press the plus to
/// plan it. A finished one counts down to going over it again.
struct ChaptersView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    var plan: (UUID?, UUID?) -> Void
    var edit: (Chapter) -> Void
    @AppStorage("chapters.subject") private var chosen = ""
    /// Only the ones that were this hard. Forgotten when you leave, so nothing stays hidden.
    @State private var only: Effort?
    private let everything = "all"

    var body: some View {
        let all = chosen == everything && store.subjects.count > 1
        let subject = all ? nil : store.subjects.first { $0.id.uuidString == chosen } ?? store.subjects.first
        let shown = all ? store.subjects : [subject].compactMap { $0 }
        let chapters = shown.flatMap { store.chapters(of: $0.id) }
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if store.subjects.count > 1 { tab("All", nil, store.subjects.flatMap { store.chapters(of: $0.id) }, on: all, everything).accessibilityIdentifier("everything") }
                    ForEach(store.subjects) { s in tab(s.name, s.color, store.chapters(of: s.id), on: subject?.id == s.id, s.id.uuidString) }
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 8)
            if !chapters.isEmpty { hardness(chapters).padding(.horizontal, 18).padding(.bottom, 8) }
            ScrollView {
                if store.subjects.isEmpty {
                    Text("Subjects arrive when you sign in, or when Claude adds them.").font(.story(20)).foregroundStyle(Color.haze).multilineTextAlignment(.center).padding(.horizontal, 40).padding(.top, 120)
                }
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
                            ForEach(list) { c in row(c, s) }
                        }
                    }
                }
                .padding(.horizontal, 22).padding(.bottom, 40)
                if let only, !chapters.contains(where: { $0.felt == only }) {
                    VStack(spacing: 8) {
                        Text(Voice.none(only, in: subject?.name)).font(.story(24)).foregroundStyle(Color.foam)
                        Text("You say how hard a chapter was when you tick it off.").font(.subheadline).foregroundStyle(Color.haze)
                    }
                    .multilineTextAlignment(.center).padding(.horizontal, 40).padding(.top, 60)
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private func tab(_ name: String, _ color: String?, _ list: [Chapter], on: Bool, _ key: String) -> some View {
        let done = list.filter { $0.doneAt != nil }.count
        return Button { withAnimation(.snappy) { chosen = key }; Feel.tick() } label: {
            HStack(spacing: 7) {
                if let color { Circle().fill(Color(hex: color)).frame(width: 7, height: 7) }
                Text(name).font(.subheadline.weight(.medium)).foregroundStyle(on ? Color.foam : .haze)
                if done > 0 { Text("\(done)/\(list.count)").font(.caption).monospacedDigit().foregroundStyle(Color.deep) }
            }
            .padding(.horizontal, 14).frame(height: 38).contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .background { if on { Color.clear.glassEffect(.regular, in: Capsule()) } }
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// How hard they were. Tap one to see only those, and again to see them all.
    private func hardness(_ chapters: [Chapter]) -> some View {
        HStack(spacing: 8) {
            ForEach([Effort.hard, .medium, .easy], id: \.self) { e in
                let on = only == e, n = chapters.filter { $0.felt == e }.count
                Button { withAnimation(.snappy(duration: 0.25)) { only = on ? nil : e }; Feel.tick() } label: {
                    HStack(spacing: 6) {
                        Text(Voice.name(e)).foregroundStyle(on ? Color(hex: "#241503") : n > 0 ? .foam : .haze)
                        Text("\(n)").monospacedDigit().foregroundStyle(on ? Color(hex: "#241503").opacity(0.7) : .haze)
                    }
                    .font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, minHeight: 44).key(!on)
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

    private func row(_ c: Chapter, _ s: Subject?) -> some View {
        let done = c.doneAt != nil, left = c.daysLeft(at: store.now, .current) ?? 0
        let hard = c.felt.map { "\(Voice.name($0)). " } ?? ""
        let next = store.blocks.filter { $0.chapterId == c.id && $0.status == .planned && $0.endAt > store.now }.min { $0.startAt < $1.startAt }
        return HStack(spacing: 14) {
            Button {
                Feel.tap(done ? 0.4 : 0.9)
                if done { ship.notDone(c) } else { ship.finished(c) }
            } label: {
                Image(systemName: done ? "checkmark.circle.fill" : "circle").font(.system(size: 24, weight: .light)).foregroundStyle(done ? Color(hex: s?.color ?? "#7FD6FF") : .deep)
                    .contentTransition(.symbolEffect(.replace)).frame(width: 44, height: 52).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel(done ? "Done" : "Not done").accessibilityIdentifier("tick-\(c.name)").padding(.leading, -10)
            Button { edit(c) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.title.isEmpty ? "Chapter \(c.number ?? 0)" : c.title).font(.system(size: 17)).foregroundStyle(done ? Color.deep : .foam).multilineTextAlignment(.leading)
                    if let b = next { Text("\(hard)\(Words.day(b.startAt)), \(Words.time(b.startAt))").font(.caption).foregroundStyle(Color.lamp) }
                    else if done { Text(hard + (left > 0 ? "Again \(Words.again(left)), for \(Words.minutes(c.minutes))" : Voice.howLongAgo(c, at: store.now))).font(.caption).foregroundStyle(left > 0 ? Color.deep : .lamp) }
                    else if let n = c.number { Text("Chapter \(n)").font(.caption).foregroundStyle(Color.deep) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if !done, next == nil {
                Button { plan(c.subjectId, c.id) } label: { Image(systemName: "plus").font(.system(size: 15, weight: .medium)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Rectangle()) }
                    .buttonStyle(.plain).accessibilityLabel("Plan a block for this")
            } else if done, next == nil {
                if left > 0 {
                    Filling(full: 1 - Double(left) / Double(max(1, c.gap)), color: Color(hex: s?.color ?? "#7FD6FF")).frame(width: 44)
                } else {
                    Button { ship.goOver(c) } label: { Text("Once more").font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp).padding(.leading, 12).frame(height: 44).contentShape(Rectangle()) }
                        .buttonStyle(.plain).accessibilityHint("Goes over it again")
                }
            }
        }
        .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5).padding(.leading, 48) }
    }
}
