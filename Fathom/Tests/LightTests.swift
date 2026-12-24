import XCTest
@testable import FathomCore

final class LightTests: XCTestCase {
    private let t = Date(timeIntervalSince1970: 1_790_000_000)
    private func after(_ minutes: Double) -> Date { t.addingTimeInterval(minutes * 60) }
    private func dive(_ minutes: Double, planned: Int = 0) -> Session {
        var d = Dive(title: "Physics", startedAt: t, plannedMinutes: planned)
        d.surface(at: after(minutes))
        return d.session(outcome: nil, block: nil)
    }

    func testWithNoLineYouFallFaster() {
        XCTAssertEqual(Rules.fall(seconds: 30 * 60), 0)
        XCTAssertEqual(Rules.fall(seconds: 60 * 60), 60)
        XCTAssertEqual(Rules.fall(seconds: 120 * 60), 300)
        XCTAssertEqual(dive(120).metres, 480 + 300)
        XCTAssertEqual(dive(120, planned: 180).metres, 480, "only with the line off")
        for m in 1...239 { XCTAssertGreaterThanOrEqual(Rules.fall(seconds: m * 60 + 60), Rules.fall(seconds: m * 60)) }
    }

    func testTheDepthOnTheWayDownIsTheDepthYouLandAt() {
        var d = Dive(title: "x", startedAt: t, plannedMinutes: 0, fromDepth: 100)
        d.pause(at: after(77))
        let shown = d.depth(at: after(90))
        d.surface(at: after(90))
        XCTAssertEqual(shown, 100 + d.session(outcome: nil, block: nil).metres)
    }

    func testItKeepsFallingWhenYouCarryOn() {
        var d = Dive(title: "x", startedAt: t, plannedMinutes: 0)
        d.carriesOn = true
        d.surface(at: after(60))
        XCTAssertEqual(d.session(outcome: nil, block: nil).bonusM, 60)
    }

    func testALightOnlyWithTheLineOffAndOnlyIfYouStay() {
        XCTAssertNil(Light(dive(19)))
        XCTAssertNil(Light(dive(60, planned: 60)))
        XCTAssertEqual([20, 45, 75, 120, 180].map { Light(dive($0))?.grade }, [1, 2, 3, 4, 5])
        XCTAssertEqual(Light(dive(300))?.kind, "Midnight sun", "it stops growing, and so does the clock")
        var gone = dive(60); gone.deletedAt = t
        XCTAssertNil(Light(gone))
    }

    func testEachHasItsOwnNameForGood() {
        let s = dive(60)
        XCTAssertEqual(Light(s)?.name, Light(s)?.name)
        XCTAssertGreaterThan(Set((0..<200).map { _ in Light.name(for: UUID()) }).count, 120)
        for g in 1...5 { XCTAssertNotNil(Light.word(g)) }
    }
}
