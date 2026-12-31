import XCTest
@testable import FathomCore

/// Done with a chapter mid-dive, and on to the next.
final class LegTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_800_000_000)
    func at(_ minutes: Double) -> Date { t.addingTimeInterval(minutes * 60) }
    func block(_ start: Date? = nil) -> Block { var b = Block(title: "Force", startAt: start ?? t, endAt: (start ?? t).addingTimeInterval(2700)); b.chapters = [UUID()]; return b }

    /// 20 minutes on the first, 15 on the second, and the rest on the last.
    private func through(planned: Int = 45, kit: Gear.Kit? = nil, heavy: Bool = false, onTime: Bool = false) -> (Dive, [Session]) {
        let b = block()
        var d = Dive(block: b, title: "Force", startedAt: t, plannedMinutes: planned), done: [Session] = []
        d.kit = kit
        if heavy { d.heavy = true }
        if onTime { d.onTime = true }
        for m in [20.0, 35] {
            let s = d.finishedLeg(at: at(m), block: done.isEmpty ? b : nil)
            XCTAssertNotNil(s)
            s.map { done.append($0) }
            d.moveOn(at: at(m), counted: true)
        }
        return (d, done)
    }

    func testTheClockCarriesOnAndEachKeepsItsOwnTime() {
        var (d, s) = through()
        XCTAssertEqual(d.phase, .down)
        XCTAssertEqual(d.remaining(at: at(35)), 600, accuracy: 0.1)
        XCTAssertTrue(d.arriveIfDone(at: at(45)))
        XCTAssertEqual(d.breakMinutes(at: at(45)), Rules.breakMinutes(seconds: 45 * 60), "the break is for all of it")
        s.append(d.session(outcome: .done, block: nil))
        XCTAssertEqual(s.map(\.focusedSeconds), [1200, 900, 600])
        XCTAssertEqual(s.map(\.plannedMinutes), [20, 15, 10])
        XCTAssertEqual(s.map(\.diveSeconds), [0, 0, 2700])
        XCTAssertEqual(s.map(\.startedAt), [t, at(20), at(35)])
        XCTAssertEqual(s.map(\.endedAt), [at(20), at(35), at(45)])
        XCTAssertEqual(Set(s.map(\.id)).count, 3)
        XCTAssertEqual(s[2].id, d.id)
        XCTAssertEqual(s.dropLast().map(\.id), d.earlier)
        XCTAssertEqual(s.map(\.bonusM), [60, 0, 0], "on the bell once")
    }

    func testItAddsUpToTheSameDive() {
        var kit = Gear.Kit()
        kit.sink = 20; kit.deep = 10; kit.coins = 10
        for (planned, heavy) in [(90, false), (0, false), (0, true)] {
            var (d, s) = through(planned: planned, kit: kit, heavy: heavy, onTime: true)
            d.surface(at: at(80))
            s.append(d.session(outcome: .done, block: nil))
            var one = Dive(block: block(), title: "Force", startedAt: t, plannedMinutes: planned)
            one.kit = kit; one.heavy = heavy; one.onTime = true
            one.surface(at: at(80))
            let whole = one.session(outcome: .done, block: block())
            XCTAssertEqual(s.reduce(0) { $0 + $1.metres }, whole.metres, "\(planned) \(heavy)")
            XCTAssertEqual(s.reduce(0) { $0 + ($1.gear?.dollars ?? 0) }, whole.gear?.dollars)
            XCTAssertEqual(s.compactMap(Light.init).map(\.seconds), planned == 0 ? [4800] : [], "one light, for all of it")
        }
    }

    func testTheDepthDoesNotJump() {
        for planned in [90, 0] {
            var d = Dive(title: "Force", startedAt: t, plannedMinutes: planned, fromDepth: 100)
            d.carriesOn = true
            let was = d.depth(at: at(40)), s = d.finishedLeg(at: at(40), block: nil)!
            d.moveOn(at: at(40), counted: true)
            d.fromDepth = 100 + s.metres
            XCTAssertEqual(d.depth(at: at(40)), was)
            XCTAssertGreaterThan(d.depth(at: at(41)), was)
        }
    }

    func testWanderingBelongsToItsOwnChapter() {
        var d = Dive(title: "Force", startedAt: t, plannedMinutes: 60)
        d.wander(since: at(5)); d.comeBack(at: at(7))
        let a = d.finishedLeg(at: at(20), block: nil)!
        d.moveOn(at: at(20), counted: true)
        d.surface(at: at(40))
        let b = d.session(outcome: .done, block: nil)
        XCTAssertEqual([a.driftCount, a.driftSeconds, a.focusedSeconds], [1, 120, 18 * 60])
        XCTAssertEqual([b.driftCount, b.driftSeconds, b.focusedSeconds], [0, 0, 20 * 60])
    }

    func testHardlyBegun() {
        var d = Dive(block: block(), title: "Force", startedAt: t, plannedMinutes: 45)
        XCTAssertNil(d.finishedLeg(at: at(0.2), block: nil), "nothing worth keeping yet")
        d.moveOn(at: at(0.2), counted: false)
        XCTAssertNil(d.leg)
        let s = d.finishedLeg(at: at(20), block: nil)!
        XCTAssertEqual(s.focusedSeconds, 1200, "its seconds went to the next one")
        d.moveOn(at: at(20), counted: true)
        d.blockId = UUID()
        d.surface(at: at(20.2))
        XCTAssertEqual(d.endsBefore, s.id)
        d.end(with: s)
        XCTAssertFalse(d.asksIfDone, "that one's finished already")
        XCTAssertEqual(d.blockId, s.blockId)
        XCTAssertEqual(d.last(s).diveSeconds, 1212)
        XCTAssertEqual(d.last(d.last(s)), d.last(s), "once is enough")
    }

    func testTakingItBack() {
        let b = block()
        var d = Dive(block: b, title: "Force", startedAt: t, plannedMinutes: 45, strayPushes: 2, fromDepth: 7)
        let was = d
        d.moveOn(at: at(20), counted: true)
        (d.blockId, d.title, d.fromDepth) = (nil, "Lenses", 90)
        d.goBack(to: was)
        XCTAssertEqual(d, was, "and the clock never stopped")
        XCTAssertEqual(d.focused(at: at(21)), 21 * 60, accuracy: 0.1)
    }

    func testAnOldDiveStillOpens() throws {
        var d = Dive(title: "Force", startedAt: t, plannedMinutes: 45)
        XCTAssertFalse(String(data: try JSONEncoder().encode(d), encoding: .utf8)!.contains("leg"))
        d.moveOn(at: at(20), counted: true)
        XCTAssertEqual(try JSONDecoder().decode(Dive.self, from: JSONEncoder().encode(d)), d)
        XCTAssertNil(Dive(title: "Paper", startedAt: t, plannedMinutes: 45).leg)
    }

    func testAPastPaperIsOneThing() {
        var d = Dive(title: "Past paper", startedAt: t, plannedMinutes: 45)
        d.testId = UUID()
        XCTAssertNil(d.finishedLeg(at: at(20), block: nil))
    }

    func testTheNextOne() {
        var two = block(), one = block(at(60)), old = block(at(-2000))
        two.chapters = [UUID(), UUID()]
        let list = Todo.items([two, one, old])
        XCTAssertEqual(Pick(list[0]).next(in: list), Pick(list[1]), "the other one in the block")
        XCTAssertEqual(Pick(list[1]).next(in: list), Pick(list[2]))
        XCTAssertEqual(Pick(two).next(in: list), Pick(list[2]), "the whole block does both")
        XCTAssertEqual(Pick(list[3]).next(in: list), Pick(list[0]), "round to what was left out")
        XCTAssertEqual(Pick(chapter: UUID()).next(in: list), Pick(list[0]), "one that wasn't on the list")
        XCTAssertNil(Pick(one).next(in: Todo.items([one])))
        one.status = .done; old.status = .done
        XCTAssertNil(Pick(two).next(in: Todo.items([two, one, old])))
    }

    func testTheSeaCountsItOnce() {
        var (d, s) = through()
        d.surface(at: at(45))
        s.append(d.session(outcome: .done, block: nil))
        let sea = Sea.build(blocks: [], sessions: s, now: at(50), calendar: .current)
        XCTAssertEqual(sea.minutesToday, 45)
        XCTAssertEqual(sea.log.dropLast().compactMap(\.sighting).count, 0, "whoever turns up is at the end")
        XCTAssertNotNil(sea.log.last?.sighting)
        let year = Year(nil, log: sea.log, blocks: [], subjects: [], title: \.title, now: at(50), calendar: .current)
        XCTAssertEqual(year.dives, 1)
        XCTAssertEqual(year.seconds, 2700)
    }
}
