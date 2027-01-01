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
    /// The room the system keeps free at the bottom of the bar's page by itself.
    @State private var own: CGFloat = 0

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

    /// The page names, a "..." for what's used less, and the plus, which never moves. The system's own bar from iOS 27.
    @ViewBuilder private var framed: some View {
        #if compiler(>=6.4)
        if #available(iOS 27, *), !FX.contains("nav") {
            GeometryReader { g in
                NavigationStack {
                    content
                        // A navigation stack doesn't hear about the dock, so what it takes is left free here.
                        .safeAreaPadding(.bottom, max(0, g.safeAreaInsets.bottom - own))
                        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { own = $0 }
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) { pages(size: 15) }.visibilityPriority(.high)
                            ToolbarOverflowMenu { more }
                            ToolbarItem(placement: .topBarPinnedTrailing) {
                                Button(addName, systemImage: "plus", action: add).tint(.lamp).accessibilityIdentifier("add")
                            }
                        }
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
                        // The sea is behind it.
                        .containerBackground(.clear, for: .navigation)
                }
            }
        } else {
            plain
        }
        #else
        plain
        #endif
    }

    /// The same on iOS 26.
    private var plain: some View {
        VStack(spacing: 0) {
            HStack {
                pages(size: 14).glassEffect(.regular, in: Capsule())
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

    /// Four don't fit a segmented control next to the two buttons, so each is only as wide as its word.
    private func pages(size: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(Page.allCases) { p in
                Button { Feel.tick(); page = p } label: {
                    Text(p.rawValue).font(.system(size: size, weight: page == p ? .semibold : .medium)).foregroundStyle(page == p ? Color.foam : .haze).fixedSize()
                        .padding(.horizontal, 7).frame(maxWidth: .infinity, minHeight: 44)
                        .background { if page == p { Capsule().fill(Color.white.opacity(0.16)).padding(4) } }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityAddTraits(page == p ? .isSelected : [])
            }
        }
    }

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
