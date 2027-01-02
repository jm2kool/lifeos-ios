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

    /// Dive asks how deep, and a second tap goes.
    private func dive(_ app: XCUIApplication) {
        app.buttons["dive"].tap()
        XCTAssertTrue(app.buttons["go"].waitForExistence(timeout: 5), "it asks how deep")
        app.buttons["go"].tap()
    }

    /// It's in the "..." at the top of the plan.
    private func askClaude(_ app: XCUIApplication) {
        let more = app.buttons["more"].exists ? app.buttons["more"] : app.buttons["More"].firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: 5), "\(app.buttons.allElementsBoundByIndex.map { $0.identifier + "|" + $0.label })")
        more.tap()
        let ask = app.buttons["Ask Claude"].firstMatch
        XCTAssertTrue(ask.waitForExistence(timeout: 5)); sleep(1); snap("more")
        ask.tap()
    }

    /// Swiping and rearranging are the system's own, from iOS 27.
    private func needs27() throws { if ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 27 { throw XCTSkip("iOS 27 only") } }

    private func swipe(_ e: XCUIElement, by dx: CGFloat, from x: CGFloat) {
        let a = e.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: dx, dy: 0)), withVelocity: .default, thenHoldForDuration: 0.1)
        sleep(1)
    }

    private func openPlan(_ app: XCUIApplication, _ page: String) {
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["Plan"].tap()
        if !app.buttons[page].waitForExistence(timeout: 6) { app.buttons["Plan"].tap() }
        XCTAssertTrue(app.buttons[page].waitForExistence(timeout: 6))
        app.buttons[page].tap(); sleep(1)
    }

    /// The text of a request on the sheet for asking Claude.
    private func said(_ app: XCUIApplication, _ words: String) -> Bool { app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch.waitForExistence(timeout: 4) }

    /// Swipe a line on Today to tick it, untick it, or delete it. Claude is told about the ticks.
    func testSwipingToday() throws {
        try needs27()
        let app = launch(["FATHOM_TODAY": "1"])
        openPlan(app, "Today")
        snap("300-today")
        let force = app.staticTexts["Force"].firstMatch, circle = app.buttons["complete-Force"]
        XCTAssertTrue(circle.waitForExistence(timeout: 5))
        swipe(force, by: 90, from: 0.5); snap("301-right")
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 3), "a swipe shows what it does")
        app.buttons["Done"].firstMatch.tap(); sleep(1); snap("302-ticked")
        XCTAssertEqual(circle.label, "Completed Force")
        XCTAssertEqual(app.buttons["complete-Machines"].label, "Complete Machines", "and no other")
        swipe(force, by: 90, from: 0.5); snap("303-right-again")
        XCTAssertTrue(app.buttons["Not done"].firstMatch.waitForExistence(timeout: 3), "now it unticks")
        app.buttons["Not done"].firstMatch.tap(); sleep(1)
        XCTAssertEqual(circle.label, "Complete Force")
        swipe(force, by: 300, from: 0.05); sleep(1); snap("304-all-the-way")
        XCTAssertEqual(circle.label, "Completed Force", "all the way does it at once")
        swipe(app.staticTexts["Machines"].firstMatch, by: -150, from: 0.6); snap("305-left")
        XCTAssertTrue(app.buttons["Change"].firstMatch.waitForExistence(timeout: 3))
        app.buttons["Delete"].firstMatch.tap(); sleep(1); snap("306-deleted")
        XCTAssertFalse(app.buttons["complete-Machines"].exists)
        app.buttons["Undo"].firstMatch.tap(); sleep(1)
        XCTAssertTrue(app.buttons["complete-Machines"].exists)
        askClaude(app); sleep(1); snap("307-told")
        XCTAssertTrue(said(app, "Ticked off: Force"), "Claude is told by itself")
    }

    /// Hold a line on Today, drag it up, and the times change to match. The meeting in between stays free.
    func testRearrangingToday() throws {
        try needs27()
        let app = launch(["FATHOM_ORDER": "1"])
        openPlan(app, "Today")
        snap("310-order")
        let names = ["Refraction", "The Revolt of 1857", "Quadratics"].map { app.staticTexts[$0].firstMatch }
        for n in names { XCTAssertTrue(n.waitForExistence(timeout: 5)) }
        func drag(past: CGFloat = 0.5) {
            let from = names[2].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), to = names[0].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: past))
            // Slowly, and held at the end: a drag goes through the system, and a simulator takes its time over that.
            from.press(forDuration: 1.5, thenDragTo: to, withVelocity: 120, thenHoldForDuration: 2.5)
            sleep(2)
        }
        drag(); snap("311-dropped")
        XCTAssertLessThan(names[2].frame.minY, names[0].frame.minY, "it's first now")
        XCTAssertLessThan(names[0].frame.minY, names[1].frame.minY, "and the others keep their order")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Quadratics is at'")).firstMatch.exists)
        app.buttons["Undo"].firstMatch.tap(); sleep(1); snap("312-undone")
        XCTAssertGreaterThan(names[2].frame.minY, names[1].frame.minY, "Undo puts them all back")
        drag(past: -1.4); snap("314-past-the-top")
        XCTAssertLessThan(names[2].frame.minY, names[0].frame.minY, "over the heading is first too")
        // A finger that moves first scrolls, and moves nothing.
        app.buttons["Undo"].firstMatch.tap(); sleep(1)
        let a = names[1].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -120)), withVelocity: .default, thenHoldForDuration: 0.1)
        sleep(1)
        XCTAssertFalse(app.buttons["Undo"].exists, "scrolling isn't dragging")
        drag()
        askClaude(app); sleep(1); snap("313-told")
        XCTAssertTrue(said(app, "Moved: Quadratics"), "Claude is told by itself")
        XCTAssertTrue(said(app, "Moved to fit: Refraction"))
    }

    /// The same swipes in Days, on tests and on chapters.
    func testSwipingElsewhere() throws {
        try needs27()
        let app = launch(["FATHOM_TODAY": "1"])
        openPlan(app, "Days")
        let tile = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Physics revision'")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        // Where it is depends on the time of day. Between the days at the top and the dock.
        let all = app.windows.firstMatch.frame
        for _ in 0..<8 where tile.frame.minY < 260 || tile.frame.maxY > all.height - 130 {
            let at = app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.55))
            at.press(forDuration: 0.05, thenDragTo: at.withOffset(CGVector(dx: 0, dy: tile.frame.minY < 260 ? 180 : -180)), withVelocity: .default, thenHoldForDuration: 0.2)
            sleep(1)
        }
        swipe(tile, by: -150, from: 0.8); snap("320-days-left")
        XCTAssertTrue(app.buttons["Change"].firstMatch.waitForExistence(timeout: 3))
        app.buttons["Change"].firstMatch.tap(); sleep(1)
        XCTAssertTrue(app.buttons["save"].waitForExistence(timeout: 4)); app.buttons["save"].tap(); sleep(1)
        swipe(tile, by: 90, from: 0.3); snap("321-days-right")
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 3))
        app.buttons["Done"].firstMatch.tap(); sleep(1); snap("322-days-done")
        XCTAssertTrue(app.buttons["Undo"].firstMatch.exists)
        app.buttons["Undo"].firstMatch.tap(); sleep(1)

        app.buttons["Tests"].tap(); sleep(1)
        let test = app.buttons.matching(NSPredicate(format: "label CONTAINS 'History unit test'")).firstMatch
        swipe(test, by: 100, from: 0.4); snap("323-tests-right")
        XCTAssertTrue(app.buttons["It's over"].firstMatch.waitForExistence(timeout: 3))
        swipe(test, by: -100, from: 0.6)
        swipe(test, by: -150, from: 0.8); snap("324-tests-left")
        XCTAssertTrue(app.buttons["Delete"].firstMatch.waitForExistence(timeout: 3))
        app.buttons["Delete"].firstMatch.tap(); sleep(1)
        XCTAssertFalse(test.exists)
        app.buttons["Undo"].firstMatch.tap(); sleep(1)

        app.buttons["Chapters"].tap(); sleep(1)
        let lenses = app.buttons["chapter-Lenses"], force = app.buttons["chapter-Force"]
        XCTAssertTrue(lenses.waitForExistence(timeout: 4))
        swipe(lenses, by: 100, from: 0.2); snap("325-chapters-right")
        XCTAssertGreaterThan(app.buttons.matching(NSPredicate(format: "label == 'Plan'")).count, 1, "the swipe's, and the dock's")
        swipe(force, by: 100, from: 0.2); snap("326-chapters-today")
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 3), "on today's list, so it can be ticked here too")
        app.buttons["Done"].firstMatch.tap(); sleep(1)
        app.buttons["Today"].tap(); sleep(1)
        XCTAssertEqual(app.buttons["complete-Force"].label, "Completed Force")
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
        dive(app)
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
        XCTAssertTrue(app.buttons["break-now"].waitForExistence(timeout: 5), "then it asks about the break")
        sleep(1); snap("04b-break-when")
        app.buttons["break-now"].tap()
        XCTAssertTrue(app.buttons["endbreak"].waitForExistence(timeout: 5))
        sleep(1); snap("05-break")
        app.buttons["endbreak"].tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["air"].waitForExistence(timeout: 5), "what was left of the break is kept")
        sleep(2); snap("06-now-after")
    }

    /// A long dive with gear on: it says what each piece did, and the wardrobe and the shop say what they do.
    func testTheGear() {
        let app = launch(["FATHOM_RICH": "1", "FATHOM_AGO": "44.5"])
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        allowAlerts()
        dive(app)
        allowAlerts()
        XCTAssertTrue(app.buttons["finished"].waitForExistence(timeout: 90), "it arrives by itself")
        XCTAssertTrue(app.staticTexts["gear-did"].waitForExistence(timeout: 10), "landing says what the gear did")
        let did = app.staticTexts["gear-did"].label.replacingOccurrences(of: "\u{00A0}", with: " ")
        for part in [" m from ", "sand dollar", "+3 min from"] { XCTAssertTrue(did.contains(part), did) }
        sleep(4); snap("16-gear-landed")
        let closet = launch(["FATHOM_RICH": "1", "FATHOM_OPEN": "wardrobe"])
        let kit = closet.descendants(matching: .any)["kit"].firstMatch
        XCTAssertTrue(kit.waitForExistence(timeout: 20))
        XCTAssertTrue(kit.label.contains("dollars"), kit.label)
        sleep(2); snap("16b-gear-wardrobe")
        let shop = launch(["FATHOM_RICH": "1", "FATHOM_OPEN": "shop"])
        XCTAssertTrue(shop.staticTexts["perk"].waitForExistence(timeout: 20))
        shop.descendants(matching: .any)["ware-tophat"].firstMatch.tap()
        sleep(1); snap("16c-gear-shop")
        XCTAssertTrue(shop.staticTexts["perk"].label.contains("%"), shop.staticTexts["perk"].label)
    }

    /// Up to the plan, add a block in two taps, look at tests, chapters and the logbook.
    func testPlanAndLogbook() {
        let app = launch()
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        app.buttons["Plan"].tap()
        sleep(2); snap("10-days")
        app.buttons["add"].tap()
        XCTAssertTrue(app.buttons["save"].waitForExistence(timeout: 5))
        app.buttons["Biology"].firstMatch.tap()
        sleep(1); snap("11-add")
        app.buttons["save"].tap()
        sleep(1)

        // Drag the first planned block down an hour: it should offer an undo.
        let block = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Quadratics' AND label CONTAINS 'put off'")).firstMatch
        if block.waitForExistence(timeout: 4) {
            let from = block.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
            from.press(forDuration: 0.6, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 175)), withVelocity: .slow, thenHoldForDuration: 0.3)
            XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 4), "putting a block off can be undone")
            snap("12-pushed")
            app.buttons["Undo"].tap()
        }
        // The dock's side buttons go there and back again.
        app.buttons["Plan"].tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5), "tapping Plan again goes back")
        app.buttons["Plan"].tap(); sleep(1)
        app.buttons["Tests"].tap(); sleep(1); snap("13-tests")
        app.buttons["Chapters"].tap(); sleep(1); snap("14-chapters")
        app.buttons["Logbook"].tap(); sleep(2); snap("15-log")
        app.swipeUp(); app.swipeUp(); sleep(1); snap("16-log-deeper")
        app.buttons["Logbook"].tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5))
        app.buttons["Settings"].tap(); sleep(1); snap("17-settings")
        let wake = app.buttons["Wake Claude when I send"].firstMatch
        XCTAssertTrue(wake.waitForExistence(timeout: 15), "settings lists it: \(app.buttons.allElementsBoundByIndex.map(\.label))")
        wake.tap()
        XCTAssertTrue(app.buttons["tryShortcut"].waitForExistence(timeout: 15)); snap("18-wake")
        app.swipeUp(); sleep(1); snap("19-wake-lower")
        XCTAssertFalse(app.switches["wakesClaude"].firstMatch.isEnabled, "nothing to switch on until it's been tried")
    }

    /// A newer one is said on opening, with a link to copy, and stays away on a dive.
    func testAnUpdate() {
        let app = launch(["FATHOM_UPDATE": "1"])
        let copy = app.buttons["update-copy"]
        XCTAssertTrue(copy.waitForExistence(timeout: 20))
        allowAlerts()
        sleep(1); snap("200-update")
        copy.tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Copied'")).firstMatch.waitForExistence(timeout: 4)); snap("201-copied")
        app.buttons["update-close"].tap()
        XCTAssertTrue(copy.waitForNonExistence(timeout: 4))
        XCUIDevice.shared.press(.home); sleep(2); app.activate()
        XCTAssertTrue(copy.waitForExistence(timeout: 10), "it's back the next time")
        dive(app)
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        XCTAssertFalse(copy.exists, "not on a dive")
    }

    /// The most there can be on the first screen: five strays, pets, saved air and a test tomorrow. The count's all there, the crowd isn't.
    func testACrowdedSea() {
        let app = launch(["FATHOM_CROWD": "1", "FATHOM_EVE": "1", "FATHOM_AIR": "8"])
        XCTAssertTrue(app.buttons["eve-everything"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["eve-everything"].tap()
        XCTAssertTrue(app.buttons["eve-back"].waitForExistence(timeout: 5), "there's a way back")
        app.buttons["sea-Physics"].tap()
        sleep(5); snap("39-crowded")
        XCTAssertTrue(app.buttons["sea-Physics"].label.contains("5 strays"), app.buttons["sea-Physics"].label)
        app.buttons["eve-back"].tap()
        XCTAssertTrue(app.buttons["eve-everything"].waitForExistence(timeout: 5))
    }

    /// A finger that lands on a block and moves is scrolling, however often. Only a held one picks it up.
    /// A nudge that runs into the next block pushes that one along.
    func testNudgingIntoTheNext() {
        let app = launch(["FATHOM_ORDER": "1"])
        openPlan(app, "Today")
        for i in 0..<2 {
            XCTAssertTrue(app.staticTexts["Refraction"].firstMatch.waitForExistence(timeout: 5))
            app.staticTexts["Refraction"].firstMatch.tap()
            XCTAssertTrue(app.buttons["nudge-10"].waitForExistence(timeout: 5))
            app.buttons["nudge-10"].tap(); sleep(1)
            app.buttons["save"].tap(); sleep(1); snap("33\(i)-nudged")
            // Ten minutes still fit in front of it. Twenty don't.
            XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'The Revolt of 1857 moved to'")).firstMatch.exists, i == 1)
        }
        app.buttons["Undo"].firstMatch.tap(); sleep(1); snap("332-undone")
    }

    /// In Days, a held block dropped onto another takes its place, on any iOS.
    func testSwappingInDays() {
        let app = launch(["FATHOM_ORDER": "1"])
        openPlan(app, "Days"); sleep(1)
        func tile(_ n: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS %@", n)).firstMatch }
        let a = tile("The Revolt of 1857"), b = tile("Quadratics")
        XCTAssertTrue(a.waitForExistence(timeout: 5) && b.exists)
        XCTAssertLessThan(a.frame.minY, b.frame.minY)
        snap("340-before")
        let from = b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.8, thenDragTo: a.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), withVelocity: .slow, thenHoldForDuration: 0.5)
        sleep(1); snap("341-swapped")
        XCTAssertLessThan(b.frame.minY, a.frame.minY, "they swapped")
        app.buttons["Undo"].firstMatch.tap(); sleep(1)
        XCTAssertLessThan(a.frame.minY, b.frame.minY, "Undo puts them back")
    }

    /// The names have to be there on every page, and the glass has to slide from one to the next.
    func testThePageSlider() {
        let app = launch()
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["Plan"].tap()
        XCTAssertTrue(app.buttons["Days"].waitForExistence(timeout: 6))
        let names = ["Days", "Today", "Tests", "Chapters"], whole = app.frame
        for (i, n) in names.enumerated() {
            if i > 0 { app.buttons[n].tap() }
            sleep(1); snap("32\(i)-slider-\(n)")
            XCTAssertTrue(app.buttons[n].isSelected, n)
            for m in names + ["more", "add"] { XCTAssertTrue(app.buttons[m].isHittable && whole.contains(app.buttons[m].frame), "\(m) is there on \(n)") }
        }
        func middle(_ n: String) -> XCUICoordinate { app.buttons[n].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)) }
        middle("Chapters").press(forDuration: 0.3, thenDragTo: middle("Today"), withVelocity: .slow, thenHoldForDuration: 0.3)
        sleep(1); snap("324-slid")
        XCTAssertTrue(app.buttons["Today"].isSelected, "the glass slides along")
    }

    func testScrollingOverBlocks() {
        let app = launch()
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["Plan"].tap(); sleep(2)
        let block = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Quadratics' AND label CONTAINS 'put off'")).firstMatch
        XCTAssertTrue(block.waitForExistence(timeout: 5))
        for i in 0..<3 {
            // One pull can glide the block out of sight, so each time starts from a fresh look at the day.
            app.buttons["Today"].tap(); sleep(1)
            app.buttons["Days"].tap(); sleep(1)
            XCTAssertTrue(block.waitForExistence(timeout: 5))
            // Late in the day there may be nothing left below. Then it's tried the other way.
            var moved = false
            for way in [-60.0, 60] where !moved {
                let was = block.frame.minY, from = block.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
                from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: way)), withVelocity: .default, thenHoldForDuration: 0.2)
                sleep(1)
                moved = !block.exists || abs(block.frame.minY - was) > 20
            }
            XCTAssertTrue(moved, "time \(i + 1): the day scrolls from on top of a block")
            XCTAssertTrue(app.buttons["Days"].isSelected, "and nothing else was touched")
        }
        XCTAssertFalse(app.buttons["Undo"].exists, "and nothing was moved")
        snap("38-scrolled")
        // Held first, the same finger moves the block, every time.
        for i in 0..<3 {
            app.buttons["Today"].tap(); sleep(1)
            app.buttons["Days"].tap(); sleep(1)
            let from = block.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
            from.press(forDuration: 0.6, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 175)), withVelocity: .slow, thenHoldForDuration: 0.3)
            XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 4), "time \(i + 1): a held block moves")
            app.buttons["Undo"].tap(); sleep(1)
        }
    }

    /// A packed day: nothing on top of anything else, close enough to read, and a clash that can be sent to Claude.
    func testABusyDay() {
        let app = launch(["FATHOM_BUSY": "1"])
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        allowAlerts()
        sleep(2); snap("30-clash-told")
        app.buttons["Plan"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tomorrow'")).firstMatch.tap()
        sleep(2); snap("31-busy")
        let events = app.buttons.matching(NSPredicate(format: "label CONTAINS 'verbs' OR label CONTAINS 'Rivers' OR label CONTAINS 'dentist' OR label CONTAINS 'plants'")).allElementsBoundByIndex.map(\.frame).filter { $0.height > 0 }
        for (i, a) in events.enumerated() { for b in events[(i + 1)...] { XCTAssertFalse(a.insetBy(dx: 1, dy: 1).intersects(b), "two things are on top of each other") } }
        app.scrollViews.element(boundBy: 1).pinch(withScale: 2.2, velocity: 1.2)
        sleep(1); snap("32-closer")
        XCTAssertTrue(app.buttons["fit"].waitForExistence(timeout: 3), "pinching zooms")
        app.buttons["fit"].tap()
        XCTAssertTrue(app.buttons["fit"].waitForNonExistence(timeout: 3), "Fit goes back to the whole day")
        // On something inside the day: a pinch across all of it would put a finger on the dock.
        let gran = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Breakfast with Gran'")).firstMatch, tall = gran.frame.height
        gran.pinch(withScale: 0.4, velocity: -1.5)
        sleep(1); snap("33-further")
        XCTAssertLessThan(gran.frame.height, tall * 0.8, "pinching the other way zooms out")
        app.buttons["fit"].tap(); sleep(1)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.32)))
        sleep(1); snap("37-lunch")
        app.buttons["notice"].tap()
        XCTAssertTrue(app.buttons["Move lunch"].waitForExistence(timeout: 4))
        app.buttons["Move lunch"].tap()
        sleep(1); snap("34-ask")
        app.buttons["save"].tap()
        sleep(1); snap("35-sent")
        XCTAssertFalse(app.buttons["notice"].exists, "Claude has it now")
        askClaude(app); sleep(1); snap("36-waiting")
        XCTAssertTrue(app.staticTexts["Waiting for Claude"].exists)
    }

    /// Put a block off again and again: free nudges, then its move, then what it costs.
    func testPuttingItOff() {
        let app = launch(["FATHOM_BUSY": "1", "FATHOM_LIMITS": "1"])
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["Plan"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tomorrow'")).firstMatch.tap()
        sleep(2)
        let tile = app.buttons.matching(NSPredicate(format: "label CONTAINS 'left · next move'")).firstMatch
        for _ in 0..<4 where !tile.isHittable { app.swipeUp(); sleep(1) }
        snap("38-allowance")
        let says = app.descendants(matching: .any)["allowance"].firstMatch
        var said: [String] = []
        for i in 0..<6 {
            XCTAssertTrue(tile.waitForExistence(timeout: 5), "each block says what it has left")
            tile.tap()
            XCTAssertTrue(app.buttons["nudge-10"].waitForExistence(timeout: 5))
            sleep(1); if i == 0 { snap("39-sheet") }
            app.buttons["nudge-10"].tap()
            XCTAssertTrue(says.waitForExistence(timeout: 5), "nothing is in the way of the times")
            sleep(1)
            said.append(says.label)
            if says.label.contains("Past the limit") { snap("39-past-the-limit") }
            app.buttons["save"].tap(); sleep(1)
            if said.last?.contains("Past the limit") == true { break }
        }
        snap("39-it-costs")
        XCTAssertTrue(said.first?.contains("Free nudge") == true, "\(said)")
        XCTAssertTrue(said.dropLast().last?.contains("Its last move") == true, "\(said)")
        XCTAssertTrue(said.last?.contains("Past the limit") == true, "\(said)")
        XCTAssertTrue(app.buttons["Undo"].exists, "and it can be taken back")
    }

    /// Say how hard a chapter is with one tap, then go over one that's due and say it again with the water.
    func testGoingOverItAgain() {
        let app = launch(["FATHOM_AGAIN": "1"])
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["Plan"].tap(); sleep(1)
        app.buttons["Chapters"].tap(); sleep(1)
        app.buttons["rate-hard-Machines"].tap(); sleep(1); snap("42-chapters")
        XCTAssertTrue(app.buttons["rate-hard-Machines"].isSelected)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Again in 2 days'")).firstMatch.exists, "the time to the next one is running")
        let water = app.descendants(matching: .any)["depth"].firstMatch, when = app.staticTexts["again-when"]

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.buttons["again"].waitForExistence(timeout: 5), "one that's due is brought up")
        sleep(1); snap("43-been-a-while")
        app.buttons["again"].tap(); sleep(1); snap("44-once-more")
        dive(app)
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        sleep(33)
        app.buttons["surface"].press(forDuration: 1.6)
        XCTAssertTrue(app.buttons["finished"].waitForExistence(timeout: 8))
        sleep(3); snap("45-landed")
        app.buttons["finished"].tap()
        XCTAssertTrue(water.waitForExistence(timeout: 5), "and asks again")
        sleep(1)
        slide(water, from: 0.54, to: 0.69)
        XCTAssertEqual(water.value as? String, "Easy")
        XCTAssertTrue(when.label.contains("in 12 days"), when.label)
        sleep(1); snap("46-easy")
        app.buttons["save"].tap()
        XCTAssertTrue(app.buttons["break-save"].waitForExistence(timeout: 5))
        sleep(1); snap("47-break-when")
        app.buttons["break-save"].tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5), "saved, so there's no break now")
        XCTAssertTrue(app.buttons["air"].label.contains("3 min"), app.buttons["air"].label)
        sleep(1); snap("48-saved")
    }

    /// What's on today, one chapter to a line: rate them, tick one and take it back, and ask for a new time for yesterday's. Other days can't be completed.
    func testWavingAwayGoingOverItAgain() {
        let app = launch(["FATHOM_AGAIN": "1"])
        let card = app.buttons["again"], force = app.buttons["maybe-Force"]
        XCTAssertTrue(card.waitForExistence(timeout: 20), "it's due")
        allowAlerts()
        sleep(1); snap("46-with-an-x")
        app.buttons["again-close"].tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "the X puts it away")
        XCTAssertTrue(app.buttons["dive"].exists, "and nothing else happens")
        app.buttons["Plan"].tap()
        XCTAssertTrue(app.buttons["Today"].waitForExistence(timeout: 6))
        app.buttons["Today"].tap()
        for _ in 0..<4 where !force.isHittable { app.swipeUp() }
        XCTAssertTrue(force.waitForExistence(timeout: 5), "it's on Today instead")
        sleep(1); snap("47-possibly")
        force.tap()
        XCTAssertTrue(app.staticTexts["Plan my revision"].waitForExistence(timeout: 5))
        sleep(1); snap("48-when")
        app.buttons["save"].tap()
        XCTAssertTrue(app.buttons["plan-maybe"].waitForNonExistence(timeout: 5), "Claude has it now")
        XCTAssertFalse(force.isEnabled)
        sleep(1); snap("49-sent")
    }

    func testCompletingToday() {
        let app = launch(["FATHOM_TODAY": "1"])
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["Plan"].tap()
        // The first tap of a run can get lost while the simulator is still waking up.
        if !app.buttons["Today"].waitForExistence(timeout: 6) { app.buttons["Plan"].tap() }
        XCTAssertTrue(app.buttons["Today"].waitForExistence(timeout: 6))
        app.buttons["Today"].tap()
        let done = app.buttons["complete-Machines"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        sleep(1); snap("90-today")
        XCTAssertTrue(app.buttons["rate-medium-Force"].isSelected)
        XCTAssertTrue(app.buttons["Say which chapters"].exists, "the other one has none")
        XCTAssertFalse(app.buttons["complete-Lenses"].exists, "that's tomorrow")
        app.buttons["rate-hard-Machines"].tap()
        XCTAssertTrue(app.buttons["rate-hard-Machines"].isSelected)
        XCTAssertEqual(done.label, "Complete Machines", "saying how hard isn't finishing")
        done.tap(); sleep(1); snap("91-completed")
        XCTAssertEqual(done.label, "Completed Machines")
        XCTAssertEqual(app.buttons["complete-Force"].label, "Complete Force", "only the one that was ticked")
        app.buttons["Undo"].firstMatch.tap(); sleep(1)
        XCTAssertEqual(done.label, "Complete Machines")
        done.tap(); sleep(1)
        app.buttons["rate-dont_know-Machines"].tap(); sleep(1); snap("91-dont-know")
        XCTAssertEqual(done.label, "Not known yet, Machines", "one you don't know isn't completed")
        app.buttons["rate-hard-Machines"].tap()
        XCTAssertEqual(done.label, "Completed Machines")
        done.tap(); sleep(1)
        XCTAssertEqual(done.label, "Complete Machines")
        XCTAssertTrue(app.buttons["complete-Photosynthesis"].exists, "yesterday's wasn't done")
        for _ in 0..<3 where !app.buttons["replan"].isHittable { app.swipeUp() }
        app.buttons["replan"].tap(); sleep(1); snap("91b-replan")
        XCTAssertFalse(app.buttons["replan"].exists, "asked once is enough")
        for _ in 0..<3 where !app.buttons["Say which chapters"].isHittable { app.swipeDown() }
        app.buttons["Say which chapters"].tap()
        XCTAssertTrue(app.buttons["Complete"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["chapters"].firstMatch.tap(); sleep(1); snap("92-which")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'The Merchant of Venice'")).firstMatch.tap(); sleep(1)
        // The first tap outside the menu only closes it. (One up by the clock doesn't even do that.)
        // These are all on the block's name, well above the menu: a tap on the chapter again would untick it.
        for y in [0.37, 0.38, 0.37] where !app.buttons["save"].isHittable { app.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: y)).tap(); sleep(1) }
        snap("92b-chosen")
        app.buttons["save"].tap()
        XCTAssertTrue(app.buttons["rate-easy-The Merchant of Venice"].waitForExistence(timeout: 5), "now it says which")
        XCTAssertFalse(app.buttons["Say which chapters"].exists)
        sleep(1); snap("93-named")
        app.buttons["Chapters"].tap(); sleep(1); snap("94-rated")
        app.buttons["chapter-Force"].tap()
        XCTAssertTrue(app.buttons["Plan a block for it"].waitForExistence(timeout: 5))
        sleep(1); snap("95-chapter")
        app.buttons["Plan a block for it"].tap()
        XCTAssertTrue(app.buttons["chapters"].firstMatch.waitForExistence(timeout: 5), "straight on to finding it a time")
        sleep(1); snap("96-plan")
    }

    /// Say how a test went, make a heavy day light, and do a past paper with a score.
    func testTestsAndALightDay() {
        let app = launch(["FATHOM_TESTS": "1"])
        XCTAssertTrue(app.buttons["debrief"].waitForExistence(timeout: 20), "a test that's over is asked about")
        allowAlerts()
        sleep(1); snap("100-over")
        app.buttons["debrief"].tap()
        XCTAssertTrue(app.buttons["badly-Genetics"].waitForExistence(timeout: 5))
        app.buttons["badly-Genetics"].tap()
        sleep(1); snap("101-debrief")
        app.buttons["save"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Genetics will be back in 2 days'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["debrief"].waitForNonExistence(timeout: 5), "once is enough")

        app.buttons["Plan"].tap(); sleep(1)
        app.buttons["Today"].tap()
        XCTAssertTrue(app.buttons["light-day"].waitForExistence(timeout: 5))
        sleep(1); snap("102-heavy")
        app.buttons["light-day"].tap(); sleep(1); snap("103-light")
        XCTAssertTrue(app.buttons["complete-Refraction"].exists, "the nearest test stays, whatever else goes")
        XCTAssertTrue(app.buttons["complete-The Revolt of 1857"].exists)
        XCTAssertFalse(app.buttons["complete-Quadratics"].exists); XCTAssertFalse(app.buttons["light-day"].exists)

        app.buttons["Tests"].tap(); sleep(1); snap("104-tests")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Physics midterm'")).firstMatch.tap()
        let paper = app.buttons["paper"]
        XCTAssertTrue(paper.waitForExistence(timeout: 5))
        for _ in 0..<5 where !paper.isHittable { app.swipeUp() }
        sleep(1); snap("105-paper")
        paper.tap()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5), "one dive, straight away")
        sleep(33); snap("106-down")
        app.buttons["surface"].press(forDuration: 1.6)
        XCTAssertTrue(app.buttons["add-score"].waitForExistence(timeout: 8))
        sleep(3)
        app.buttons["add-score"].tap()
        let got = app.textFields["score"], of = app.textFields["out-of"]
        XCTAssertTrue(got.waitForExistence(timeout: 5))
        got.tap(); got.typeText("64"); of.tap(); of.typeText("80")
        sleep(1); snap("107-score")
        app.buttons["save"].tap(); sleep(1); snap("108-landed")
        app.buttons["break-save"].tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5))
        app.buttons["Plan"].tap(); sleep(1)
        app.buttons["Tests"].tap(); sleep(1); snap("109-scored")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS '64/80'")).firstMatch.exists, "and it's still there after the break")
        app.buttons["Logbook"].tap(); sleep(2); snap("110-best-time")
    }

    /// Only the hard ones, in one subject and in all of them, then ask Claude to plan them.
    func testHowHardAndAPlan() {
        let app = launch(["FATHOM_RATED": "1"])
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["Plan"].tap(); sleep(1)
        app.buttons["Chapters"].tap()
        let force = app.buttons["chapter-Force"], work = app.buttons["chapter-Work and Power"], cells = app.buttons["chapter-Cell Division"]
        XCTAssertTrue(app.buttons["only-hard"].waitForExistence(timeout: 5))
        sleep(1); snap("80-physics")
        app.buttons["only-hard"].tap()
        XCTAssertTrue(force.waitForNonExistence(timeout: 3), "it was medium")
        XCTAssertTrue(work.exists); XCTAssertFalse(app.buttons["chapter-Lenses"].exists, "nobody has said yet")
        sleep(1); snap("81-hard-physics")
        app.buttons["everything"].tap()
        XCTAssertTrue(work.waitForExistence(timeout: 3)); XCTAssertFalse(cells.exists)
        app.buttons["only-easy"].tap()
        XCTAssertTrue(cells.waitForExistence(timeout: 3)); XCTAssertFalse(work.exists)
        app.buttons["only-easy"].tap()
        XCTAssertTrue(force.waitForExistence(timeout: 3), "tapping it again shows them all")
        sleep(1); snap("82-everything")
        app.buttons["plan-revision"].tap()
        XCTAssertTrue(app.staticTexts["Plan my revision"].waitForExistence(timeout: 5))
        sleep(1); snap("83-plan")
        app.buttons["save"].tap()
        XCTAssertTrue(app.buttons["plan-revision"].waitForNonExistence(timeout: 5), "Claude has them all now")
        askClaude(app)
        XCTAssertTrue(app.staticTexts["Waiting for Claude"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Work and Power (Physics): hard, due'")).firstMatch.exists, "how hard and when")
        sleep(1); snap("84-sent")
    }

    /// Keep going after a dive and its break is saved. Later, take some of what's in the tank, and get back what isn't used.
    func testTheAirTank() {
        let app = launch(["FATHOM_AIR": "22"])
        let air = app.buttons["air"]
        XCTAssertTrue(air.waitForExistence(timeout: 20))
        dive(app)
        allowAlerts()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        sleep(32)
        app.buttons["surface"].press(forDuration: 1.6)
        XCTAssertTrue(app.buttons["Another go"].waitForExistence(timeout: 8))
        app.buttons["Another go"].tap()
        XCTAssertTrue(app.buttons["keep-going"].waitForExistence(timeout: 5))
        app.buttons["keep-going"].tap()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5), "straight back down")
        sleep(1); snap("70-kept-going")
        app.buttons["surface"].press(forDuration: 1.6)
        XCTAssertTrue(air.waitForExistence(timeout: 8))
        XCTAssertTrue(air.label.contains("25 min"), air.label)
        sleep(1); snap("71-now")
        air.tap()
        XCTAssertTrue(app.buttons["air-5"].waitForExistence(timeout: 5))
        sleep(1); snap("72-tank")
        app.buttons["air-5"].tap()
        app.buttons["save"].tap()
        XCTAssertTrue(app.buttons["endbreak"].waitForExistence(timeout: 5), "the break is running")
        sleep(1); snap("73-break")
        app.buttons["endbreak"].tap()
        XCTAssertTrue(air.waitForExistence(timeout: 5))
        XCTAssertTrue(air.label.contains("25 min"), "what wasn't used goes back: \(air.label)")
        app.buttons["Settings"].tap()
        let trial = app.buttons["trial"]
        for _ in 0..<6 where !trial.isHittable { app.swipeUp() }
        trial.tap()
        sleep(1); snap("74-settings")
        sleep(5); snap("75-heard")
    }

    /// Aboard: up the ladder to the shop and the wardrobe, and down to the aquarium.
    func testTheDecks() {
        for deck in ["0", "2"] {
            let app = launch(["FATHOM_RICH": "1", "FATHOM_DECK": deck])
            XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
            allowAlerts()
            sleep(2); snap("12\(deck)-outside")
            app.buttons["aboard"].tap()
            XCTAssertTrue(app.buttons["ashore"].waitForExistence(timeout: 6), "tapping the sub goes aboard")
            sleep(4); snap("12\(deck)-climbing")
            sleep(12); snap("12\(deck)-there")
            app.terminate()
        }
        for screen in ["shop", "wardrobe"] {
            let app = launch(["FATHOM_RICH": "1", "FATHOM_OPEN": screen])
            sleep(4); snap("13-\(screen)")
            app.swipeUp(); sleep(1); snap("13-\(screen)-lower")
            app.terminate()
        }
    }

    private func slide(_ water: XCUIElement, from: Double, to: Double) {
        water.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
            .press(forDuration: 0.1, thenDragTo: water.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)), withVelocity: .slow, thenHoldForDuration: 0.2)
        sleep(1)
    }

    /// The very first launch: no account, nothing planned. It should still be one tap from starting.
    func testFirstLaunch() {
        let app = launch(["FATHOM_EMPTY": "1"])
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        sleep(2); snap("20-first-launch")
        // Dive asks how deep. Water up is longer, and over the top there's no limit.
        app.buttons["dive"].tap()
        let length = app.descendants(matching: .any)["length"].firstMatch
        XCTAssertTrue(length.waitForExistence(timeout: 5))
        sleep(1); snap("21-how-deep")
        XCTAssertEqual(length.value as? String, "45 minutes")
        pull(app, from: 0.5, to: 0.42)
        snap("21b-longer")
        XCTAssertGreaterThan(Int((length.value as? String ?? "").prefix { $0.isNumber }) ?? 0, 45, "water up is longer")
        pull(app, from: 0.6, to: 0.2)
        snap("22-no-limit")
        XCTAssertEqual(length.value as? String, "No limit")
        pull(app, from: 0.4, to: 0.62)
        XCTAssertNotEqual(length.value as? String, "No limit", "and back again")
        snap("22b-back")
        app.buttons["No limit"].tap()
        XCTAssertEqual(length.value as? String, "No limit")
        app.buttons["go"].press(forDuration: 1.4)
        XCTAssertTrue(app.buttons["go"].exists, "letting go early keeps the line on")
        app.buttons["go"].press(forDuration: 4)
        allowAlerts()
        sleep(3); snap("23-free-dive")
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        app.buttons["surface"].press(forDuration: 1.6)
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5), "coming straight back up is a slip, not a dive")
    }

    /// To another sea with a tap and with a swipe, then pick what the dive is for, before it and during it.
    func testTheSeas() {
        let app = launch()
        let physics = app.buttons["sea-Physics"], biology = app.buttons["sea-Biology"], history = app.buttons["sea-History"], pick = app.buttons["pick"]
        XCTAssertTrue(physics.waitForExistence(timeout: 20))
        allowAlerts()
        sleep(2); snap("140-the-sea-you-need")
        XCTAssertTrue(physics.isSelected, "it opens where the next thing is")
        biology.tap()
        snap("141a-leaving"); snap("141b-leaving")
        sleep(4); snap("142-biology")
        XCTAssertTrue(biology.isSelected)
        let water = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.72))
        water.press(forDuration: 0.01, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.72)), withVelocity: .fast, thenHoldForDuration: 0)
        sleep(4); snap("143-swiped")
        XCTAssertTrue(history.isSelected, "a swipe goes to the next one")

        app.buttons["dive"].tap()
        XCTAssertTrue(pick.waitForExistence(timeout: 5))
        sleep(1); snap("144-how-deep")
        XCTAssertTrue(pick.label.contains("The Revolt of 1857"), "what's waiting in that sea: \(pick.label)")
        pick.tap()
        XCTAssertTrue(app.buttons["todo-Refraction"].waitForExistence(timeout: 5), "the list comes first")
        sleep(1); snap("145-pick")
        app.buttons["todo-Refraction"].tap()
        XCTAssertTrue(app.buttons["go"].waitForExistence(timeout: 5))
        sleep(1); snap("146-picked")
        XCTAssertTrue(pick.label.contains("Refraction"), pick.label)
        app.buttons["go"].tap()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        sleep(2); snap("147-diving")
        pick.tap()
        let lit = app.buttons["Eng Lit"].firstMatch, merchant = app.buttons["pick-The Merchant of Venice"]
        XCTAssertTrue(app.buttons["Biology"].firstMatch.waitForExistence(timeout: 5))
        // The row starts at the subject it's on, with the rest off the edge.
        app.buttons["History"].firstMatch.swipeLeft(); sleep(1)
        lit.tap(); sleep(1); snap("148-any-chapter")
        merchant.tap(); sleep(3); snap("149-another-sea")
        XCTAssertTrue(pick.label.contains("The Merchant of Venice"), pick.label)
        XCTAssertTrue(app.buttons["surface"].exists, "still on the same dive")
    }

    /// One chapter of a block with two: finishing it leaves the other on the list.
    func testDivingForOneChapter() {
        let app = launch(["FATHOM_TODAY": "1", "FATHOM_FOCUS": "1"])
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["dive"].tap()
        XCTAssertTrue(app.buttons["pick"].waitForExistence(timeout: 5))
        app.buttons["pick"].tap()
        XCTAssertTrue(app.buttons["todo-Machines"].waitForExistence(timeout: 5))
        app.buttons["todo-Machines"].tap()
        XCTAssertTrue(app.buttons["go"].waitForExistence(timeout: 5))
        app.buttons["go"].tap()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        sleep(33)
        app.buttons["surface"].press(forDuration: 1.6)
        XCTAssertTrue(app.buttons["finished"].waitForExistence(timeout: 8))
        app.buttons["finished"].tap()
        XCTAssertTrue(app.buttons["break-save"].waitForExistence(timeout: 5))
        sleep(1); snap("150-one-done")
        app.buttons["break-save"].tap()
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 5))
        app.buttons["Plan"].tap(); sleep(1)
        if app.buttons["Today"].waitForExistence(timeout: 5) { app.buttons["Today"].tap() }
        XCTAssertTrue(app.buttons["complete-Machines"].waitForExistence(timeout: 5))
        sleep(1); snap("151-the-other-stays")
        XCTAssertEqual(app.buttons["complete-Machines"].label, "Completed Machines")
        XCTAssertEqual(app.buttons["complete-Force"].label, "Complete Force")
    }

    /// Held or tapped twice, the calendar button opens into the plan's pages. On a dive too, and the dive goes on.
    func testThePagesFromTheCalendar() {
        let app = launch(["FATHOM_TODAY": "1"])
        let plan = app.buttons["Plan"].firstMatch, tests = app.buttons["leaf-tests"], today = app.buttons["leaf-today"]
        XCTAssertTrue(plan.waitForExistence(timeout: 20))
        allowAlerts()
        plan.press(forDuration: 0.8)
        XCTAssertTrue(tests.waitForExistence(timeout: 5), "holding it opens the pages")
        sleep(1); snap("160-pages")
        tests.tap()
        XCTAssertTrue(app.buttons["add"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["add"].label, "Add a test", "straight to the tests")
        XCTAssertFalse(tests.exists, "and it closes")
        plan.tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5), "one tap still goes there and back")
        plan.doubleTap()
        XCTAssertTrue(today.waitForExistence(timeout: 5), "so does tapping twice")
        sleep(1)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.4)).tap()
        XCTAssertTrue(today.waitForNonExistence(timeout: 5), "a tap beside it closes it")

        plan.press(forDuration: 0.8)
        XCTAssertTrue(today.waitForExistence(timeout: 5)); sleep(1)
        let to = today.frame, whole = app.frame
        app.buttons["leaf-close"].tap()
        XCTAssertTrue(today.waitForNonExistence(timeout: 5)); sleep(1)
        plan.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.5, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: to.midX / whole.width, dy: to.midY / whole.height)))
        XCTAssertTrue(app.buttons["complete-Machines"].waitForExistence(timeout: 5), "held, slid up and let go on Today, all in one")
        XCTAssertFalse(today.exists, "and it closes")
        plan.tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 5))

        dive(app)
        allowAlerts()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        sleep(2)
        for how in ["tap", "hold", "twice"] {
            switch how { case "tap": plan.tap(); case "hold": plan.press(forDuration: 0.8); default: plan.doubleTap() }
            XCTAssertTrue(today.waitForExistence(timeout: 5), "\(how) opens it on a dive")
            sleep(1)
            XCTAssertTrue(today.exists, "\(how) leaves it open")
            if how == "tap" { snap("161-pages-diving") }
            if how != "twice" { app.buttons["leaf-close"].tap(); XCTAssertTrue(today.waitForNonExistence(timeout: 5)) }
        }
        today.tap()
        XCTAssertTrue(app.buttons["complete-Machines"].waitForExistence(timeout: 5))
        sleep(1); snap("162-today-diving")
        app.buttons["back-to-dive"].tap()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5), "back on the same dive")
        XCTAssertTrue(app.buttons["Pause"].exists, "and it never stopped")
    }

    /// Done with a chapter mid-dive: on to the next one, and the clock doesn't stop.
    func testDoneAndOnToTheNext() {
        let app = launch(["FATHOM_TODAY": "1", "FATHOM_AGO": "20"])
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["dive"].tap()
        let pick = app.buttons["pick"].firstMatch, done = app.buttons["done-next"]
        XCTAssertTrue(pick.waitForExistence(timeout: 5))
        pick.tap()
        XCTAssertTrue(app.buttons["todo-Force"].waitForExistence(timeout: 5))
        XCTAssertFalse(done.exists, "nothing to finish before you're down")
        app.buttons["todo-Force"].tap()
        XCTAssertTrue(app.buttons["go"].waitForExistence(timeout: 5))
        app.buttons["go"].tap()
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5))
        sleep(1); pick.tap()
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        sleep(1); snap("165-done-or-next")
        XCTAssertTrue(done.label.contains("Machines"), done.label)
        done.tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 5))
        XCTAssertTrue(pick.label.contains("Machines"), "on to the next: \(pick.label)")
        XCTAssertTrue(app.buttons["surface"].exists, "still on the same dive")
        XCTAssertTrue(app.buttons["Pause"].exists, "with the clock running")
        snap("166-on-to-the-next")
        app.buttons["Undo"].tap(); sleep(1)
        XCTAssertTrue(pick.label.contains("Force"), "it can be taken back: \(pick.label)")
        pick.tap()
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        sleep(1); done.tap(); sleep(33)
        XCTAssertTrue(pick.label.contains("Machines"), pick.label)
        app.buttons["surface"].press(forDuration: 1.6)
        XCTAssertTrue(app.buttons["finished"].waitForExistence(timeout: 8), "only the last one is asked about")
        XCTAssertTrue(app.staticTexts["on-the-way"].label.contains("Force"))
        sleep(4); snap("167-landed-after-two")
        app.buttons["finished"].tap()
        XCTAssertTrue(app.buttons["break-save"].waitForExistence(timeout: 5))
        sleep(1); snap("168-how-hard-were-they")
        app.buttons["break-save"].tap()
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 5))
        app.buttons["Plan"].press(forDuration: 0.8)
        XCTAssertTrue(app.buttons["leaf-today"].waitForExistence(timeout: 5))
        app.buttons["leaf-today"].tap()
        XCTAssertTrue(app.buttons["complete-Force"].waitForExistence(timeout: 5))
        sleep(1); snap("169-both-done")
        for c in ["Force", "Machines"] { XCTAssertEqual(app.buttons["complete-\(c)"].label, "Completed \(c)") }
    }

    /// Two hours of focus bring up a chest. It opens, it can be saved for later, and the list is yours to change.
    func testAReward() {
        let app = launch(["FATHOM_PRIZE": "1", "FATHOM_FOCUS": "1"])
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["rewards"].exists, "how long until the next one")
        dive(app)
        allowAlerts()
        XCTAssertTrue(app.buttons["chest"].waitForExistence(timeout: 100), "a chest comes up with you")
        sleep(1); snap("60-chest")
        app.buttons["chest"].tap()
        sleep(2); snap("61-open")
        app.buttons["Save it for later"].tap()
        XCTAssertTrue(app.buttons["finished"].waitForExistence(timeout: 5))
        app.buttons["finished"].tap()
        XCTAssertTrue(app.buttons["break-now"].waitForExistence(timeout: 5))
        app.buttons["break-now"].tap()
        XCTAssertTrue(app.buttons["endbreak"].waitForExistence(timeout: 5))
        app.buttons["endbreak"].tap()
        XCTAssertTrue(app.buttons["Logbook"].waitForExistence(timeout: 5))
        app.buttons["Logbook"].tap()
        sleep(1); snap("62-log")
        app.buttons["rewards"].firstMatch.tap()
        let use = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Use '"))
        XCTAssertTrue(use.firstMatch.waitForExistence(timeout: 5))
        sleep(1); snap("63-rewards")
        XCTAssertEqual(use.count, 3, "two from before and the new one")
        use.firstMatch.tap()
        XCTAssertTrue(app.buttons["Undo"].firstMatch.waitForExistence(timeout: 4))
        snap("64-used")
        XCTAssertEqual(use.count, 2)
        app.swipeUp()
        app.buttons["add-great"].tap()
        let title = app.descendants(matching: .any)["reward-title"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        title.tap()
        title.typeText("Chips by the sea")
        app.buttons["size-super_intense"].tap()
        sleep(1); snap("65-add")
        app.buttons["save"].tap()
        sleep(1); app.swipeUp(); app.swipeUp(); sleep(1); snap("66-list")
        XCTAssertTrue(app.buttons["Chips by the sea"].exists)
    }

    /// Holding Dive skips the question. And the sub, the lamp and the water can all be played with.
    func testPlayingAndHolding() {
        let app = launch(["FATHOM_MEALS": "1"])
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        allowAlerts()
        let sea = app.windows.firstMatch
        func at(_ x: Double, _ y: Double) -> XCUICoordinate { sea.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
        at(0.5, 0.6).press(forDuration: 0.1, thenDragTo: at(0.2, 0.42), withVelocity: .default, thenHoldForDuration: 0)
        snap("50-thrown")
        sleep(1); snap("51-swinging")
        at(0.15, 0.75).press(forDuration: 1.2, thenDragTo: at(0.85, 0.4), withVelocity: .slow, thenHoldForDuration: 0)
        at(0.8, 0.7).tap(); sleep(1); snap("52-ping")
        XCTAssertTrue(app.buttons["dive"].exists, "playing never starts a dive")
        sleep(4)
        at(0.5, 0.6).press(forDuration: 0.1, thenDragTo: at(0.5, 0.84), withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertTrue(app.buttons["go"].waitForExistence(timeout: 4), "pulled all the way down, it asks how deep")
        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 4))
        app.buttons["dive"].press(forDuration: 4.5)
        XCTAssertTrue(app.buttons["surface"].waitForExistence(timeout: 5), "holding goes straight down")
        sleep(1); snap("53-held")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'minutes so far'")).firstMatch.exists, "with no limit")
    }

    /// More time without stopping, and a saved break that turned into one anyway.
    func testAddingTimeAndStillHere() {
        func left(_ app: XCUIApplication, _ n: Int) -> XCUIElement { app.staticTexts.matching(NSPredicate(format: "label == %@", "\(n) minutes left")).firstMatch }
        var app = launch()
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        allowAlerts()
        dive(app)
        XCTAssertTrue(app.buttons["extend"].waitForExistence(timeout: 8))
        XCTAssertTrue(left(app, 45).waitForExistence(timeout: 5))
        app.buttons["extend"].tap()
        XCTAssertTrue(left(app, 55).waitForExistence(timeout: 5))
        sleep(1); snap("126-more-time")
        app.buttons["extend"].press(forDuration: 1)
        XCTAssertTrue(app.sliders["longer"].waitForExistence(timeout: 5))
        sleep(1); snap("126-how-much")
        app.buttons["save"].tap()
        XCTAssertTrue(left(app, 65).waitForExistence(timeout: 5))
        sleep(1)
        app.buttons["extend"].press(forDuration: 1)
        XCTAssertTrue(app.buttons["let-go"].waitForExistence(timeout: 5))
        app.buttons["let-go"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'minutes so far'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["extend"].exists)
        sleep(1); snap("126-let-go")
        app.terminate()

        let late = ["FATHOM_AIR": "10", "FATHOM_LATE": "7.02", "FATHOM_SAVED": "1"]
        app = launch(late)
        XCTAssertTrue(app.buttons["still-here"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["air"].label.contains("8 min"), app.buttons["air"].label)
        sleep(1); snap("127-still-here")
        app.buttons["still-here"].tap()
        XCTAssertTrue(app.buttons["still-here"].waitForNonExistence(timeout: 5), "only once")
        XCTAssertTrue(app.buttons["air"].label.contains("8 min"), "what went stays gone")
        sleep(1); snap("128-five-more")
        app.terminate()

        app = launch(late)
        XCTAssertTrue(app.buttons["taking-break"].waitForExistence(timeout: 20))
        app.buttons["taking-break"].tap()
        XCTAssertTrue(app.buttons["endbreak"].waitForExistence(timeout: 5))
        sleep(1); snap("129-a-break-after-all")
    }

    /// Any number of minutes, from the tank and after a dive. Fourteen minutes late has cost twelve; back down, the dive is slow and its
    /// break pays some back.
    func testBreaksToTheMinuteAndComingBackLate() {
        var app = launch(["FATHOM_AIR": "22"])
        XCTAssertTrue(app.buttons["air"].waitForExistence(timeout: 20))
        allowAlerts()
        app.buttons["air"].tap()
        XCTAssertTrue(app.buttons["air-5"].waitForExistence(timeout: 5))
        app.buttons["air-5"].tap()
        app.buttons["break-less"].tap(); app.buttons["break-less"].tap()
        let length = app.descendants(matching: .any)["break-length"].firstMatch
        XCTAssertTrue(length.label.contains("3 min") && length.label.contains("Back at"), length.label)
        sleep(1); snap("120-three-minutes")
        app.buttons["save"].tap()
        XCTAssertTrue(app.buttons["endbreak"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["3 min break"].exists || app.staticTexts["3 MIN BREAK"].exists)
        app.buttons["endbreak"].tap()
        XCTAssertTrue(app.buttons["excuse"].waitForExistence(timeout: 5), "back up, with a little while to get down")
        sleep(1); snap("121-still-up")
        app.terminate()

        app = launch(["FATHOM_AIR": "2", "FATHOM_LATE": "14.02"])
        let air = app.buttons["air"]
        XCTAssertTrue(air.waitForExistence(timeout: 20))
        XCTAssertTrue(air.label.contains("10 min of break owed"), air.label)
        sleep(1); snap("122-late")
        air.tap(); sleep(2); snap("123-owed")
        pull(app, from: 0.56, to: 0.97)
        app.buttons["excuse"].tap()
        XCTAssertTrue(app.buttons["Family"].waitForExistence(timeout: 5))
        sleep(1); snap("124-reasons")
        app.buttons["Family"].tap()
        XCTAssertTrue(app.buttons["excuse"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(air.label.contains("2 min of break saved"), air.label)
        app.terminate()

        app = launch(["FATHOM_AIR": "2", "FATHOM_LATE": "14.02", "FATHOM_FOCUS": "1"])
        XCTAssertTrue(app.buttons["dive"].waitForExistence(timeout: 20))
        dive(app)
        XCTAssertTrue(app.buttons["finished"].waitForExistence(timeout: 90))
        XCTAssertTrue(app.staticTexts["drag"].waitForExistence(timeout: 8), "it sank slower")
        app.buttons["finished"].tap()
        XCTAssertTrue(app.buttons["break-save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["break-now"].exists, "what it earned is owed")
        sleep(1); snap("125-paying-back")
        app.buttons["break-save"].tap()
        XCTAssertTrue(app.buttons["air"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["air"].label.contains("7 min of break owed"), app.buttons["air"].label)
    }

    private func pull(_ app: XCUIApplication, from: Double, to: Double) {
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
            .press(forDuration: 0.1, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)), withVelocity: .slow, thenHoldForDuration: 0.3)
        sleep(1)
    }
}
