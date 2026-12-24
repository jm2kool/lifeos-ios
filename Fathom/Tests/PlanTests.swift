import XCTest
@testable import FathomCore

/// Tests in the way of revision, light days, and when dives go best.
final class PlanTests: XCTestCase {
    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }
    private func at(_ h: Int, _ m: Int = 0, day: Int = 0) -> Date { cal.date(from: DateComponents(year: 2030, month: 1, day: 7 + day, hour: h, minute: m))! }
    private let subject = UUID()
    private func chapter(_ e: Effort, day: Int = 0) -> Chapter { Chapter(subjectId: subject, title: "Force").goneOver(e, at: at(10, day: day)) }
    private func test(_ c: [Chapter], day: Int) -> Exam { Exam(subjectId: subject, title: "Test", heldAt: at(9, day: day), chapterIds: c.map(\.id)) }

    // MARK: Revision and tests

    func testATestChangesWhenThingsComeBack() {
        let easy = chapter(.easy), medium = chapter(.medium), hard = chapter(.hard).rated(.hard, at: at(10))
        func due(_ c: Chapter, _ t: [Exam], now: Int = 0) -> Date? { c.due(cal, tests: t, at: at(12, day: now)) }
        XCTAssertEqual(due(medium, []), at(0, day: 4), "no test, no difference")
        XCTAssertEqual(due(medium, [test([easy], day: 2)]), at(0, day: 4), "somebody else's test")
        XCTAssertEqual(due(medium, [test([medium], day: 5)]), at(0, day: 4), "in time for it")
        XCTAssertNil(due(medium, [test([medium], day: 4)]), "not on the day itself")
        XCTAssertNil(due(easy, [test([easy], day: 5)]), "and not after it")
        XCTAssertEqual(due(easy, [test([easy], day: 5), test([easy], day: 20)]), at(0, day: 7), "unless there's another one")
        XCTAssertEqual(due(hard, [test([hard], day: 9)]), at(0, day: 2), "its own time comes first")
    }

    func testHardOnesComeBackJustBefore() {
        var hard = chapter(.hard)
        hard.gapDays = 12
        let t = test([hard], day: 10)
        func due(_ c: Chapter) -> Date? { c.due(cal, tests: [t], at: at(12, day: 7)) }
        XCTAssertEqual(due(hard), at(0, day: 7), "three days before")
        XCTAssertNil(due({ var c = hard.goneOver(.hard, at: at(10, day: 8)); c.gapDays = 2; return c }()), "once is enough by then")
        XCTAssertEqual(due(hard.notToday(at: at(12, day: 7), cal)), at(0, day: 8), "not today means tomorrow")
        XCTAssertNil(due(hard.notToday(at: at(12, day: 9), cal)), "and the day before, it means no")
        var easy = hard
        easy.effort = .easy
        XCTAssertNil(due(easy))
    }

    func testAfterTheTest() {
        let c = chapter(.medium), t = test([c], day: 2)
        XCTAssertNil(c.due(cal, tests: [t], at: at(12, day: 6)), "it's over")
        let bad = c.wentBadly(at: at(12, day: 2))
        XCTAssertEqual(bad.felt, .hard)
        XCTAssertEqual(bad.due(cal, tests: [t], at: at(12, day: 3)), at(0, day: 4), "but what went badly comes back")
        XCTAssertEqual(Chapter(subjectId: subject, title: "New").wentBadly(at: at(12)).due(cal), at(0, day: 2), "even if it was never rated")
        var early = t
        early.heldAt = at(9, day: 5)
        early.doneAt = at(12, day: 2)
        XCTAssertEqual(bad.due(cal, tests: [early], at: at(12, day: 3)), at(0, day: 4), "marked over early")
        XCTAssertEqual(Revision.due([c, bad], blocks: [], tests: [t], now: at(12, day: 6), calendar: cal), [bad])
        XCTAssertEqual(Revision.toPlan([c], blocks: [], tests: [t], now: at(12, day: 6), calendar: cal), [])
    }

    // MARK: Light day

    private func block(_ h: Int, day: Int = 0, _ c: [Chapter] = [], pushes: Int = 0, title: String = "") -> Block {
        var b = Block(subjectId: c.first?.subjectId, title: title, startAt: at(h, day: day), endAt: at(h, 45, day: day), pushCount: pushes)
        b.chapters = c.map(\.id)
        return b
    }

    func testWhatMattersMost() {
        let soon = chapter(.easy), late = chapter(.hard), other = chapter(.easy)
        let exams = [test([late, other], day: 9), test([soon], day: 2)]
        let blocks = [block(10), block(11, [other]), block(14, [late]), block(15, [soon]), block(16, pushes: 2)]
        XCTAssertEqual(LightDay.ranked(blocks, chapters: [soon, late, other], exams: exams, now: at(9)).map(\.id), [blocks[3], blocks[2], blocks[1], blocks[4], blocks[0]].map(\.id))
        XCTAssertEqual(LightDay.left(blocks + [block(8), block(10, day: 1)], now: at(9), calendar: cal).count, 5, "only what's still ahead today")
    }

    func testTheRestFindAnotherDay() {
        let c = chapter(.medium), plan = DaySchedule(settings: Settings(), calendar: cal)
        let today = [block(10), block(11), block(14), block(15, [c]), block(16)], tomorrow = [block(10, day: 1), block(15, day: 1)]
        func moves(_ exams: [Exam], events: [Span] = []) -> [LightDay.Move] {
            LightDay.moves(today, keeping: Set(today.prefix(2).map(\.id)), blocks: today + tomorrow, events: events, exams: exams, schedule: plan, now: at(9))
        }
        XCTAssertEqual(moves([]).map(\.to), [at(14, day: 2), at(15, day: 3), at(16, day: 4)], "the quietest days, one each, at the same time")
        XCTAssertEqual(moves([test([c], day: 2)])[1].to, at(14, 15, day: 1), "before its test, and not on top of what's there")
        XCTAssertNil(moves([test([c], day: 1)], events: [Span(start: at(7, day: 1), end: at(9, day: 1))])[1].to, "no room, so it stays")
        XCTAssertEqual(moves([]).map(\.block.pushCount), [0, 0, 0])
    }

    // MARK: When it goes best

    func testWhenYouFocusBest() {
        func dive(_ h: Int, _ minutes: Int, of planned: Int = 45, wandered: Int = 0, day: Int = 0) -> Session {
            Session(startedAt: at(h, day: day), endedAt: at(h, minutes, day: day), focusedSeconds: minutes * 60, plannedMinutes: planned, driftCount: wandered)
        }
        func rhythm(_ s: [Session]) -> Rhythm { Rhythm(s, now: at(23), calendar: cal) }
        let good = [dive(9, 45), dive(10, 41), dive(8, 30, of: 0)], bad = [dive(21, 45, wandered: 1), dive(22, 20), dive(1, 45)]
        XCTAssertNil(rhythm(good).best, "nothing to compare with")
        XCTAssertFalse(rhythm(good + bad.prefix(2)).ready)
        let r = rhythm(good + bad)
        XCTAssertEqual(r.best, Rhythm.Tally(part: .morning, dives: 3, clean: 3))
        XCTAssertEqual(r.tallies.last, Rhythm.Tally(part: .night, dives: 3, clean: 1))
        XCTAssertTrue(rhythm(good + good.map { var s = $0; s.startedAt = at(18); return s }).ready)
        XCTAssertNil(rhythm(good + good.map { var s = $0; s.startedAt = at(18); return s }).best, "just as good")
        XCTAssertFalse(rhythm((good + bad).map { var s = $0; s.startedAt.addTimeInterval(-61 * 86_400); return s }).ready, "too long ago")
    }

    /// A dive saved by the version before papers still opens, and a paper carries its test to the logbook.
    func testAPaper() throws {
        let id = UUID()
        var d = Dive(title: "Paper", startedAt: at(9), plannedMinutes: 120)
        XCTAssertNil(try JSONDecoder().decode(Dive.self, from: JSONEncoder().encode(d)).testId)
        d.testId = id
        d.surface(at: at(10))
        var s = d.session(outcome: nil, block: nil)
        XCTAssertEqual(s.testId, id)
        XCTAssertFalse(d.asksIfDone)
        s.score = 64.5; s.outOf = 80
        let sent = try SyncCodec.dictionary(s)
        XCTAssertEqual(sent["out_of"] as? Double, 80)
        XCTAssertEqual(try SyncCodec.row(Session.self, from: sent).score, 64.5)
    }
}
