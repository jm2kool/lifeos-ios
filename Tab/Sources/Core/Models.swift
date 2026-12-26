import Foundation

struct Project: Codable, Hashable { let name: String; let slot: Int }

struct Chat: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let project: String
    let kind: String
    let firstAt: Date
    let lastAt: Date
    /// Worked out from the chat's length, because it ran outside Claude Code and kept no usage record.
    var estimated: Bool?
    var isEstimate: Bool { estimated == true }

    var symbol: String {
        switch kind {
        case "app": "app.badge"
        case "website": "globe"
        case "video": "film"
        case "image": "photo"
        case "document": "doc.text"
        case "research": "magnifyingglass"
        default: "bubble.left"
        }
    }
}

/// One hour of one chat on one model.
struct Usage: Codable, Hashable {
    let chatId: String
    let hour: Date
    let model: String
    let input: Int
    let output: Int
    let cacheRead: Int
    let cacheWrite: Int
    let costUsd: Double
    var tokens: Int { input + output + cacheRead + cacheWrite }
}

/// A finished piece of work and what it added.
struct Entry: Codable, Identifiable, Hashable {
    let id: UUID
    let chatId: String
    let label: String
    let at: Date
    let costUsd: Double
}

/// What the subscription costs a month.
struct Plan: Codable, Hashable {
    var planName = ""
    var planPrice = 0.0
    var planCurrency = "INR"
}

struct Everything: Codable {
    var projects: [Project] = []
    var chats: [Chat] = []
    var usage: [Usage] = []
    var entries: [Entry] = []
    var settings: Plan?
}

enum Span: String, CaseIterable, Identifiable {
    case week = "7 days", month = "This month", all = "All time"
    var id: String { rawValue }

    func start(first: Date?) -> Date {
        let cal = Calendar.current, now = Date()
        switch self {
        case .week: return cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now))!
        case .month: return cal.dateInterval(of: .month, for: now)!.start
        case .all: return first ?? cal.startOfDay(for: now)
        }
    }

    /// How many monthly payments this stretch covers.
    func payments(first: Date?) -> Double {
        switch self {
        case .week: return 7 / 30.44
        case .month: return 1
        case .all:
            let cal = Calendar.current
            guard let first, let a = cal.dateInterval(of: .month, for: first)?.start,
                  let b = cal.dateInterval(of: .month, for: Date())?.start else { return 1 }
            return Double((cal.dateComponents([.month], from: a, to: b).month ?? 0) + 1)
        }
    }
}

enum Stamp {
    /// Supabase timestamps, e.g. 2026-12-13T08:20:11.123456+00:00
    static func parse(_ s: String) -> Date? {
        var t = s.replacingOccurrences(of: " ", with: "T")
        if let r = t.range(of: #"\.\d+"#, options: .regularExpression) { t.removeSubrange(r) }
        if t.range(of: #"[+-]\d\d$"#, options: .regularExpression) != nil { t += ":00" }
        return formatter.date(from: t)
    }
    private static let formatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
}

/// The last answer seen, so the app opens straight to it before the network does.
enum Cache {
    private static var file: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "tab.json")
    }
    static func load() -> Data? { try? Data(contentsOf: file) }
    static func save(_ data: Data?) {
        guard let data else { try? FileManager.default.removeItem(at: file); return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }
}

enum Names {
    /// claude-opus-5-6 becomes Opus 5.6
    static func model(_ id: String) -> String {
        var parts = id.replacingOccurrences(of: "claude-", with: "").split(separator: "-").map(String.init)
        if let last = parts.last, last.count == 8, Int(last) != nil { parts.removeLast() }
        guard let family = parts.first else { return id }
        return ([family.capitalized] + (parts.count > 1 ? [parts.dropFirst().joined(separator: ".")] : [])).joined(separator: " ")
    }

    static func tokens(_ n: Int) -> String {
        let d = Double(n)
        switch d {
        case 1e9...: return String(format: "%.1fB", d / 1e9)
        case 1e6...: return String(format: "%.1fM", d / 1e6)
        case 1e3...: return String(format: "%.0fK", d / 1e3)
        default: return "\(n)"
        }
    }
}
