import XCTest
@testable import FathomCore

final class WareTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_900_000_000)

    private func dive(_ n: UInt8, _ minutes: Int = 45, _ more: UInt8 = 0) -> Session {
        let at = t.addingTimeInterval(Double(n) * 7_200 + Double(more) * 2_000_000)
        return Session(id: UUID(uuid: (n, 2, 3, more, 5, 6, 0x40, 8, 9, 1, 2, 3, 4, 5, 6, 7)), title: "Force", startedAt: at, endedAt: at.addingTimeInterval(Double(minutes) * 60), focusedSeconds: minutes * 60)
    }

    private func sea(_ dives: [Session]) -> Sea { Sea.build(blocks: [], sessions: dives, now: t.addingTimeInterval(90_000_000), calendar: .current) }

    // MARK: The list

    func testEverythingHasANameOfItsOwnAndAWayToGetIt() {
        XCTAssertEqual(Set(Ware.all.map(\.key)).count, Ware.all.count)
        XCTAssertEqual(Set(Ware.all.map(\.name)).count, Ware.all.count)
        for w in Ware.all {
            XCTAssertFalse(w.line.isEmpty, w.key)
            XCTAssertEqual(Ware.named(w.key), w)
            if w.isFound { XCTAssertGreaterThan(w.from, 0, "\(w.key) needs a depth to turn up at") } else {
                XCTAssertGreaterThan(w.price, 0, w.key)
                XCTAssertEqual(w.from, 0, "\(w.key) is sold, so it doesn't turn up")
            }
        }
        XCTAssertNil(Ware.named("yacht"))
        XCTAssertNil(Ware.named(nil))
    }

    func testEverySlotAndAisleHasSomethingToBuy() {
        for s in Ware.Slot.allCases { XCTAssertTrue(Ware.all.contains { $0.slot == s && !$0.isFound }, s.rawValue) }
        XCTAssertEqual(Set(Ware.Slot.allCases.map(\.aisle)), Set(Ware.Aisle.allCases))
    }

    // MARK: Sand dollars

    func testOneForEveryTenMetres() {
        XCTAssertEqual([-5, 0, 9, 10, 19, 1_284].map(Purse.earned), [0, 0, 0, 1, 1, 128])
    }

    func testWhatsSpentIsWhatWasPaid() {
        let hat = Purchase(key: "beanie", price: 15, at: t), cape = Purchase(key: "cape", price: 60, at: t)
        XCTAssertEqual(Purse.left(1_000, []), 100)
        XCTAssertEqual(Purse.left(1_000, [hat, cape]), 25, "what it cost then, not what it costs now")
        XCTAssertEqual(Purse.left(200, [hat, cape]), 0, "never in debt")
    }

    func testTheSameThingBoughtOnTwoPhonesIsPaidForOnce() {
        let first = Purchase(key: "beanie", price: 15, at: t), second = Purchase(key: "beanie", price: 20, at: t.addingTimeInterval(60))
        XCTAssertEqual(Purse.bought([second, first]), [first])
        XCTAssertEqual(Purse.left(1_000, [second, first]), 85)
        var back = first
        back.deletedAt = t
        XCTAssertEqual(Purse.bought([second, back]), [second])
        XCTAssertEqual(Purse.left(1_000, [back]), 100)
    }

    // MARK: What's on

    func testALookIsSavedAndReadBack() {
        var l = Look(["beanie", "cape", "sunny"])
        XCTAssertEqual(l.saved, ["hat": "beanie", "back": "cape", "paint": "sunny"])
        XCTAssertEqual(Look(saved: l.saved), l)
        l.put(on: "tophat")
        XCTAssertEqual(l[.hat], "tophat", "one hat at a time")
        XCTAssertFalse(l.has("beanie"))
        l.take(off: .hat)
        XCTAssertNil(l[.hat])
        XCTAssertEqual(l.only(["sunny"]).saved, ["paint": "sunny"])
        XCTAssertEqual(Look(saved: nil), Look())
    }

    func testRubbishInALookIsIgnored() {
        XCTAssertEqual(Look(saved: ["hat": "yacht", "face": "beanie", "elbow": "cape", "room": "disco", "back": "cape"]).saved, ["back": "cape"])
        XCTAssertEqual(Look(["disco", "nothing"]), Look(), "furniture isn't worn")
    }

    // MARK: What drifts in

    func testTheFirstLongDiveBringsSomethingAndShortOnesNever() {
        for n in 0..<60 as Range<UInt8> {
            XCTAssertEqual(Drift.find(on: dive(n), reached: 180, had: [])?.isFound, true)
            XCTAssertNil(Drift.find(on: dive(n, 14), reached: 9_000, had: []))
            XCTAssertNil(Drift.find(on: dive(n), reached: 49, had: []), "nothing's lost that near the top")
        }
        XCTAssertNotNil(sea([dive(1)]).log.first?.washedUp)
        XCTAssertTrue(sea([dive(1, 14)]).washedUp.isEmpty)
    }

    func testOnlyWhatLivesThatDeepAndNotEveryTime() {
        var some = 0
        for n in 0..<200 as Range<UInt8> {
            if let w = Drift.find(on: dive(n), reached: 700, had: ["souwester"]) {
                some += 1
                XCTAssertLessThanOrEqual(w.from, 700)
                XCTAssertNotEqual(w.key, "souwester")
            }
        }
        XCTAssertTrue((60...120).contains(some), "\(some) of 200")
        XCTAssertNil(Drift.find(on: dive(1), reached: 99_999, had: Set(Ware.all.map(\.key))), "once you've got it all, that's it")
    }

    func testEveryPhoneFindsTheSameAndNothingTwice() {
        let dives = (0..<80 as Range<UInt8>).map { dive($0, 60) }
        let here = sea(dives), there = sea(dives.reversed())
        XCTAssertEqual(here.washedUp, there.washedUp, "the order they arrive in doesn't matter")
        XCTAssertEqual(Set(here.washedUp.map(\.key)).count, here.washedUp.count)
        XCTAssertEqual(here.washedUp.count, Ware.all.filter { $0.isFound && !$0.isRare && $0.sea == nil }.count, "twenty thousand metres is enough for all of them")
        XCTAssertEqual(here.log.compactMap(\.washedUp), here.washedUp)
    }

    // MARK: On the phone

    func testPurchasesAndTheLookAreKeptAndSent() throws {
        var b = Book()
        b.put(Purchase(key: "beanie", price: 15, at: t))
        var s = b.settings
        s.look = Look(["beanie"]).saved
        b.put(s)
        let again = try Book(data: b.data())
        XCTAssertEqual(again.purchases, b.purchases)
        XCTAssertEqual(again.settings.look, ["hat": "beanie"])
        XCTAssertEqual(again.outbox.count, 2)
        let sent = again.outbox.reduce(into: [String: [String: Any]]()) { $0[$1["table"] as! String] = $1["fields"] as? [String: Any] }
        XCTAssertEqual(sent["purchases"]?["key"] as? String, "beanie")
        XCTAssertEqual(sent["purchases"]?["price"] as? Int, 15)
        XCTAssertEqual(sent["settings"]?["look"] as? [String: String], ["hat": "beanie"])
        // Taking the last thing off is a change like any other.
        b = again
        s = b.settings
        s.look = Look().saved
        b.put(s)
        XCTAssertEqual(try Book(data: b.data()).settings.look, [:])
        XCTAssertEqual((b.outbox.first?["fields"] as? [String: Any])?["look"] as? [String: String], [:])
    }

    // MARK: Settling down

    func testNeverTheSameWayOfSittingTwiceRunning() {
        var last: Lounge?, seen: Set<Lounge> = []
        for n in 0..<200 as Range<UInt8> {
            let next = Lounge.next(after: last, dive(n).id)
            XCTAssertNotEqual(next, last)
            XCTAssertEqual(next, Lounge.next(after: last, dive(n).id), "the same break always looks the same")
            seen.insert(next)
            last = next
        }
        XCTAssertEqual(seen, Set(Lounge.allCases), "every one of them turns up")
        XCTAssertEqual(Set(Lounge.allCases.map(\.line)).count, Lounge.allCases.count)
    }
}
