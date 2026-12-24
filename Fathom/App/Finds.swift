import Foundation

/// What you've written to yourself and what you've found.
extension Store {
    var finds: [Find] { book.finds.filter { $0.deletedAt == nil } }

    /// Thoughts parked mid-dive that nobody has dealt with, the oldest first.
    var thoughts: [Note] { book.notes.filter { $0.deletedAt == nil && $0.kind == .thought && $0.seenAt == nil }.sorted { $0.at < $1.at } }

    /// The newest bottle for a subject that hasn't floated up yet.
    func bottle(for subject: UUID?) -> Note? {
        guard let subject else { return nil }
        return book.notes.filter { $0.deletedAt == nil && $0.kind == .bottle && $0.seenAt == nil && $0.subjectId == subject }.max { $0.at < $1.at }
    }

    /// Puts something in the sub for good. Finding it twice changes nothing.
    @discardableResult
    func found(_ kind: Find.Kind, _ key: String, test: UUID? = nil) -> Find {
        if let f = finds.first(where: { $0.kind == kind && $0.testId == test && (kind != .treasure || $0.key == key) }) { return f }
        let f = Find(kind: kind, key: key, testId: test)
        put(f)
        return f
    }

    func seen(_ n: Note) {
        var n = n
        n.seenAt = Date()
        put(n)
    }
}
