import XCTest

/// Temporary, not for main: a press that's taken away before the finger lifts, on the old button and the new.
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
        let begun = Date()
        var got: [String: Int] = [:]
        func opened(_ wait: Double) -> Bool {
            let end = Date().addingTimeInterval(wait)
            while Date() < end { if chest.exists, !chest.isEnabled { return true }; usleep(200_000) }
            return false
        }
        var n = 0
        while Date().timeIntervalSince(begun) < 600, n < 36, chest.exists {
            let name = chest.value as? String ?? "?", way = String(name.split(separator: " ").first ?? "?")
            // Three ways take turns, so each kind of slide goes to all three before it changes.
            let down = (n / 3) % 2 == 0
            let from = chest.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            from.press(forDuration: 0.15, thenDragTo: from.withOffset(down ? CGVector(dx: 0, dy: 70) : CGVector(dx: 150, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.2)
            let yes = opened(3)
            got["\(way) \(down ? "down" : "side") \(yes ? "opened" : "shut")", default: 0] += 1
            print("CHEST \(name) slid \(down ? "down" : "side") \(yes ? "opened" : "stayed shut")")
            guard chest.exists else { print("CHEST the card closed"); break }
            if !yes { chest.tap(); if !opened(3) { print("CHEST \(name) tap LOST"); continue } }
            app.buttons["Save it for later"].tap()
            let next = Date().addingTimeInterval(4)
            while chest.value as? String == name, Date() < next { usleep(200_000) }
            n += 1
        }
        print("CHEST TOTAL \(got.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
        // The card can still be put away with a swipe that starts on a new chest.
        for _ in 0..<3 where chest.exists && (chest.value as? String)?.hasPrefix("touch") != true {
            chest.tap(); _ = opened(3); app.buttons["Save it for later"].tap(); sleep(1)
        }
        print("CHEST swiping \(chest.value as? String ?? "?")")
        let from = chest.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 420)), withVelocity: .fast, thenHoldForDuration: 0)
        sleep(2)
        print("CHEST after the swipe the card is \(chest.exists ? "still up" : "away")")
    }
}
