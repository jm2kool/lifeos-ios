import Foundation

/// Everything on this phone, and what still has to be sent. Every change lands here first, so the app never waits
/// for the network: it sends `outbox` when it can and folds the answer back in with `absorb`.
struct Book {
    var subjects: [Subject] = []
    var chapters: [Chapter] = []
    var exams: [Exam] = []
    var blocks: [Block] = []
    var sessions: [Session] = []
    var events: [CalendarEvent] = []
    var asks: [Ask] = []
    var rewards: [Reward] = []
    var prizes: [Prize] = []
    var air: [Breath] = []
    var notes: [Note] = []
    var finds: [Find] = []
    var purchases: [Purchase] = []
    var settingsRows: [Settings] = [Settings()]

    var settings: Settings { settingsRows.first ?? Settings() }

    struct Key: Hashable, Sendable {
        var table: String
        var id: UUID
    }

    private(set) var pending: [Key: [String: Any]] = [:]
    private(set) var cursor = 0

    /// Rows point at each other, so they're sent in this order.
    static let order = [Settings.table, Subject.table, Chapter.table, Exam.table, Block.table, Session.table, CalendarEvent.table, Ask.table,
                        Reward.table, Prize.table, Breath.table, Note.table, Find.table, Purchase.table]

    // MARK: Changing things

    mutating func put<T: SyncRow>(_ row: T) {
        let i = self[keyPath: T.shelf].firstIndex { $0.id == row.id }
        let old = i.map { self[keyPath: T.shelf][$0] }
        guard old != row, let fields = try? SyncCodec.changes(from: old, to: row), !fields.isEmpty else { return }
        pending[Key(table: T.table, id: row.id), default: [:]].merge(fields) { $1 }
        if let i { self[keyPath: T.shelf][i] = row } else { self[keyPath: T.shelf].append(row) }
    }

    /// Whether a request is on the server, in full. One the server refused isn't.
    func reached(_ ask: UUID) -> Bool {
        pending[Key(table: Ask.table, id: ask)] == nil && asks.contains { $0.id == ask }
    }

    // MARK: Syncing

    /// Asks for a few revisions again each time, in case one was still being saved when we last looked.
    var since: Int { max(0, cursor - 20) }

    var outbox: [[String: Any]] {
        pending.sorted { a, b in
            let i = Self.order.firstIndex(of: a.key.table) ?? 0, j = Self.order.firstIndex(of: b.key.table) ?? 0
            return (i, a.key.id.uuidString) < (j, b.key.id.uuidString)
        }
        .map { ["table": $0.key.table, "id": $0.key.id.uuidString.lowercased(), "fields": $0.value] }
    }

    /// Folds in the server's answer to `sent`. Returns what the server refused, in words.
    @discardableResult
    mutating func absorb(_ reply: [String: Any], sent: [[String: Any]], since asked: Int) -> [String] {
        let rows = reply["rows"] as? [String: [[String: Any]]] ?? [:]
        // A database older than this app has nowhere to put some things yet. They wait here until it does.
        let noLook = rows[Settings.table]?.last?["look"] == nil
        for change in sent {
            guard let key = Self.key(change), let fields = change["fields"] as? [String: Any], var left = pending[key] else { continue }
            if key.table == Purchase.table, !rows.isEmpty, rows[key.table] == nil { continue }
            for (k, v) in fields where left[k].map({ SyncCodec.same($0, v) }) ?? false {
                if k == "look", key.table == Settings.table, noLook { continue }
                left[k] = nil
            }
            pending[key] = left.isEmpty ? nil : left
        }
        let all = asked == 0
        take(Subject.self, rows, all); take(Chapter.self, rows, all); take(Exam.self, rows, all); take(Block.self, rows, all)
        take(Session.self, rows, all); take(CalendarEvent.self, rows, all); take(Ask.self, rows, all)
        take(Reward.self, rows, all); take(Prize.self, rows, all); take(Breath.self, rows, all)
        take(Note.self, rows, all); take(Find.self, rows, all); take(Purchase.self, rows, all)
        takeSettings(rows[Settings.table]?.last)
        if let rev = (reply["rev"] as? NSNumber)?.intValue { cursor = max(cursor, rev) }

        let refused = (reply["rejected"] as? [[String: Any]] ?? []).filter { !($0["table"] as? String == Purchase.table && !rows.isEmpty && rows[Purchase.table] == nil) }
        // The server's version of a refused row is the true one, so read everything again next time.
        if !refused.isEmpty { cursor = 0 }
        return refused.map { "\($0["table"] ?? "?"): \($0["error"] ?? "?")" }
    }

    private static func key(_ change: [String: Any]) -> Key? {
        guard let t = change["table"] as? String, let id = (change["id"] as? String).flatMap(UUID.init(uuidString:)) else { return nil }
        return Key(table: t, id: id)
    }

    private mutating func take<T: SyncRow>(_ type: T.Type, _ rows: [String: [[String: Any]]], _ all: Bool) {
        let incoming = rows[T.table] ?? []
        guard all || !incoming.isEmpty, T.table != Purchase.table || rows[T.table] != nil else { return }
        var shelf = self[keyPath: T.shelf]
        // A full read is the whole truth, apart from what hasn't been sent yet.
        if all { shelf.removeAll { pending[Key(table: T.table, id: $0.id)] == nil } }
        var at = Dictionary(shelf.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a })
        for server in incoming {
            guard let id = (server["id"] as? String).flatMap(UUID.init(uuidString:)),
                  let row = try? SyncCodec.merged(type, server: server, pending: pending[Key(table: T.table, id: id)] ?? [:]) else { continue }
            if let i = at[id] { shelf[i] = row } else { at[id] = shelf.count; shelf.append(row) }
        }
        self[keyPath: T.shelf] = shelf
    }

    /// There's one settings row per person, so this phone's takes on the server's id.
    private mutating func takeSettings(_ server: [String: Any]?) {
        guard let server, let id = (server["id"] as? String).flatMap(UUID.init(uuidString:)) else { return }
        let mine = pending.filter { $0.key.table == Settings.table }
        let fields = mine.values.reduce(into: [String: Any]()) { $0.merge($1) { $1 } }
        guard let row = try? SyncCodec.merged(Settings.self, server: server, pending: fields) else { return }
        for k in mine.keys { pending[k] = nil }
        if !fields.isEmpty { pending[Key(table: Settings.table, id: id)] = fields }
        settingsRows = [row]
    }

    // MARK: On disk

    func data() throws -> Data {
        func dicts<T: SyncRow>(_ rows: [T]) throws -> [[String: Any]] { try rows.map { try SyncCodec.dictionary($0) } }
        let rows: [String: Any] = try [
            Subject.table: dicts(subjects), Chapter.table: dicts(chapters), Exam.table: dicts(exams), Block.table: dicts(blocks),
            Session.table: dicts(sessions), CalendarEvent.table: dicts(events), Ask.table: dicts(asks), Settings.table: dicts(settingsRows),
            Reward.table: dicts(rewards), Prize.table: dicts(prizes), Breath.table: dicts(air),
            Note.table: dicts(notes), Find.table: dicts(finds), Purchase.table: dicts(purchases),
        ]
        return try JSONSerialization.data(withJSONObject: ["rows": rows, "pending": outbox, "cursor": cursor])
    }

    init() {}

    init(data: Data) throws {
        guard let d = try JSONSerialization.jsonObject(with: data) as? [String: Any], let rows = d["rows"] as? [String: [[String: Any]]] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        func read<T: SyncRow>(_ t: T.Type) -> [T] { (rows[T.table] ?? []).compactMap { try? SyncCodec.row(t, from: $0) } }
        subjects = read(Subject.self); chapters = read(Chapter.self); exams = read(Exam.self); blocks = read(Block.self)
        sessions = read(Session.self); events = read(CalendarEvent.self); asks = read(Ask.self)
        rewards = read(Reward.self); prizes = read(Prize.self); air = read(Breath.self)
        notes = read(Note.self); finds = read(Find.self); purchases = read(Purchase.self)
        let s = read(Settings.self)
        if !s.isEmpty { settingsRows = s }
        for change in d["pending"] as? [[String: Any]] ?? [] {
            if let k = Self.key(change), let f = change["fields"] as? [String: Any] { pending[k] = f }
        }
        cursor = d["cursor"] as? Int ?? 0
    }
}
