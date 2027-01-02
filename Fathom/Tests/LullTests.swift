import XCTest
@testable import FathomCore

final class LullTests: XCTestCase {
    private var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }()
    private func at(_ h: Int, _ m: Double = 0) -> Date { cal.date(from: DateComponents(year: 2030, month: 1, day: 8))!.addingTimeInterval(Double(h) * 3600 + m * 60) }
    private func block(_ h: Int, _ m: Double = 0, status: Block.Status = .planned) -> Block { Block(title: "x", startAt: at(h, m), endAt: at(h, m + 45), status: status) }
    private func day(_ blocks: [Block], events: [CalendarEvent] = [], exams: [Exam] = []) -> Lull.Day {
        Lull.Day(schedule: DaySchedule(settings: Settings(), calendar: cal), blocks: blocks, events: events, exams: exams)
    }
    private func lull(_ h: Int, _ m: Double = 0) -> Lull { Lull(id: UUID(), since: at(h, m)) }

    func testTwoMinutesThenAMinuteForAMinute() {
        let l = lull(14, 55), d = day([block(15)])
        XCTAssertEqual(l.leaks(d), at(14, 57))
        XCTAssertEqual([2, 2.9, 3, 12, 32].map { l.late(at: at(14, 55 + $0), d) }, [0, 0, 1, 10, 30])
        XCTAssertEqual(l.back(at: at(14, 56), d), .onTime)
        XCTAssertEqual(l.back(at: at(14, 57.5), d), .neither)
        XCTAssertEqual(l.back(at: at(15, 5), d), .late)
    }

    func testASavedBreakAsksAfterFive() {
        var l = lull(14), d = day([block(13, 50)])
        l.saved = true
        XCTAssertEqual(l.leaks(d), at(14, 5))
        XCTAssertFalse(l.asks(at: at(14, 4.9), d))
        XCTAssertTrue(l.asks(at: at(14, 5), d))
        XCTAssertEqual([5, 6, 15].map { l.late(at: at(14, $0), d) }, [0, 1, 10])
        XCTAssertEqual(l.back(at: at(14, 1), d), .neither, "no break was had, so no bonus")
        // Said at seven minutes: the two that went stay gone, and there are five more.
        l.here = at(14, 7)
        XCTAssertFalse(l.asks(at: at(14, 8), d))
        XCTAssertEqual([7, 12, 14].map { l.late(at: at(14, $0), d) }, [2, 2, 3])
        XCTAssertEqual(l.leaks(d), at(14, 12).addingTimeInterval(1))
        XCTAssertFalse(l.asks(at: at(14, 20), d), "only once")
        // Time off is still time off.
        l.here = nil
        d = day([block(17)])
        XCTAssertFalse(l.asks(at: at(14, 30), d))
        XCTAssertFalse(l.asks(at: at(14, 30), day([])))
        // A short gap in the plan is a gap, even with one from this morning still waiting.
        d = day([block(9), block(14, 10)])
        XCTAssertEqual(l.leaks(d), at(14, 15))
        // Finished early: the rest of that block isn't a gap, but what comes after it is.
        d = day([block(13, 30, status: .done), block(14, 40)])
        XCTAssertEqual(l.leaks(d), at(14, 5))
        XCTAssertTrue(l.isFree(at: at(14, 20), d))
        XCTAssertEqual(l.late(at: at(14, 40), d), 10)
        XCTAssertNil(try JSONDecoder().decode(Lull.self, from: JSONEncoder().encode(lull(14))).saved)
    }

    func testAddingTime() {
        var d = Dive(title: "x", startedAt: at(14), plannedMinutes: 45)
        d.extend()
        XCTAssertFalse(d.arriveIfDone(at: at(14, 46)))
        XCTAssertEqual(d.remaining(at: at(14, 46)), 540)
        XCTAssertTrue(d.arriveIfDone(at: at(14, 55)))
        XCTAssertEqual(d.session(outcome: nil, block: nil).plannedMinutes, 55)
        XCTAssertFalse(d.canExtend, "landed")
        var long = Dive(title: "x", startedAt: at(14), plannedMinutes: 238)
        long.extend()
        XCTAssertEqual(long.plannedSeconds, Rules.freeLimit)
        XCTAssertFalse(long.canExtend)
        var loose = Dive(title: "x", startedAt: at(14), plannedMinutes: 45)
        loose.letGo()
        XCTAssertTrue(loose.free)
        XCTAssertFalse(loose.arriveIfDone(at: at(15)))
        XCTAssertEqual(loose.focused(at: at(15)), 3600)
        var free = Dive(title: "x", startedAt: at(14), plannedMinutes: 0)
        free.extend()
        XCTAssertTrue(free.free)
        var paper = Dive(title: "x", startedAt: at(14), plannedMinutes: 120)
        paper.testId = UUID()
        XCTAssertFalse(paper.canExtend)
    }

    func testTimeOffNeverCosts() {
        XCTAssertNil(lull(14, 55).leaks(day([])), "nothing planned")
        XCTAssertNil(lull(14, 55).leaks(day([block(9, status: .done)])), "all done")
        XCTAssertEqual(lull(14, 55).leaks(day([block(9)])), at(14, 57), "one that slipped by is still waiting")
        // A planned gap, then two minutes to get there.
        let gap = lull(14, 55), later = day([block(17)])
        XCTAssertEqual(gap.leaks(later), at(17, 2))
        XCTAssertEqual(gap.late(at: at(16, 30), later), 0)
        XCTAssertEqual(gap.back(at: at(16), later), .neither, "early, not on time")
        XCTAssertEqual(gap.back(at: at(17, 1), later), .onTime)
        // Lunch is from one to two.
        let lunch = lull(12, 50), d = day([block(13, 10)])
        XCTAssertEqual(lunch.late(at: at(13, 40), d), 8, "ten minutes before it, less two")
        XCTAssertEqual(lunch.late(at: at(14, 5), d), 11, "and five after, less two")
        XCTAssertTrue(lunch.isFree(at: at(13, 40), d))
        // Tuition.
        let e = CalendarEvent(title: "Tuition", startAt: at(14, 50), endAt: at(16))
        XCTAssertEqual(lull(14, 55).leaks(day([block(15)], events: [e])), at(16, 2))
        // The day ends at eleven, or at bedtime the night before a test.
        let night = lull(21, 50), late = day([block(22)])
        XCTAssertEqual(night.late(at: at(23, 50), late), 68)
        XCTAssertEqual(night.late(at: at(40), late), 68, "and it's over by morning")
        let test = day([block(22)], exams: [Exam(title: "Physics", heldAt: at(33))])
        XCTAssertEqual(night.late(at: at(23, 50), test), Int(Eve.bedtime(for: at(33), cal).timeIntervalSince(at(21, 50)) / 60) - 2)
    }

    func testTheTankGoesBelowEmptyButNotFar() {
        let t = at(12)
        func b(_ m: Int, _ s: Double, _ k: Breath.Kind? = nil) -> Breath { Breath(minutes: m, at: t.addingTimeInterval(s), kind: k) }
        XCTAssertEqual(Air.balance([b(2, 0), b(-12, 1, .late)]), -10)
        XCTAssertEqual(Air.balance([b(2, 0), b(-40, 1, .late)]), Air.floor)
        XCTAssertEqual(Air.balance([b(-12, 1, .late), b(10, 2)]), -2, "a break you earn pays it back")
        XCTAssertEqual(Air.balance([b(-12, 1, .late), b(-5, 2), b(10, 3)]), -2, "a break taken on another phone adds nothing to it")
        XCTAssertEqual(Air.left([b(-12, 1, .late)]), 0)
    }

    func testStreaksAndReasons() {
        let t = at(12)
        func b(_ s: Double, _ k: Breath.Kind?) -> Breath { Breath(minutes: k == .back ? 1 : k == .late ? -3 : 0, at: t.addingTimeInterval(s), kind: k) }
        XCTAssertEqual(Air.streak([]), 0)
        XCTAssertEqual(Air.streak([b(1, .back), b(2, .late), b(3, .back), b(4, .excused), b(5, nil), b(6, .back)]), 2)
        var undone = b(2, .late)
        undone.deletedAt = t
        XCTAssertEqual(Air.streak([b(1, .back), undone, b(3, .back)]), 2)
        XCTAssertEqual(Air.excusesLeft([b(1, .excused)], now: t, calendar: cal), 1)
        XCTAssertEqual(Air.excusesLeft([b(1, .excused), b(2, .excused), b(3, .excused)], now: t, calendar: cal), 0)
        XCTAssertEqual(Air.excusesLeft([b(1, .excused), b(2, .excused)], now: t.addingTimeInterval(86_400), calendar: cal), 2)
    }

    func testABreakToTheMinute() {
        XCTAssertEqual(Air.ends(3, from: at(14, 52.2)), at(14, 55))
        XCTAssertEqual(Air.ends(3, from: at(14, 51.8)), at(14, 55))
        var d = Dive(title: "x", startedAt: at(14), plannedMinutes: 45)
        XCTAssertTrue(d.arriveIfDone(at: at(14, 45)))
        d.rest(from: at(14, 51.8), minutes: 3, until: at(14, 55))
        XCTAssertEqual(d.breakMinutes(at: at(14, 52)), 3)
        XCTAssertEqual(d.kept, 7, "earned ten, took three")
        XCTAssertEqual(d.restLeft(at: at(14, 51.9)), 3, "rounding to the minute never adds any")
        XCTAssertEqual(d.restLeft(at: at(14, 54)), 1)
        XCTAssertEqual(d.restLeft(at: at(14, 55)), 0)
        XCTAssertEqual(Dive.breather(minutes: 4, at: at(15)).kept, -4)
    }

    func testOnTimeAndOwingAir() {
        var d = Dive(title: "x", startedAt: at(14), plannedMinutes: 45)
        d.surface(at: at(14, 40))
        let plain = d.session(outcome: nil, block: nil).metres
        d.onTime = true
        XCTAssertEqual(d.session(outcome: nil, block: nil).metres, plain + Air.backMetres)
        d.onTime = nil
        d.heavy = true
        XCTAssertEqual(d.session(outcome: nil, block: nil).metres, plain * 3 / 4)
        XCTAssertEqual(d.depth(at: at(15)), plain * 3 / 4)
        XCTAssertFalse(d.cameBack(3000))
        d.onTime = true
        XCTAssertFalse(d.cameBack(200), "a quick dip doesn't count")
    }
}
