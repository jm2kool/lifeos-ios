import SwiftUI

/// The surface: days, tests and chapters.
struct PlanScreen: View {
    enum Page: String, CaseIterable, Identifiable { case days = "Days", tests = "Tests", chapters = "Chapters"; var id: Self { self } }
    enum Sheet: Identifiable {
        case block(Block, new: Bool), exam(Exam, new: Bool), chapter(Chapter, new: Bool)
        var id: UUID { switch self { case .block(let b, _): b.id; case .exam(let e, _): e.id; case .chapter(let c, _): c.id } }
    }

    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @State private var page = Page.days
    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var sheet: Sheet?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("Show", selection: $page) { ForEach(Page.allCases) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.segmented).glassEffect(.regular, in: Capsule())
                Button { Feel.tick(); ship.asking = .init() } label: { Image(systemName: "text.bubble").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.foam).frame(width: 44, height: 44).contentShape(Circle()) }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("Ask Claude").accessibilityIdentifier("ask")
                Button { add() } label: { Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.lamp).frame(width: 44, height: 44).contentShape(Circle()) }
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
        case .chapters:
            guard let s = store.subjects.first else { store.toast = .init(text: "Chapters need a subject first. Sign in, or ask Claude to add one."); return }
            sheet = .chapter(Chapter(subjectId: s.id, number: (store.chapters(of: s.id).compactMap(\.number).max() ?? 0) + 1), new: true)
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
