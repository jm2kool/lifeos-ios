import Foundation

/// Break time put aside, as air in the tank. A dive that saves its break puts some in, and a break taken later lets some
/// out, one row for each.
struct Breath: SyncRow {
    static let table = "air"
    static var shelf: WritableKeyPath<Book, [Self]> { \.air }
    /// The dive that saved it, or the break that used it. The same id again changes that row, so nothing counts twice.
    var id = UUID()
    /// Minutes in. Below zero is minutes out.
    var minutes = 0
    var at: Date
    var deletedAt: Date?
}

enum Air {
    /// What's in the tank, in minutes.
    static func left(_ rows: [Breath]) -> Int { max(0, rows.reduce(0) { $0 + ($1.deletedAt == nil ? $1.minutes : 0) }) }

    /// How much you can come up for: a few usual lengths, then all of it.
    static func sizes(_ left: Int) -> [Int] { left > 0 ? [5, 10, 15, 30].filter { $0 < left } + [left] : [] }

    /// The one it suggests: ten minutes, or everything if there's less.
    static func suggested(_ left: Int) -> Int { min(10, max(0, left)) }
}
