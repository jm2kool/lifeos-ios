import XCTest
@testable import FathomCore

/// Today in another order: the times that come out of it.
final class ReorderTests: XCTestCase {
    private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }()
    private func at(_ h: Int, _ m: Int = 0) -> Date { cal.date(from: DateComponents(year: 2030, month: 1, day: 7, hour: h, minute: m))! }
    private func block(_ name: String, _ h: Int, _ m: Int = 0, _ minutes: Double = 45, _ status: Block.Status = .planned) -> Block {
        Block(title: name, startAt: at(h, m), endAt: at(h, m).addingTimeInterval(minutes * 60), status: status)
    }
    private var schedule: DaySchedule {
        var s = Settings()
        s.meals = [Meal(name: "Lunch", start: "13:00", end: "14:00")]
        s.dayStart = "07:00"; s.dayEnd = "22:00"
        return DaySchedule(settings: s, calendar: cal)
    }

    /// Drags one to a place in the list, checks nothing clashes, and says when each one starts.
    private func drag(_ i: Int, to j: Int, _ blocks: [Block], events: [Span] = [], now: Date? = nil, file: StaticString = #filePath, line: UInt = #line) -> [String]? {
        var order = blocks.map(\.id)
        order.insert(order.remove(at: i), at: j)
        guard let moves = Reorder.moves(blocks[i].id, order: order, blocks: blocks, events: events, schedule: schedule, now: now ?? at(8)) else { return nil }
        let after = blocks.map { b -> Block in
            var b = b
            if let m = moves.first(where: { $0.block.id == b.id }) { let long = b.duration; b.startAt = m.to; b.endAt = m.to.addingTimeInterval(long) }
            return b
        }.sorted { $0.startAt < $1.startAt }
        let live = after.filter { $0.status == .planned }
        for (a, b) in zip(live, live.dropFirst()) { XCTAssertLessThanOrEqual(a.endAt, b.startAt, "\(a.title) runs into \(b.title)", file: file, line: line) }
        for m in moves {
            let s = Span(start: m.to, end: m.to.addingTimeInterval(m.block.duration))
            for t in events + schedule.meals(on: at(8)).map(\.span) { XCTAssertFalse(s.overlaps(t), "\(m.block.title) lands on something", file: file, line: line) }
        }
        let f = DateFormatter()
        f.timeZone = cal.timeZone; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "H:mm"
        return after.map { "\($0.title) \(f.string(from: $0.startAt))" }
    }

    func testTheSameLengthSwapsTimes() {
        let d = [block("A", 9), block("B", 11), block("C", 16), block("D", 18)]
        XCTAssertEqual(drag(2, to: 0, d), ["C 9:00", "A 11:00", "B 16:00", "D 18:00"])
        XCTAssertEqual(drag(0, to: 2, d), ["B 9:00", "C 11:00", "A 16:00", "D 18:00"])
        XCTAssertEqual(drag(1, to: 1, d), ["A 9:00", "B 11:00", "C 16:00", "D 18:00"])
    }

    func testDifferentLengthsKeepTheBreaksAndEndWhenTheyDid() {
        XCTAssertEqual(drag(1, to: 0, [block("Long", 9, 0, 90), block("Short", 11, 0, 30), block("Next", 11, 45)]), ["Short 9:00", "Long 10:00", "Next 11:45"])
    }

    func testLunchStaysFree() {
        // The long one doesn't fit before lunch, so it waits until after.
        XCTAssertEqual(drag(1, to: 0, [block("Short", 12, 30, 30), block("Long", 14, 0, 60)]), ["Long 14:00", "Short 15:00"])
        // The half hour between them is split by lunch, and they still end at 14:45.
        XCTAssertEqual(drag(1, to: 0, [block("Short", 12, 0, 30), block("Long", 14, 0, 45)]), ["Long 12:00", "Short 14:15"])
    }

    func testTheCalendarStaysFree() {
        let swim = Span(start: at(17), end: at(18, 10))
        XCTAssertEqual(drag(0, to: 1, [block("A", 16, 0, 60), block("B", 18, 10, 30)], events: [swim]), ["B 16:00", "A 18:10"])
    }

    func testBreaksShrinkBeforeAnythingElseIsPushed() {
        let d = [block("A", 9, 0, 30), block("B", 12, 0, 60), block("C", 14, 0, 30)]
        // B takes 9:00 and the long break stays. After that there's no room for A before lunch, so the break gets shorter.
        XCTAssertEqual(drag(1, to: 0, d), ["B 9:00", "A 12:30", "C 14:00"])
        XCTAssertEqual(drag(1, to: 0, d, events: [Span(start: at(12, 15), end: at(13))]), ["B 9:00", "A 10:05", "C 14:00"])
    }

    func testTheNextOnesMoveAlongOnlyWhenTheyMust() {
        // Lunch is in the way of the long one, so the short one is pushed on to where Next was.
        XCTAssertEqual(drag(1, to: 0, [block("Short", 12, 30, 30), block("Long", 14, 0, 60), block("Next", 15, 0, 30), block("Late", 18)]),
                       ["Long 14:00", "Short 15:00", "Next 15:30", "Late 18:00"])
    }

    func testNothingStartsInThePast() {
        // A has begun already. What's put before it starts now.
        XCTAssertEqual(drag(1, to: 0, [block("A", 10), block("B", 11)], now: at(10, 12)), ["B 10:15", "A 11:15"])
    }

    func testOneThatSlippedByComesBackIn() {
        let d = [block("Slipped", 8, 0, 30), block("A", 11), block("B", 16)]
        XCTAssertEqual(drag(0, to: 1, d, now: at(9, 2)), ["A 11:00", "Slipped 11:45", "B 16:00"])
        XCTAssertEqual(drag(0, to: 2, d, now: at(9, 2)), ["A 11:00", "B 16:00", "Slipped 16:45"])
        // Nothing goes before it, because that time is over.
        XCTAssertEqual(drag(1, to: 0, d, now: at(9, 2)), ["Slipped 8:00", "A 11:00", "B 16:00"])
        XCTAssertEqual(drag(2, to: 0, d, now: at(9, 2)), ["Slipped 8:00", "B 11:00", "A 16:00"])
    }

    func testFinishedOnesDoNotCount() {
        let d = [block("A", 9), block("Done", 10, 0, 45, .done), block("B", 11)]
        XCTAssertEqual(drag(0, to: 1, d), ["A 9:00", "Done 10:00", "B 11:00"], "past a finished one is where it was")
        XCTAssertEqual(drag(2, to: 0, d), ["B 9:00", "Done 10:00", "A 11:00"])
        XCTAssertEqual(drag(1, to: 0, d), ["A 9:00", "Done 10:00", "B 11:00"])
    }

    func testNoRoomChangesNothing() {
        XCTAssertNil(drag(0, to: 1, [block("Slipped", 8, 0, 60), block("A", 21)], now: at(9, 30)))
    }

    /// Puts one somewhere else by itself, and says what moved along.
    private func put(_ i: Int, at start: Date, _ blocks: [Block], events: [Span] = []) -> [String] {
        var b = blocks[i]
        let long = b.duration
        b.startAt = start; b.endAt = start.addingTimeInterval(long)
        let f = DateFormatter()
        f.timeZone = cal.timeZone; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "H:mm"
        return Reorder.room(for: b, among: blocks, events: events, schedule: schedule, now: at(8)).map { "\($0.block.title) \(f.string(from: $0.to))" }
    }

    func testANudgePushesWhatItRunsInto() {
        let d = [block("A", 9), block("B", 9, 45), block("C", 10, 30), block("D", 11, 20)]
        XCTAssertEqual(put(0, at: at(9, 5), d), ["B 9:50", "C 10:35"], "D still fits")
        XCTAssertEqual(put(0, at: at(9, 10), d), ["B 9:55", "C 10:40", "D 11:25"])
        XCTAssertEqual(put(3, at: at(11, 30), d), [], "nothing's after it")
        XCTAssertEqual(put(3, at: at(10), d), ["B 10:45", "C 11:30"], "it stays where it was put")
    }

    func testANudgeStepsOverWhatsTaken() {
        XCTAssertEqual(put(0, at: at(11, 25), [block("A", 11, 15), block("B", 12, 0, 60), block("C", 14, 30)]), ["B 14:00", "C 15:00"], "lunch stays free")
        let swim = Span(start: at(17), end: at(18, 10))
        XCTAssertEqual(put(0, at: at(15, 40), [block("A", 15, 30), block("B", 16, 15)], events: [swim]), ["B 18:10"])
        XCTAssertEqual(put(0, at: at(9, 10), [block("A", 9), block("Done", 9, 45, 45, .done), block("B", 10, 30)]), [], "what's done doesn't count")
    }

    /// Dropped onto another block in Days, with no gap anywhere to slide into.
    func testDroppedOntoAnotherTakesItsPlace() {
        let d = [block("A", 9), block("B", 9, 45), block("C", 10, 30)], now = at(8)
        func drop(_ i: Int, at time: Date, now: Date) -> [Date]? {
            Reorder.under(d[i].id, at: time, blocks: d, now: now).flatMap { Reorder.moves(d[i].id, onto: $0.id, blocks: d.reversed(), events: [], schedule: schedule, now: now) }?
                .sorted { $0.block.startAt < $1.block.startAt }.map(\.to)
        }
        XCTAssertEqual(drop(0, at: at(10), now: now), [at(9, 45), at(9)], "down onto the next one")
        XCTAssertEqual(drop(1, at: at(9, 10), now: now), [at(9, 45), at(9)], "and up onto the one before")
        XCTAssertEqual(drop(2, at: at(9, 10), now: now), [at(9, 45), at(10, 30), at(9)])
        XCTAssertNil(drop(0, at: at(9, 20), now: now), "its own time")
        XCTAssertNil(drop(0, at: at(12), now: now), "nothing's there")
        XCTAssertNil(drop(2, at: at(9, 10), now: at(9, 50)), "that one's over")
    }

    /// Any day at all, dragged any way: nothing clashes, and it ends up in the order it was put in.
    func testAnyDay() {
        var g = Seed(20_300_107)
        for _ in 0..<1500 {
            var blocks: [Block] = [], t = at(7).addingTimeInterval(Double(g.next() % 12) * 600)
            let now = at(7).addingTimeInterval(Double(g.next() % 60) * 733)
            let events = [Span(start: at(17, 10), end: at(17, 10).addingTimeInterval(Double(1 + g.next() % 9) * 600))]
            for i in 0..<(2 + Int(g.next() % 6)) {
                let long = Double(15 + 5 * (g.next() % 16)) * 60
                if let s = schedule.free(on: at(8), length: long, busy: events + blocks.map(\.span)).first(where: { $0.end.timeIntervalSince(max($0.start, t)) >= long }).map({ max($0.start, t) }) {
                    blocks.append(Block(title: "\(i)", startAt: s, endAt: s.addingTimeInterval(long)))
                    t = s.addingTimeInterval(long + Double(g.next() % 8) * 300)
                }
            }
            guard blocks.count > 1 else { continue }
            let i = Int(g.next() % UInt64(blocks.count)), j = Int(g.next() % UInt64(blocks.count))
            guard let after = drag(i, to: j, blocks, events: events, now: now) else { continue }
            var want = blocks.map(\.title)
            want.insert(want.remove(at: i), at: j)
            let past = Set(blocks.filter { $0.endAt <= now }.map(\.title)), names = after.map { String($0.prefix { $0 != " " }) }
            if past.isEmpty { XCTAssertEqual(names, want) }
        }
    }
}

final class TellTests: XCTestCase {
    func testItSaysExactlyWhatChanged() {
        let c = Calendar.current
        func at(_ h: Int, _ m: Int = 0) -> Date { c.date(from: DateComponents(year: 2027, month: 1, day: 5, hour: h, minute: m))! }
        let a = Span(start: at(16), end: at(16, 45)), b = Span(start: at(18, 5), end: at(18, 50))
        XCTAssertEqual(Tell.moved("Force (Physics)", from: a, to: b), "Moved: Force (Physics), from Tue 5 Jan 16:00-16:45 to Tue 5 Jan 18:05-18:50.")
        XCTAssertEqual(Tell.ticked("Force (Physics)", a, at: at(16, 20)), "Ticked off: Force (Physics), planned for Tue 5 Jan 16:00-16:45. Done at 16:20.")
        XCTAssertEqual(Tell.ticked("Force", at: at(16, 20)), "Ticked off: Force, which wasn't planned. Done on Tue 5 Jan at 16:20.")
        let ask = Ask(message: Tell.request([Tell.unticked("Force", a)]))
        XCTAssertTrue(ask.isTelling)
        XCTAssertTrue(ask.message.contains("\n- Not done after all: Force, Tue 5 Jan 16:00-16:45."))
        XCTAssertFalse(Ask(message: Todo.request(["Force"])).isTelling)
    }
}
