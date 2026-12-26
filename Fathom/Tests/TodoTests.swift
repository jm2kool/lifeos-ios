import XCTest
@testable import FathomCore

/// One line per chapter, ticking one at a time, and what's pulled out to be planned again.
final class TodoTests: XCTestCase {
    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }
    private func at(_ h: Int, _ m: Int = 0, day: Int = 0) -> Date { cal.date(from: DateComponents(year: 2030, month: 1, day: 7 + day, hour: h, minute: m))! }
    private let a = UUID(), b = UUID(), c = UUID()
    private func block(_ ids: [UUID], _ h: Int, day: Int = 0, minutes: Double = 45, status: Block.Status = .planned) -> Block {
        var x = Block(title: "Several", startAt: at(h, day: day), endAt: at(h, day: day).addingTimeInterval(minutes * 60), status: status)
        x.chapters = ids
        return x
    }

    func testOneLinePerChapter() {
        let x = Todo.items([block([a, b, c], 10), block([], 12)])
        XCTAssertEqual(x.map(\.chapter), [a, b, c, nil])
        XCTAssertEqual(x.map(\.span.start), [at(10), at(10, 15), at(10, 30), at(12)])
        XCTAssertEqual(x[2].span.end, at(10, 45))
        XCTAssertEqual(Set(x.map(\.id)).count, 4)
        XCTAssertEqual(Todo.items([block([a, b], 10)]) { $0 != self.a }.map(\.span), [Span(start: at(10), end: at(10, 45))], "a deleted one takes no time")
    }

    func testTickingOneLeavesTheOthers() throws {
        var old = block([a, b, c], 10)
        old.pushCount = 2
        let (done, rest) = try XCTUnwrap(Todo.finish(b, in: old, at: at(10, 9)))
        XCTAssertEqual(done.chapters, [b]); XCTAssertEqual(done.status, .done); XCTAssertEqual(done.span, Span(start: at(10), end: at(10, 15)))
        XCTAssertEqual(rest.id, old.id); XCTAssertEqual(rest.chapters, [a, c]); XCTAssertEqual(rest.chapterId, a); XCTAssertEqual(rest.status, .planned)
        XCTAssertEqual(rest.span, Span(start: at(10, 15), end: at(10, 45))); XCTAssertEqual(rest.pushCount, 2); XCTAssertEqual(rest.title, "")
        XCTAssertNil(Todo.finish(a, in: block([a], 10), at: at(10)), "the only one is just the block")
    }

    func testUntickingOneLeavesTheOthersDone() throws {
        var old = block([a, b, c], 10, status: .done)
        old.doneAt = at(11)
        let (open, rest) = try XCTUnwrap(Todo.reopen(Todo.items([old])[1], in: old, at: at(12)))
        XCTAssertEqual(open.chapters, [b]); XCTAssertEqual(open.status, .planned); XCTAssertNil(open.doneAt); XCTAssertEqual(open.span, Span(start: at(10, 15), end: at(10, 30)))
        XCTAssertEqual(rest.id, old.id); XCTAssertEqual(rest.chapters, [a, c]); XCTAssertEqual(rest.status, .done); XCTAssertEqual(rest.doneAt, at(11))
        let one = block([a], 10, status: .done)
        XCTAssertNil(Todo.reopen(Todo.items([one])[0], in: one, at: at(12)))
    }

    func testTheRestIsABreak() {
        let s = Span(start: at(10), end: at(10, 45))
        XCTAssertEqual(Todo.free(s, at: at(10, 20)), at(10, 45))
        XCTAssertNil(Todo.free(s, at: at(10, 42)), "too short to mention")
        XCTAssertNil(Todo.free(s, at: at(9, 50))); XCTAssertNil(Todo.free(s, at: at(11)))
    }

    func testWhatWasNotDoneIsPulledOut() {
        func left(_ blocks: [Block], _ now: Date? = nil) -> [UUID?] { Todo.leftovers(blocks, now: now ?? at(9), calendar: cal).map(\.chapter) }
        let old = block([a, b], 10, day: -1)
        XCTAssertEqual(left([old]), [a, b])
        XCTAssertEqual(left([old], at(23, day: -1)), [], "it has until the end of its day")
        XCTAssertEqual(left([old, block([a], 15)]), [b], "one with a new time")
        XCTAssertEqual(left([old, block([b], 8, status: .done)]), [a], "one done since")
        XCTAssertEqual(left([old, block([b], 8, day: -3, status: .done)]), [a, b], "done before doesn't count")
        XCTAssertEqual(left([old, block([a], 10, day: -2)]), [a, b], "missed twice, listed once")
        XCTAssertEqual(left([block([a], 10, day: -15)]), [])
        XCTAssertEqual(left([block([a], 10, day: -1, status: .letGo)]), [])
        XCTAssertEqual(left([block([], 10, day: -1)]), [nil])
    }
}
