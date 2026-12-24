import XCTest
@testable import FathomCore

final class RewardTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_900_000_000)

    private func dive(_ minutes: Int, _ n: UInt8 = 1) -> Session {
        Session(id: UUID(uuid: (n, 9, 3, n, 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7)), startedAt: t, endedAt: t.addingTimeInterval(Double(minutes * 60)), focusedSeconds: minutes * 60, bonusM: 400)
    }

    func testBiggerOnesTakeLongerAndNothingChangesThat() {
        XCTAssertEqual(RewardSize.allCases.map(Rewards.hours), [2, 8, 20, 40])
        let all = (1...20).map(Rewards.size)
        XCTAssertEqual(all.filter { $0 == .nice }.count, 14)
        XCTAssertEqual(all.filter { $0 == .great }.count, 4)
        XCTAssertEqual(all[9], .intense)
        XCTAssertEqual(all[19], .superIntense)
    }

    func testOnlyTimeCountsNotBonusMetres() {
        XCTAssertEqual(Rewards.won(by: dive(119), sessions: [dive(119)], prizes: [], rewards: []), [])
        XCTAssertEqual(Rewards.won(by: dive(120), sessions: [dive(120)], prizes: [], rewards: []).map(\.mark), [1])
        var gone = dive(120, 2)
        gone.deletedAt = t
        XCTAssertEqual(Rewards.focused([dive(30), gone]), 1800)
    }

    func testEachChestIsGivenOnceAndALongDiveCanReachTwo() {
        let first = Rewards.won(by: dive(250), sessions: [dive(250)], prizes: [], rewards: [])
        XCTAssertEqual(first.map(\.mark), [1, 2])
        XCTAssertNotEqual(first[0].title, first[1].title)
        XCTAssertEqual(Rewards.won(by: dive(250), sessions: [dive(250)], prizes: first, rewards: []), [])
        var used = first
        used[0].usedAt = t
        used[1].deletedAt = t
        XCTAssertEqual(Rewards.won(by: dive(5, 2), sessions: [dive(250), dive(5, 2)], prizes: used, rewards: []), [], "using one or removing it never brings it back")
    }

    func testTheSameDiveAlwaysFindsTheSameThing() {
        let a = Rewards.won(by: dive(130), sessions: [dive(130)], prizes: [], rewards: []), b = Rewards.won(by: dive(130), sessions: [dive(130)], prizes: [], rewards: [])
        XCTAssertEqual(a.map(\.title), b.map(\.title))
    }

    func testEverythingOnTheListTurnsUpAndNeverTwiceRunning() {
        var before: [String] = []
        for i in 0..<60 {
            var luck = Seed(UInt64(i) &* 977)
            before.append(Rewards.draw(.nice, from: Rewards.ideas, before: before, &luck)!.title)
        }
        XCTAssertEqual(Set(before).count, Rewards.ideas.filter { $0.size == .nice }.count)
        for (a, b) in zip(before, before.dropFirst()) { XCTAssertNotEqual(a, b) }
        var luck = Seed(1)
        let only = [Reward(title: "Tea")]
        XCTAssertEqual(Rewards.draw(.nice, from: only, before: ["Tea", "Tea"], &luck)?.title, "Tea", "with one there's nothing else to give")
    }

    func testAnEmptySizeBorrowsAndAnEmptyListWaits() {
        var luck = Seed(5)
        let list = [Reward(title: "Tea", size: .nice), Reward(title: "Day off", size: .superIntense)]
        XCTAssertEqual(Rewards.draw(.intense, from: list, before: [], &luck)?.title, "Tea", "smaller before bigger")
        XCTAssertEqual(Rewards.draw(.nice, from: [list[1]], before: [], &luck)?.title, "Day off")
        let none = Rewards.ideas.map { i in var r = i; r.id = UUID(); r.deletedAt = t; return r }
        XCTAssertEqual(Rewards.won(by: dive(130), sessions: [dive(130)], prizes: [], rewards: none), [])
        XCTAssertEqual(Rewards.won(by: dive(5, 2), sessions: [dive(130), dive(5, 2)], prizes: [], rewards: none + [Reward(title: "Tea")]).map(\.title), ["Tea"], "it's given once there's something to give")
    }

    func testChangingAnIdeaReplacesItAndDeletingOneKeepsItGone() {
        let start = Rewards.list([])
        XCTAssertEqual(start.count, Rewards.ideas.count)
        XCTAssertEqual(start.map(\.size), start.map(\.size).sorted())
        var mine = start[0]
        mine.id = UUID(); mine.title = "20 minutes with the cat"; mine.size = .great
        var gone = start[1]
        gone.id = UUID(); gone.deletedAt = t
        let now = Rewards.list([mine, gone, Reward(title: "Fries", size: .great)])
        XCTAssertEqual(now.count, start.count)
        XCTAssertFalse(now.contains { $0.title == start[0].title || $0.title == start[1].title })
        XCTAssertTrue(now.contains(mine))
    }

    func testTheNextOne() {
        XCTAssertEqual(Rewards.next(after: 0), .init(size: .nice, seconds: 7200, progress: 0))
        XCTAssertEqual(Rewards.next(after: 7200 + 1800), .init(size: .nice, seconds: 5400, progress: 0.25))
        XCTAssertEqual(Rewards.next(after: 7 * 3600).size, .great)
        XCTAssertEqual(Rewards.next(after: 9 * 3600, .superIntense).seconds, 31 * 3600)
        XCTAssertEqual(Rewards.next(after: 9 * 3600, .great).seconds, 7 * 3600)
        XCTAssertEqual(Rewards.next(after: 7199).minutes, 1)
    }

    func testRewardsAreKeptOnThePhoneAndSent() throws {
        var b = Book()
        let r = Reward(title: "Fries", size: .superIntense), p = Prize(mark: 3, title: "Fries", size: .superIntense, sessionId: UUID(), wonAt: t)
        b.put(p); b.put(r)
        XCTAssertEqual(b.outbox.map { $0["table"] as? String }, ["rewards", "prizes"])
        XCTAssertEqual((b.outbox[0]["fields"] as? [String: Any])?["size"] as? String, "super_intense")
        let again = try Book(data: b.data())
        XCTAssertEqual(again.rewards, [r])
        XCTAssertEqual(again.prizes, [p])
        XCTAssertEqual(again.pending.count, 2)
    }

    // MARK: Mystery chests

    func testAboutOneChestInFiveIsAMysteryAndNeverTwoRunning() {
        let all = (1...2000).map(Rewards.isMystery)
        XCTAssertEqual(Double(all.filter { $0 }.count) / 2000, 0.2, accuracy: 0.03)
        for (a, b) in zip(all, all.dropFirst()) { XCTAssertFalse(a && b) }
        XCTAssertEqual(all, (1...2000).map(Rewards.isMystery))
        XCTAssertTrue((2...12).contains { Rewards.isMystery($0) }, "you don't have to wait a year for the first")
    }

    func testAMysteryChestHoldsTwoDifferentThingsOfOneSizeAndComesWhenItWouldHave() {
        let long = dive(120 * 200), won = Rewards.won(by: long, sessions: [long], prizes: [], rewards: [])
        XCTAssertEqual(won.map(\.mark), Array(1...200))
        XCTAssertEqual(won.map(\.size), (1...200).map(Rewards.size))
        XCTAssertEqual(won.map { $0.other != nil }, (1...200).map(Rewards.isMystery))
        for p in won {
            guard let other = p.other else { continue }
            XCTAssertNotEqual(other, p.title)
            XCTAssertEqual(Rewards.ideas.first { $0.title == other }?.size, p.size)
        }
        XCTAssertEqual(won.map(\.choices), Rewards.won(by: long, sessions: [long], prizes: [], rewards: []).map(\.choices), "the same dive finds the same two")
    }

    func testWithOneThingOfASizeThereIsNothingToChoose() {
        let none = Rewards.ideas.map { i in var r = i; r.id = UUID(); r.deletedAt = t; return r }, long = dive(120 * 60)
        let one = Rewards.won(by: long, sessions: [long], prizes: [], rewards: none + [Reward(title: "Tea"), Reward(title: "Day off", size: .superIntense)])
        XCTAssertEqual(one.count, 60)
        XCTAssertTrue(one.allSatisfy { $0.other == nil })
        let two = Rewards.won(by: long, sessions: [long], prizes: [], rewards: none + [Reward(title: "Tea"), Reward(title: "Toast")]).filter { $0.other != nil }
        XCTAssertFalse(two.isEmpty)
        XCTAssertTrue(two.allSatisfy { Set($0.choices) == ["Tea", "Toast"] })
    }

    func testPickingOneIsSent() throws {
        var b = Book(), p = Prize(mark: 4, title: "Tea", other: "Toast", wonAt: t)
        b.put(p)
        XCTAssertEqual((b.outbox[0]["fields"] as? [String: Any])?["other"] as? String, "Toast")
        XCTAssertEqual(try Book(data: b.data()).prizes, [p])
        p.title = "Toast"; p.other = nil
        b.put(p)
        XCTAssertTrue((b.outbox[0]["fields"] as? [String: Any])?["other"] is NSNull)
        XCTAssertEqual(b.prizes.map(\.choices), [["Toast"]])
    }
}
