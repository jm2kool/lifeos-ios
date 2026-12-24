import XCTest
@testable import FathomCore

/// How brightly a chapter glows, and what the log says about a day.
final class ReefTests: XCTestCase {
    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Kolkata")!; return c }
    /// Day 0 is Monday 7 January 2030.
    private func at(_ h: Int, _ m: Int = 0, day: Int = 0) -> Date { cal.date(from: DateComponents(year: 2030, month: 1, day: 7 + day, hour: h, minute: m))! }
    private let subject = UUID()
    private func id(_ n: Int) -> UUID { UUID(uuid: (UInt8(n % 251), UInt8(n / 251), 3, 4, 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7)) }
    private func chapter(_ n: Int = 1, _ e: Effort = .medium, day: Int = 0, _ title: String = "Force") -> Chapter { Chapter(id: id(n), subjectId: subject, title: title).goneOver(e, at: at(10, day: day)) }

    // MARK: Glow

    func testItFadesGentlyAndNeverGoesOut() {
        let c = chapter()
        func glow(_ d: Int, _ h: Int = 10) -> Double { Reef.glow(c, at: at(h, day: d), cal) }
        XCTAssertEqual(glow(0), 1, accuracy: 0.001)
        XCTAssertGreaterThan(glow(1), 0.85, "the first day costs almost nothing")
        XCTAssertEqual(glow(4, 0), Reef.whenDue, accuracy: 0.001, "dim on the day it's due")
        XCTAssertGreaterThan(glow(400), Reef.floor - 0.001, "but never out")
        let all = (0..<200).map { glow($0 / 8, ($0 % 8) * 3) }.dropFirst(4)
        XCTAssertTrue(zip(all, all.dropFirst()).allSatisfy { $0 >= $1 }, "only ever dimmer")
        XCTAssertTrue(zip(all, all.dropFirst()).allSatisfy { $0 - $1 < 0.1 }, "and never all at once")
    }

    func testALongGapFadesSlower() {
        var slow = chapter()
        slow.gapDays = 35
        XCTAssertGreaterThan(Reef.glow(slow, at: at(10, day: 4), cal), Reef.glow(chapter(), at: at(10, day: 4), cal) + 0.4)
    }

    func testBudsAndRest() {
        let bud = Chapter(subjectId: subject, title: "New"), c = chapter()
        XCTAssertEqual(Reef.state(bud, tests: [], at: at(12), cal), .bud)
        let test = Exam(subjectId: subject, title: "Test", heldAt: at(9, day: 3), chapterIds: [c.id])
        XCTAssertEqual(Reef.state(c, tests: [test], at: at(12, day: 1), cal), .alive, "the test is still ahead")
        XCTAssertLessThan(Reef.glow(c, tests: [test], at: at(8, day: 3), cal), 0.7, "so it still fades")
        XCTAssertEqual(Reef.state(c, tests: [test], at: at(12, day: 3), cal), .resting)
        XCTAssertEqual(Reef.glow(c, tests: [test], at: at(12, day: 90), cal), Reef.resting, "the same calm light for good")
        XCTAssertEqual(Reef.state(c.goneOver(.easy, at: at(12, day: 5)), tests: [test], at: at(13, day: 5), cal), .alive, "wanted again")
    }

    func testItOnlyLightsUpOnce() {
        XCTAssertTrue(Reef.isNews(at(10), seen: nil, at: at(12)))
        XCTAssertFalse(Reef.isNews(at(10), seen: at(10), at: at(12)))
        XCTAssertTrue(Reef.isNews(at(10, day: 4), seen: at(10), at: at(12, day: 5)))
        XCTAssertFalse(Reef.isNews(at(10), seen: nil, at: at(12, day: 20)), "old news")
        XCTAssertFalse(Reef.isNews(nil, seen: nil, at: at(12)))
    }

    func testThereIsRoomForEverything() {
        for n in [0, 1, 2, 5, 9, 13, 40, 120] { for named in [true, false] {
            let p = Reef.plot((0..<n).map(id), unit: 50, named: named)
            XCTAssertEqual(p.spots.count, n)
            XCTAssertTrue(p.spots.allSatisfy { $0.x > 25 && $0.x < p.width - 25 && $0.tier < p.tiers }, "\(n)")
            for (i, a) in p.spots.enumerated() { for b in p.spots[(i + 1)...] where a.tier == b.tier { XCTAssertGreaterThan(abs(a.x - b.x), 50, "\(n): not on top of each other") } }
        } }
        XCTAssertEqual(Reef.plot([id(1), id(2)], unit: 50, named: true), Reef.plot([id(1), id(2)], unit: 50, named: true))
    }

    func testTheSceneFindsWhatYouTouch() {
        let s = ReefScene(whole: true)
        let corals = (0..<40).map { Reef.Coral(id: id($0), name: "\($0)", state: $0 % 5 == 0 ? .bud : .alive, glow: 0.5) }
        var lit: [UUID] = []
        s.bloomed = { lit.append($0.id) }
        var patch = Reef.Patch(id: subject, name: "Physics", color: "#5CC8FF", corals: corals)
        s.show([patch], size: Pt(390, 844), now: at(12))
        for c in corals { let p = s.place(of: c.id)!; XCTAssertEqual(s.coral(at: p + Pt(0, -8)), c.id) }
        XCTAssertNil(s.coral(at: Pt(200, 60)), "open water")
        patch.corals[0].state = .alive; patch.corals[0].glow = 1; patch.corals[0].last = at(11)
        s.show([patch], size: Pt(390, 844), now: at(12))
        for _ in 0..<300 { s.step(1 / 60) }
        XCTAssertEqual(lit, [id(0)], "the one that opened, once")
    }

    // MARK: The log

    private func session(_ n: Int, day: Int, _ h: Int = 15, minutes: Int = 10, pushes: Int = 0, block: UUID? = nil, chapter: UUID? = nil) -> Session {
        Session(id: id(n), blockId: block, subjectId: subject, chapterId: chapter, title: "Force", startedAt: at(h, day: day), endedAt: at(h, minutes, day: day), focusedSeconds: minutes * 60, strayPushes: pushes, outcome: .done)
    }
    private func log(_ b: Book, day: Int, _ h: Int = 21) -> [CaptainsLog.Entry] {
        let now = at(h, day: day)
        return CaptainsLog.entries(b, Sea.build(blocks: b.blocks, sessions: b.sessions, now: now, calendar: cal), now: now, calendar: cal)
    }

    func testADayWithAStray() {
        var b = Book()
        b.sessions = [session(1, day: 0), session(2, day: 1), session(3, day: 1, 17, pushes: 2, block: id(50))]
        let lines = log(b, day: 1)
        XCTAssertEqual(lines.count, 2)
        XCTAssertTrue(lines[0].line.hasPrefix("Tuesday. "), lines[0].line)
        XCTAssertTrue(lines[0].line.contains(Strays.name(for: id(50))), "the stray wins")
        XCTAssertTrue(lines[0].line.contains("Two dives."), lines[0].line)
        XCTAssertTrue(lines[1].line.contains("irst") && !lines[1].line.contains("One dive."), "the very first one says so by itself")
        XCTAssertEqual(lines, log(b, day: 1), "it always reads the same")
    }

    func testEmptyDays() {
        XCTAssertEqual(log(Book(), day: 5), [], "nothing before the first dive")
        var b = Book()
        b.sessions = [session(1, day: 0)]
        XCTAssertEqual(log(b, day: 1, 9).count, 1, "today is blank until something happens")
        XCTAssertEqual(log(b, day: 1, 21).count, 2, "or it's evening")
        XCTAssertEqual(log(b, day: 2).map(\.empty), [1, 1, 0])
        XCTAssertEqual(log(b, day: 9).map(\.empty), [9, 0], "a long quiet stretch is one line")
        XCTAssertTrue(log(b, day: 5)[0].line.hasPrefix("Tuesday to Saturday. "))
        b.sessions.append(session(2, day: 9))
        XCTAssertEqual(log(b, day: 9).map(\.empty), [0, 8, 0])
    }

    func testTestsAndChapters() {
        var b = Book()
        b.chapters = [chapter(1), chapter(2, day: 0, "Lenses").goneOver(.easy, at: at(18, day: 3))]
        b.exams = [Exam(title: "Physics midterm", heldAt: at(9, day: 2), minutes: 60), Exam(title: "Far off", heldAt: at(9, day: 20))]
        let l = log(b, day: 3)
        XCTAssertEqual(l.count, 2, "rating a chapter for the first time isn't going over it")
        XCTAssertTrue(l[1].line.contains("Physics midterm"), l[1].line)
        XCTAssertTrue(l[0].line.contains("Lenses") || l[0].line.contains("chapter"), l[0].line)
        XCTAssertFalse(l[1].line.contains("dive"))
    }

    /// Every template, on every kind of day, with long names in it.
    func testEveryLineIsShortAndTidy() {
        let long = "The Rise of Nationalism in Europe and What Came of It Afterwards"
        var kinds: [String: CaptainsLog.Facts] = ["nothing": .init()]
        kinds["plain"] = .init(dives: 2, seconds: 5000)
        kinds["subject"] = .init(dives: 1, seconds: 2000, subject: "Physics")
        kinds["first"] = .init(dives: 1, first: true)
        kinds["tamed"] = .init(dives: 2, tamed: ["Later"])
        kinds["tamed2"] = .init(dives: 14, tamed: ["Later", "Quick Nap"])
        kinds["met"] = .init(dives: 1, met: ["Stoplight loosejaw"])
        kinds["met2"] = .init(dives: 3, met: ["Moon jelly", "Manta ray"])
        kinds["unnamed"] = .init(dives: 3, met: ["Unnamed, long"])
        kinds["zone"] = .init(dives: 3, zone: "The Abyss")
        kinds["zone2"] = .init(dives: 3, zone: "Below the Map")
        kinds["test"] = .init(tests: [long])
        kinds["found"] = .init(found: ["a brass compass"])
        kinds["paper"] = .init(dives: 1, papers: 1)
        kinds["chest"] = .init(dives: 4, chests: 1)
        kinds["hours"] = .init(dives: 5, seconds: 4 * 3600)
        kinds["over"] = .init(dives: 1, over: ["Force"])
        kinds["overLong"] = .init(dives: 1, over: [long, long])
        kinds["late"] = .init(dives: 1, late: 23)
        kinds["party"] = .init(tests: ["Maths"], party: true)
        for (k, f) in kinds {
            var before = "", seen: Set<String> = []
            for d in 0..<60 {
                let day = at(0, day: d), l = CaptainsLog.line(f, on: day, cal)
                XCTAssertLessThanOrEqual(l.count, CaptainsLog.longest, l)
                XCTAssertTrue(l.hasPrefix(CaptainsLog.weekday(day, cal) + ". ") && l.hasSuffix("."), l)
                XCTAssertFalse(l.contains("..") || l.contains("  ") || l.contains("—"), l)
                XCTAssertFalse(l.contains("One dives") || l.contains("ones "), l)
                let said = String(l.drop { $0 != "." })
                if k != "overLong", k != "test" { XCTAssertNotEqual(said, before, k) }
                before = said
                seen.insert(said)
            }
            if ProcessInfo.processInfo.environment["SHOW"] != nil { print("== \(k)"); seen.sorted().forEach { print("  ", $0.dropFirst(2)) } }
        }
    }
}
