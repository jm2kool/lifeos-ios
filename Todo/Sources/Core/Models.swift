import Foundation

/// One to-do, as the `todos` table keeps it.
struct Todo: Codable, Identifiable, Equatable, Hashable {
    var id: UUID
    var title: String
    var notes: String
    var dueDate: String?    // yyyy-MM-dd
    var dueTime: String?    // HH:mm or HH:mm:ss
    var done: Bool
    var doneAt: Date?
    var addedBy: String
    var createdAt: Date
    var updatedAt: Date

    var fromClaude: Bool { addedBy == "claude" }

    /// The due moment, for sorting: undated items go last.
    var sortKey: String {
        (dueDate ?? "9999-12-31") + "T" + (dueTime.map { String($0.prefix(5)) } ?? "99:99") + createdAt.timeIntervalSince1970.description
    }

    var day: Date? { dueDate.flatMap(Days.date) }
    var time: Date? {
        guard let t = dueTime else { return nil }
        let parts = t.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        return Calendar.current.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: day ?? Date())
    }

    /// Past its date, or past its time today.
    var isLate: Bool {
        guard !done, let d = dueDate else { return false }
        if d < Days.today { return true }
        if d == Days.today, let t = time { return t < Date() }
        return false
    }
}

enum Days {
    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static func string(_ d: Date) -> String { fmt.string(from: d) }
    static func date(_ s: String) -> Date? { fmt.date(from: s) }
    static var today: String { string(Date()) }
    static var tomorrow: String { string(Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()) }

    static func timeString(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    static func clock(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = .current
        f.setLocalizedDateFormatFromTemplate("jmm")
        return f.string(from: d)
    }

    /// "Today", "Tomorrow", "Mon 15 Dec"
    static func label(_ s: String) -> String {
        if s == today { return "Today" }
        if s == tomorrow { return "Tomorrow" }
        if s == string(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()) { return "Yesterday" }
        guard let d = date(s) else { return s }
        let f = DateFormatter()
        f.locale = .current
        f.setLocalizedDateFormatFromTemplate("EEE d MMM")
        return f.string(from: d)
    }
}

enum Stamp {
    /// Supabase timestamps, e.g. 2026-12-13T08:20:11.123456+00:00
    static func parse(_ s: String) -> Date? {
        var t = s.replacingOccurrences(of: " ", with: "T")
        if let r = t.range(of: #"\.\d+"#, options: .regularExpression) { t.removeSubrange(r) }
        if t.range(of: #"[+-]\d\d$"#, options: .regularExpression) != nil { t += ":00" }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: t)
    }
    static func iso(_ d: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        f.timeZone = TimeZone(identifier: "UTC")
        return f.string(from: d)
    }
}

/// The last list seen, so the app opens straight to it even before the network answers.
enum Cache {
    private static var file: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "todos.json")
    }
    static func load() -> [Todo] {
        guard let d = try? Data(contentsOf: file) else { return [] }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .secondsSince1970
        return (try? dec.decode([Todo].self, from: d)) ?? []
    }
    static func save(_ items: [Todo]) {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .secondsSince1970
        guard let d = try? enc.encode(items) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? d.write(to: file, options: .atomic)
    }
}

/// Reads a date and time out of what was typed: "Call Naisha tomorrow at 2pm" → "Call Naisha", tomorrow, 14:00.
enum Phrase {
    struct Result { var title: String; var date: String?; var time: String? }

    static func read(_ text: String) -> Result {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let det = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue),
              let m = det.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              let when = m.date, let r = Range(m.range, in: trimmed) else {
            return Result(title: trimmed)
        }
        let matched = String(trimmed[r]).lowercased()
        let hasTime = matched.range(of: #"\d\s*(am|pm|a\.m\.|p\.m\.)|\d:\d\d|noon|midnight|o'?clock"#, options: .regularExpression) != nil
        var title = trimmed
        title.removeSubrange(r)
        // tidy the joins the date leaves behind ("… by", "… at", "… on")
        title = title.replacingOccurrences(of: #"\s+(by|at|on|before|for|due)\s*$"#, with: "", options: [.regularExpression, .caseInsensitive])
        title = title.replacingOccurrences(of: #"\s{2,}"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ",-–")))
        if title.isEmpty { return Result(title: trimmed) }
        return Result(title: title, date: Days.string(when), time: hasTime ? Days.timeString(when) : nil)
    }
}
