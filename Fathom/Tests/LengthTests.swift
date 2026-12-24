import XCTest
@testable import FathomCore

final class LengthTests: XCTestCase {
    func testMoreWaterIsALongerDive() {
        let levels = Length.stops.map(Length.level)
        XCTAssertEqual(levels.first, 0)
        XCTAssertEqual(levels.last, 1)
        XCTAssertEqual(levels, levels.sorted())
        for m in Length.stops { XCTAssertEqual(Length.minutes(at: Length.level(m), was: 45), m, "it stays where you leave it") }
    }

    func testOverTheBrimThereIsNoLimit() {
        XCTAssertEqual(Length.minutes(at: 1.07, was: 180), 180, "the longest dive has room above it")
        XCTAssertEqual(Length.minutes(at: 1.12, was: 180), Length.free)
        XCTAssertEqual(Length.minutes(at: 1.07, was: Length.free), Length.free, "and it doesn't flicker on the way back")
        XCTAssertEqual(Length.minutes(at: 1.0, was: Length.free), 180)
        XCTAssertEqual(Length.minutes(at: Length.level(Length.free), was: Length.free), Length.free)
        XCTAssertEqual(Length.minutes(at: -0.4, was: 5), 5, "nor does it go below the shortest")
    }

    func testStepping() {
        XCTAssertEqual(Length.step(45, longer: true), 50)
        XCTAssertEqual(Length.step(5, longer: false), 5)
        XCTAssertEqual(Length.step(180, longer: true), Length.free)
        XCTAssertEqual(Length.step(Length.free, longer: true), Length.free)
        XCTAssertEqual(Length.step(Length.free, longer: false), 180)
    }

    func testLengthsFromElsewhereLandOnTheNearest() {
        XCTAssertEqual(Length.nearest(80), 75)
        XCTAssertEqual(Length.nearest(240), 180)
        XCTAssertEqual(Length.nearest(0), Length.free)
        XCTAssertTrue(Length.marks.allSatisfy(Length.stops.contains))
    }
}
