import XCTest

/// Temporary, not for main: how often does a tap on the chest get lost?
final class ChestTests: XCTestCase {
    func testManyChests() {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchEnvironment = ["FATHOM_DEMO": "1", "FATHOM_PRIZE": "1", "FATHOM_FOCUS": "1", "FATHOM_CHESTS": "60"]
        app.launch()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 30))
        app.buttons["dive"].tap()
        XCTAssertTrue(app.buttons["go"].waitForExistence(timeout: 10))
        app.buttons["go"].tap()
        let ok = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if ok.waitForExistence(timeout: 3) { ok.tap() }
        let chest = app.buttons["chest"]
        XCTAssertTrue(chest.waitForExistence(timeout: 120))
        sleep(1)
        let start = Date()
        var taps: [String: Int] = [:], lost: [String: Int] = [:], stuck = 0
        while Date().timeIntervalSince(start) < 780, chest.exists {
            let name = chest.value as? String ?? "?", way = String(name.split(separator: " ").first ?? "?")
            taps[way, default: 0] += 1
            chest.tap()
            let end = Date().addingTimeInterval(3)
            var opened = !chest.isEnabled
            while !opened, Date() < end { usleep(200_000); opened = !chest.isEnabled }
            print("CHEST \(name) \(opened ? "opened" : "LOST") at \(Int(Date().timeIntervalSince(start)))")
            guard opened else { lost[way, default: 0] += 1; continue }
            if name.hasSuffix(" 59") { break }
            app.buttons["Save it for later"].tap()
            let next = Date().addingTimeInterval(4)
            while chest.value as? String == name, Date() < next { usleep(200_000) }
            if chest.value as? String == name { stuck += 1; print("CHEST \(name) save tap LOST") }
            else { while !chest.isEnabled, Date() < next { usleep(100_000) } }
        }
        print("CHEST TOTAL taps \(taps) lost \(lost) save-lost \(stuck)")
    }
}
