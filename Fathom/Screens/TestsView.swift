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

/// Every chapter, by subject. Tap to tick, press the plus to plan it. A finished one counts down to going over it again.
struct ChaptersView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    var plan: (UUID?, UUID?) -> Void
    var edit: (Chapter) -> Void
    @AppStorage("chapters.subject") private var chosen = ""

    var body: some View {
        let subject = store.subjects.first { $0.id.uuidString == chosen } ?? store.subjects.first
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.subjects) { s in
                        let all = store.chapters(of: s.id), done = all.filter { $0.doneAt != nil }.count
                        Button { withAnimation(.snappy) { chosen = s.id.uuidString }; Feel.tick() } label: {
                            HStack(spacing: 7) {
                                Circle().fill(Color(hex: s.color)).frame(width: 7, height: 7)
                                Text(s.name).font(.subheadline.weight(.medium)).foregroundStyle(subject?.id == s.id ? Color.foam : .haze)
                                if done > 0 { Text("\(done)/\(all.count)").font(.caption).monospacedDigit().foregroundStyle(Color.deep) }
                            }
                            .padding(.horizontal, 14).frame(height: 38).contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .background { if subject?.id == s.id { Color.clear.glassEffect(.regular, in: Capsule()) } }
                    }
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 6)
            ScrollView {
                if store.subjects.isEmpty {
                    Text("Subjects arrive when you sign in, or when Claude adds them.").font(.story(20)).foregroundStyle(Color.haze).multilineTextAlignment(.center).padding(.horizontal, 40).padding(.top, 120)
                }
                LazyVStack(spacing: 0) {
                    ForEach(store.chapters(of: subject?.id)) { c in row(c, subject) }
                }
                .padding(.horizontal, 22).padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func row(_ c: Chapter, _ s: Subject?) -> some View {
        let done = c.doneAt != nil, left = c.daysLeft(at: store.now, .current) ?? 0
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
                    if let b = next { Text("\(Words.day(b.startAt)), \(Words.time(b.startAt))").font(.caption).foregroundStyle(Color.lamp) }
                    else if done { Text(left > 0 ? "Again \(Words.again(left)), for \(Words.minutes(c.minutes))" : Voice.howLongAgo(c, at: store.now)).font(.caption).foregroundStyle(left > 0 ? Color.deep : .lamp) }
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
