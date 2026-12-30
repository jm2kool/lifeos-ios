import XCTest
@testable import FathomCore

final class GearTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_900_000_000)

    private func dive(_ n: UInt8, _ minutes: Int = 45, _ look: Look? = Look(), time: [String: Int] = [:]) -> Session {
        var d = Dive(id: UUID(uuid: (n, 2, 3, 0, 5, 6, 0x40, 8, 9, 1, 2, 3, 4, 5, 6, 7)), title: "Force", startedAt: t.addingTimeInterval(Double(n) * 20_000), plannedMinutes: minutes)
        d.kit = look.map { Gear.Kit($0, time: time) }
        XCTAssertTrue(d.arriveIfDone(at: d.startedAt.addingTimeInterval(Double(minutes) * 60)))
        return d.session(outcome: .done, block: nil)
    }
    private func sea(_ s: [Session], look: Look? = nil, blocks: [Block] = []) -> Sea { Sea.build(blocks: blocks, sessions: s, now: t.addingTimeInterval(9_000_000), calendar: .current, look: look) }

    func testEveryKindOfGearDoesSomethingAndGetsBetter() {
        for w in Ware.all where Gear.perk(w.slot) != nil {
            XCTAssertGreaterThan(Gear.power(w, level: 1), 0, w.key)
            for l in 1..<5 { XCTAssertGreaterThanOrEqual(Gear.power(w, level: l + 1), Gear.power(w, level: l), w.key) }
            XCTAssertEqual(Gear.power(w, level: 5), Gear.power(w, level: 1) * 2, w.key)
        }
        XCTAssertEqual(Gear.power(Ware.named("sunny")!, level: 5), 0, "paint is only paint")
    }

    func testLevelsComeWithTime() {
        XCTAssertEqual([0, 59, 60, 180, 359, 360, 600, 9_000].map { Gear.level(seconds: $0 * 60) }, [1, 1, 2, 3, 3, 4, 5, 5])
        XCTAssertEqual(Gear.toNext(seconds: 45 * 60), 15)
        XCTAssertNil(Gear.toNext(seconds: 600 * 60))
        let s = sea([dive(1, 45, Look(["stardust", "sunny"])), dive(2, 30, Look(["stardust"])), dive(3, 60, nil)])
        XCTAssertEqual(s.worn["stardust"], 75 * 60)
    }

    func testWhatItAdds() {
        XCTAssertEqual(dive(1, 45, Look(["stardust"])).bonusM, 18, "ten per cent of 180")
        XCTAssertEqual(dive(1, 45, Look(["tophat"])).gear?.dollars, 3, "fifteen per cent of 18")
        XCTAssertEqual(dive(1, 60, Look(["ember"])).gear?.m, 24, "twenty per cent of the second half hour")
        XCTAssertEqual(dive(1, 30, Look(["ember"])).gear?.m, 0)
        XCTAssertEqual(dive(1, 15, Look(["airtank"])).gear?.air, 2)
        XCTAssertEqual(dive(1, 10, Look(["airtank"])).gear?.air, 0)
        XCTAssertNil(dive(1, 45, nil).gear)
        XCTAssertEqual(dive(1, 45, nil).metres, 180)
    }

    func testTheDepthOnTheWayDownIsWhereYouLand() {
        var d = Dive(title: "Force", startedAt: t, plannedMinutes: 60)
        d.kit = Gear.Kit(Look(["stardust", "galaxy"]), time: [:])
        let end = t.addingTimeInterval(3600)
        let there = d.depth(at: end)
        XCTAssertTrue(d.arriveIfDone(at: end))
        XCTAssertEqual(d.session(outcome: nil, block: nil).metres, there)
    }

    func testItNeverGoesPastHalfAsMuchAgain() {
        let best = Look(["comet", "whirlpool", "divehelm", "starsuit", "starry", "mantawings", "trident", "abysslamp"]), time = Dictionary(uniqueKeysWithValues: Ware.all.map { ($0.key, 999_999) })
        let kit = Gear.Kit(best, time: time)
        for m in [1, 5, 15, 30, 45, 90, 180, 240] {
            let base = Rules.metres(seconds: m * 60), h = kit.haul(seconds: m * 60)
            XCTAssertLessThanOrEqual(h.m, base / 2)
            XCTAssertLessThanOrEqual(Double(h.dollars) + Double(h.m) / 10, Double(base) / 20 + 0.51)
        }
        XCTAssertLessThanOrEqual(kit.calm, Gear.calmest)
    }

    func testThreeOfAKindGoTogether() {
        XCTAssertNil(Gear.set(["tricorn", "eyepatch"]))
        XCTAssertEqual(Gear.set(["tricorn", "eyepatch", "flagtop"])?.name, "Pirate")
        XCTAssertEqual(Gear.Kit(Look(["tricorn", "eyepatch", "flagtop"]), time: [:]).sink, 5)
        for s in Gear.sets {
            for k in s.keys { XCTAssertNotNil(Ware.named(k), "\(s.name): \(k)") }
            XCTAssertGreaterThanOrEqual(Set(s.keys.compactMap { Ware.named($0)?.slot }).count, 3, "\(s.name) can be worn")
        }
        for k in ["trident", "whirlpool", "comet", "goldtrail", "abysslamp"] { XCTAssertTrue(Gear.sets.contains { $0.keys.contains(k) }) }
    }

    func testStraysPullLess() {
        var b = Block(title: "Lenses", startAt: t.addingTimeInterval(8_999_000), endAt: t.addingTimeInterval(9_003_000))
        b.pushCount = 3; b.pushedAt = t.addingTimeInterval(8_990_000)
        let far = (0..<5 as Range<UInt8>).map { dive($0) }
        XCTAssertEqual(sea(far, blocks: [b]).lift, 36)
        XCTAssertEqual(sea(far, look: Look(["flagtop"]), blocks: [b]).lift, 27)
        XCTAssertEqual(sea(far, look: Look(["trident"]), blocks: [b]).lift, 36, "not until you've found it")
    }

    func testRareGearOnlyOnLongDivesAndOldFindsStay() {
        let old = (0..<60 as Range<UInt8>).map { dive($0, 60, nil) }
        XCTAssertFalse(sea(old).washedUp.contains(where: \.isRare), "nothing from before gear changes")
        XCTAssertFalse(sea((0..<60 as Range<UInt8>).map { dive($0, 25) }).washedUp.contains(where: \.isRare))
        let new = sea((0..<120 as Range<UInt8>).map { dive($0, 60) }).washedUp
        XCTAssertEqual(new.filter(\.isRare).count, 5)
        XCTAssertEqual(Set(new.map(\.key)).count, new.count)
        XCTAssertEqual(sea([dive(1, 60, nil), dive(2, 30)]).washedUp.last?.key, "abysslamp", "the first dive that could, does")
    }

    func testALampBringsAnimalsSooner() {
        XCTAssertNil(sea([dive(1, 12)]).log.last?.sighting)
        XCTAssertNotNil(sea([dive(1, 12, Look(["roselamp"]))]).log.last?.sighting)
        XCTAssertNil(sea([dive(1, 8, Look(["rainbowlamp"]))]).log.last?.sighting)
    }

    func testDollarsGoInThePurse() {
        let s = sea([dive(1, 45, Look(["tophat"]))])
        XCTAssertEqual(s.extraDollars, 3)
        XCTAssertEqual(Purse.left(s.reached, [], extra: s.extraDollars), 21)
    }

    func testItsKeptAndSent() throws {
        var b = Book()
        b.put(dive(1, 45, Look(["stardust", "tophat"])))
        let again = try Book(data: b.data())
        XCTAssertEqual(again.sessions.first?.gear, b.sessions.first?.gear)
        let sent = (again.outbox.first?["fields"] as? [String: Any])?["gear"] as? [String: Any]
        XCTAssertEqual(sent?["m"] as? Int, 18)
        XCTAssertEqual(sent?["worn"] as? [String], ["stardust", "tophat"])
    }
}
