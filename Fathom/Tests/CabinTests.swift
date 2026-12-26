import XCTest
@testable import FathomCore

final class CabinTests: XCTestCase {
    private func cabin(_ reached: Int = 11_000) -> Cabin {
        let c = Cabin()
        c.furnish(Thing.furniture(at: reached).map(\.key))
        c.hide(Thing.hidden(at: reached, []).map(\.key))
        c.settleIn()
        return c
    }

    private func run(_ c: Cabin, _ seconds: Double) { for _ in 0..<Int(seconds * 60) { c.step(1 / 60) } }

    func testEveryTreasureHasItsOwnPlaceAndNeverUnderSomethingYouHaventGot() {
        XCTAssertEqual(CabinSpot.places.count, Thing.treasures.count)
        XCTAssertEqual(Set(CabinSpot.places.values.map(\.id)).count, Thing.treasures.count)
        for t in Thing.treasures {
            guard let need = CabinSpot.places[t.key]?.needs else { continue }
            XCTAssertLessThanOrEqual(Thing.named(need)!.from, t.from, t.key)
        }
    }

    func testPlacesDontMoveBetweenVersions() {
        XCTAssertEqual(Thing.treasures.map { CabinSpot.places[$0.key]!.id }, [14, 9, 11, 17, 5, 8, 2, 4, 0, 7, 15, 1, 10])
    }

    func testEveryPlaceCanBeStoodAtAndTouched() {
        for s in CabinSpot.all {
            XCTAssertTrue(Cabin.walk.x.contains(s.stand.x) && Cabin.walk.y.contains(s.stand.y), "\(s)")
            XCTAssertLessThan(abs(s.stand.x - s.mouth.x), 100)
            let c = cabin()
            c.go(to: s.stand); run(c, 20)
            c.furnish(s.needs.map { [$0] } ?? [])
            XCTAssertEqual(c.hit(c.screen(s.mouth)), .spot(s.id), "\(s)")
        }
    }

    func testEverythingHiddenCanBeDugOutOnceAndOnlyOnce() {
        let c = cabin()
        var got: [String] = [], nothing = 0
        c.found = { got.append($0) }
        c.empty = { _ in nothing += 1 }
        for s in CabinSpot.all { c.look(in: s.id); run(c, 24) }
        XCTAssertEqual(Set(got), Set(Thing.treasures.map(\.key)))
        XCTAssertEqual(got.count, Thing.treasures.count)
        XCTAssertEqual(nothing, CabinSpot.all.count - Thing.treasures.count)
        XCTAssertTrue(c.hidden.isEmpty)
        c.look(in: CabinSpot.places["star"]!.id); run(c, 24)
        XCTAssertEqual(got.count, Thing.treasures.count)
    }

    func testWalkingArrivesAndStops() {
        let c = cabin()
        for x in [900.0, 100, 2400, 1300] {
            c.go(to: Pt(x, 710))
            var t = 0.0
            while (c.at - Pt(x, 710)).length > 2, t < 20 { c.step(1 / 60); t += 1 / 60 }
            XCTAssertLessThan(t, 14)
            run(c, 1)
            XCTAssertEqual(c.speed.length, 0, accuracy: 1)
        }
    }

    func testTheCameraNeverLooksPastTheHullAndNobodyGetsOut() {
        for size in [Pt(375, 667), Pt(393, 852), Pt(440, 956)] {
            let c = cabin()
            c.size = size
            c.invite(Species.all.prefix(10).map { .init(id: $0.name, who: .animal($0)) } + (0..<8).map { i in
                .init(id: "\(i)", who: .pet(StrayLook(id: UUID(uuid: (UInt8(i), 2, 3, 4, 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7)), stage: 3, color: "#5CC8FF")))
            })
            let wide = size.x / (size.y / CabinRooms.high)
            for i in 0..<5400 {
                if i % 300 == 0 { c.tap(Pt(i % 600 == 0 ? -500 : size.x + 900, size.y * 0.8)) }
                if i == 2000 { c.steer(Pt(size.x + 50, 700)) }
                if i == 2600 { c.steer(nil) }
                c.step(1 / 60)
                XCTAssertTrue(c.camera >= 0 && c.camera + wide <= CabinRooms.width + 0.001)
                XCTAssertTrue(Cabin.walk.x.contains(c.at.x) && Cabin.walk.y.contains(c.at.y))
                XCTAssertTrue(c.floaters.allSatisfy { Cabin.air.x.contains($0.at.x) && Cabin.air.y.contains($0.at.y) && $0.at.x.isFinite })
            }
        }
    }

    func testTheyKeepOutOfEachOthersWay() {
        let c = cabin()
        c.invite(Species.all.prefix(18).map { .init(id: $0.name, who: .animal($0)) })
        run(c, 60)
        var close = 0
        for (i, a) in c.floaters.enumerated() { for b in c.floaters[(i + 1)...] where (a.at - b.at).length < (a.radius + b.radius) * 0.6 { close += 1 } }
        XCTAssertEqual(close, 0)
    }

    func testLeftAloneByTheChairYouSitDownAndRead() {
        let c = cabin()
        c.go(to: Pt(1000, 710)); run(c, 22)
        XCTAssertGreaterThan(c.pose.sit, 0.95)
        XCTAssertGreaterThan(c.pose.read, 0.9)
        c.go(to: Pt(1300, 710)); run(c, 3)
        XCTAssertLessThan(c.pose.sit, 0.05)
    }

    func testTheHatchOpensAndClosesFromWhereverItIs() {
        var h = Hatch()
        XCTAssertEqual(h.at(5).sea, 0)
        h.go(1, at: 100, calm: false)
        XCTAssertEqual([h.at(100).sea, h.at(102).sea, h.at(102).cabin, h.at(102).inside], [0, 1, 1, 1])
        var was = 0.0
        for i in 0...100 { let s = h.at(100 + Double(i) * 0.017).sea; XCTAssertGreaterThanOrEqual(s, was); XCTAssertLessThan(s - was, 0.06); was = s }
        let mid = h.at(100.8)
        h.go(0, at: 100.8, calm: false)
        XCTAssertEqual(h.at(100.8).p, mid.p, accuracy: 0.0001)
        XCTAssertEqual(h.at(105).sea, 0)
        h.go(1, at: 200, calm: true)
        XCTAssertEqual(h.at(200.4).sea, 0)
        XCTAssertEqual(h.at(201).cabin, 1)
    }

    func testAMinuteOfBreathing() {
        XCTAssertEqual(CabinBreath.length - CabinBreath.still, 59.5, accuracy: 0.01)
        XCTAssertEqual(CabinBreath.at(1).step, .still)
        XCTAssertEqual(CabinBreath.at(6).step, .breatheIn)
        XCTAssertEqual(CabinBreath.at(5 + 4.1).step, .breatheOut)
        XCTAssertEqual(CabinBreath.at(9).open, 1, accuracy: 0.001)
        XCTAssertEqual(CabinBreath.at(100).step, .done)
        var was = 0.0
        for i in 0..<4000 { let o = CabinBreath.at(Double(i) * 0.0167).open; XCTAssertLessThan(abs(o - was), 0.02); was = o }
        for o in [0, 0.3, 1.0] { for p in CabinBreath.petals(o) { XCTAssertLessThanOrEqual(p.at.length + p.r, 1.0001) } }
    }

    func testEverySpeciesHasItsFacts() {
        XCTAssertEqual(Set(SpeciesFacts.all.keys), Set(Species.all.map(\.name)))
        XCTAssertEqual(Set(SpeciesFacts.natives.keys), Set(Species.natives.map(\.name)))
    }
}
