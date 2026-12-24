import XCTest
@testable import FathomCore

final class WreckTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_900_000_000)
    private func exam(_ days: Double, asked: Bool = true) -> Exam {
        let at = now.addingTimeInterval(days * 86_400)
        return Exam(title: "Test", heldAt: at, debriefedAt: asked && days < 0 ? at.addingTimeInterval(4 * 3600) : nil)
    }

    func testAWreckWaitsUntilItsKeepsakeIsHome() {
        let e = exam(-1), old = exam(-40)
        XCTAssertTrue(Wreck.waits(e, [], now: now))
        XCTAssertTrue(Wreck.waits(old, [], now: now), "old ones can still be explored")
        XCTAssertFalse(Wreck.waits(exam(2), [], now: now))
        XCTAssertFalse(Wreck.waits(exam(-0.05), [], now: now), "begun isn't handed in")
        let home = Find(kind: .keepsake, key: "bell", testId: e.id)
        XCTAssertFalse(Wreck.waits(e, [home], now: now))
        XCTAssertTrue(Wreck.waits(old, [home], now: now))
        var gone = home
        gone.deletedAt = now
        XCTAssertTrue(Wreck.waits(e, [gone], now: now))
    }

    func testOnlyTheNewestIsMentionedAndOnlyForAWeek() {
        let a = exam(-3), b = exam(-1)
        XCTAssertEqual(Wreck.mention([a, b], [], now: now)?.id, b.id)
        XCTAssertEqual(Wreck.mention([a, b], [Find(kind: .keepsake, key: "bell", testId: b.id)], now: now)?.id, a.id)
        XCTAssertNil(Wreck.mention([exam(-8)], [], now: now))
        XCTAssertNil(Wreck.mention([exam(-1, asked: false)], [], now: now), "how it went comes first")
    }

    func testThePartyIsForTheLastTestOnce() {
        let a = exam(-9), b = exam(-1)
        XCTAssertEqual(Party.due([b, a], [], now: now)?.id, b.id)
        XCTAssertNil(Party.due([a, b, exam(3)], [], now: now), "one still ahead")
        XCTAssertNil(Party.due([a, exam(-0.05)], [], now: now), "still writing it")
        XCTAssertNil(Party.due([b], [], now: now), "a lone quiz")
        XCTAssertNil(Party.due([b, exam(-61)], [], now: now), "the other one was long ago")
        XCTAssertNil(Party.due([exam(-8), exam(-9)], [], now: now), "too late to surprise anyone")
        XCTAssertNil(Party.due([], [], now: now))
        XCTAssertNil(Party.due([a, b], [Find(kind: .party, key: Party.key, testId: b.id)], now: now))
        XCTAssertNotNil(Party.due([a, b], [Find(kind: .party, key: Party.key, testId: a.id)], now: now), "that was an earlier one")
        XCTAssertNotNil(Party.due([a, b], [Find(kind: .keepsake, key: "bell", testId: b.id)], now: now))
    }

    func testHandedInEarlyAndDeletedOnesDontHoldItUp() {
        var early = exam(2), gone = exam(5)
        early.doneAt = now.addingTimeInterval(-60)
        gone.deletedAt = now
        XCTAssertEqual(Party.due([exam(-2), early, gone], [], now: now)?.id, early.id)
    }

    func testThePartyCanBeHadAgainUntilThereIsAnotherTest() {
        let a = exam(-30), f = Find(kind: .party, key: Party.key, testId: a.id)
        XCTAssertEqual(Party.again([a], [f], now: now)?.id, a.id)
        XCTAssertNil(Party.again([a, exam(4)], [f], now: now))
        XCTAssertNil(Party.again([a], [], now: now))
    }

    func testTheGlintCanAlwaysBeReached() {
        var s = Seed(9)
        for i in 0..<240 {
            let id = UUID(uuid: (UInt8(s.next() % 256), UInt8(s.next() % 256), 3, UInt8(i), 5, 6, 7, 8, UInt8(s.next() % 256), 1, 2, 3, 4, 5, 6, 7))
            let w = WreckScene(test: id, key: "bell", found: false)
            w.size = i % 2 == 0 ? Pt(375, 667) : Pt(440, 956)
            w.settle(3)
            for _ in 0..<120 { w.finger = w.glint; w.step(1 / 60) }
            XCTAssertTrue((16...w.size.x - 16).contains(w.glint.x) && (w.size.y * 0.3...w.size.y * 0.84).contains(w.glint.y), "\(id) \(w.glint) \(w.ship.kind)")
            XCTAssertTrue(w.touch(w.glint))
            XCTAssertFalse(w.touch(w.glint), "once")
            w.settle(2)
            XCTAssertEqual(w.stage, .holding)
        }
    }
}
