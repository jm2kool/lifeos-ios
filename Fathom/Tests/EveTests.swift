import XCTest
@testable import FathomCore

final class EveTests: XCTestCase {
    var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }()
    lazy var day = cal.date(from: DateComponents(year: 2026, month: 12, day: 24))!
    let physics = UUID(), history = UUID()
    func at(_ h: Int, _ m: Int = 0, day d: Int = 0) -> Date { day.addingTimeInterval(Double(d * 86_400 + h * 3600 + m * 60)) }
    func exam(_ h: Int, _ m: Int = 0, day d: Int = 1, on: [UUID] = []) -> Exam { Exam(subjectId: physics, title: "Midterm", heldAt: at(h, m, day: d), chapterIds: on) }
    func eve(_ e: [Exam], _ now: Date) -> Eve? { Eve.find(e, now: now, calendar: cal) }
    func clock(_ d: Date) -> String { let c = cal.dateComponents([.day, .hour, .minute], from: d); return String(format: "%d %02d:%02d", c.day!, c.hour!, c.minute!) }

    func testItsOnlyTheEveningBeforeUntilTheTestBegins() {
        let e = [exam(9)]
        XCTAssertNil(eve(e, at(16, 59)))
        XCTAssertEqual(eve(e, at(17))?.phase, .evening)
        XCTAssertEqual(eve(e, at(22, 29))?.phase, .evening)
        XCTAssertEqual(eve(e, at(22, 30))?.phase, .late)
        XCTAssertEqual(eve(e, at(3, 59, day: 1))?.phase, .late)
        XCTAssertEqual(eve(e, at(4, day: 1))?.phase, .morning)
        XCTAssertEqual(eve(e, at(8, 59, day: 1))?.phase, .morning)
        XCTAssertNil(eve(e, at(9, day: 1)))
        XCTAssertNil(eve([exam(9, day: 2)], at(20)), "not two nights before")
    }

    func testDoneOrDeletedAndItGoesAway() {
        var done = exam(9), gone = exam(9)
        done.doneAt = at(12); gone.deletedAt = at(12)
        XCTAssertNil(eve([done, gone], at(20)))
    }

    func testBedtime() {
        XCTAssertEqual(clock(Eve.bedtime(for: at(8, 45, day: 1), cal)), "24 22:15")
        XCTAssertEqual(clock(Eve.bedtime(for: at(9, day: 1), cal)), "24 22:30")
        XCTAssertEqual(clock(Eve.bedtime(for: at(6, day: 1), cal)), "24 21:00", "up at half past five at the earliest")
        XCTAssertEqual(clock(Eve.bedtime(for: at(14, day: 1), cal)), "24 23:00")
    }

    func testTwoTestsShareOneNight() {
        let e = [exam(13), exam(8, 45)]
        XCTAssertEqual(eve(e, at(18))?.tests.map(\.heldAt), [at(8, 45, day: 1), at(13, day: 1)])
        XCTAssertEqual(eve(e, at(10, day: 1))?.tests.count, 1, "the second one's still to come")
        let n = Eve.nextBed(e + [exam(9, day: 5)], now: at(10), calendar: cal)
        XCTAssertEqual(n.map { clock($0.at) }, "24 22:15")
        XCTAssertEqual(eve([exam(9), exam(9, day: 0)], at(8))?.phase, .morning, "today's comes before tomorrow's")
    }

    private func chapter(_ s: UUID, _ e: Effort?, _ days: Int = 5) -> Chapter {
        var c = Chapter(subjectId: s)
        c.effort = e; c.doneAt = e == nil ? nil : at(10, day: -days)
        return c
    }

    func testHardOnesFirstThenMediumAndTestsTakeTurns() {
        let h = (0..<5).map { chapter(physics, .hard, 9 - $0) }, m = chapter(physics, .medium), none = chapter(physics, nil), other = chapter(history, .medium), easy = chapter(history, .easy)
        let all = h + [m, none, other, easy]
        XCTAssertEqual(eve([exam(9, on: h.map(\.id) + [m.id])], at(18))?.chapters(all).map(\.id), h.prefix(4).map(\.id))
        XCTAssertEqual(eve([exam(9, on: [m.id, none.id])], at(18))?.chapters(all).map(\.id), [m.id])
        XCTAssertEqual(eve([exam(9, on: [none.id])], at(18))?.chapters(all), [])
        XCTAssertEqual(eve([exam(9), exam(12, on: [other.id, easy.id])], at(18))?.chapters(all).map(\.id), [h[0].id, other.id, h[1].id, h[2].id])
    }

    func testTheBag() {
        var e = Eve(phase: .evening, tests: [exam(9), exam(12)], bed: at(22))
        XCTAssertEqual(e.pack(nil) { _ in "History" }, Eve.usual)
        XCTAssertEqual(e.pack(nil) { _ in "Physics" }, Eve.usual + ["Calculator"])
        XCTAssertEqual(e.pack(["Sandwich"]) { _ in "Physics" }, ["Sandwich"])
        e.tests = e.packing("A watch")
        XCTAssertEqual(e.tests.map(\.packed), [["A watch"], ["A watch"]])
        e.tests = e.packing("A watch")
        XCTAssertEqual(e.packed, [])
    }
}
