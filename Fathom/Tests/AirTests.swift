import XCTest
@testable import FathomCore

final class AirTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_900_000_000)
    private func after(_ minutes: Double) -> Date { t.addingTimeInterval(minutes * 60) }

    func testSavedBreaksAddUpAndTakingOneLetsItOut() {
        let dive = UUID(), rest = UUID()
        var b = Book()
        b.put(Breath(id: dive, minutes: 10, at: t))
        b.put(Breath(minutes: 15, at: t))
        XCTAssertEqual(Air.left(b.air), 25)
        b.put(Breath(id: dive, minutes: 10, at: t))
        XCTAssertEqual(Air.left(b.air), 25, "saving the same dive twice counts once")
        b.put(Breath(id: rest, minutes: -10, at: t))
        XCTAssertEqual(Air.left(b.air), 15)
        b.put(Breath(id: rest, minutes: -4, at: t))
        XCTAssertEqual(Air.left(b.air), 21, "ending it early puts six back")
        XCTAssertEqual(Air.balance([Breath(minutes: 5, at: t), Breath(minutes: -10, at: t)]), 0, "two phones at once can't take it below empty")
    }

    func testHowMuchYouCanComeUpFor() {
        XCTAssertEqual(Air.sizes(0), [])
        XCTAssertEqual(Air.sizes(3), [3])
        XCTAssertEqual(Air.sizes(10), [5, 10])
        XCTAssertEqual(Air.sizes(25), [5, 10, 15, 25])
        XCTAssertEqual([0, 3, 10, 45].map(Air.suggested), [0, 3, 10, 10])
    }

    func testTheTankTravelsAndSurvivesARestart() throws {
        var phone = Book()
        phone.put(Breath(minutes: 10, at: t))
        XCTAssertEqual(phone.outbox.first?["table"] as? String, "air")
        XCTAssertEqual(try Book(data: phone.data()).air, phone.air)
        var other = Book()
        other.absorb(["rev": 3, "rows": ["air": [["id": UUID().uuidString.lowercased(), "minutes": 20, "at": "2030-01-07T12:45:00+00:00", "rev": 3]]]], sent: [], since: 0)
        XCTAssertEqual(Air.left(other.air), 20)
    }

    func testABreakOutOfTheTank() throws {
        var d = Dive.breather(minutes: 15, at: t)
        XCTAssertEqual(d.phase, .resting)
        XCTAssertEqual(d.breakMinutes(at: t), 15)
        XCTAssertEqual(d.restEndsAt, after(15))
        XCTAssertEqual(d.restLeft(at: after(0.05)), 15, "a slip of the finger costs nothing")
        XCTAssertEqual(d.restLeft(at: after(9)), 6)
        XCTAssertEqual(d.restLeft(at: after(40)), 0)
        XCTAssertFalse(d.isUnderway)
        XCTAssertEqual(d.focused(at: after(5)), 0, "resting isn't focusing")
        XCTAssertEqual(try JSONDecoder().decode(Dive.self, from: JSONEncoder().encode(d)), d)
        d.surface(at: after(1))
        XCTAssertEqual(d.phase, .resting)
    }

    func testTheBlockIsAskedAboutBeforeTheBreak() {
        let b = Block(title: "Refraction", startAt: t, endAt: after(45))
        var d = Dive(block: b, title: "Refraction", startedAt: t, plannedMinutes: 45)
        XCTAssertFalse(d.asksIfDone, "not while you're down")
        XCTAssertTrue(d.arriveIfDone(at: after(45)))
        XCTAssertTrue(d.asksIfDone)
        XCTAssertEqual(d.restLeft(at: after(45)), 0, "nothing's running until you choose")
        d.answered(.more)
        XCTAssertFalse(d.asksIfDone)
        XCTAssertEqual(d.phase, .arrived)
        d.rest(from: after(50))
        XCTAssertEqual(d.restEndsAt, after(60), "the break starts when you take it, not when you landed")
        var open = Dive(title: "Open water", startedAt: t, plannedMinutes: 5)
        _ = open.arriveIfDone(at: after(5))
        XCTAssertFalse(open.asksIfDone, "nothing to finish in open water")
    }

    func testKeepingGoingEarnsNoStartingBonus() {
        let b = Block(title: "Refraction", startAt: t, endAt: after(45))
        var d = Dive(block: b, title: "Refraction", startedAt: t, plannedMinutes: 45)
        d.surface(at: after(20))
        XCTAssertEqual(d.session(outcome: nil, block: b).bonusM, Rules.onTheBellBonus)
        d.carriesOn = true
        XCTAssertEqual(d.session(outcome: nil, block: b).bonusM, 0)
    }

    func testHowLongYouHaveBeenDown() {
        var free = Dive(title: "x", startedAt: t, plannedMinutes: 0)
        XCTAssertEqual(free.marks(every: 60, from: t).map(\.minutes), [60, 120, 180])
        XCTAssertEqual(free.marks(every: 30, from: after(70)).first, .init(minutes: 90, at: after(90)))
        XCTAssertEqual(free.marks(every: 0, from: t), [])
        free.pause(at: after(20))
        XCTAssertEqual(free.marks(every: 30, from: after(20)), [], "the clock's stopped")
        free.resume(at: after(50))
        XCTAssertEqual(free.marks(every: 30, from: after(50)).first, .init(minutes: 30, at: after(60)), "only time spent focusing counts")
        XCTAssertEqual(Dive(title: "x", startedAt: t, plannedMinutes: 45).marks(every: 30, from: t).map(\.minutes), [30])
        XCTAssertEqual(Dive(title: "x", startedAt: t, plannedMinutes: 60).marks(every: 30, from: t).map(\.minutes), [30])
        XCTAssertEqual(Dive(title: "x", startedAt: t, plannedMinutes: 33).marks(every: 30, from: t), [], "nearly over anyway")
    }
}
