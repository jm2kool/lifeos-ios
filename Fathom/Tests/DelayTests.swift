import XCTest
@testable import FathomCore

final class DelayTests: XCTestCase {
    func testMakingRoomIsNeverCounted() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var b = Block(title: "B", startAt: start, endAt: start.addingTimeInterval(2700))
        let was = b
        b.shift(to: start.addingTimeInterval(7200))
        XCTAssertEqual(b.startAt, start.addingTimeInterval(7200))
        XCTAssertEqual(b.duration, 2700)
        XCTAssertEqual([b.pushCount, b.nudges ?? 0, b.moves ?? 0, b.fineM ?? 0], [was.pushCount, 0, 0, 0])
        XCTAssertEqual(b.pushedAt, was.pushedAt)
    }

    let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }()
    func on(_ d: Int, _ h: Int, _ m: Int = 0) -> Date { cal.date(from: DateComponents(year: 2027, month: 1, day: d, hour: h, minute: m))! }
    func block(_ d: Int = 5, _ h: Int = 16) -> Block { Block(title: "Force", startAt: on(d, h), endAt: on(d, h, 45)) }
    func later(_ b: inout Block, _ minutes: Int, finished: Int = 0, now: Date) -> Delay.Price {
        b.move(to: b.startAt.addingTimeInterval(Double(minutes * 60)), finished: finished, now: now)
    }
    func dive(_ b: Block, minutes: Int, at start: Date, owed: Int?) -> Session {
        var d = Dive(block: b, title: "Force", startedAt: start, plannedMinutes: 90, strayPushes: Strays.stage(of: b, at: start))
        d.owed = owed
        d.surface(at: start.addingTimeInterval(Double(minutes * 60)))
        return d.session(outcome: .done, block: b)
    }

    func testTheDates() {
        XCTAssertEqual(Delay.begins, on(1, 11))
        XCTAssertEqual(Delay.hardens, on(20, 0))
    }

    func testNothingBeforeItBeginsCounts() {
        var b = block()
        XCTAssertEqual(later(&b, 120, now: on(1, 10, 59)), .nothing)
        XCTAssertEqual([b.pushCount, b.nudges ?? 0, b.moves ?? 0, b.fineM ?? 0], [0, 0, 0, 0])
        XCTAssertEqual(later(&b, 120, now: on(1, 11)), .move)
    }

    func testAnEasyStart() {
        var b = block()
        let now = on(19, 23, 59)
        XCTAssertEqual((0..<3).map { _ in later(&b, 10, now: now) }, [.nudge, .nudge, .nudge])
        XCTAssertEqual(b.pushCount, 0, "nudges never feed the stray")
        XCTAssertEqual(later(&b, 5, now: now), .move, "the fourth small one is a move")
        XCTAssertEqual(later(&b, 5, now: now), .over(20))
        XCTAssertEqual(later(&b, 60, now: now), .over(20))
        XCTAssertEqual([b.pushCount, b.nudges!, b.moves!, b.fineM!], [3, 3, 1, 40])
    }

    func testThenHarder() {
        var b = block()
        let now = on(20, 0)
        XCTAssertEqual((0..<2).map { _ in later(&b, 10, now: now) }, [.nudge, .nudge])
        XCTAssertEqual(later(&b, 11, finished: 5, now: now), .move)
        XCTAssertEqual(later(&b, 11, finished: 5, now: now), .over(60), "a busy day earns nothing extra by now")
    }

    func testElevenMinutesIsARealMoveAndEarlierIsNothing() {
        var b = block()
        XCTAssertEqual(later(&b, 11, now: on(5, 9)), .move)
        XCTAssertEqual(later(&b, -60, now: on(5, 9)), .nothing)
        XCTAssertEqual(Delay.left(b, finished: 0, now: on(5, 9)), .init(nudges: 3, moves: 0, hit: 20))
    }

    func testTwoChaptersDoneEarnAnotherMove() {
        var b = block()
        XCTAssertEqual(later(&b, 60, finished: 2, now: on(5, 9)), .move)
        XCTAssertEqual(later(&b, 60, finished: 2, now: on(5, 9)), .move)
        XCTAssertEqual(later(&b, 60, finished: 2, now: on(5, 9)), .over(20))
        var c = block()
        _ = later(&c, 60, finished: 1, now: on(5, 9))
        XCTAssertEqual(later(&c, 60, finished: 1, now: on(5, 9)), .over(20))
    }

    func testChaptersFinishedToday() {
        let force = UUID(), light = UUID()
        func done(_ c: UUID?, _ at: Date) -> Block { var b = block(); b.status = .done; b.doneAt = at; b.chapters = [c].compactMap { $0 }; return b }
        let blocks = [done(force, on(5, 10)), done(force, on(5, 12)), done(light, on(4, 23)), done(nil, on(5, 13)), block()]
        func dived(_ c: UUID, _ o: Session.Outcome) -> Session { Session(chapterId: c, startedAt: on(5, 14), endedAt: on(5, 15), outcome: o) }
        XCTAssertEqual(Delay.finished(blocks: blocks, sessions: [], now: on(5, 18), calendar: cal), 2)
        XCTAssertEqual(Delay.finished(blocks: blocks, sessions: [dived(force, .done), dived(light, .more)], now: on(5, 18), calendar: cal), 2)
        XCTAssertEqual(Delay.finished(blocks: blocks, sessions: [dived(light, .done)], now: on(5, 18), calendar: cal), 3)
    }

    func testPastTheLimitTheDiveSinksAtHalfSpeedUntilItsMadeUp() {
        var b = block()
        b.pushCount = 2; b.moves = 1; b.fineM = 60; b.pushedAt = on(5, 9)
        XCTAssertEqual(dive(b, minutes: 45, at: b.startAt, owed: 60).metres, 180 - 60, "and nothing extra for finally doing it")
        let short = dive(b, minutes: 15, at: b.startAt, owed: 60)
        XCTAssertEqual(short.metres, 30)
        XCTAssertEqual(short.fineM, 30)
        XCTAssertEqual(Delay.owed(b, [short]), 30, "the rest waits for the next dive")
        XCTAssertEqual(Delay.owed(b, [short, dive(b, minutes: 45, at: on(5, 18), owed: 30)]), 0)
        XCTAssertNil(dive(block(), minutes: 45, at: on(5, 16), owed: nil).fineM)
        var d = Dive(block: b, title: "x", startedAt: on(5, 16), plannedMinutes: 45)
        d.owed = 60; d.heavy = true
        for m in 1...45 { XCTAssertGreaterThan(d.depth(at: on(5, 16, m)), d.depth(at: on(5, 16, m - 1)), "never stands still") }
    }

    func testGoingPastTheLimitNeverPays() {
        var within = block(), over = block()
        _ = later(&within, 60, now: on(5, 9))
        _ = later(&over, 60, now: on(5, 9)); _ = later(&over, 60, now: on(5, 9))
        XCTAssertLessThan(dive(over, minutes: 45, at: over.startAt, owed: 20).metres, dive(within, minutes: 45, at: within.startAt, owed: nil).metres)
    }

    func testItsStrayIsHeavierUntilThen() {
        var b = block()
        b.pushCount = 1; b.fineM = 60; b.pushedAt = on(5, 9)
        let old = Session(startedAt: on(4, 9), endedAt: on(4, 10), focusedSeconds: 3600)
        XCTAssertEqual(Sea.build(blocks: [b], sessions: [old], now: on(5, 10), calendar: cal).lift, 68)
    }
}
