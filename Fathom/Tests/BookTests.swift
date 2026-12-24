import XCTest
@testable import FathomCore

final class BookTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_900_000_000)

    // Times travel with milliseconds, so the tests use whole seconds.
    private func block(_ title: String = "Refraction") -> Block { Block(title: title, startAt: t, endAt: t.addingTimeInterval(2700), createdAt: t) }

    /// A stand-in for the sync function: applies changes to plain dictionaries the way Postgres does.
    private final class Server {
        var rows: [String: [String: [String: Any]]] = [:]
        var rev = 100
        var refuse: Set<String> = []

        func set(_ table: String, _ id: UUID, _ fields: [String: Any]) {
            rev += 1
            let key = id.uuidString.lowercased()
            rows[table, default: [:]][key, default: ["id": key]].merge(fields) { $1 }
            rows[table]![key]!["rev"] = rev
        }

        func sync(_ since: Int, _ changes: [[String: Any]]) -> [String: Any] {
            var rejected: [[String: Any]] = []
            for c in changes {
                let table = c["table"] as! String
                if refuse.contains(table) { rejected.append(["table": table, "id": c["id"]!, "error": "no"]); continue }
                set(table, UUID(uuidString: c["id"] as! String)!, c["fields"] as! [String: Any])
            }
            let out = rows.mapValues { $0.values.filter { ($0["rev"] as! Int) > since } }
            // over the wire and back, like the real thing
            let reply: [String: Any] = ["rev": rev, "rows": out, "rejected": rejected]
            return try! JSONSerialization.jsonObject(with: JSONSerialization.data(withJSONObject: reply)) as! [String: Any]
        }
    }

    private func sync(_ b: inout Book, _ s: Server) -> [String] {
        let sent = b.outbox, since = b.since
        return b.absorb(s.sync(since, sent), sent: sent, since: since)
    }

    func testWorkDoneOfflineIsSentOnceAndKept() {
        let server = Server()
        var phone = Book()
        let b = block()
        phone.put(b)
        var pushed = b
        pushed.move(to: t.addingTimeInterval(3600), now: t)
        phone.put(pushed)
        XCTAssertEqual(phone.outbox.count, 1, "both edits travel as one change")
        XCTAssertEqual(sync(&phone, server), [])
        XCTAssertTrue(phone.pending.isEmpty)
        XCTAssertEqual(phone.blocks, [pushed])
        var other = Book()
        _ = sync(&other, server)
        XCTAssertEqual(other.blocks.first?.pushCount, 1)
        XCTAssertEqual(other.blocks.first?.startAt, pushed.startAt)
    }

    func testHowHardAChapterWasTravelsAndCanBeTakenBack() throws {
        let server = Server()
        var phone = Book()
        let c = Chapter(subjectId: UUID(), number: 4, title: "Refraction")
        phone.put(c)
        phone.put(c.goneOver(.hard, at: t))
        XCTAssertEqual(sync(&phone, server), [])
        let row = server.rows["chapters"]![c.id.uuidString.lowercased()]!
        XCTAssertEqual(row["effort"] as? String, "hard")
        XCTAssertEqual(row["gap_days"] as? Int, 2)
        XCTAssertEqual(row["revise_minutes"] as? Int, 40)
        phone.put(phone.chapters[0].unrated())
        XCTAssertEqual(Set((phone.outbox[0]["fields"] as! [String: Any]).keys), ["done_at", "effort", "revised_at", "gap_days", "revise_minutes"])
        XCTAssertEqual(sync(&phone, server), [])
        XCTAssertEqual(phone.chapters, [c])
    }

    func testWhichChaptersABlockIsForTravels() throws {
        let server = Server()
        var phone = Book()
        var b = block()
        b.chapters = [UUID(), UUID()]
        phone.put(b)
        XCTAssertEqual(sync(&phone, server), [])
        XCTAssertEqual((server.rows["blocks"]![b.id.uuidString.lowercased()]!["chapter_ids"] as? [String])?.count, 2)
        XCTAssertEqual(phone.blocks, [b])
        b.chapters = []
        phone.put(b)
        XCTAssertEqual(sync(&phone, server), [])
        XCTAssertEqual(phone.blocks.first?.chapters, [])
        // One saved by an older version has only the one, and has to survive opening.
        var row = try SyncCodec.dictionary(block())
        row["chapter_ids"] = nil
        row["chapter_id"] = UUID().uuidString
        let old = try Book(data: JSONSerialization.data(withJSONObject: ["rows": ["blocks": [row]], "pending": [Any](), "cursor": 7]))
        XCTAssertEqual(old.blocks.first?.chapters.count, 1)
    }

    /// Chapters saved on the phone by the version before this one have none of the new columns.
    func testChaptersSavedByAnOlderVersionStillOpen() throws {
        let id = UUID().uuidString, subject = UUID().uuidString
        let old: [String: Any] = ["rows": ["chapters": [["id": id, "subject_id": subject, "title": "Refraction", "sort": 0, "number": 4, "done_at": "2030-01-07T12:00:00.000Z"]]], "pending": [Any](), "cursor": 7]
        let book = try Book(data: JSONSerialization.data(withJSONObject: old))
        XCTAssertEqual(book.chapters.first?.title, "Refraction")
        XCTAssertEqual(book.chapters.first?.gap, 4)
    }

    func testAskingClaudeAndHearingBack() throws {
        let server = Server()
        var phone = Book()
        let ask = Ask(message: "Lunch clashes with the test.", wish: .moveMeal, day: "2030-01-08", meal: "Lunch", itemIds: [UUID()])
        phone.put(ask)
        XCTAssertEqual(phone.outbox.first?["table"] as? String, "requests")
        XCTAssertEqual((phone.outbox.first?["fields"] as? [String: Any])?["wish"] as? String, "move_meal")
        XCTAssertEqual(sync(&phone, server), [])
        server.set("requests", ask.id, ["status": "done", "reply": "Lunch is at 12:15 that day."])
        server.set("settings", phone.settings.id, try SyncCodec.dictionary(phone.settings).merging(["meal_days": ["2030-01-08": [["name": "Lunch", "start": "12:15", "end": "13:00"]]]]) { $1 })
        _ = sync(&phone, server)
        XCTAssertEqual(phone.asks.first?.reply, "Lunch is at 12:15 that day.")
        XCTAssertEqual(phone.asks.first?.itemIds, ask.itemIds)
        XCTAssertEqual(phone.settings.mealDays?["2030-01-08"]?.first?.start, "12:15")
        XCTAssertEqual(try Book(data: phone.data()).settings.mealDays, phone.settings.mealDays, "and it's kept on the phone")
    }

    func testAssistantAndPhoneCanChangeTheSameBlock() {
        let server = Server()
        var phone = Book()
        let b = block()
        phone.put(b)
        _ = sync(&phone, server)
        // the assistant moves it while the phone, offline, renames it
        server.set("blocks", b.id, ["start_at": "2030-03-18T10:00:00+00:00", "end_at": "2030-03-18T10:45:00+00:00"])
        var renamed = b
        renamed.title = "Snell's law"
        phone.put(renamed)
        _ = sync(&phone, server)
        XCTAssertEqual(phone.blocks[0].title, "Snell's law")
        XCTAssertEqual(phone.blocks[0].startAt, SyncCodec.date("2030-03-18T10:00:00+00:00"))
    }

    func testAnEditMadeWhileSyncingIsNotLost() {
        let server = Server()
        var phone = Book()
        var b = block()
        phone.put(b)
        let sent = phone.outbox
        b.title = "Changed meanwhile"
        phone.put(b)
        phone.absorb(server.sync(0, sent), sent: sent, since: 0)
        XCTAssertEqual(phone.blocks[0].title, "Changed meanwhile")
        XCTAssertEqual(phone.outbox.count, 1)
        _ = sync(&phone, server)
        XCTAssertTrue(phone.pending.isEmpty)
    }

    func testARefusedChangeNeverBlocksTheRest() {
        let server = Server()
        server.refuse = ["sessions"]
        var phone = Book()
        phone.put(block())
        phone.put(Session(startedAt: t, endedAt: t))
        XCTAssertEqual(sync(&phone, server), ["sessions: no"])
        XCTAssertTrue(phone.pending.isEmpty)
        _ = sync(&phone, server)
        XCTAssertEqual(phone.blocks.count, 1)
        XCTAssertEqual(phone.sessions.count, 0, "the full read that follows shows the server's truth")
    }

    func testSettingsMeetTheServersRow() {
        let server = Server()
        let id = UUID()
        server.set("settings", id, ["timezone": "Asia/Kolkata", "focus_minutes": 50, "break_minutes": 10, "meals": [], "day_start": "06:00", "day_end": "23:00"])
        var phone = Book()
        var s = phone.settings
        s.breakMinutes = 15
        phone.put(s)
        let sent = phone.outbox, since = phone.since
        // the real function files settings under the person, whatever id the phone used
        var reply = server.sync(since, [])
        reply["rejected"] = []
        phone.absorb(reply, sent: [], since: since)
        XCTAssertEqual(phone.settings.id, id)
        XCTAssertEqual(phone.settings.focusMinutes, 50)
        XCTAssertEqual(phone.settings.breakMinutes, 15)
        XCTAssertEqual(sent.count, 1)
        XCTAssertEqual(phone.outbox.count, 1, "still to be sent, under the server's id")
    }

    func testBookSurvivesTheDisk() throws {
        var phone = Book()
        phone.put(block())
        var s = phone.settings
        s.dive = LiveDive(title: "Physics", state: "down", startedAt: t, endsAt: t.addingTimeInterval(2700), plannedMinutes: 45)
        phone.put(s)
        let back = try Book(data: phone.data())
        XCTAssertEqual(back.blocks, phone.blocks)
        XCTAssertEqual(back.settings, phone.settings)
        XCTAssertEqual(back.outbox.count, 2)
        var cleared = back
        s.dive = nil
        cleared.put(s)
        XCTAssertTrue((cleared.outbox.first?["fields"] as? [String: Any])?["dive"] is NSNull, "ending a dive clears it on the server")
    }

    func testDeletedRowsStayDeleted() {
        let server = Server()
        var phone = Book()
        var b = block()
        phone.put(b)
        _ = sync(&phone, server)
        b.deletedAt = t
        phone.put(b)
        _ = sync(&phone, server)
        XCTAssertNotNil(phone.blocks[0].deletedAt)
    }

    func testClaudeIsOnlyWokenForARequestThatArrived() {
        var phone = Book()
        let a = Ask(message: "Move lunch to 12:30")
        XCTAssertFalse(phone.reached(a.id))
        phone.put(a)
        XCTAssertFalse(phone.reached(a.id), "still only on the phone")
        let sent = phone.outbox
        var refused = phone
        phone.absorb(["rev": 1, "rows": ["requests": [["id": a.id.uuidString.lowercased(), "message": a.message, "wish": "decide", "item_ids": [], "status": "open"]]]], sent: sent, since: 0)
        XCTAssertTrue(phone.reached(a.id))
        refused.absorb(["rev": 1, "rejected": [["table": "requests", "id": a.id.uuidString.lowercased(), "error": "no"]]], sent: sent, since: refused.since)
        XCTAssertFalse(refused.reached(a.id), "refused isn't there")
    }

    func testTheShortcutLink() {
        XCTAssertEqual(Wake.run.absoluteString, "shortcuts://run-shortcut?name=Recheck&input=text&text=/recheck")
    }
}
