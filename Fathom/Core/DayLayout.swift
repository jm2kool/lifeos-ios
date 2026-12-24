import Foundation

/// How a day is laid out, so that nothing covers anything else.
enum DayLayout {
    struct Slot: Equatable, Sendable {
        var column = 0
        var of = 1
    }

    /// Things at the same time sit side by side; everything else gets the full width.
    static func columns<ID: Hashable>(_ things: [(id: ID, span: Span)]) -> [ID: Slot] {
        var out: [ID: Slot] = [:]
        var group: [ID] = [], ends: [Date] = [], until = Date.distantPast
        func close() {
            for id in group { out[id]?.of = ends.count }
            group = []
            ends = []
        }
        for t in things.sorted(by: { ($0.span.start, $1.span.end) < ($1.span.start, $0.span.end) }) {
            if t.span.start >= until { close() }
            let c = ends.firstIndex { $0 <= t.span.start } ?? ends.count
            if c == ends.count { ends.append(t.span.end) } else { ends[c] = t.span.end }
            out[t.id] = Slot(column: c)
            group.append(t.id)
            until = max(until, t.span.end)
        }
        close()
        return out
    }

    /// Points an hour, far enough in that the shortest thing on the day can be read.
    static func scale(_ lengths: [TimeInterval]) -> Double {
        guard let shortest = lengths.filter({ $0 > 0 }).min() else { return 66 }
        return min(170, max(66, 27 / (shortest / 3600)))
    }

    /// As far as a pinch goes.
    static let scales = 44.0...600.0

    /// Minutes between the lines at this scale.
    static func grid(_ scale: Double) -> Int { scale >= 420 ? 5 : scale >= 200 ? 15 : scale >= 110 ? 30 : 60 }

    /// Whole hours that hold everything on the day, and never less than the hours you're up.
    static func window(_ waking: Span, _ things: [Span], day: Span, calendar: Calendar) -> Span {
        let first = max(day.start, things.map(\.start).min().map { min($0, waking.start) } ?? waking.start)
        let last = min(day.end, things.map(\.end).max().map { max($0, waking.end) } ?? waking.end)
        let hours = (last.timeIntervalSince(calendar.dateInterval(of: .hour, for: first)?.start ?? first) / 3600).rounded(.up)
        let start = calendar.dateInterval(of: .hour, for: first)?.start ?? first
        return Span(start: start, end: start.addingTimeInterval(hours * 3600))
    }
}
