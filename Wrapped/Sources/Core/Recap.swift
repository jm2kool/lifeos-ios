import Foundation

/// Everything the story needs. Any part can be missing, and a page without its numbers is left out.
/// The Muse prompt asks for this same shape, so the names here are also the JSON's.
struct Recap: Codable, Equatable {
    var year = 2026
    var source = ""
    /// Days that have any data at all, so a part-year isn't passed off as a whole one
    var daysCovered: Int?

    var totalSteps: Double?
    var distanceKm: Double?
    var dailySteps: [Double]?
    var monthlySteps: [Double]?
    var hourlySteps: [Double]?
    var bestDay: DayValue?
    var longestStreak: Streak?

    var activeKcal: Double?
    var flights: Double?
    var exerciseMinutes: Double?
    var headphoneHours: Double?

    var sleep: Sleep?
    var heart: Heart?
    var workouts: [Workout]?

    struct DayValue: Codable, Equatable { var date: String; var value: Double }
    struct Streak: Codable, Equatable { var days: Int; var goal: Double }
    struct Sleep: Codable, Equatable {
        var averageHours: Double?
        var totalHours: Double?
        var nights: Int?
        var longest: DayValue?
        /// Minutes after midnight
        var bedtime: Double?
        var wake: Double?
        /// Only time in bed was recorded
        var inBedOnly: Bool?
    }
    struct Heart: Codable, Equatable {
        var average: Double?
        var resting: Double?
        var peak: Double?
        var peakDate: String?
    }
    struct Workout: Codable, Equatable { var name: String; var count: Int; var minutes: Double }

    var isEmpty: Bool {
        (totalSteps ?? 0) <= 0 && sleep?.averageHours == nil && heart?.average == nil && heart?.resting == nil
            && (workouts ?? []).isEmpty && (activeKcal ?? 0) <= 0 && (flights ?? 0) <= 0
    }

    /// Fills in what follows from the rest, and drops anything that can't be right
    mutating func tidy() {
        // an assistant that has nothing often leaves the template's zeros
        if (bestDay?.value ?? 1) <= 0 { bestDay = nil }
        if (longestStreak?.days ?? 3) < 2 { longestStreak = nil }
        if (sleep?.averageHours ?? 0) <= 0 { sleep = nil }
        if (sleep?.longest?.value ?? 1) <= 0 { sleep?.longest = nil }
        if (sleep?.bedtime ?? 0) == (sleep?.wake ?? 0) { sleep?.bedtime = nil; sleep?.wake = nil }
        if (heart?.average ?? 1) <= 0 { heart?.average = nil }
        if (heart?.resting ?? 1) <= 0 { heart?.resting = nil }
        if (heart?.peak ?? 1) <= 0 { heart?.peak = nil; heart?.peakDate = nil }
        if heart?.average == nil, heart?.resting == nil, heart?.peak == nil { heart = nil }
        if (daysCovered ?? 1) <= 0 { daysCovered = nil }
        if dailySteps.map({ $0.count < 300 || $0.count > 366 || $0.max() ?? 0 <= 0 }) ?? false { dailySteps = nil }
        if monthlySteps.map({ $0.count != 12 || $0.max() ?? 0 <= 0 }) ?? false { monthlySteps = nil }
        if hourlySteps.map({ $0.count != 24 || $0.max() ?? 0 <= 0 }) ?? false { hourlySteps = nil }
        if let d = dailySteps {
            if monthlySteps == nil {
                var m = [Double](repeating: 0, count: 12)
                for (i, v) in d.enumerated() { m[Clock.month(ofDay: i, year: year)] += v }
                monthlySteps = m
            }
            if bestDay == nil, let top = d.max(), let i = d.firstIndex(of: top) {
                bestDay = DayValue(date: Clock.iso(day: i, year: year), value: top)
            }
            if longestStreak == nil { longestStreak = Self.streak(d) }
        }
        if (totalSteps ?? 0) <= 0 { totalSteps = dailySteps?.reduce(0, +) ?? monthlySteps?.reduce(0, +) }
        if let s = sleep, s.totalHours == nil, let a = s.averageHours, let n = s.nights { sleep?.totalHours = a * Double(n) }
        workouts = workouts.map { $0.filter { $0.count > 0 }.sorted { $0.minutes > $1.minutes } }
        if workouts?.isEmpty == true { workouts = nil }
        for path in [\Recap.totalSteps, \.distanceKm, \.activeKcal, \.flights, \.exerciseMinutes, \.headphoneHours] where (self[keyPath: path] ?? 1) <= 0 {
            self[keyPath: path] = nil
        }
    }

    /// The longest run over the highest round goal that was met at least three days running
    static func streak(_ days: [Double]) -> Streak? {
        for goal in [10_000.0, 8_000, 5_000, 3_000] {
            var best = 0, run = 0
            for v in days { run = v >= goal ? run + 1 : 0; best = max(best, run) }
            if best >= 3 { return Streak(days: best, goal: goal) }
        }
        return nil
    }
}

extension Recap {
    enum PasteError: LocalizedError {
        case noJSON, unreadable(String), empty
        var errorDescription: String? {
            switch self {
            case .noJSON: "There's no data block in that. Copy Muse's whole answer, from the first { to the last }."
            case .unreadable(let why): "That answer has a mistake in it (\(why)). Ask Muse to send the JSON again."
            case .empty: "Muse's answer came back with no numbers in it. Check that Apple Health is connected in Muse, then ask again."
            }
        }
    }

    /// Reads an assistant's answer: text around the JSON, code fences and curly quotes are all fine
    static func fromPaste(_ text: String) throws -> Recap {
        let t = text.replacingOccurrences(of: "\u{201C}", with: "\"").replacingOccurrences(of: "\u{201D}", with: "\"")
            .replacingOccurrences(of: "\u{00A0}", with: " ")
        guard let a = t.firstIndex(of: "{"), let b = t.lastIndex(of: "}"), a < b else { throw PasteError.noJSON }
        var r: Recap
        do { r = try JSONDecoder().decode(Loose.self, from: Data(t[a...b].utf8)).recap }
        catch DecodingError.dataCorrupted { throw PasteError.unreadable("it isn't complete JSON") }
        catch DecodingError.typeMismatch(_, let c) { throw PasteError.unreadable(c.codingPath.map(\.stringValue).joined(separator: ".")) }
        r.source = "Muse"
        r.tidy()
        if r.isEmpty { throw PasteError.empty }
        return r
    }

    /// Every key optional, so a null or a missing one doesn't sink the rest
    private struct Loose: Decodable {
        var recap = Recap()
        enum K: String, CodingKey {
            case year, daysCovered, totalSteps, distanceKm, dailySteps, monthlySteps, hourlySteps, bestDay, longestStreak
            case activeKcal, flights, exerciseMinutes, headphoneHours, sleep, heart, workouts
        }
        init(from d: Decoder) throws {
            let c = try d.container(keyedBy: K.self)
            func num(_ k: K) -> Double? {
                if let v = try? c.decodeIfPresent(Double.self, forKey: k) { return v }
                return (try? c.decodeIfPresent(String.self, forKey: k)).flatMap { Double($0.replacingOccurrences(of: ",", with: "")) }
            }
            func list(_ k: K) -> [Double]? { (try? c.decodeIfPresent([Double?].self, forKey: k))?.map { $0 ?? 0 } }
            recap.daysCovered = num(.daysCovered).map { Int($0) }
            recap.totalSteps = num(.totalSteps); recap.distanceKm = num(.distanceKm)
            recap.activeKcal = num(.activeKcal); recap.flights = num(.flights); recap.exerciseMinutes = num(.exerciseMinutes)
            recap.headphoneHours = num(.headphoneHours)
            recap.dailySteps = list(.dailySteps); recap.monthlySteps = list(.monthlySteps); recap.hourlySteps = list(.hourlySteps)
            recap.bestDay = try? c.decodeIfPresent(DayValue.self, forKey: .bestDay)
            recap.longestStreak = try? c.decodeIfPresent(Streak.self, forKey: .longestStreak)
            recap.sleep = try? c.decodeIfPresent(Sleep.self, forKey: .sleep)
            recap.heart = try? c.decodeIfPresent(Heart.self, forKey: .heart)
            recap.workouts = try? c.decodeIfPresent([Workout].self, forKey: .workouts)
        }
    }

    static let musePrompt = """
    I'm making a "2026 Wrapped" from my health data. Using the Apple Health data you're connected to, work out my numbers \
    for 1 January 2026 to 31 December 2026 and reply with ONLY one JSON object, no other text.

    Rules:
    - Use real recorded data only. If you don't have something, or can't see far enough back, put null. Never estimate or fill gaps.
    - Set daysCovered to how many days of 2026 you really have data for.
    - Don't count iPhone and Apple Watch steps twice.
    - Numbers are plain numbers: no commas, no units. Dates are "2026-MM-DD".
    - monthlySteps has exactly 12 numbers, January first. hourlySteps has exactly 24: my total steps for the year in each hour \
    of the day, midnight first. dailySteps has one number per day from 1 January (365 of them), or null if that's too many for you.
    - bedtime and wake are my average times, as minutes after midnight (23:30 is 1410, 07:00 is 420).
    - longestStreak is my most days in a row at or over "goal" steps. Use 10000 as the goal, or 8000 or 5000 if I never kept that up.
    - workouts has one entry per type, with how many I did and the total minutes.

    {
      "year": 2026,
      "daysCovered": 0,
      "totalSteps": 0,
      "distanceKm": 0,
      "dailySteps": null,
      "monthlySteps": [0,0,0,0,0,0,0,0,0,0,0,0],
      "hourlySteps": [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],
      "bestDay": {"date": "2026-01-01", "value": 0},
      "longestStreak": {"days": 0, "goal": 10000},
      "activeKcal": 0,
      "flights": 0,
      "exerciseMinutes": 0,
      "headphoneHours": 0,
      "sleep": {"averageHours": 0, "totalHours": 0, "nights": 0, "longest": {"date": "2026-01-01", "value": 0}, "bedtime": 0, "wake": 0},
      "heart": {"average": 0, "resting": 0, "peak": 0, "peakDate": "2026-01-01"},
      "workouts": [{"name": "Walking", "count": 0, "minutes": 0}]
    }
    """
}

/// Calendar sums on plain numbers. An export writes local times as text, so nothing here needs a time zone.
enum Clock {
    static func leap(_ y: Int) -> Bool { (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 }
    static func days(in y: Int) -> Int { leap(y) ? 366 : 365 }
    static func lengths(_ y: Int) -> [Int] { [31, leap(y) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31] }

    /// Days since 1 January of `year`. Negative for the year before.
    static func day(_ y: Int, _ m: Int, _ d: Int, from year: Int) -> Int {
        civil(y, m, d) - civil(year, 1, 1)
    }
    private static func civil(_ y0: Int, _ m: Int, _ d: Int) -> Int {
        let y = m <= 2 ? y0 - 1 : y0
        let era = y / 400, yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
        return era * 146_097 + yoe * 365 + yoe / 4 - yoe / 100 + doy
    }
    static func month(ofDay i: Int, year: Int) -> Int {
        var left = i
        for (m, n) in lengths(year).enumerated() { if left < n { return m }; left -= n }
        return 11
    }
    static func iso(day i: Int, year: Int) -> String {
        var left = i
        for (m, n) in lengths(year).enumerated() {
            if left < n { return String(format: "%04d-%02d-%02d", year, m + 1, left + 1) }
            left -= n
        }
        return String(format: "%04d-12-31", year)
    }
}
