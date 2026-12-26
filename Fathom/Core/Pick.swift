import Foundation

/// What a dive is for: a planned block, one chapter, a whole subject, or nothing in particular.
struct Pick: Equatable, Sendable {
    var block: UUID?
    var chapter: UUID?
    var subject: UUID?

    static let open = Pick()

    init(block: UUID? = nil, chapter: UUID? = nil, subject: UUID? = nil) { self.block = block; self.chapter = chapter; self.subject = subject }
    init(_ b: Block) { self.init(block: b.id, subject: b.subjectId) }
    /// One line of the to-do list.
    init(_ i: Todo.Item) { self.init(block: i.block.id, chapter: i.chapter, subject: i.block.subjectId) }
    /// Any chapter. If it's on the list, it's that line, so finishing it ticks it off.
    init(_ c: Chapter, on list: [Todo.Item]) {
        if let i = list.first(where: { !$0.done && $0.chapter == c.id }) { self.init(i) } else { self.init(chapter: c.id, subject: c.subjectId) }
    }
}
