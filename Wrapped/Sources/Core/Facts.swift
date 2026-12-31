import Foundation

/// The comparisons. Distances are straight lines, rounded.
enum Facts {
    struct Trip { let from: String; let to: String; let km: Double }
    static let trips = [
        Trip(from: "Mumbai", to: "Pune", km: 120), Trip(from: "Bengaluru", to: "Chennai", km: 290),
        Trip(from: "Bengaluru", to: "Goa", km: 490), Trip(from: "Mumbai", to: "Delhi", km: 1_150),
        Trip(from: "Bengaluru", to: "Delhi", km: 1_740), Trip(from: "Kanyakumari", to: "Srinagar", km: 2_900),
        Trip(from: "Delhi", to: "Tokyo", km: 5_840),
    ]
    /// The longest trip that was finished, or the shortest one if none was
    static func trip(_ km: Double) -> Trip { trips.last { $0.km <= km } ?? trips[0] }

    static let floor = 3.0
    static let heights: [(String, Double)] = [("Qutub Minar", 72.5), ("the Eiffel Tower", 330), ("the Burj Khalifa", 828), ("Mount Everest", 8_849)]
    static func height(_ metres: Double) -> (name: String, times: Double) {
        let h = heights.last { $0.1 <= metres } ?? heights[0]
        return (h.0, metres / h.1)
    }

    static func kWh(_ kcal: Double) -> Double { kcal * 4184 / 3_600_000 }
    /// An iPhone battery holds about 13 watt-hours
    static func phoneCharges(_ kcal: Double) -> Double { kWh(kcal) * 1000 / 13 }

    /// Average beats a minute over the days there's data for. A rough figure, and the page says "about".
    static func beats(_ bpm: Double, days: Int) -> Double { bpm * 1440 * Double(days) }

    struct Mover { let title: String; let line: String; let from: Int; let share: Double; let symbol: String }
    /// The four hours that hold the most steps
    static func mover(_ hours: [Double]) -> Mover {
        let total = max(1, hours.reduce(0, +))
        let sums = (0..<24).map { s in (0..<4).reduce(0.0) { $0 + hours[(s + $1) % 24] } }
        let from = sums.firstIndex(of: sums.max()!)!
        let share = sums[from] / total
        let (t, l, i): (String, String, String) = switch from {
        case 4...8: ("First Light", "You got moving before most people got going.", "sunrise.fill")
        case 9...13: ("High Noon", "The middle of the day was all yours.", "sun.max.fill")
        case 14...18: ("Golden Hour", "You came alive as the day cooled down.", "sun.horizon.fill")
        default: ("Night Tide", "The later it got, the more you moved.", "moon.stars.fill")
        }
        return Mover(title: t, line: l, from: from, share: share, symbol: i)
    }
}

enum Fmt {
    static func n(_ v: Double) -> String { v.rounded().formatted(.number.precision(.fractionLength(0))) }
    static func one(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(0...1))) }
    static func hours(_ h: Double) -> String {
        let m = Int((h * 60).rounded())
        return m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)m"
    }
    static func big(_ v: Double) -> String { v.formatted(.number.notation(.compactName).precision(.significantDigits(1...3))) }
    static func date(_ iso: String) -> String {
        guard let d = parse(iso) else { return iso }
        return d.formatted(.dateTime.day().month(.wide))
    }
    static func day(_ i: Int, year: Int) -> String {
        parse(Clock.iso(day: i, year: year))?.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) ?? ""
    }
    private static func parse(_ iso: String) -> Date? {
        let p = iso.prefix(10).split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        return Calendar(identifier: .gregorian).date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 12))
    }
    static func time(_ minutes: Double) -> String {
        let m = Int(minutes.rounded()) % 1440
        let d = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 6, day: 1, hour: m / 60, minute: m % 60))!
        return d.formatted(date: .omitted, time: .shortened)
    }
    static func hour(_ h: Int) -> String {
        let d = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 6, day: 1, hour: h % 24))!
        return d.formatted(.dateTime.hour())
    }
    /// A bare Calendar has no language, and calls August "M08"
    private static let spoken: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = .autoupdatingCurrent; return c }()
    static func month(_ m: Int) -> String { spoken.standaloneMonthSymbols[m] }
    static func monthLetter(_ m: Int) -> String { spoken.veryShortStandaloneMonthSymbols[m] }
}
