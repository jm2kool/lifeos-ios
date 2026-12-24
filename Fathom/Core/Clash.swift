import Foundation

/// A meal that something on the day runs into. Claude sees the same ones in `fathom.clashes`.
struct Clash: Identifiable, Equatable, Sendable {
    struct Item: Identifiable, Equatable, Sendable {
        var id: UUID
        var title: String
        var span: Span
    }

    /// "2030-01-08"
    var day: String
    var meal: MealSpan
    var items: [Item]

    /// Stays the same until something moves, so nobody's told twice.
    var id: String {
        func t(_ s: Span) -> String { "\(Int(s.start.timeIntervalSince1970))-\(Int(s.end.timeIntervalSince1970))" }
        return ([day, meal.name, t(meal.span)] + items.map { "\($0.id.uuidString.prefix(8)) \(t($0.span))" }).joined(separator: "|")
    }

    var begins: Date { max(meal.span.start, items.map(\.span.start).min() ?? meal.span.start) }

    static func find(_ items: [Item], schedule: DaySchedule, now: Date, days: Int = 14) -> [Clash] {
        let today = schedule.calendar.startOfDay(for: now)
        return (0..<days).flatMap { i -> [Clash] in
            guard let day = schedule.calendar.date(byAdding: .day, value: i, to: today) else { return [] }
            return schedule.meals(on: day).compactMap { m in
                let hits = items.filter { $0.span.end > now && runsInto($0, m) }.sorted { $0.span.start < $1.span.start }
                return hits.isEmpty ? nil : Clash(day: schedule.key(day), meal: m, items: hits)
            }
        }
    }

    /// Five minutes or more, and not the meal itself copied in from the calendar.
    static func runsInto(_ x: Item, _ m: MealSpan) -> Bool {
        guard min(x.span.end, m.span.end).timeIntervalSince(max(x.span.start, m.span.start)) >= 300 else { return false }
        let title = x.title.lowercased()
        guard !title.contains(m.name.lowercased()) else { return false }
        return !title.split { !$0.isLetter }.contains { ["meal", "eat", "food"].contains($0) }
    }
}
