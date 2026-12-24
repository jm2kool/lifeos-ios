import XCTest
@testable import FathomCore

final class LandmarkTests: XCTestCase {
    func testEachIsPassedOnceHoweverTheWayDownIsCutUp() {
        let whole = Landmarks.passed(from: 0, to: 11_000)
        XCTAssertEqual(whole, Landmarks.all)
        XCTAssertEqual(stride(from: 0, to: 11_000, by: 4).flatMap { Landmarks.passed(from: $0, to: $0 + 4) }, whole)
    }

    func testYouPassItByReachingItNotByStartingThere() {
        XCTAssertEqual(Landmarks.passed(from: 3_799, to: 3_800).map(\.name), ["the Titanic"])
        XCTAssertEqual(Landmarks.passed(from: 3_800, to: 3_900), [])
        XCTAssertEqual(Landmarks.passed(from: 3_800, to: 3_800), [])
        XCTAssertEqual(Landmarks.passed(from: 4_000, to: 3_000), [], "going up doesn't count")
    }

    func testTheyGoDownInOrderWithRoomBetween() {
        let d = Landmarks.all.map(\.depth)
        XCTAssertEqual(d.first, 10)
        XCTAssertEqual(d.last, Rules.trenchFloor)
        for (a, b) in zip(d, d.dropFirst()) { XCTAssertGreaterThanOrEqual(b - a, 20, "never two on top of each other") }
    }
}
