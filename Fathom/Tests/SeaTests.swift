import XCTest
@testable import FathomCore

/// A sea for every subject.
final class SeaTests: XCTestCase {
    let t = Realm.opened.addingTimeInterval(86_400), physics = UUID(), math = UUID()

    private func dive(_ subject: UUID?, _ n: Int, _ minutes: Int = 45, from: Date? = nil) -> Session {
        let at = (from ?? t).addingTimeInterval(Double(n) * 7_200)
        return Session(subjectId: subject, title: "x", startedAt: at, endedAt: at.addingTimeInterval(Double(minutes) * 60), focusedSeconds: minutes * 60)
    }

    private func sea(_ s: [Session], _ b: [Block] = [], now: Date? = nil) -> Sea {
        Sea.build(blocks: b, sessions: s, now: now ?? t.addingTimeInterval(90_000_000), calendar: .current, realms: [physics: .forces, math: .numbers])
    }

    func testTheSubjectsHaveTheirOwn() {
        let names = ["Eng Lit", "Eng Lang", "Hindi", "Math", "Physics", "Chemistry", "Biology", "Geography", "History", "Computers"]
        XCTAssertEqual(names.map { Realm.of($0) }, Realm.allCases)
        XCTAssertEqual(["English Literature", "English Language", "English", "Mathematics", "Computer Science", "Art", "Maths"].map { Realm.of($0) }, [.stories, .words, .stories, .numbers, .signals, .verses, .numbers])
        XCTAssertEqual(Realm.of("Zzz", place: 3), Realm.allCases[3])
        XCTAssertEqual(Realm.of("Zzz", place: 13), Realm.allCases[3])
        XCTAssertEqual(Set(Realm.allCases.map(\.name)).count, 10)
    }

    func testADiveTakesYouDownInItsOwnSeaOnly() {
        let s = sea([dive(physics, 0), dive(math, 1, 30), dive(physics, 2, 15), dive(nil, 3, 10)])
        XCTAssertEqual([s.reached(in: physics), s.reached(in: math), s.reached(in: nil), s.reached(in: UUID())], [240, 120, 40, 0])
        XCTAssertEqual(s.reached, 400, "and all of them together")
        XCTAssertEqual(s.log.map(\.seaFrom), [0, 0, 180, 0])
        XCTAssertEqual(s.log.map(\.seaTo), [180, 120, 240, 40])
        XCTAssertEqual(s.log.map(\.to), [180, 300, 360, 400])
    }

    func testStraysOnlyHoldYouUpInTheirOwnSea() {
        let now = t.addingTimeInterval(86_400)
        var b = Block(subjectId: math, startAt: now.addingTimeInterval(7_200), endAt: now.addingTimeInterval(9_900))
        b.pushCount = 2; b.pushedAt = now.addingTimeInterval(-3_600)
        let s = sea([dive(physics, 0), dive(math, 1)], [b], now: now)
        XCTAssertGreaterThan(s.lift(in: math), 0)
        XCTAssertEqual(s.depth(in: math), 180 - s.lift(in: math))
        XCTAssertEqual(s.depth(in: physics), 180)
        XCTAssertEqual(s.strays(in: physics), [])
    }

    func testEverySeaHasItsOwnToFind() {
        for r in Realm.allCases {
            XCTAssertEqual(Species.natives.filter { $0.sea == r }.count, 2, r.rawValue)
            XCTAssertEqual(Set(Ware.all.filter { $0.sea == r }.map(\.slot)), [.hat, .topper], r.rawValue)
        }
        XCTAssertEqual(Set(Species.every.map(\.name)).count, Species.every.count)
        XCTAssertTrue(Ware.all.allSatisfy { $0.sea == nil || $0.isFound })
    }

    func testTheFirstGoodDiveInASeaFindsWhatOnlyLivesThere() {
        let s = sea([dive(physics, 0)])
        XCTAssertEqual(s.log[0].sighting?.sea, .forces)
        XCTAssertEqual(s.log[0].washedUp?.sea, .forces)
        let more = sea((0..<60).map { dive(physics, $0) })
        XCTAssertEqual(Set(more.met.filter { $0.sea != nil }.map(\.name)), Set(Species.natives.filter { $0.sea == .forces }.map(\.name)), "both turn up, and nobody from another sea")
        XCTAssertEqual(Set(more.washedUp.filter { $0.sea != nil }.map(\.key)), Set(Ware.all.filter { $0.sea == .forces }.map(\.key)))
        XCTAssertEqual(Set(more.washedUp.map(\.key)).count, more.washedUp.count, "each once")
        XCTAssertNil(sea([dive(physics, 0, 5)]).log[0].washedUp, "not on a dip")
    }

    func testDivesFromBeforeTheSeasStayAsTheyWere() {
        let old = (0..<30).map { dive(physics, $0, from: Realm.opened.addingTimeInterval(-8_000_000)) }
        let now = Sea.build(blocks: [], sessions: old, now: t, calendar: .current, realms: [physics: .forces]), before = Sea.build(blocks: [], sessions: old, now: t, calendar: .current)
        XCTAssertEqual(now.log.map(\.sighting), before.log.map(\.sighting))
        XCTAssertEqual(now.washedUp, before.washedUp)
        XCTAssertEqual(now.reached(in: physics), 30 * 180, "but they count for how deep it is")
    }

    // MARK: Picking

    func testAChapterThatsOnTheListIsThatLine() {
        var force = Chapter(subjectId: physics), lenses = Chapter(subjectId: physics)
        force.title = "Force"; lenses.title = "Lenses"
        var b = Block(subjectId: physics, startAt: t, endAt: t.addingTimeInterval(3_600))
        b.chapters = [force.id, UUID()]
        XCTAssertEqual(Pick(force, on: Todo.items([b])), Pick(block: b.id, chapter: force.id, subject: physics))
        XCTAssertEqual(Pick(lenses, on: Todo.items([b])), Pick(chapter: lenses.id, subject: physics))
        b.status = .done
        XCTAssertEqual(Pick(force, on: Todo.items([b])), Pick(chapter: force.id, subject: physics), "that line's finished")
    }

    func testOneOfSeveralGetsNothingExtraForPuttingTheBlockOff() throws {
        var b = Block(subjectId: physics, startAt: t, endAt: t.addingTimeInterval(3_600))
        b.pushCount = 3
        var d = Dive(block: b, title: "Force", startedAt: t, plannedMinutes: 45)
        d.part = true
        d.surface(at: t.addingTimeInterval(1_800))
        XCTAssertEqual(d.session(outcome: .done, block: b).bonusM, 0)
        XCTAssertEqual(try JSONDecoder().decode(Dive.self, from: JSONEncoder().encode(d)).part, true)
    }
}
