import Foundation

/// Turns raw readings into a `Recap`. Times are minutes since midnight on 1 January, in local time.
///
/// An iPhone and a Watch both count the same walk, so readings are kept apart by device and each hour takes the
/// larger one. Health itself splits finer than that, so totals can differ from it by a little.
final class YearBuilder {
    enum Sum: Int, CaseIterable { case steps, km, kcal, flights, exercise }

    let year: Int
    let hours: Int
    private var sums: [[Int: [Float]]]
    private var hrSum: [Double], hrCount: [Double]
    private var peak = 0.0, peakMinute = 0
    private var resting: [Double] = []
    private var listening = 0.0
    private var asleep: [(Int, Int)] = [], inBed: [(Int, Int)] = []
    private var workouts: [String: (count: Int, minutes: Double)] = [:]
    private var seenWorkouts: Set<String> = []

    init(year: Int) {
        self.year = year
        hours = Clock.days(in: year) * 24
        sums = Array(repeating: [:], count: Sum.allCases.count)
        hrSum = Array(repeating: 0, count: hours)
        hrCount = Array(repeating: 0, count: hours)
    }

    func add(_ kind: Sum, device: Int, minute: Int, value: Double) {
        guard minute >= 0, minute / 60 < hours, value > 0, value.isFinite else { return }
        sums[kind.rawValue][device, default: Array(repeating: 0, count: hours)][minute / 60] += Float(value)
    }
    func addHeart(minute: Int, bpm: Double, max top: Double? = nil) {
        guard minute >= 0, minute / 60 < hours, (25...250).contains(bpm) else { return }
        hrSum[minute / 60] += bpm; hrCount[minute / 60] += 1
        let t = top ?? bpm
        if t > peak, t <= 250 { peak = t; peakMinute = minute }
    }
    func addResting(minute: Int, bpm: Double) {
        if minute >= 0, minute / 60 < hours, (25...150).contains(bpm) { resting.append(bpm) }
    }
    func addListening(minute: Int, seconds: Double) {
        if minute >= 0, minute / 60 < hours, seconds > 0, seconds < 86_400 { listening += seconds }
    }
    func addSleep(start: Int, end: Int, asleep isAsleep: Bool) {
        guard end > start, end - start < 24 * 60, end >= 0, start < hours * 60 else { return }
        if isAsleep { asleep.append((start, end)) } else { inBed.append((start, end)) }
    }
    func addWorkout(_ name: String, minute: Int, minutes: Double) {
        guard minute >= 0, minute / 60 < hours, minutes > 0 else { return }
        // two apps often save the same session
        guard seenWorkouts.insert("\(name)-\(minute / 5)").inserted else { return }
        workouts[name, default: (0, 0)].count += 1
        workouts[name, default: (0, 0)].minutes += minutes
    }

    private func hourly(_ kind: Sum) -> [Double]? {
        let all = sums[kind.rawValue].values
        guard !all.isEmpty else { return nil }
        return (0..<hours).map { h in Double(all.reduce(Float(0)) { max($0, $1[h]) }) }
    }

    func recap(source: String) -> Recap {
        var r = Recap()
        r.year = year
        r.source = source
        var covered = Set<Int>()
        if let h = hourly(.steps) {
            var day = [Double](repeating: 0, count: hours / 24), clock = [Double](repeating: 0, count: 24)
            for (i, v) in h.enumerated() where v > 0 { day[i / 24] += v; clock[i % 24] += v; covered.insert(i / 24) }
            r.dailySteps = day.map { $0.rounded() }
            r.hourlySteps = clock.map { $0.rounded() }
            r.totalSteps = day.reduce(0, +).rounded()
        }
        r.distanceKm = hourly(.km)?.reduce(0, +)
        r.activeKcal = hourly(.kcal)?.reduce(0, +)
        r.flights = hourly(.flights)?.reduce(0, +).rounded()
        r.exerciseMinutes = hourly(.exercise)?.reduce(0, +).rounded()

        r.headphoneHours = listening / 3600

        // Average each hour of the day first, then those. Otherwise a workout's reading every few seconds swamps the quiet
        // hours, and nights without the watch on push the whole figure up.
        let hrs = (0..<hours).filter { hrCount[$0] > 0 }
        if !hrs.isEmpty {
            covered.formUnion(hrs.map { $0 / 24 })
            var clock = [(sum: Double, n: Double)](repeating: (0, 0), count: 24)
            for h in hrs { clock[h % 24].sum += hrSum[h] / hrCount[h]; clock[h % 24].n += 1 }
            let known = clock.filter { $0.n > 0 }
            r.heart = .init(average: known.reduce(0) { $0 + $1.sum / $1.n } / Double(known.count),
                            peak: peak, peakDate: Clock.iso(day: peakMinute / 1440, year: year))
        }
        if !resting.isEmpty {
            var h = r.heart ?? .init()
            h.resting = resting.reduce(0, +) / Double(resting.count)
            r.heart = h
        }
        r.sleep = Self.nights(asleep, year: year) ?? Self.nights(inBed, year: year).map { var s = $0; s.inBedOnly = true; return s }
        r.workouts = workouts.map { .init(name: $0.key, count: $0.value.count, minutes: $0.value.minutes) }
        r.daysCovered = covered.isEmpty ? nil : covered.count
        r.tidy()
        return r
    }

    /// Joins overlapping pieces, groups pieces less than 90 minutes apart, and keeps the longest group for each night
    static func nights(_ pieces: [(Int, Int)], year: Int) -> Recap.Sleep? {
        guard !pieces.isEmpty else { return nil }
        var merged: [(Int, Int)] = []
        for p in pieces.sorted(by: { $0.0 < $1.0 }) {
            if let l = merged.last, p.0 <= l.1 { merged[merged.count - 1].1 = max(l.1, p.1) } else { merged.append(p) }
        }
        var groups: [(start: Int, end: Int, slept: Int)] = []
        for m in merged {
            if let g = groups.last, m.0 - g.end < 90 {
                groups[groups.count - 1] = (g.start, m.1, g.slept + m.1 - m.0)
            } else { groups.append((m.0, m.1, m.1 - m.0)) }
        }
        // a night belongs to the day it ends on
        var byDay: [Int: (start: Int, end: Int, slept: Int)] = [:]
        for g in groups where g.slept >= 120 {
            let day = Int((Double(g.end) / 1440).rounded(.down))
            if day >= 0, day < Clock.days(in: year), g.slept > byDay[day]?.slept ?? 0 { byDay[day] = g }
        }
        guard !byDay.isEmpty else { return nil }
        let total = Double(byDay.values.reduce(0) { $0 + $1.slept }) / 60
        let long = byDay.max { ($0.value.slept, $1.key) < ($1.value.slept, $0.key) }!
        return .init(averageHours: total / Double(byDay.count), totalHours: total, nights: byDay.count,
                     longest: .init(date: Clock.iso(day: long.key, year: year), value: Double(long.value.slept) / 60),
                     bedtime: roundClock(byDay.values.map(\.start)), wake: roundClock(byDay.values.map(\.end)))
    }

    /// Average time of day, so 23:30 and 00:30 make midnight and not noon
    static func roundClock(_ minutes: [Int]) -> Double {
        var x = 0.0, y = 0.0
        for m in minutes { let a = Double(m) / 1440 * 2 * .pi; x += cos(a); y += sin(a) }
        let a = atan2(y, x) / (2 * .pi) * 1440
        return a < 0 ? a + 1440 : a
    }
}

enum WorkoutNames {
    /// "HKWorkoutActivityTypeTraditionalStrengthTraining" is "Strength training"
    static func pretty(_ raw: String) -> String {
        let s = raw.replacingOccurrences(of: "HKWorkoutActivityType", with: "")
        if let k = known[s] { return k }
        var out = ""
        for c in s { if c.isUppercase, !out.isEmpty { out += " " + c.lowercased() } else { out.append(c) } }
        return out.isEmpty ? "Workout" : out
    }
    private static let known = [
        "TraditionalStrengthTraining": "Strength", "FunctionalStrengthTraining": "Functional strength",
        "HighIntensityIntervalTraining": "HIIT", "TableTennis": "Table tennis", "MindAndBody": "Mind and body",
        "SocialDance": "Dance", "CardioDance": "Dance", "SwimBikeRun": "Triathlon", "Soccer": "Football", "Other": "Other",
    ]
    static func symbol(_ name: String) -> String {
        let n = name.lowercased()
        let table: [(String, String)] = [
            ("table tennis", "figure.table.tennis"), ("walk", "figure.walk"), ("run", "figure.run"), ("cycl", "figure.outdoor.cycle"),
            ("bik", "figure.outdoor.cycle"), ("swim", "figure.pool.swim"), ("strength", "dumbbell.fill"), ("hiit", "figure.highintensity.intervaltraining"),
            ("yoga", "figure.yoga"), ("football", "figure.indoor.soccer"), ("soccer", "figure.indoor.soccer"), ("basket", "figure.basketball"),
            ("badminton", "figure.badminton"), ("tennis", "figure.tennis"), ("cricket", "figure.cricket"), ("danc", "figure.dance"),
            ("hik", "figure.hiking"), ("stair", "figure.stairs"), ("row", "figure.rower"), ("ellip", "figure.elliptical"),
            ("core", "figure.core.training"), ("pilates", "figure.pilates"), ("box", "figure.boxing"), ("squash", "figure.squash"),
            ("volley", "figure.volleyball"), ("golf", "figure.golf"), ("cooldown", "figure.cooldown"), ("flex", "figure.flexibility"),
        ]
        return table.first { n.contains($0.0) }?.1 ?? "figure.mixed.cardio"
    }
}
