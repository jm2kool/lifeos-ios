import XCTest
@testable import FathomCore

final class UpdateTests: XCTestCase {
    private func release(_ body: String, app: Bool = true) -> Data {
        try! JSONSerialization.data(withJSONObject: ["body": body, "assets": app ? [["name": "Fathom.ipa"]] : []])
    }

    func testOnlyANewerOneCounts() {
        let d = release("Unsigned build 61 of 5a68609. Install it in LiveContainer or sideload it.\r\n\r\nOne thing.\nAnother.")
        XCTAssertEqual(Update.find(in: d, running: 60), Update(build: 61, news: ["One thing.", "Another."]))
        XCTAssertNil(Update.find(in: d, running: 61))
        XCTAssertNil(Update.find(in: d, running: 70))
    }

    func testNothingIsSaidWhenItMakesNoSense() {
        XCTAssertNil(Update.find(in: Data("nope".utf8), running: 1))
        XCTAssertNil(Update.find(in: release("Hello"), running: 1))
        XCTAssertNil(Update.find(in: release("Unsigned build 61 of x.", app: false), running: 1), "it isn't there to download yet")
    }
}
