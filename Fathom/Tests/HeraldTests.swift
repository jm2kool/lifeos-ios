import XCTest
@testable import FathomCore

/// Telling Claude by itself: once for several changes, never forgotten offline, and Undo before it's gone leaves no trace.
@MainActor
final class HeraldTests: XCTestCase {
    private final class World {
        var asks: [UUID: Ask] = [:]
        var online = true, wakes = true, free = true
        var woken: [[String]] = [], kept: [UUID] = [], stuck = 0
        /// Runs while a request is on its way.
        var during: (() -> Void)?
        var live: [Ask] { asks.values.filter { $0.deletedAt == nil } }
    }

    private func herald(_ w: World, owed: [UUID] = []) -> Herald {
        w.kept = owed
        return Herald(owed: owed, pause: .milliseconds(30), ways: .init(
            find: { w.asks[$0] }, save: { w.asks[$0.id] = $0 },
            deliver: { _ in w.during?(); w.during = nil; await Task.yield(); return w.online },
            wakes: { w.wakes }, free: { w.free },
            wake: { w.woken.append(w.live.map(\.message)); return true },
            keep: { w.kept = $0 }, stuck: { w.stuck += 1 }))
    }

    private func wait(_ ms: Int = 150) async { try? await Task.sleep(for: .milliseconds(ms)) }

    func testSeveralChangesWakeItOnce() async {
        let w = World(), h = herald(w), a = UUID(), b = UUID()
        h.say(["one"], about: [a])
        h.say(["two"], about: [a, b])
        await wait()
        XCTAssertEqual(w.woken, [[Tell.request(["one", "two"])]])
        XCTAssertEqual(w.live.first?.itemIds, [a, b])
        XCTAssertTrue(w.live.first?.isTelling == true)
        XCTAssertEqual(w.kept, [])
        // The next one is a request of its own.
        h.say(["three"], about: [b])
        await wait()
        XCTAssertEqual(w.woken.count, 2)
        XCTAssertEqual(w.live.count, 2)
    }

    func testOfflineItWaitsAndIsWokenOnceWhenBack() async {
        let w = World(), h = herald(w)
        w.online = false
        h.say(["one"], about: [])
        await wait()
        XCTAssertEqual(w.woken.count, 0); XCTAssertEqual(w.stuck, 1); XCTAssertEqual(w.kept.count, 1)
        h.say(["two"], about: [])
        await wait()
        XCTAssertEqual(w.live.count, 1, "still the same request")
        w.online = true
        await h.online(); await h.online()
        XCTAssertEqual(w.woken, [[Tell.request(["one", "two"])]])
        XCTAssertEqual(w.kept, [])
    }

    func testItSurvivesTheAppBeingClosed() async {
        let w = World(), first = herald(w)
        w.online = false
        first.say(["one"], about: [])
        await wait()
        let next = herald(w, owed: w.kept)
        w.online = true
        await next.online()
        XCTAssertEqual(w.woken.count, 1); XCTAssertEqual(w.kept, [])
    }

    func testADiveIsNotInterrupted() async {
        let w = World(), h = herald(w)
        w.free = false
        h.say(["one"], about: [])
        await wait()
        XCTAssertEqual(w.woken.count, 0); XCTAssertEqual(w.kept.count, 1)
        w.free = true
        await h.online()
        XCTAssertEqual(w.woken.count, 1)
    }

    func testWithWakingOffItIsStillSent() async {
        let w = World(), h = herald(w)
        w.wakes = false
        h.say(["one"], about: [])
        await wait()
        XCTAssertEqual(w.live.count, 1); XCTAssertEqual(w.woken.count, 0); XCTAssertEqual(w.kept, [])
    }

    func testUndoBeforeItGoesLeavesNoTrace() async throws {
        let w = World(), h = herald(w)
        let one = try XCTUnwrap(h.say(["one"], about: []))
        h.say(["two"], about: [])
        h.takeBack(one, saying: ["back"], about: [])
        await wait()
        XCTAssertEqual(w.woken, [[Tell.request(["two"])]])
        let three = try XCTUnwrap(h.say(["three"], about: []))
        h.takeBack(three, saying: ["back"], about: [])
        await wait()
        XCTAssertEqual(w.woken.count, 1); XCTAssertEqual(w.live.count, 1); XCTAssertEqual(w.kept, [])
    }

    func testUndoAfterwardsIsSaidToo() async throws {
        let w = World(), h = herald(w)
        let one = try XCTUnwrap(h.say(["one"], about: []))
        await wait()
        h.takeBack(one, saying: ["back"], about: [])
        await wait()
        XCTAssertEqual(w.woken.count, 2)
        XCTAssertTrue(w.live.contains { $0.message == Tell.request(["back"]) })
    }

    func testAChangeWhileOneIsOnItsWayIsNotLost() async {
        let w = World(), h = herald(w)
        w.during = { h.say(["two"], about: []) }
        h.say(["one"], about: [])
        await wait(250)
        XCTAssertEqual(w.woken.count, 2)
        XCTAssertEqual(Set(w.live.map(\.message)), [Tell.request(["one"]), Tell.request(["two"])])
        XCTAssertEqual(w.kept, [])
    }

    func testOneTakenBackByHandIsForgotten() async {
        let w = World(), h = herald(w)
        w.online = false
        h.say(["one"], about: [])
        await wait()
        for id in w.asks.keys { w.asks[id]?.deletedAt = Date() }
        w.online = true
        await h.online()
        XCTAssertEqual(w.woken.count, 0); XCTAssertEqual(w.kept, [])
    }
}
