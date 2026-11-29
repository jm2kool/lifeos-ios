import Foundation

/// Money is whole paise everywhere; this turns it into ₹ text and back.
enum Money {
    private static let whole: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()
    private static let exact: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 2
        return f
    }()

    /// "₹1,285" (paise shown only when there are some and `exact` is on)
    static func text(_ paise: Int64, exact show: Bool = false) -> String {
        let neg = paise < 0
        let v = Double(abs(paise)) / 100
        let s = (show ? exact : whole).string(from: NSNumber(value: v)) ?? "\(Int(v))"
        return (neg ? "−₹" : "₹") + s
    }

    /// The number alone, no ₹
    static func number(_ paise: Int64) -> String {
        whole.string(from: NSNumber(value: Double(paise) / 100)) ?? "\(paise / 100)"
    }

    /// "40", "₹1,200.50", "1200" -> paise
    static func paise(from text: String) -> Int64? {
        let cleaned = text.replacingOccurrences(of: "₹", with: "").replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard !cleaned.isEmpty, let d = Decimal(string: cleaned), d >= 0 else { return nil }
        var r = d * 100
        var out = Decimal()
        NSDecimalRound(&out, &r, 0, .plain)
        return NSDecimalNumber(decimal: out).int64Value
    }
}

/// Date-only columns (due dates, reset days) travel as "yyyy-MM-dd".
enum Day {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Kolkata") ?? .current
        return c
    }()
    private static let f: DateFormatter = {
        let f = DateFormatter()
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static func date(_ s: String?) -> Date? { s.flatMap { f.date(from: String($0.prefix(10))) } }
    static func string(_ d: Date) -> String { f.string(from: d) }
    static var today: Date { calendar.startOfDay(for: .now) }

    /// "10 Dec"
    static func short(_ d: Date) -> String {
        d.formatted(Date.FormatStyle(timeZone: calendar.timeZone).day().month(.abbreviated))
    }
    /// "Today", "Tomorrow", "Fri 12 Dec"
    static func friendly(_ d: Date) -> String {
        if calendar.isDateInToday(d) { return "Today" }
        if calendar.isDateInTomorrow(d) { return "Tomorrow" }
        if calendar.isDateInYesterday(d) { return "Yesterday" }
        return d.formatted(Date.FormatStyle(timeZone: calendar.timeZone).weekday(.abbreviated).day().month(.abbreviated))
    }
    static func days(from a: Date, to b: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
    }
    /// The reset day in a given month, pulled back to the month's last day when it's short.
    static func reset(day: Int, year: Int, month: Int) -> Date {
        var c = DateComponents(year: year, month: month, day: 1)
        let first = calendar.date(from: c) ?? .now
        let last = calendar.range(of: .day, in: .month, for: first)?.count ?? 28
        c.day = min(day, last)
        return calendar.date(from: c) ?? first
    }
}

/// Times from the database, with or without fractional seconds.
enum Stamp {
    private static let plain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime]; return f
    }()
    static func parse(_ s: String) -> Date? {
        var t = s
        if let dot = t.firstIndex(of: ".") {
            var end = t.index(after: dot)
            while end < t.endIndex, t[end].isNumber { end = t.index(after: end) }
            t.removeSubrange(dot..<end)
        }
        if t.count >= 19, t[t.index(t.startIndex, offsetBy: 10)] == " " {
            t.replaceSubrange(t.index(t.startIndex, offsetBy: 10)...t.index(t.startIndex, offsetBy: 10), with: "T")
        }
        if let d = plain.date(from: t) { return d }
        // "+05:30" style with no colon or a bare "+00"
        if t.hasSuffix("+00") { return plain.date(from: t + ":00") }
        return Day.date(s)
    }
    static func string(_ d: Date) -> String { plain.string(from: d) }
}
