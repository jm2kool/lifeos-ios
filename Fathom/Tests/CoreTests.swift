import XCTest
@testable import FathomCore

final class CoreTests: XCTestCase {
    var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }()
    lazy var day = cal.date(from: DateComponents(year: 2026, month: 12, day: 24))!
    func at(_ h: Int, _ m: Int = 0, day d: Int = 0) -> Date { day.addingTimeInterval(Double(d * 86_400 + h * 3600 + m * 60)) }
    func block(_ h: Int, _ m: Int = 0, day d: Int = 0, pushes: Int = 0) -> Block {
        var b = Block(title: "Forces", startAt: at(h, m, day: d), endAt: at(h, m, day: d).addingTimeInterval(45 * 60))
        b.pushCount = pushes
        if pushes > 0 { b.pushedAt = b.startAt.addingTimeInterval(-3600) }
        return b
    }
    func dive(_ b: Block?, at start: Date, minutes: Int, outcome: Session.Outcome? = .done) -> Session {
        var d = Dive(block: b, title: "x", startedAt: start, plannedMinutes: 45, strayPushes: b.map { Strays.stage(of: $0, at: start) } ?? 0)
        d.surface(at: start.addingTimeInterval(Double(minutes * 60)))
        return d.session(outcome: outcome, block: b)
    }
    func sea(_ b: [Block], _ s: [Session], now: Date) -> Sea { Sea.build(blocks: b, sessions: s, now: now, calendar: cal) }

    func testADiveAlreadyPutAwayIsLandedAsItWas() {
        var b = block(10, pushes: 2)
        var d = Dive(block: b, title: "x", startedAt: at(10), plannedMinutes: 45, strayPushes: 2)
        d.surface(at: at(10, 45))
        var saved = d.session(outcome: nil, block: b)
        saved.score = 61
        saved.outOf = 80
        b.pushCount = 0
        b.pushedAt = nil
        XCTAssertEqual(d.landed(saved: saved, block: b), saved)
        XCTAssertEqual(d.landed(saved: nil, block: b), d.session(outcome: nil, block: b))
    }

    // MARK: the balance

    func testFocusTimeIsWhatTakesYouDown() {
        let s = sea([], [dive(nil, at: at(10), minutes: 45), dive(nil, at: at(15), minutes: 5)], now: at(16))
        XCTAssertEqual(s.reached, 180 + 20)
        XCTAssertEqual(s.minutesToday, 50)
    }

    func testPuttingABlockOffNeverBeatsDoingItOnTime() {
        let onTime = dive(block(10), at: at(10, 3), minutes: 45).metres
        for pushes in 1...6 {
            XCTAssertLessThanOrEqual(dive(block(16, pushes: pushes), at: at(16), minutes: 45).metres, onTime)
        }
    }

    func testTheMoreItWasPutOffTheBiggerTheDropWhenYouDoIt() {
        func drop(_ pushes: Int) -> Int {
            let b = block(16, pushes: pushes)
            let before = sea([b], [dive(nil, at: at(10, day: -1), minutes: 45)], now: at(15, 59))
            var done = b; done.status = .done
            let after = sea([done], [dive(nil, at: at(10, day: -1), minutes: 45), dive(b, at: at(16), minutes: 45)], now: at(17))
            return after.depth - before.depth
        }
        XCTAssertLessThan(drop(1), drop(2))
        XCTAssertLessThan(drop(2), drop(3))
    }

    func testStraysLiftTheSubAndAnyFiveMinuteDiveShakesThemOff() {
        let old = dive(nil, at: at(9, day: -1), minutes: 45)
        var b = block(18, pushes: 2); b.pushedAt = at(12)
        let adrift = sea([b], [old], now: at(14, 30))
        XCTAssertEqual(adrift.lift, 20)
        XCTAssertEqual(adrift.depth, 160)
        XCTAssertEqual(sea([b], [old, dive(nil, at: at(14, 31), minutes: 4)], now: at(15)).lift, 20)
        let dipped = sea([b], [old, dive(nil, at: at(14, 31), minutes: 5)], now: at(15))
        XCTAssertEqual(dipped.lift, 0)
        XCTAssertEqual(dipped.strays.count, 1, "still around, just not pulling")
    }

    func testABadWeekNeverPilesUp() {
        let missed = (-10 ... -1).flatMap { d in [block(10, day: d), block(16, day: d), block(18, day: d)] }
        let s = sea(missed, [dive(nil, at: at(9, day: -12), minutes: 45)], now: at(10))
        XCTAssertEqual(s.strays.count, Rules.strayLimit)
        XCTAssertLessThanOrEqual(s.lift, Rules.maxLift)
        XCTAssertTrue(sea(missed, [], now: at(10, day: 4)).strays.isEmpty, "they get bored and swim off")
        XCTAssertEqual(sea(missed, [], now: at(10)).depth, 0, "never above the surface")
    }

    func testASlippedBlockCountsAsOnePush() {
        let b = block(10)
        XCTAssertEqual(Strays.stage(of: b, at: at(10, 30)), 0)
        XCTAssertEqual(Strays.stage(of: b, at: at(11)), 1)
        XCTAssertEqual(dive(b, at: at(11, 30), minutes: 45).bonusM, 20)
    }

    func testMovingLaterIsRememberedAndEarlierIsNot() {
        var b = block(10)
        let now = Delay.begins
        XCTAssertEqual(b.move(to: at(16), now: now), .move)
        XCTAssertEqual(b.move(to: at(15), now: now), .nothing)
        XCTAssertEqual(b.move(to: at(10, day: 1), now: now), .over(20))
        XCTAssertEqual(b.pushCount, 2)
        XCTAssertEqual(b.duration, 45 * 60)
    }

    // MARK: the day

    func testMealsStayFree() {
        let plan = DaySchedule(settings: Settings(), calendar: cal)
        for wanted in [at(8, 10), at(12, 40), at(13, 30), at(19, 50), at(20, 30)] {
            let start = plan.nearestStart(to: wanted, length: 45 * 60, busy: [])!
            let span = Span(start: start, end: start.addingTimeInterval(45 * 60))
            XCTAssertFalse(plan.meals(on: day).contains { $0.span.overlaps(span) }, "\(wanted) -> \(start)")
        }
        XCTAssertEqual(plan.nearestStart(to: at(12, 40), length: 45 * 60, busy: []), at(12, 15))
        XCTAssertEqual(plan.meal(at: at(13, 59))?.name, "Lunch")
        XCTAssertNil(plan.meal(at: at(14)))
    }

    func testDropsAvoidOtherBlocksAndThePast() {
        let plan = DaySchedule(settings: Settings(), calendar: cal)
        let busy = [Span(start: at(14), end: at(16))]
        XCTAssertEqual(plan.nearestStart(to: at(15, 30), length: 45 * 60, busy: busy), at(16))
        XCTAssertEqual(plan.nearestStart(to: at(9), length: 45 * 60, busy: busy, from: at(17, 7)), at(17, 15))
        XCTAssertEqual(plan.firstOpening(after: at(22, 30), length: 45 * 60, busy: []), at(7, day: 1))
    }

    func testDivesComeUpForMeals() {
        let plan = DaySchedule(settings: Settings(), calendar: cal)
        XCTAssertEqual(plan.diveMinutes(startingAt: at(12, 30)), 30)
        XCTAssertEqual(plan.diveMinutes(startingAt: at(12, 15)), 45)
        XCTAssertEqual(plan.diveMinutes(startingAt: at(13, 10)), 45, "starting during lunch is up to you")
        XCTAssertEqual(plan.diveMinutes(startingAt: at(22)), 45)
    }

    // MARK: the dive

    func testOnlyFocusCounts() {
        var d = Dive(title: "x", startedAt: at(10), plannedMinutes: 45)
        d.pause(at: at(10, 10))
        XCTAssertEqual(d.focused(at: at(10, 30)), 600)
        d.resume(at: at(10, 30))
        d.wander(since: at(10, 40))
        XCTAssertEqual(d.focused(at: at(11)), 1200)
        XCTAssertEqual(d.comeBack(at: at(10, 43)), 180)
        XCTAssertEqual(d.endsAt(from: at(10, 43)), at(11, 8))
        XCTAssertFalse(d.arriveIfDone(at: at(11, 7)))
        XCTAssertTrue(d.arriveIfDone(at: at(11, 30)))
        XCTAssertFalse(d.arriveIfDone(at: at(11, 31)))
        let s = d.session(outcome: .done, block: nil)
        XCTAssertEqual(s.focusedSeconds, 2700)
        XCTAssertEqual(s.endedAt, at(11, 8), "ends when the time was up, not when the app was opened")
        XCTAssertEqual(s.driftCount, 1)
        XCTAssertEqual(s.driftSeconds, 180)
    }

    func testWanderingAfterTheEndChangesNothing() {
        var d = Dive(title: "x", startedAt: at(10), plannedMinutes: 45)
        d.wander(since: at(10, 50))
        XCTAssertTrue(d.arriveIfDone(at: at(11)))
        XCTAssertEqual(d.driftCount, 0)
    }

    func testFreeDiveKeepsGoingUntilYouStop() {
        var d = Dive(title: "x", startedAt: at(10), plannedMinutes: 0, fromDepth: 100)
        XCTAssertTrue(d.free)
        XCTAssertFalse(d.arriveIfDone(at: at(11, 20)), "nothing ends it at 45 minutes")
        XCTAssertEqual(d.depth(at: at(10, 30)), 220)
        XCTAssertEqual(d.depth(at: at(11, 20)), 560, "320 m for the time, and 140 for falling with no line")
        d.pause(at: at(11, 20))
        d.resume(at: at(11, 30))
        d.surface(at: at(11, 45))
        let s = d.session(outcome: .done, block: nil)
        XCTAssertEqual(s.focusedSeconds, 95 * 60)
        XCTAssertEqual(s.plannedMinutes, 0)
        d.rest(from: at(11, 45))
        XCTAssertEqual(d.restEndsAt, at(12, 5), "an hour and a half earns 20 minutes")
    }

    func testForgottenFreeDiveEndsItself() {
        var d = Dive(title: "x", startedAt: at(10), plannedMinutes: 0)
        XCTAssertTrue(d.arriveIfDone(at: at(22)))
        XCTAssertEqual(d.session(outcome: nil, block: nil).focusedSeconds, Rules.freeLimit)
        XCTAssertEqual(d.endedAt, at(14))
    }

    func testLongerDivesEarnLongerBreaks() {
        let got = [1, 14, 15, 29, 30, 45, 59, 60, 90, 119, 120, 200].map { Rules.breakMinutes(seconds: $0 * 60) }
        XCTAssertEqual(got, [3, 3, 5, 5, 10, 10, 10, 15, 20, 20, 30, 30])
        XCTAssertEqual(Rules.nextBreak(seconds: 45 * 60)?.from, 60)
        XCTAssertNil(Rules.nextBreak(seconds: 120 * 60))
        var early = Dive(title: "x", startedAt: at(10), plannedMinutes: 45)
        early.surface(at: at(10, 20))
        early.rest(from: at(10, 20))
        XCTAssertEqual(early.restEndsAt, at(10, 25), "it's what you did that counts, not what you planned")
    }

    func testTheDialDecidesHowLong() {
        var s = Settings()
        s.diveMinutes = 90
        XCTAssertEqual(DaySchedule(settings: s, calendar: cal).diveMinutes(startingAt: at(15)), 90)
        XCTAssertEqual(DaySchedule(settings: s, calendar: cal).diveMinutes(startingAt: at(12)), 60, "up in time for lunch")
        XCTAssertEqual(DaySchedule(settings: s, calendar: cal).diveMinutes(startingAt: at(15), wanting: 5), 5)
        s.diveMinutes = 0
        XCTAssertEqual(DaySchedule(settings: s, calendar: cal).diveMinutes(startingAt: at(12, 30)), 0, "no limit means no limit")
    }

    func testDiveSurvivesBeingSaved() throws {
        var d = Dive(title: "x", startedAt: at(10), plannedMinutes: 45)
        d.pause(at: at(10, 5))
        XCTAssertEqual(try JSONDecoder().decode(Dive.self, from: JSONEncoder().encode(d)), d)
    }

    // MARK: the day view

    private func span(_ h: Int, _ m: Int, _ h2: Int, _ m2: Int) -> Span { Span(start: at(h, m), end: at(h2, m2)) }

    func testThingsAtTheSameTimeSitSideBySide() {
        let ids = (0..<5).map { _ in UUID() }
        let spans = [span(10, 0, 11, 5), span(10, 0, 10, 40), span(10, 40, 11, 5), span(11, 55, 12, 5), span(12, 5, 12, 20)]
        let got = DayLayout.columns(Array(zip(ids, spans)).map { (id: $0, span: $1) })
        XCTAssertEqual(ids.map { got[$0]?.of }, [2, 2, 2, 1, 1], "back to back isn't overlapping")
        XCTAssertNotEqual(got[ids[0]]?.column, got[ids[1]]?.column)
        XCTAssertEqual(got[ids[1]]?.column, got[ids[2]]?.column, "the second one frees its place for the third")
    }

    func testAShortSessionMakesTheDayTaller() {
        XCTAssertEqual(DayLayout.scale([]), 66)
        XCTAssertEqual(DayLayout.scale([2700, 5400]), 66)
        XCTAssertEqual(DayLayout.scale([2700, 600]), 162, accuracy: 0.01)
        XCTAssertEqual(DayLayout.scale([60]), 170)
    }

    func testMealClashes() {
        let test = Clash.Item(id: UUID(), title: "Geography test", span: span(13, 15, 15, 30))
        let food = Clash.Item(id: UUID(), title: "Breakfast with Gran", span: span(8, 30, 10, 0))
        let brush = Clash.Item(id: UUID(), title: "Biology", span: span(14, 0, 14, 45))
        var s = Settings()
        let found = Clash.find([test, food, brush], schedule: DaySchedule(settings: s, calendar: cal), now: at(7))
        XCTAssertEqual(found.map(\.meal.name), ["Lunch"], "touching isn't clashing, and breakfast isn't in its own way")
        XCTAssertEqual(found.first?.items, [test])
        XCTAssertEqual(found.first?.begins, at(13, 15))
        XCTAssertEqual(Clash.find([test], schedule: DaySchedule(settings: s, calendar: cal), now: at(16)), [], "over is over")

        s.mealDays = [DaySchedule(settings: s, calendar: cal).key(at(7)): [Meal(name: "Lunch", start: "12:15", end: "13:00")]]
        let moved = DaySchedule(settings: s, calendar: cal)
        XCTAssertEqual(Clash.find([test], schedule: moved, now: at(7)), [], "lunch moved out of the way")
        XCTAssertEqual(moved.meals(on: at(7)).count, 1)
        XCTAssertEqual(moved.meals(on: at(7, day: 1)).count, 3, "only that day")
    }

    // MARK: now

    func testNowPicksOneThing() {
        let plan = DaySchedule(settings: Settings(), calendar: cal)
        let a = block(10), b = block(16)
        func now(_ t: Date) -> Now { Now.find(blocks: [a, b], strays: Strays.around(blocks: [a, b], lastDive: nil, now: t), schedule: plan, now: t) }
        XCTAssertEqual(now(at(9, 30)), .next(a))
        XCTAssertEqual(now(at(10, 5)), .current(a))
        XCTAssertEqual(now(at(11)), .loose(a))
        if case .meal(let m, let next) = now(at(13, 5)) { XCTAssertEqual(m.name, "Lunch"); XCTAssertEqual(next, b) } else { XCTFail() }
        XCTAssertEqual(now(at(15, 45)), .next(b))
        XCTAssertEqual(now(at(10, day: 8)), .open)
    }

    // MARK: going over it again

    private func chapter(_ title: String = "Refraction", done: Date? = nil, _ e: Effort = .medium) -> Chapter {
        let c = Chapter(subjectId: UUID(), number: 4, title: title)
        return done.map { c.goneOver(e, at: $0) } ?? c
    }

    func testTheHarderItWasTheSoonerAndLongerTheNextOne() {
        let first = Effort.allCases.map { chapter(done: at(17), $0) }
        XCTAssertEqual(first.map(\.gap), [7, 4, 2, 0])
        XCTAssertEqual(first.map(\.minutes), [15, 25, 40, 45])
        XCTAssertEqual(first.map { $0.due(cal) }, [at(0, day: 7), at(0, day: 4), at(0, day: 2), at(0)])

        func gaps(_ e: Effort...) -> [Int] {
            var c = chapter(), out: [Int] = []
            for (i, x) in e.enumerated() { c = c.goneOver(x, at: at(17, day: i * 100)); out.append(c.gap) }
            return out
        }
        XCTAssertEqual(gaps(.medium, .medium, .medium, .medium, .medium, .medium, .medium), [4, 7, 12, 20, 35, 60, 60])
        XCTAssertEqual(gaps(.easy, .easy, .easy, .easy), [7, 20, 60, 60])
        XCTAssertEqual(gaps(.medium, .medium, .hard, .hard, .hard, .hard), [4, 7, 4, 2, 2, 2], "hard brings it back sooner")
    }

    func testTheTimerRunsFromTheLastTimeAndTheFirstTickStays() {
        let c = chapter(done: at(23, 40), .medium), again = c.goneOver(.easy, at: at(16, day: 4))
        XCTAssertEqual(c.daysLeft(at: at(0, 5, day: 1), cal), 3, "days, not hours")
        XCTAssertEqual(c.daysLeft(at: at(9, day: 4), cal), 0)
        XCTAssertEqual(again.doneAt, at(23, 40))
        XCTAssertEqual(again.due(cal), at(0, day: 4 + 12))
        XCTAssertEqual(again.daysSince(at: at(10, day: 9), cal), 5)
        XCTAssertNil(again.unrated().due(cal))
        XCTAssertEqual(again.unrated(), Chapter(id: c.id, subjectId: c.subjectId, number: 4, title: "Refraction"), "a clean start if it's rated again")
        XCTAssertNil(chapter().due(cal), "nothing comes back until it's rated")
        var elsewhere = chapter()
        elsewhere.doneAt = at(12)
        XCTAssertEqual(elsewhere.due(cal), at(0, day: 4), "ticked off by Claude, so it counts as medium")
        XCTAssertEqual(elsewhere.goneOver(.medium, at: at(12, day: 4)).gap, 7)
    }

    func testSayingHowHardIsNotGoingOverIt() {
        let new = chapter(), c = new.rated(.medium, at: at(17))
        XCTAssertEqual(c.due(cal), at(0, day: 4), "the first time starts it off")
        XCTAssertEqual(Effort.allCases.map { c.rated($0, at: at(9, day: 3)).due(cal) }, [at(0, day: 7), at(0, day: 4), at(0, day: 2), at(0)], "a new answer counts from the same day")
        XCTAssertEqual(new.rated(.hard, at: at(17)).rated(.medium, at: at(18)), c, "so changing your mind leaves no trace")
        XCTAssertEqual(c.rated(.medium, at: at(9, day: 3)), c)
        let later = c.goneOver(.medium, at: at(17, day: 4)).goneOver(.medium, at: at(17, day: 11))
        XCTAssertEqual(later.gap, 12)
        XCTAssertEqual(Effort.allCases.map { later.rated($0, at: at(9, day: 12)).gap }, [20, 12, 4, 0])
        XCTAssertEqual(later.rated(.hard, at: at(9, day: 12)).minutes, 40)
        XCTAssertEqual(later.rated(.hard, at: at(9, day: 12)).revisedAt, at(17, day: 11))
    }

    func testNotKnowingItComesFirstAndIsNotDone() {
        let c = chapter("Force", done: at(9), .unknown), hard = chapter("Lenses", done: at(9, day: -9), .hard)
        XCTAssertEqual(c.daysLeft(at: at(10), cal), 0, "still wanted today")
        XCTAssertEqual(Revision.due([hard, c], blocks: [], now: at(10), calendar: cal), [c, hard])
        XCTAssertEqual(Revision.toPlan([hard, c], blocks: [], now: at(10), calendar: cal), [c, hard], "even before one that's overdue")
        XCTAssertEqual(c.notToday(at: at(10), cal).daysLeft(at: at(10), cal), 1)
        XCTAssertEqual(c.notToday(at: at(10), cal).goneOver(.medium, at: at(9, day: 1)).gap, 4, "knowing it starts from the beginning")
        XCTAssertEqual(c.rated(.easy, at: at(10)).gap, 7)
        XCTAssertEqual(Reef.state(c, tests: [], at: at(10), cal), .bud)
        XCTAssertEqual(try JSONDecoder().decode(Effort.self, from: Data("\"dont_know\"".utf8)), .unknown)
    }

    func testABlockForSeveralChapters() {
        let a = chapter("Force", done: at(17, day: -9)), b = chapter("Lenses", done: at(17, day: -9)), c = chapter("Sound", done: at(17, day: -9))
        var x = block(18)
        XCTAssertEqual(x.chapters, [])
        x.chapterId = a.id
        XCTAssertEqual(x.chapters, [a.id], "one from before there could be several")
        x.chapters.append(b.id)
        XCTAssertEqual(x.chapterId, a.id)
        XCTAssertEqual(Revision.due([a, b, c], blocks: [x], now: at(9), calendar: cal).map(\.title), ["Sound"], "the plan has both")
        x.chapters = []
        XCTAssertNil(x.chapterId)
    }

    func testWhatIsDueAndInWhatOrder() {
        let old = chapter("Lenses", done: at(17, day: -9), .medium), newer = chapter("Machines", done: at(17, day: -5), .medium), hard = chapter("Force", done: at(17, day: -2), .hard)
        let fresh = chapter("Spectrum", done: at(17, day: -1), .hard), open = chapter("Calorimetry")
        let all = [fresh, newer, open, old, hard]
        func due(_ b: [Block], day d: Int = 0) -> [String] { Revision.due(all, blocks: b, now: at(9, day: d), calendar: cal).map(\.title) }
        XCTAssertEqual(due([]), ["Force", "Lenses", "Machines"], "hardest first, then the longest wait")
        var b = block(18); b.chapterId = hard.id
        XCTAssertEqual(due([b]), ["Lenses", "Machines"], "the plan has that one")
        b.status = .done
        XCTAssertEqual(due([b]).count, 3)
        XCTAssertEqual(due([], day: 1).count, 4)
        XCTAssertEqual(hard.notToday(at: at(9), cal).daysLeft(at: at(9), cal), 1)
        XCTAssertEqual(old.notToday(at: at(9), cal).daysLeft(at: at(9), cal), 1, "however late it was")
    }

    func testWhatGoesToClaudeForAPlan() {
        let old = chapter("Lenses", done: at(17, day: -9), .medium), hard = chapter("Force", done: at(17), .hard), easy = chapter("Machines", done: at(17), .easy)
        let sameDay = chapter("Spectrum", done: at(17, day: -2), .medium), open = chapter("Calorimetry")
        func list(_ b: [Block] = []) -> [Chapter] { Revision.toPlan([easy, open, sameDay, old, hard], blocks: b, now: at(18), calendar: cal) }
        XCTAssertEqual(list().map(\.title), ["Lenses", "Force", "Spectrum", "Machines"], "soonest first, the harder one first on the same day, and nothing unfinished")
        var b = block(18, day: 2); b.chapterId = hard.id
        XCTAssertEqual(list([b]).map(\.title), ["Lenses", "Spectrum", "Machines"], "that one has a time already")
        XCTAssertNil(open.felt)
        var elsewhere = chapter("Sound"); elsewhere.doneAt = at(9)
        XCTAssertEqual(elsewhere.felt, .medium)

        let text = Revision.request([old, hard, elsewhere], subject: { _ in "Physics" }, note: "Not on Sunday.", now: at(18), calendar: cal).components(separatedBy: "\n")
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.calendar = cal; f.timeZone = cal.timeZone; f.dateFormat = "EEE d MMM"
        XCTAssertEqual(text, ["Please plan when I go over these again.", "- Lenses (Physics): medium, was due \(f.string(from: at(0, day: -5))), 25 min",
                              "- Force (Physics): hard, due \(f.string(from: at(0, day: 2))), 40 min", "- Sound (Physics): medium, due \(f.string(from: at(0, day: 4))), 25 min", "Not on Sunday."])
        XCTAssertTrue(Revision.request([hard], subject: { _ in nil }, now: at(18), calendar: cal).hasPrefix("Please plan when I go over this again.\n- Force: hard"))
    }

    func testRemindersComeOnceADayWhenThereIsRoom() {
        let plan = DaySchedule(settings: Settings(), calendar: cal)
        let a = chapter("Force", done: at(17, day: -2), .hard), b = chapter("Lenses", done: at(17, day: -2), .medium)
        func up(_ busy: [Span] = [], now: Date, _ blocks: [Block] = []) -> [Revision.Reminder] { Revision.reminders([a, b], blocks: blocks, schedule: plan, busy: busy, now: now) }
        let quiet = up(now: at(9))
        XCTAssertEqual(quiet.map(\.at), [at(16), at(16, day: 1), at(16, day: 2), at(16, day: 3), at(16, day: 4)])
        XCTAssertEqual(quiet.map { $0.chapters.map(\.title) }, [["Force"], ["Force"], ["Force", "Lenses"], ["Lenses"], ["Lenses"]], "three days each, then it stops asking")
        XCTAssertEqual(up([Span(start: at(15), end: at(17, 20))], now: at(9)).first?.at, at(17, 30))
        XCTAssertEqual(up([Span(start: at(15), end: at(23))], now: at(9)).first?.at, at(16, day: 1), "no room, no reminder")
        XCTAssertEqual(up(now: at(16, 5)).first?.at, at(16, day: 1), "today's has been")
    }

    // MARK: the logbook

    func testSightingsAreSteadyAndNewFacesComeFirst() {
        let dives = (0..<30).map { dive(nil, at: at(10, day: $0 - 40), minutes: 45) }
        let s = sea([], dives, now: at(10))
        XCTAssertEqual(s, sea([], dives.reversed(), now: at(10)))
        XCTAssertGreaterThan(Set(s.log.compactMap(\.sighting?.name)).count, 12)
        XCTAssertTrue(s.log.allSatisfy { $0.sighting != nil })
        for d in stride(from: 100, to: 14_000, by: 100) { XCTAssertNotNil(Species.sighting(at: d, seed: Seed(1), seen: []), "\(d) m") }
    }

    // MARK: sync

    func testDatesFromPostgres() {
        let want = Date(timeIntervalSince1970: 1_798_076_768)
        for t in ["2026-12-24T01:46:08+00:00", "2026-12-24T01:46:08Z", "2026-12-24 01:46:08+00", "2026-12-24T07:16:08+05:30"] {
            XCTAssertEqual(SyncCodec.date(t), want, t)
        }
        XCTAssertEqual(SyncCodec.date("2026-12-24T01:46:08.83378+00:00")!.timeIntervalSince(want), 0.83378, accuracy: 0.0001)
        XCTAssertEqual(SyncCodec.date(SyncCodec.iso(want)), want)
    }

    func testOnlyChangedColumnsAreSentAndTheyWinUntilSent() throws {
        let old = block(10)
        var mine = old
        mine.title = "Forces, again"
        mine.move(to: at(16), now: Delay.begins)
        let changes = try SyncCodec.changes(from: old, to: mine)
        XCTAssertEqual(Set(changes.keys), ["title", "start_at", "end_at", "push_count", "pushed_at", "moves"])

        var theirs = old
        theirs.title = "Claude's title"
        theirs.note = "Questions 1 to 6"
        let merged = try SyncCodec.merged(Block.self, server: SyncCodec.dictionary(theirs), pending: changes)
        XCTAssertEqual(merged.title, "Forces, again")
        XCTAssertEqual(merged.note, "Questions 1 to 6")
        XCTAssertEqual(merged.pushCount, 1)
    }

    func testClearingAValueIsSent() throws {
        var a = block(10); a.note = "x"; a.subjectId = UUID()
        var b = a; b.note = nil
        let c = try SyncCodec.changes(from: a, to: b)
        XCTAssertTrue(c["note"] is NSNull)
        XCTAssertNil(try SyncCodec.merged(Block.self, server: SyncCodec.dictionary(a), pending: c).note)
    }
}
