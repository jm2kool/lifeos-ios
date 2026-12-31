import Foundation

/// Made-up numbers for a look around. Every page says so.
enum Demo {
    static let name = "Made-up numbers"
    static var recap: Recap {
        var seed: UInt64 = 26
        func rnd() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 33) / Double(UInt32.max >> 1) }
        let season = [0.72, 0.8, 0.86, 0.95, 1.1, 0.9, 1.0, 1.32, 1.12, 1.05, 0.92, 1.0]
        var days = (0..<365).map { i in
            ((3200 + rnd() * 9800) * season[Clock.month(ofDay: i, year: 2026)] * (rnd() > 0.95 ? 1.7 : 1)).rounded()
        }
        days[226] = 31_204
        var r = Recap()
        r.source = name; r.daysCovered = 365
        r.dailySteps = days
        let total = days.reduce(0, +)
        r.distanceKm = total * 0.00071
        let shape = [0.2, 0.1, 0, 0, 0.1, 0.6, 2.2, 5.5, 4.1, 3.6, 3.9, 4.2, 5.1, 4.6, 4.8, 6.0, 8.2, 11.4, 12.6, 9.1, 6.4, 4.2, 2.1, 1.0]
        r.hourlySteps = shape.map { $0 / 100 * total }
        r.activeKcal = 161_300; r.flights = 2_847; r.exerciseMinutes = 14_210; r.headphoneHours = 612
        r.sleep = .init(averageHours: 7.2, nights: 341, longest: .init(date: "2026-05-17", value: 11.4), bedtime: 1421, wake: 418)
        r.heart = .init(average: 78, resting: 61, peak: 194, peakDate: "2026-08-15")
        r.workouts = [.init(name: "Walking", count: 96, minutes: 3260), .init(name: "Football", count: 41, minutes: 2690),
                      .init(name: "Strength", count: 52, minutes: 2210), .init(name: "Badminton", count: 23, minutes: 1310),
                      .init(name: "Cycling", count: 17, minutes: 980), .init(name: "Swimming", count: 9, minutes: 410)]
        r.tidy()
        return r
    }
}
