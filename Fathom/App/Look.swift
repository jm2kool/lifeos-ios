import SwiftUI

/// Colours, type and words shared by the screens. One warm light, everything else belongs to the sea.
extension Color {
    init(hex: String) { self.init(RGBA(hex)) }
    init(_ c: RGBA) { self.init(.sRGB, red: c.r, green: c.g, blue: c.b, opacity: c.a) }
    static let lamp = Color(RGBA.lamp)
    static let foam = Color(hex: "#EAF4FB")
    static let haze = Color(hex: "#9DB6C9")
    static let deep = Color(hex: "#5F7A8F")
    /// Something's in the way of something else.
    static let coral = Color(hex: "#FF9F7A")
}

extension Font {
    /// For anything with a name. The same letters as everything else, so a name stands out by its size and weight: `.medium` is drawn a step heavier.
    static func story(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight == .medium ? .semibold : weight) }
    /// Wide, thin numerals for the instruments.
    static func dial(_ size: CGFloat, _ weight: Font.Weight = .light) -> Font { .system(size: size, weight: weight).width(.expanded).monospacedDigit() }
    static let label = Font.system(.caption2, weight: .semibold).width(.expanded)
}

extension View {
    /// A small instrument label.
    func label(_ color: Color = .haze) -> some View { font(.label).textCase(.uppercase).tracking(1.1).foregroundStyle(color) }

    /// Things on glass that are the way forward are lit by the lamp.
    @ViewBuilder func lampGlass(_ on: Bool = true, in shape: some Shape = Capsule()) -> some View {
        if on { glassEffect(.regular.tint(.lamp.opacity(0.92)).interactive(), in: shape) } else { glassEffect(.regular.interactive(), in: shape) }
    }
}

enum Words {
    static func time(_ d: Date) -> String { d.formatted(date: .omitted, time: .shortened) }

    /// "1:15", for next to an hour that already says which half of the day it is.
    static func short(_ d: Date) -> String { d.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute()) }

    /// "1:15 – 3:30 PM", or however the phone says it.
    static func span(_ s: Span) -> String { (s.start..<max(s.start, s.end)).formatted(date: .omitted, time: .shortened) }

    static func day(_ d: Date, now: Date = Date()) -> String {
        let c = Calendar.current
        if c.isDate(d, inSameDayAs: now) { return "Today" }
        if let t = c.date(byAdding: .day, value: 1, to: now), c.isDate(d, inSameDayAs: t) { return "Tomorrow" }
        if let y = c.date(byAdding: .day, value: -1, to: now), c.isDate(d, inSameDayAs: y) { return "Yesterday" }
        let days = abs(c.dateComponents([.day], from: c.startOfDay(for: now), to: c.startOfDay(for: d)).day ?? 0)
        return d.formatted(days < 7 ? .dateTime.weekday(.wide) : .dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    static func minutes(_ m: Int) -> String {
        if m < 60 { return "\(m) min" }
        return m % 60 == 0 ? "\(m / 60) h" : "\(m / 60) h \(m % 60) min"
    }

    static func again(_ days: Int) -> String { days <= 0 ? "today" : days == 1 ? "tomorrow" : "in \(days) days" }

    static func away(_ s: TimeInterval) -> String { s < 90 ? "a minute" : "\(Int((s / 60).rounded())) minutes" }

    /// A countdown rounds up, a stopwatch rounds down, so neither skips a second.
    static func clock(_ s: TimeInterval, up: Bool = false) -> String {
        let t = max(0, Int(s.rounded(up ? .down : .up)))
        return t < 3600 ? String(format: "%d:%02d", t / 60, t % 60) : String(format: "%d:%02d:%02d", t / 3600, t / 60 % 60, t % 60)
    }

    /// On a free dive: the break so far, and what staying a bit longer would make it.
    static func earned(_ d: Dive, _ seconds: Int) -> String {
        let now = "\(d.earned(seconds)) min break earned."
        guard let n = Rules.nextBreak(seconds: seconds) else { return now + " That's as long as they get." }
        return now + " \(d.earned(n.from * 60)) from \(minutes(n.from))."
    }

    static func pushes(_ n: Int) -> String { n == 0 ? "" : n == 1 ? "put off once" : n == 2 ? "put off twice" : "put off \(n) times" }

    static func ordinal(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .ordinal
        return f.string(from: n as NSNumber) ?? "\(n)"
    }
}
