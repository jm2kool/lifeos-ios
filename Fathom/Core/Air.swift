import Foundation

/// Break time put aside, as air in the tank. A dive that saves its break puts some in, and a break taken later lets some
/// out, one row for each. Staying away after a break lets some out as well.
struct Breath: SyncRow {
    static let table = "air"
    static var shelf: WritableKeyPath<Book, [Self]> { \.air }
    /// `late` is what leaked after a break, `excused` a break that ran over for a good reason, and `back` the minute for coming back
    /// on time. Breaks themselves have none.
    enum Kind: String, Codable, Sendable { case late, excused, back }
    enum Reason: String, Codable, Sendable, CaseIterable { case family, food, unwell, other }

    /// The dive that saved it, or the break that used it. The same id again changes that row, so nothing counts twice.
    var id = UUID()
    /// Minutes in. Below zero is minutes out.
    var minutes = 0
    var at: Date
    var kind: Kind?
    var reason: Reason?
    var deletedAt: Date?
}

enum Air {
    /// As far below empty as staying away can take the tank. One or two good dives clear it.
    static let floor = -15
    /// How long after a break before air leaks. From then on it's a minute for a minute.
    static let grace: TimeInterval = 2 * 60
    /// How long after a break is saved before it asks whether you're still there, and air leaks. Saying so gets you this long again, once.
    static let checkIn: TimeInterval = 5 * 60
    /// While you owe air, dives sink this much slower, in per cent.
    static let heavier = 25
    /// For coming back on time and staying down five minutes.
    static let backMinutes = 1, backMetres = 20
    /// Good reasons a day.
    static let excuses = 2
    /// With this long until the next thing in the plan, the time between is a break you'd planned.
    static let gap: TimeInterval = 30 * 60

    /// What's in the tank, in minutes. Below zero is owed. A break never takes it below empty, only staying away does.
    static func balance(_ rows: [Breath]) -> Int {
        live(rows).reduce(0) { had, b in
            if b.minutes >= 0 { return had + b.minutes }
            return max(min(had, b.kind == .late ? floor : 0), had + b.minutes)
        }
    }
    static func left(_ rows: [Breath]) -> Int { max(0, balance(rows)) }

    /// Breaks in a row you came back from on time. A good reason doesn't end it.
    static func streak(_ rows: [Breath]) -> Int { live(rows).reversed().prefix { $0.kind != .late }.filter { $0.kind == .back }.count }

    static func excusesLeft(_ rows: [Breath], now: Date, calendar: Calendar) -> Int {
        max(0, excuses - live(rows).filter { $0.kind == .excused && calendar.isDate($0.at, inSameDayAs: now) }.count)
    }

    private static func live(_ rows: [Breath]) -> [Breath] { rows.filter { $0.deletedAt == nil }.sorted { ($0.at, -$0.minutes) < ($1.at, -$1.minutes) } }

    /// How much slower a dive that began owing air is, in metres. Only the time itself, never a bonus.
    static func drag(seconds: Int) -> Int { Int((Double(Rules.metres(seconds: seconds)) * Double(heavier) / 100).rounded()) }

    /// Usual lengths to jump to, then all of it. Any other number of minutes is fine too.
    static func sizes(_ left: Int) -> [Int] { left > 0 ? [5, 10, 15, 30].filter { $0 < left } + [left] : [] }

    /// The one it suggests: ten minutes, or everything if there's less.
    static func suggested(_ left: Int) -> Int { min(10, max(0, left)) }

    /// When a break that starts now is over: on the minute nearest, so it's 2:55 and not 2:55 and a bit.
    static func ends(_ minutes: Int, from now: Date) -> Date {
        Date(timeIntervalSinceReferenceDate: ((now.timeIntervalSinceReferenceDate + Double(minutes * 60)) / 60).rounded() * 60)
    }
}

extension UUID {
    /// Another id that always goes with this one.
    func beside(_ n: UInt8) -> UUID {
        var u = uuid
        u.15 ^= n
        return UUID(uuid: u)
    }
}
