import Observation
import SwiftUI

/// Everything the screens read and every change they make. The rows are in `book`; the sea is worked out from them.
@MainActor @Observable
final class Store {
    private(set) var book = Book()
    private(set) var sea = Sea()
    /// Which sea is each subject's.
    private(set) var realms: [UUID: Realm] = [:]
    private(set) var now = Date()
    private(set) var focus = Now.open
    /// A stray you picked to do next, instead of what the plan says.
    var chosen: UUID? { didSet { if chosen != nil { again = nil } } }
    /// Or a chapter you picked to go over again.
    var again: UUID? { didSet { if again != nil { chosen = nil } } }
    /// Rated chapters it's time to go back over, and that the plan hasn't got.
    private(set) var due: [Chapter] = []
    /// Chapters done today. Two of them earn another move at first, see `Delay`.
    private(set) var finished = 0
    var toast: Toast?
    private(set) var clashes: [Clash] = []
    /// Clashes and answers you've already dealt with, by id.
    private(set) var settled: Set<String> = []

    struct Toast: Identifiable {
        let id = UUID()
        var text: String
        var undo: (() -> Void)?
    }

    @ObservationIgnored var changed: (() -> Void)?
    /// Something came in from the server.
    @ObservationIgnored var arrived: (() -> Void)?
    @ObservationIgnored private var saving: Task<Void, Never>?
    @ObservationIgnored private let file: URL?

    init(file: URL? = Store.defaultFile) {
        self.file = file
        if file != nil { settled = Set(UserDefaults.standard.stringArray(forKey: "settled") ?? []) }
        if let file, let data = try? Data(contentsOf: file), let saved = try? Book(data: data) { book = saved }
        refresh()
    }

    nonisolated static var defaultFile: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("book.json")
    }

    // MARK: Reading

    var settings: Settings { book.settings }
    var schedule: DaySchedule { DaySchedule(settings: settings) }
    /// How long a dive would be if it started now. 0 is no limit.
    var diveMinutes: Int { schedule.diveMinutes(startingAt: now, wanting: goingOver) }
    /// Going over something again takes as long as it needs, whatever the dial says.
    var goingOver: Int? { target.map(revision) ?? chapter(again)?.minutes }
    func revision(_ b: Block) -> Int? { chapter(b.chapterId)?.doneAt == nil ? nil : max(5, Int(b.duration / 60)) }
    var subjects: [Subject] { book.subjects.filter { $0.deletedAt == nil }.sorted { ($0.sort, $0.name) < ($1.sort, $1.name) } }
    var exams: [Exam] { book.exams.filter { $0.deletedAt == nil }.sorted { $0.heldAt < $1.heldAt } }
    var blocks: [Block] { book.blocks.filter { $0.deletedAt == nil } }

    func subject(_ id: UUID?) -> Subject? { id.flatMap { i in book.subjects.first { $0.id == i } } }
    func chapter(_ id: UUID?) -> Chapter? { id.flatMap { i in book.chapters.first { $0.id == i } } }
    func chapters(of subject: UUID?) -> [Chapter] {
        book.chapters.filter { $0.deletedAt == nil && $0.subjectId == subject }.sorted { ($0.sort, $0.number ?? 0) < ($1.sort, $1.number ?? 0) }
    }
    /// The ones you've said how hard they are, so they come back round.
    var rated: [Chapter] {
        let live = Set(subjects.map(\.id))
        return book.chapters.filter { $0.deletedAt == nil && $0.doneAt != nil && live.contains($0.subjectId) }
    }
    func block(_ id: UUID?) -> Block? { id.flatMap { i in book.blocks.first { $0.id == i && $0.deletedAt == nil } } }
    func blocks(on day: Date) -> [Block] {
        blocks.filter { $0.status != .letGo && Calendar.current.isDate($0.startAt, inSameDayAs: day) }.sorted { $0.startAt < $1.startAt }
    }
    func events(on day: Date) -> [CalendarEvent] {
        let from = Calendar.current.startOfDay(for: day), to = from.addingTimeInterval(86_400)
        return book.events.filter { $0.deletedAt == nil && $0.startAt < to && $0.endAt > from }.sorted { $0.startAt < $1.startAt }
    }
    /// What's taken on a day, apart from meals (the schedule knows those).
    func busy(except id: UUID? = nil) -> [Span] {
        blocks.filter { $0.status == .planned && $0.id != id && $0.endAt > now }.map(\.span)
            + book.events.filter { $0.deletedAt == nil && !$0.allDay }.map(\.span)
    }

    func title(_ b: Block) -> String {
        if !b.title.isEmpty { return b.title }
        return names(b) ?? subject(b.subjectId)?.name ?? "Study"
    }
    /// Exactly which chapters a block is for.
    func chapters(in b: Block) -> [Chapter] { b.chapters.compactMap { chapter($0) }.filter { $0.deletedAt == nil } }
    /// "Force, Machines"
    func names(_ b: Block) -> String? { chapters(in: b).map(\.name).joined(separator: ", ").nonEmpty }
    /// The same, when the title doesn't say it already.
    func covers(_ b: Block) -> String? { names(b).flatMap { $0 == title(b) ? nil : $0 } }
    func colorHex(_ subject: UUID?) -> String { self.subject(subject)?.color ?? "#7FD6FF" }
    func color(_ subject: UUID?) -> Color { Color(hex: colorHex(subject)) }

    /// The block the big button is for: the stray you picked, or whatever the plan says.
    var target: Block? { block(chosen) ?? (again == nil ? focus.block : nil) }

    // MARK: Changing

    func put<T: SyncRow>(_ row: T) {
        book.put(row)
        refresh()
        save()
        changed?()
    }

    func delete<T: SyncRow>(_ row: T) {
        var r = row
        r.deletedAt = Date()
        put(r)
    }

    func update(_ change: (inout Settings) -> Void) {
        var s = settings
        change(&s)
        put(s)
    }

    /// Chapters that were just gone over, as hard as you last said. Ones you haven't rated wait until you do, and once a day
    /// is enough to count.
    func goneOver(_ chapters: [Chapter], at now: Date) {
        for c in chapters where c.felt != nil && c.daysSince(at: now, .current) > 0 { put(c.goneOver(c.felt ?? .medium, at: now)) }
    }

    /// Moves a block and says what that did. Whatever it would overlap moves along. Undo puts it all back as if it never happened.
    /// With the same start, when only its length changed, it just makes room.
    func move(_ block: Block, to start: Date) {
        var b = block
        let at = Date(), moved = abs(start.timeIntervalSince(block.startAt)) >= 60, price = moved ? b.move(to: start, finished: finished, now: at) : .nothing
        let along = Reorder.room(for: b, among: blocks, events: book.events.filter { $0.deletedAt == nil && !$0.allDay }.map(\.span), schedule: schedule, now: at)
        guard moved || !along.isEmpty else { return }
        put(b)
        // Being pushed along is being put off, the same as on Today.
        let pushed = along.map { m in
            var o = m.block
            let p = o.move(to: m.to, finished: finished, now: at)
            put(o)
            return (o, p)
        }
        let stage = Strays.stage(of: b, at: at), left = Delay.left(b, finished: finished, now: at)
        let grew = "\(Strays.name(for: b.id)) \(["", "grabbed on", "grew fins", "got a hat"][stage])."
        let text = switch price {
        case .nothing: "Moved to \(Words.time(start))."
        case .nudge: "Nudged to \(Words.time(start)). \(left.nudges == 0 ? "That was the last free one." : "\(left.nudges) more free.")"
        case .move: "\(grew) \(left.moves == 0 ? "That was its last move: the next one costs \(left.hit) m." : "\(left.moves) more move\(left.moves == 1 ? "" : "s") before it costs you.")"
        case .over: "\(grew) That's past the limit, so \(Voice.slow(owed(b) ?? 0)).\(at < Delay.hardens ? " From 20 January it's \(Delay.full.hit) m a time." : "")"
        }
        toast = Toast(text: ((moved ? [text] : []) + [Self.along(pushed.map { (title($0.0), $0.0.startAt, $0.1) })]).filter { !$0.isEmpty }.joined(separator: " ")) { [weak self] in
            self?.put(block)
            along.forEach { self?.put($0.block) }
        }
    }

    /// What had to move to make room, and what that cost.
    private static func along(_ pushed: [(name: String, start: Date, price: Delay.Price)]) -> String {
        guard let first = pushed.first else { return "" }
        var out = [pushed.count == 1 ? "\(first.name) moved to \(Words.time(first.start)) to fit." : "\(pushed.count) more moved to fit."]
        let put = pushed.filter { $0.price == .move }.map(\.name)
        if !put.isEmpty { out.append("Used a move: \(put.joined(separator: ", ")).") }
        for p in pushed { if case .over(let m) = p.price { out.append("\(p.name) is past the limit, −\(m) m.") } }
        return out.joined(separator: " ")
    }

    /// What a block has left, once the rule has begun. Nothing for one that's done.
    func left(_ b: Block) -> Delay.Left? { b.status == .planned && now >= Delay.begins ? Delay.left(b, finished: finished, now: now) : nil }
    func price(_ b: Block, to start: Date) -> Delay.Price { Delay.price(b, to: start, finished: finished, now: now) }
    /// Metres a block has to make up, if any.
    func owed(_ b: Block?) -> Int? { b.map { Delay.owed($0, book.sessions) }.flatMap { $0 > 0 ? $0 : nil } }
    /// A line on what's left and what the next move costs.
    func allowance(_ b: Block) -> String? {
        guard b.status == .planned else { return nil }
        let day = Words.day(Delay.begins, now: now)
        return left(b).map(Voice.left) ?? "Moves are free until \(day == "Today" ? "" : day + ", ")\(Words.time(Delay.begins))"
    }

    func absorb(_ change: (inout Book) -> Void) {
        change(&book)
        refresh()
        save()
        arrived?()
    }

    /// That one's dealt with. A clash comes back only if something moves.
    func settle(_ id: String) {
        settled.insert(id)
        let live = Set(clashes.map(\.id) + book.asks.map(\.id.uuidString))
        settled.formIntersection(live)
        if file != nil { UserDefaults.standard.set(Array(settled), forKey: "settled") }
    }

    func wipe() {
        book = Book()
        refresh()
        save()
    }

    // MARK: Keeping up

    func refresh(at date: Date = Date()) {
        now = date
        let own = Dictionary(uniqueKeysWithValues: subjects.enumerated().map { ($1.id, Realm.of($1.name, place: $0)) })
        if own != realms { realms = own }
        sea = Sea.build(blocks: book.blocks, sessions: book.sessions, now: date, calendar: .current, realms: own, look: Look(saved: settings.look))
        finished = Delay.finished(blocks: book.blocks, sessions: book.sessions, now: date, calendar: .current)
        focus = Now.find(blocks: book.blocks, strays: sea.strays, schedule: schedule, now: date)
        let found = Clash.find(inTheWay, schedule: schedule, now: date)
        if found != clashes { clashes = found }
        if let c = chosen, block(c)?.status != .planned { chosen = nil }
        let up = Revision.due(rated, blocks: book.blocks, tests: book.exams, now: date, calendar: .current)
        if up != due { due = up }
        if let a = again, chapter(a)?.due(.current) == nil { again = nil }
    }

    private func save() {
        guard let file else { return }
        saving?.cancel()
        let copy = book
        saving = Task.detached(priority: .utility) {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            try? copy.data().write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    /// Straight away, for when the app is about to be put to sleep.
    func saveNow() {
        saving?.cancel()
        guard let file else { return }
        try? book.data().write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
