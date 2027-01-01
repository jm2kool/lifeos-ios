import SwiftUI

/// The surface: days, what's on today, tests and chapters.
struct PlanScreen: View {
    enum Page: String, CaseIterable, Identifiable { case days = "Days", today = "Today", tests = "Tests", chapters = "Chapters"; var id: Self { self }
        var symbol: String { switch self { case .days: "calendar.day.timeline.left"; case .today: "checklist"; case .tests: "graduationcap"; case .chapters: "books.vertical" } }
    }
    enum Sheet: Identifiable {
        case block(Block, new: Bool), exam(Exam, new: Bool), chapter(Chapter, new: Bool)
        var id: UUID { switch self { case .block(let b, _): b.id; case .exam(let e, _): e.id; case .chapter(let c, _): c.id } }
    }

    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    /// On the ship, so the calendar button can go straight to one.
    private var page: Page { get { ship.page } nonmutating set { ship.page = newValue } }
    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var sheet: Sheet?

    var body: some View {
        framed
        .animation(.smooth(duration: 0.3), value: page)
        .sheet(item: $sheet) { s in
            switch s {
            case .block(let b, let new): BlockSheet(block: b, isNew: new)
            case .exam(let e, let new): ExamSheet(exam: e, isNew: new)
            case .chapter(let c, let new): ChapterSheet(chapter: c, isNew: new) { plan(subject: c.subjectId, chapter: c.id) }
            }
        }
    }

    /// The page names, a "..." for what's used less, and the plus, which never moves. Not the system's bar: that one hides the names when it finds
    /// itself short of room, and on a real iPhone it did.
    private var framed: some View {
        VStack(spacing: 0) {
            HStack {
                PageSlider(page: Binding { page } set: { page = $0 }).frame(height: 44).glassEffect(.regular, in: Capsule())
                Menu { more } label: { Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam).frame(width: 44, height: 44).contentShape(Circle()) }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("More").accessibilityIdentifier("more")
                Button(action: add) { Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.lamp).frame(width: 44, height: 44).contentShape(Circle()) }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel(addName).accessibilityIdentifier("add")
            }
            .padding(.horizontal, 18).padding(.top, 4).padding(.bottom, 10)
            content
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            switch page {
            case .days: DaysView(day: $day) { sheet = .block($0, new: false) }
            case .today: TodayView { sheet = .block($0, new: false) }
            case .tests: TestsView { sheet = .exam($0, new: false) }
            case .chapters: ChaptersView { sheet = .chapter($0, new: false) } plan: { plan(subject: $0.subjectId, chapter: $0.id) }
            }
        }
    }

    @ViewBuilder private var more: some View {
        Button("Ask Claude", systemImage: "text.bubble") { Feel.tick(); ship.asking = .init() }.accessibilityIdentifier("ask")
        if page == .days, !Calendar.current.isDateInToday(day) {
            Button("Go to today", systemImage: "calendar") { Feel.tick(); withAnimation(.snappy) { day = Calendar.current.startOfDay(for: Date()) } }
        }
    }

    private var addName: String { page == .chapters ? "Add a chapter" : page == .tests ? "Add a test" : "Add a block" }

    private func add() {
        Feel.tick()
        switch page {
        case .days, .today: plan(subject: nil, chapter: nil)
        case .tests: sheet = .exam(Exam(subjectId: nil, heldAt: store.schedule.time("09:00", on: Date().addingTimeInterval(7 * 86_400))), new: true)
        case .chapters:
            guard let s = store.subjects.first else { store.toast = .init(text: "Chapters need a subject first. Sign in, or ask Claude to add one."); return }
            sheet = .chapter(Chapter(subjectId: s.id, number: (store.chapters(of: s.id).compactMap(\.number).max() ?? 0) + 1), new: true)
        }
    }

    /// A new block already sits in the next free gap of the day you're looking at.
    private func plan(subject: UUID?, chapter: UUID?) {
        let long = Double(store.settings.focusMinutes * 60), now = Date(), busy = store.busy()
        let day = page == .days ? self.day : Calendar.current.startOfDay(for: now), from = max(now, day)
        let start = store.schedule.free(on: day, length: long, busy: busy, from: now).first?.start
            ?? store.schedule.firstOpening(after: from, length: long, busy: busy) ?? store.schedule.roundUp(from)
        sheet = .block(Block(subjectId: subject, chapterId: chapter, startAt: start, endAt: start.addingTimeInterval(long)), new: true)
    }
}

/// The system's own Liquid Glass slider: tap a name, or slide the glass along to it. SwiftUI's makes all four equally wide, and then Chapters doesn't fit.
private struct PageSlider: UIViewRepresentable {
    @Binding var page: PlanScreen.Page

    func makeUIView(context: Context) -> UISegmentedControl {
        let c = UISegmentedControl(items: PlanScreen.Page.allCases.map(\.rawValue))
        c.apportionsSegmentWidthsByContent = true
        c.backgroundColor = .clear
        c.selectedSegmentTintColor = UIColor.white.withAlphaComponent(0.18)
        c.setTitleTextAttributes([.font: UIFont.systemFont(ofSize: 14, weight: .medium), .foregroundColor: UIColor(Color.haze)], for: .normal)
        c.setTitleTextAttributes([.font: UIFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: UIColor(Color.foam)], for: .selected)
        c.addTarget(context.coordinator, action: #selector(Coordinator.slid), for: .valueChanged)
        return c
    }

    func updateUIView(_ c: UISegmentedControl, context: Context) {
        context.coordinator.page = $page
        let i = PlanScreen.Page.allCases.firstIndex(of: page) ?? 0
        if c.selectedSegmentIndex != i { c.selectedSegmentIndex = i }
    }

    func sizeThatFits(_ size: ProposedViewSize, uiView c: UISegmentedControl, context: Context) -> CGSize? {
        CGSize(width: size.width ?? c.intrinsicContentSize.width, height: size.height ?? 44)
    }

    func makeCoordinator() -> Coordinator { Coordinator(page: $page) }

    @MainActor final class Coordinator: NSObject {
        var page: Binding<PlanScreen.Page>
        init(page: Binding<PlanScreen.Page>) { self.page = page }

        @objc func slid(_ c: UISegmentedControl) {
            let all = PlanScreen.Page.allCases
            guard all.indices.contains(c.selectedSegmentIndex) else { return }
            Feel.tick()
            page.wrappedValue = all[c.selectedSegmentIndex]
        }
    }
}
