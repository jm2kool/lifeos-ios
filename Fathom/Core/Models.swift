import Foundation

/// One synced table row. The same shape lives in Postgres (`fathom.<table>`) with snake_case columns.
protocol SyncRow: Codable, Identifiable, Equatable, Sendable where ID == UUID {
    static var table: String { get }
    /// Where these rows live in the book.
    static var shelf: WritableKeyPath<Book, [Self]> { get }
    var id: UUID { get }
    var deletedAt: Date? { get set }
}

struct Subject: SyncRow {
    static let table = "subjects"
    static var shelf: WritableKeyPath<Book, [Self]> { \.subjects }
    var id = UUID()
    var name = ""
    var color = "#7FD6FF"
    var sort = 0
    var deletedAt: Date?
}

struct Chapter: SyncRow {
    static let table = "chapters"
    static var shelf: WritableKeyPath<Book, [Self]> { \.chapters }
    var id = UUID()
    var subjectId: UUID
    var number: Int?
    var title = ""
    var sort = 0
    /// When you first said how hard it is, which is what starts it coming back round. A chapter is never finished.
    var doneAt: Date?
    /// How hard it is, and when you last went over it. See `Revision`.
    var effort: Effort?
    var revisedAt: Date?
    /// Days from then until it's time to go over it again, and how long to give it.
    var gapDays: Int?
    var reviseMinutes: Int?
    /// When you last said not today.
    var skippedAt: Date?
    var deletedAt: Date?
}

/// A test or exam. In the sea it is a wreck, lying at the depth you'd reach by keeping to the plan.
struct Exam: SyncRow {
    static let table = "tests"
    static var shelf: WritableKeyPath<Book, [Self]> { \.exams }
    var id = UUID()
    var subjectId: UUID?
    var title = ""
    var heldAt: Date
    var chapterIds: [UUID] = []
    var note: String?
    /// How long the paper is, for doing past ones.
    var minutes: Int?
    var score: Double?
    var outOf: Double?
    /// When you said it was over.
    var doneAt: Date?
    /// When you said how it went.
    var debriefedAt: Date?
    /// What's in the bag already, the night before. See `Settings.pack`.
    var packed: [String]?
    var deletedAt: Date?

    func isOver(at now: Date) -> Bool { doneAt != nil || heldAt <= now }
    var ended: Date { min(doneAt ?? heldAt, heldAt) }
    /// Handed in, not just begun. Three hours if nobody has said how long it is.
    func isFinished(at now: Date) -> Bool { doneAt != nil || heldAt.addingTimeInterval(Double(minutes ?? 180) * 60) <= now }
}

struct Block: SyncRow {
    static let table = "blocks"
    static var shelf: WritableKeyPath<Book, [Self]> { \.blocks }
    enum Status: String, Codable, Sendable { case planned, done, letGo = "let_go" }

    var id = UUID()
    var subjectId: UUID?
    /// The first of `chapters`, for anything that only knows about one.
    var chapterId: UUID?
    /// Missing in blocks saved before there could be several.
    var chapterIds: [UUID]?
    var testId: UUID?
    var title = ""
    var note: String?
    var startAt: Date
    var endAt: Date
    var status: Status = .planned
    /// How many times this block has been put off. It never goes down.
    var pushCount = 0
    /// When it was last put off.
    var pushedAt: Date?
    /// Used up of what `Delay` allows, and the metres its moves past the limit cost. Missing in blocks saved before there was a limit.
    var nudges: Int?
    var moves: Int?
    var fineM: Int?
    var doneAt: Date?
    var createdAt = Date()
    var deletedAt: Date?

    var duration: TimeInterval { endAt.timeIntervalSince(startAt) }

    /// Exactly which chapters it's for, in order.
    var chapters: [UUID] {
        get { chapterIds ?? [chapterId].compactMap { $0 } }
        set { chapterIds = newValue; chapterId = newValue.first }
    }
}

/// A focus session: one dive.
struct Session: SyncRow {
    static let table = "sessions"
    static var shelf: WritableKeyPath<Book, [Self]> { \.sessions }
    enum Outcome: String, Codable, Sendable { case done, more }

    var id = UUID()
    var blockId: UUID?
    var subjectId: UUID?
    var chapterId: UUID?
    /// The test this was a past paper for, and how it went once it's marked.
    var testId: UUID?
    var score: Double?
    var outOf: Double?
    var title = ""
    var startedAt: Date
    var endedAt: Date
    var focusedSeconds = 0
    /// 0 for a free dive.
    var plannedMinutes = 45
    var driftCount = 0
    var driftSeconds = 0
    /// Metres on top of the time itself: starting on the bell, or finally doing a block you'd put off.
    var bonusM = 0
    /// What the gear you had on did. Its metres are in `bonusM` already. Nil for dives from before gear did anything.
    var gear: Gear.Haul?
    /// Metres taken off for moving the block past the limit. They're out of `bonusM` already.
    var fineM: Int?
    /// How long the whole dive was, on the last chapter of one that went through several. 0 on the ones before it. Nil for any other dive.
    var diveSeconds: Int?
    /// How many times the block had been put off when the dive began.
    var strayPushes = 0
    var outcome: Outcome?
    /// The animal that turned up, so the widget and the assistant can mention it.
    var met: String?
    var deletedAt: Date?

    var metres: Int { Rules.metres(seconds: focusedSeconds) + bonusM }
    var minutes: Int { focusedSeconds / 60 }
    /// For what a dive brings: several chapters in a row are one dive, and it's the last one that lands.
    var wholeSeconds: Int { diveSeconds ?? focusedSeconds }
    /// Finished on the way, with the dive going on after it.
    var wentOn: Bool { diveSeconds == 0 }
}

/// Busy time copied in from Google Calendar by the assistant.
struct CalendarEvent: SyncRow {
    static let table = "calendar_events"
    static var shelf: WritableKeyPath<Book, [Self]> { \.events }
    var id = UUID()
    var title = ""
    var startAt: Date
    var endAt: Date
    var allDay = false
    var deletedAt: Date?

    var span: Span { Span(start: startAt, end: endAt) }
}

/// Something you asked Claude for in the app. Claude looks in every so often, does it, and writes back.
struct Ask: SyncRow {
    static let table = "requests"
    static var shelf: WritableKeyPath<Book, [Self]> { \.asks }
    enum Wish: String, Codable, Sendable, CaseIterable { case moveMeal = "move_meal", moveStudy = "move_study", decide, planRevision = "plan_revision" }
    enum Status: String, Codable, Sendable { case open, done, declined }

    var id = UUID()
    var message = ""
    var wish = Wish.decide
    var day: String?
    var meal: String?
    /// The blocks or events it's about, or the chapters for a revision plan.
    var itemIds: [UUID] = []
    var status = Status.open
    var reply: String?
    var answeredAt: Date?
    var deletedAt: Date?
}

/// A line you wrote to yourself. A thought is parked mid-dive and waits for the landing. A bottle is written on landing and
/// floats up the next time you dive on that subject.
struct Note: SyncRow {
    static let table = "notes"
    static var shelf: WritableKeyPath<Book, [Self]> { \.notes }
    enum Kind: String, Codable, Sendable { case thought, bottle }

    var id = UUID()
    var kind = Kind.thought
    var text = ""
    var subjectId: UUID?
    /// The dive it was written on.
    var sessionId: UUID?
    var at = Date()
    /// Dealt with, or read.
    var seenAt: Date?
    var deletedAt: Date?
}

/// Something found: a treasure in the sub, a keepsake from a test's wreck, or the party after the last test.
struct Find: SyncRow {
    static let table = "finds"
    static var shelf: WritableKeyPath<Book, [Self]> { \.finds }
    enum Kind: String, Codable, Sendable { case treasure, keepsake, party }

    var id = UUID()
    var kind = Kind.treasure
    /// Which `Thing`. For a party, just "party".
    var key = ""
    /// The test whose wreck it came from, or that the party was for.
    var testId: UUID?
    var at = Date()
    var deletedAt: Date?
}

struct Meal: Codable, Equatable, Sendable {
    var name: String
    var start: String   // "13:00", local time
    var end: String
}

struct Settings: SyncRow {
    static let table = "settings"
    static var shelf: WritableKeyPath<Book, [Self]> { \.settingsRows }
    var id = UUID()
    var timezone = TimeZone.current.identifier
    /// How long a new block is, and a dive until you choose a length.
    var focusMinutes = 45
    /// Not used by the app any more: breaks are earned, see `Rules.breaks`.
    var breakMinutes = 10
    /// The length you last chose. 0 is no limit.
    var diveMinutes: Int?
    var meals: [Meal] = Settings.standardMeals
    /// Days whose meals are different, by date: "2030-01-08".
    var mealDays: [String: [Meal]]?
    var dayStart = "07:00"
    var dayEnd = "23:00"
    /// What to pack for a test. Nil until you change the usual list.
    var pack: [String]?
    /// What's on: costume, hull and aura, by slot. See `Look`.
    var look: [String: String]?
    /// The dive going on right now, for the widget.
    var dive: LiveDive?
    var deletedAt: Date?

    var dialled: Int { diveMinutes ?? focusMinutes }

    static let standardMeals = [
        Meal(name: "Breakfast", start: "08:00", end: "09:00"),
        Meal(name: "Lunch", start: "13:00", end: "14:00"),
        Meal(name: "Dinner", start: "20:00", end: "21:00"),
    ]
}

/// What the widget needs to know about a dive in progress.
struct LiveDive: Codable, Equatable, Sendable {
    var title: String
    var subjectId: UUID?
    var state: String
    var startedAt: Date
    /// When it ends if nothing stops it. Missing while the clock is stopped, and on a free dive.
    var endsAt: Date?
    /// A free dive's clock counts up from here.
    var since: Date?
    var plannedMinutes: Int
}
