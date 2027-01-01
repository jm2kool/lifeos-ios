import XCTest

final class DragTests: XCTestCase {
    func go(_ k: String) {
        for (hold, speed, name) in [(1.0, XCUIGestureVelocity.slow, "slow"), (0.7, .default, "default"), (1.5, XCUIGestureVelocity(80), "crawl")] {
            let app = XCUIApplication()
            app.launchEnvironment = ["K": k]
            app.launch()
            let three = app.staticTexts["Three"].firstMatch.exists ? app.staticTexts["Three"].firstMatch : app.buttons["Three"].firstMatch
            let one = app.staticTexts["One"].firstMatch.exists ? app.staticTexts["One"].firstMatch : app.buttons["One"].firstMatch
            XCTAssertTrue(three.waitForExistence(timeout: 10))
            let a = three.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), b = one.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
            a.press(forDuration: hold, thenDragTo: b, withVelocity: speed, thenHoldForDuration: 0.8)
            sleep(2)
            print("PROBE [\(k)] \(name): \(app.staticTexts["order"].label)")
        }
    }
    func test1Plain() { go("plain") }
    func test2Button() { go("button") }
    func test3Swipe() { go("swipe") }
    func test4SwipeHold() { go("swipe,hold") }
    func test5All() { go("button,swipe,hold,id,nav,sea") }
    func test6NoSwipe() { go("button,nav,sea") }
    func test7Beat() { go("beat") }
    func test8ID() { go("swipe,id") }
}
