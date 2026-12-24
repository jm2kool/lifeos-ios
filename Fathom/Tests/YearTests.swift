import XCTest
@testable import FathomCore

final class YearTests: XCTestCase {
    var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "en_US"); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }()
    let physics = Subject(name: "Physics", color: "#5CC8FF"), history = Subject(name: "History", color: "#FFB35C")
    func on(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 10) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d, hour: h))! }
    func on(_ m: Int, _ d: Int) -> Date { on(2026, m, d, 10) }
    func dive(_ at: Date, _ minutes: Int, _ s: Subject? = nil, block: UUID? = nil, pushes: Int = 0) -> Session {
        Session(blockId: block, subjectId: s?.id, title: "Force", startedAt: at, endedAt: at.addingTimeInterval(Double(minutes * 60)), focusedSeconds: minutes * 60, strayPushes: pushes, outcome: .done)
    }
    func year(_ s: [Session], _ b: [Block] = [], in n: Int? = 2026, now: Date? = nil) -> Year {
        let now = now ?? on(12, 28)
        return Year(n, log: Sea.build(blocks: b, sessions: s, now: now, calendar: cal).log, blocks: b, subjects: [physics, history], title: { $0.title }, now: now, calendar: cal)
    }
    func log(_ s: [Session]) -> [Sea.Entry] { Sea.build(blocks: [], sessions: s, now: on(12, 28), calendar: cal).log }

    func testNothingAndOneDive() {
        XCTAssertEqual(year([]).pages, [])
        let y = year([dive(on(3, 3), 10)])
        XCTAssertEqual(y.pages, [.hours, .reached, .poster], "nothing to say about the rest")
        XCTAssertEqual(y.fact, "One dive. Everything deep starts with one.")
        XCTAssertEqual(y.reached, 40)
    }

    func testAWholeYear() {
        let kept = Block(title: "Lenses", startAt: on(5, 2), endAt: on(5, 3), status: .done, pushCount: 5)
        let loose = Block(title: "Essay", startAt: on(12, 27), endAt: on(2026, 12, 28, 9), pushCount: 5)
        let s = [dive(on(2025, 11, 1), 240, history), dive(on(5, 2), 45, physics, block: kept.id, pushes: 3), dive(on(2026, 5, 3, 18), 90, history), dive(on(2026, 6, 1, 18), 45, physics), dive(on(2026, 6, 2, 18), 45, physics)]
        let y = year(s, [kept, loose])
        XCTAssertEqual(y.pages, Year.Page.allCases)
        XCTAssertEqual(y.seconds, 225 * 60)
        XCTAssertEqual(y.dives, 4)
        XCTAssertEqual(y.sunk, 900)
        XCTAssertEqual(y.reached, 1_860, "last year's metres still hold")
        XCTAssertEqual(y.deepest?.minutes, 90)
        XCTAssertEqual(y.stray?.id, kept.id, "a friend wins over one that's still at large")
        XCTAssertEqual(y.stray?.pushes, 5)
        XCTAssertEqual(y.favourite?.name, "Physics")
        XCTAssertEqual(y.favourite?.share ?? 0, 0.6, accuracy: 0.001)
        XCTAssertEqual(y.when?.part, .evening)
        XCTAssertEqual(y.when.map { $0.bars[$0.best].name }, "May")
        XCTAssertFalse(y.soFar)
        XCTAssertEqual(y.star?.from, y.met.map(\.from).max())
        XCTAssertTrue(year(s, now: on(12, 14)).soFar)
        XCTAssertEqual(year(s, in: nil).dives, 5)
    }

    func testWhichYear() {
        let old = (1...3).map { dive(on(2025, 12, $0), 30) }, new = (1...3).map { dive(on(2026, 1, $0), 30) }
        XCTAssertFalse(Year.pick(log(Array(new.prefix(2))), now: on(3, 1), calendar: cal).any)
        XCTAssertEqual(Year.pick(log(old + new), now: on(1, 20), calendar: cal).number, 2025)
        XCTAssertEqual(Year.pick(log(old + new), now: on(2, 1), calendar: cal).number, 2026)
        XCTAssertEqual(Year.pick(log(old + new.prefix(1)), now: on(2, 1), calendar: cal).number, 2025)
        let split = Year.pick(log(Array(old.prefix(2) + new.prefix(1))), now: on(2, 1), calendar: cal)
        XCTAssertTrue(split.any); XCTAssertNil(split.number)
    }

    func testItsOnlyMentionedRoundNewYear() {
        let l = log((1...3).map { dive(on(2026, 12, $0), 30) })
        XCTAssertNil(Year.news(l, now: on(12, 25), calendar: cal))
        XCTAssertEqual(Year.news(l, now: on(12, 26), calendar: cal), 2026)
        XCTAssertEqual(Year.news(l, now: on(2027, 1, 10), calendar: cal), 2026)
        XCTAssertNil(Year.news(l, now: on(2027, 1, 11), calendar: cal))
        XCTAssertNil(Year.news(Array(l.prefix(2)), now: on(12, 30), calendar: cal))
    }

    func testTheOddFactIsKind() {
        XCTAssertEqual(Year.fact([dive(on(3, 1), 30), dive(on(3, 12), 30)]), "Once, you came back after 10 days. The sea hadn't gone anywhere.")
        XCTAssertEqual(Year.fact((1...3).map { dive(on(3, $0), 10) }), "3 dives were under 20 minutes. Together they're 120 m.")
        XCTAssertEqual(Year.fact((1...3).map { dive(on(3, $0), 40) }), "You never wandered off mid-dive. Not once.")
    }

    func testCompared() {
        XCTAssertEqual(Year.compared(3_900), "as deep as the Titanic")
        XCTAssertEqual(Year.compared(4), "further than most people ever swim down")
    }
}
