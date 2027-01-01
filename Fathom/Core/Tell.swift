import Foundation

/// What Claude is told by itself: every tick, and every drag that changes the order or a time. In the same words whatever language the phone is in,
/// because Claude reads it.
enum Tell {
    static let opening = "This just changed in Fathom:"
    static let closing = "It's saved here already, so don't change it back. If any of it came from Google Calendar, please make it match there."

    static func ticked(_ name: String, _ s: Span, at now: Date) -> String { "Ticked off: \(name), planned for \(words(s)). Done at \(clock(now))." }
    static func unticked(_ name: String, _ s: Span) -> String { "Not done after all: \(name), \(words(s)). It's planned again." }
    /// Gone over in a dive, without a block for it.
    static func ticked(_ name: String, at now: Date) -> String { "Ticked off: \(name), which wasn't planned. Done on \(format("EEE d MMM", now)) at \(clock(now))." }
    static func unticked(_ name: String) -> String { "Not done after all: \(name), which wasn't planned." }
    static func moved(_ name: String, from: Span, to: Span) -> String { "Moved: \(name), from \(words(from)) to \(words(to))." }
    /// One that had to make room.
    static func shifted(_ name: String, from: Span, to: Span) -> String { "Moved to fit: \(name), from \(words(from)) to \(words(to))." }
    static func back(_ name: String, from: Span, to: Span) -> String { "Put back: \(name), from \(words(from)) to \(words(to))." }

    static func request(_ lines: [String]) -> String { ([opening] + lines.map { "- " + $0 } + [closing]).joined(separator: "\n") }

    /// "Fri 1 Jan 16:00-16:45"
    static func words(_ s: Span) -> String { "\(format("EEE d MMM HH:mm", s.start))-\(clock(s.end))" }
    static func clock(_ d: Date) -> String { format("HH:mm", d) }

    private static func format(_ f: String, _ d: Date) -> String {
        let out = DateFormatter()
        out.locale = Locale(identifier: "en_US_POSIX")
        out.dateFormat = f
        return out.string(from: d)
    }
}

extension Ask {
    /// Only so Claude knows. Nothing's being waited for.
    var isTelling: Bool { message.hasPrefix(Tell.opening) }
}
