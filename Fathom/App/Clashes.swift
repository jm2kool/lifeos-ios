import Foundation

/// Meals that something runs into, and what you've asked Claude to do about them.
extension Store {
    /// Everything that could be in the way of a meal: planned blocks, and what's in the calendar.
    var inTheWay: [Clash.Item] {
        blocks.filter { $0.status == .planned }.map { Clash.Item(id: $0.id, title: title($0), span: $0.span) }
            + book.events.filter { $0.deletedAt == nil && !$0.allDay }.map { Clash.Item(id: $0.id, title: $0.title, span: $0.span) }
    }

    func clashes(on day: Date) -> [Clash] {
        let key = schedule.key(day)
        return clashes.filter { $0.day == key }
    }

    /// The ones nobody has dealt with: not waved off, and not with Claude already.
    var openClashes: [Clash] {
        clashes.filter { c in !settled.contains(c.id) && !waiting.contains { $0.day == c.day && $0.meal == c.meal.name } }
    }
    func openClashes(on day: Date) -> [Clash] {
        let key = schedule.key(day)
        return openClashes.filter { $0.day == key }
    }

    // MARK: Asking Claude

    private var asks: [Ask] { book.asks.filter { $0.deletedAt == nil } }
    var waiting: [Ask] { asks.filter { $0.status == .open } }
    var answered: [Ask] { asks.filter { $0.status != .open }.sorted { ($0.answeredAt ?? .distantPast) > ($1.answeredAt ?? .distantPast) } }
    /// Answers you haven't seen yet. When it was only told something, "Done" isn't news.
    var news: [Ask] { answered.filter { !($0.isTelling && $0.status == .done) && !settled.contains($0.id.uuidString) } }

    /// Returns the request's id, or nothing if there was nothing to ask.
    @discardableResult
    func ask(_ wish: Ask.Wish, about c: Clash?, note: String) -> UUID? {
        let note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let c else {
            guard !note.isEmpty else { return nil }
            let a = Ask(message: note)
            put(a)
            return a.id
        }
        let what = c.items.map { "\($0.title) (\(Words.span($0.span)))" }.joined(separator: " and ")
        let want = switch wish {
        case .moveMeal: "Please move \(c.meal.name.lowercased()), just for that day."
        case .moveStudy: "Please move the study and keep \(c.meal.name.lowercased()) where it is."
        case .decide, .planRevision: "Please sort it out however works best."
        }
        settle(c.id)
        let a = Ask(message: "\(c.meal.name) (\(Words.span(c.meal.span))) on \(c.day) clashes with \(what). \(want)\(note.isEmpty ? "" : " \(note)")",
                    wish: wish, day: c.day, meal: c.meal.name, itemIds: c.items.map(\.id))
        put(a)
        return a.id
    }

    // MARK: A plan for going over things again

    /// Rated chapters there's no plan for: not in a block, and not with Claude already.
    func toPlan(_ subject: UUID?, _ effort: Effort?) -> [Chapter] {
        let asked = Set(waiting.filter { $0.wish == .planRevision }.flatMap(\.itemIds))
        return Revision.toPlan(rated.filter { !asked.contains($0.id) && (subject == nil || $0.subjectId == subject) && (effort == nil || $0.felt == effort) },
                               blocks: blocks, tests: book.exams, now: now, calendar: .current)
    }

    @discardableResult
    func askForPlan(_ chapters: [Chapter], note: String) -> UUID? {
        guard !chapters.isEmpty else { return nil }
        let text = Revision.request(chapters, subject: { self.subject($0)?.name }, note: note.trimmingCharacters(in: .whitespacesAndNewlines), tests: book.exams, now: Date(), calendar: .current)
        let a = Ask(message: text, wish: .planRevision, itemIds: chapters.map(\.id))
        put(a)
        return a.id
    }
}

extension Clash {
    /// "Lunch and Geography test overlap"
    var headline: String { "\(meal.name) and \(items.first?.title ?? "study") overlap" }
    var detail: String {
        ([(meal.name, meal.span)] + items.map { ($0.title, $0.span) }).map { "\($0.0) \(Words.span($0.1))" }.joined(separator: "\n")
    }
}
