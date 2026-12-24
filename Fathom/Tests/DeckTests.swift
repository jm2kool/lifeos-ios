import XCTest
@testable import FathomCore

final class DeckTests: XCTestCase {
    private let rooms = Set(Ware.all.filter { $0.slot == .room }.map(\.key))
    private func cabin() -> Cabin {
        let c = Cabin()
        c.furnish(Thing.furniture.map(\.key))
        c.bought = rooms
        c.settleIn()
        return c
    }
    private func run(_ c: Cabin, _ seconds: Double) { for _ in 0..<Int(seconds * 60) { c.step(1 / 60) } }

    func testLaddersGoWhereTheySayAndBackAgain() {
        let c = cabin()
        var stops: [Int] = []
        c.climbed = { stops.append($0) }
        for d in [0, 1, 2, 1] {
            c.climb(to: d); run(c, 20)
            XCTAssertEqual(c.deck, d)
            XCTAssertEqual(c.level, Double(d))
            XCTAssertFalse(c.climbing)
        }
        XCTAssertEqual(stops, [0, 1, 2, 1])
        c.climb(to: 0); run(c, 20)
        c.climb(to: 2); run(c, 20)
        XCTAssertEqual(c.deck, 0, "no ladder goes past the deck in between")
    }

    func testTouchingALadderClimbsIt() {
        let c = cabin()
        c.go(to: Pt(560, 710)); run(c, 5)
        XCTAssertEqual(c.tap(c.screen(Pt(520, 420))), .ladder(0))
        run(c, 10)
        XCTAssertEqual(c.deck, 0)
        XCTAssertEqual(c.tap(c.screen(Pt(520, 610))), .ladder(0))
        run(c, 10)
        XCTAssertEqual(c.deck, 1)
    }

    func testEverythingAboardCanBeTouchedAndAnswers() {
        for d in 0..<3 {
            let c = cabin()
            var got: [String] = [], sat = 0
            c.used = { g, _ in got.append(g.key) }
            c.settled = { _ in sat += 1 }
            if d != 1 { c.climb(to: d); run(c, 20) }
            let all = Gadget.on(d, rooms)
            for g in all {
                XCTAssertTrue(CabinDecks.walk(d).x.contains(g.stand.x) && CabinDecks.walk(d).y.contains(g.stand.y), g.key)
                XCTAssertFalse(g.says.isEmpty)
                c.go(to: g.stand); run(c, 12)
                XCTAssertEqual(c.tap(c.screen(g.touch)), .gadget(g.key))
                run(c, 6)
            }
            XCTAssertEqual(got, all.filter { $0.move != .lounge }.map(\.key))
            XCTAssertEqual(sat, all.filter { $0.move == .lounge }.count)
        }
    }

    func testNothingBoughtIsThereBeforeItsBought() {
        XCTAssertTrue(Gadget.all.compactMap(\.needs).allSatisfy(rooms.contains))
        XCTAssertEqual(Set(Gadget.all.compactMap(\.needs)), rooms, "everything for inside is somewhere")
        XCTAssertTrue((0..<3).flatMap { Gadget.on($0, []) }.allSatisfy { $0.needs == nil })
    }

    func testABreakSettlesYouDownAndADifferentWayAfterYouveBeenUp() {
        for l in Lounge.allCases {
            let c = cabin()
            c.rest(l)
            XCTAssertEqual(c.deck, CabinDecks.below)
            XCTAssertEqual(c.pose.rest, 0)
            run(c, 7)
            XCTAssertEqual(c.pose.rest, 1); XCTAssertEqual(c.pose.lounge, l)
            var was = 1.0
            c.go(to: Pt(1300, 710))
            for _ in 0..<240 { c.step(1 / 60); XCTAssertLessThan(abs(c.pose.rest - was), 0.05, "never jumps"); was = c.pose.rest }
            XCTAssertEqual(c.pose.rest, 0)
            run(c, 25)
            XCTAssertEqual(c.pose.rest, 1)
            XCTAssertNotNil(c.pose.lounge); XCTAssertNotEqual(c.pose.lounge, l)
        }
        let c = cabin()
        c.rest(.nap, there: true)
        XCTAssertEqual(c.pose.rest, 1)
        c.settleIn()
        XCTAssertEqual(c.deck, 1); XCTAssertNil(c.pose.lounge)
    }

    func testTheCameraStaysInsideEveryDeck() {
        for size in [Pt(375, 667), Pt(440, 956)] {
            let c = cabin()
            c.size = size
            c.invite(Species.all.prefix(12).map { .init(id: $0.name, who: .animal($0)) })
            let wide = size.x / (size.y / CabinRooms.high)
            for d in [0, 1, 2] {
                c.climb(to: d); run(c, 20)
                let s = CabinDecks.spans[d]
                for x in [s.lowerBound - 400, s.upperBound + 400] {
                    c.go(to: Pt(x, 700))
                    for _ in 0..<900 {
                        c.step(1 / 60)
                        XCTAssertTrue(c.camera >= s.lowerBound - 1 && c.camera + wide <= s.upperBound + 1)
                        XCTAssertTrue(s.contains(c.at.x))
                        XCTAssertTrue(c.floaters.allSatisfy { CabinDecks.spans[$0.deck].contains($0.at.x) && $0.at.y.isFinite })
                    }
                }
                c.go(to: Pt(CabinDecks.ladder(from: d, to: min(2, d + 1))?.x ?? 1300, 700)); run(c, 12)
            }
        }
    }

    /// The app may get to the phone before the database has the new table.
    func testPurchasesWaitForADatabaseThatHasNowhereToPutThem() {
        var b = Book()
        b.put(Purchase(key: "duck", price: 50))
        var s = b.settings; s.look = ["topper": "duck"]; b.put(s)
        let old: [String: Any] = ["rev": 3, "rows": ["settings": [["id": UUID().uuidString, "focus_minutes": 50]], "finds": []],
                                  "rejected": [["table": "purchases", "error": "Unknown table purchases"]]]
        XCTAssertEqual(b.absorb(old, sent: b.outbox, since: 0), [])
        XCTAssertEqual(b.purchases.map(\.key), ["duck"])
        XCTAssertEqual(b.settings.look, ["topper": "duck"])
        XCTAssertEqual(Set(b.outbox.compactMap { $0["table"] as? String }), ["purchases", "settings"])
        let p = b.purchases[0]
        let new: [String: Any] = ["rev": 9, "rejected": [], "rows": [
            "settings": [["id": b.settings.id.uuidString, "look": ["topper": "duck"]]],
            "purchases": [["id": p.id.uuidString, "key": "duck", "price": 50, "at": SyncCodec.iso(p.at)]]]]
        b.absorb(new, sent: b.outbox, since: 0)
        XCTAssertTrue(b.outbox.isEmpty)
        XCTAssertEqual(b.purchases.map(\.key), ["duck"])
        XCTAssertEqual(b.settings.look, ["topper": "duck"])
    }
}
