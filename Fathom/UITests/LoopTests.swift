import XCTest

/// Plays the app the way a person would, on a simulator, and keeps pictures of what it saw.
final class LoopTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ env: [String: String] = [:], _ args: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment = ["FATHOM_DEMO": "1"].merging(env) { $1 }
        app.launchArguments = args
        app.launch()
        return app
    }

    private func snap(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func allowAlerts() {
        let ok = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if ok.waitForExistence(timeout: 3) { ok.tap() }
    }

    /// See today, start, the clock runs, arrive, answer, rest, back to today.
    func testTheWholeLoop() {
        let app = launch(["FATHOM_FOCUS": "1"])
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        sleep(2); snap("01-now")
        app.buttons["dive"].tap()
        allowAlerts()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        sleep(2); snap("02-diving")
        app.buttons["Pause"].tap()
        XCTAssertTrue(app.buttons["Carry on"].waitForExistence(timeout: 3))
        snap("03-paused")
        app.buttons["Carry on"].tap()
        XCTAssertTrue(app.buttons["finished"].waitForExistence(timeout: 90), "it arrives by itself")
        sleep(4); snap("04-landed")
        app.buttons["finished"].tap()
        XCTAssertTrue(app.buttons["endbreak"].waitForExistence(timeout: 5))
        sleep(1); snap("05-break")
        app.buttons["endbreak"].tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5))
        sleep(2); snap("06-now-after")
    }
}
