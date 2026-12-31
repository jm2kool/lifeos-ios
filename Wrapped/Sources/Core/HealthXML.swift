import Foundation
#if canImport(Glibc)
import Glibc
#endif

/// Reads Health's export.xml as it streams past. The file can be over a gigabyte, so it works on raw bytes a line at a
/// time and never holds more than one piece of it.
final class HealthXML {
    private let builder: YearBuilder
    private var carry: [UInt8] = []
    private var devices: [[UInt8]: Int] = [:]
    private(set) var records = 0
    private let yearText: [UInt8], lastYearText: [UInt8]

    init(year: Int) {
        builder = YearBuilder(year: year)
        yearText = Array(String(year).utf8)
        lastYearText = Array(String(year - 1).utf8)
    }

    func feed(_ chunk: UnsafeBufferPointer<UInt8>) {
        guard let base = chunk.baseAddress else { return }
        var at = 0
        while at < chunk.count {
            guard let hit = memchr(base + at, 10, chunk.count - at) else {
                carry.append(contentsOf: UnsafeBufferPointer(start: base + at, count: chunk.count - at))
                return
            }
            let end = UnsafeRawPointer(hit) - UnsafeRawPointer(base)
            if carry.isEmpty {
                line(UnsafeBufferPointer(start: base + at, count: end - at))
            } else {
                carry.append(contentsOf: UnsafeBufferPointer(start: base + at, count: end - at))
                let whole = carry
                carry.removeAll(keepingCapacity: true)
                whole.withUnsafeBufferPointer(line)
            }
            at = end + 1
        }
    }

    func finish() -> Recap {
        if !carry.isEmpty { let c = carry; carry = []; c.withUnsafeBufferPointer(line) }
        return builder.recap(source: "Health export")
    }

    private static let record = Array("<Record ".utf8), workout = Array("<Workout ".utf8)
    private static let quantity = Array("HKQuantityTypeIdentifier".utf8)
    private static let sleepType = Array("HKCategoryTypeIdentifierSleepAnalysis".utf8)
    private static let kinds: [[UInt8]: Int] = [
        Array("StepCount".utf8): 0, Array("DistanceWalkingRunning".utf8): 1, Array("ActiveEnergyBurned".utf8): 2,
        Array("FlightsClimbed".utf8): 3, Array("AppleExerciseTime".utf8): 4, Array("HeartRate".utf8): 5, Array("RestingHeartRate".utf8): 6,
        Array("HeadphoneAudioExposure".utf8): 7,
    ]

    private func line(_ l: UnsafeBufferPointer<UInt8>) {
        var i = 0
        while i < l.count, l[i] == 32 || l[i] == 9 { i += 1 }
        guard l.count - i > 20, l[i] == 60 else { return }
        let s = UnsafeBufferPointer(rebasing: l[i...])
        if starts(s, Self.record) {
            guard let type = attr(s, "type") else { return }
            if starts(type, Self.quantity) {
                guard let kind = Self.kinds[Array(type[Self.quantity.count...])] else { return }
                guard let start = attr(s, "startDate"), starts(start, yearText), let m = minute(start),
                      let v = attr(s, "value").flatMap(number) else { return }
                records += 1
                switch kind {
                case 5: builder.addHeart(minute: m, bpm: v)
                case 6: builder.addResting(minute: m, bpm: v)
                case 7:
                    // the value is loudness; how long it lasted is the listening
                    guard let e = attr(s, "endDate"), let to = minute(e), let a = second(start), let b = second(e) else { return }
                    builder.addListening(minute: m, seconds: Double((to - m) * 60 + b - a))
                default:
                    var value = v
                    let unit = attr(s, "unit").map { String(decoding: $0, as: UTF8.self) } ?? ""
                    if kind == 1 { value *= unit == "mi" ? 1.609344 : unit == "m" ? 0.001 : 1 }
                    if kind == 2, unit == "kJ" { value /= 4.184 }
                    builder.add(YearBuilder.Sum(rawValue: kind)!, device: device(s), minute: m, value: value)
                }
            } else if starts(type, Self.sleepType) {
                guard let e = attr(s, "endDate"), starts(e, yearText), let end = minute(e),
                      let b = attr(s, "startDate"), starts(b, yearText) || starts(b, lastYearText), let start = minute(b),
                      let v = attr(s, "value") else { return }
                let value = String(decoding: v, as: UTF8.self)
                guard !value.hasSuffix("Awake") else { return }
                records += 1
                builder.addSleep(start: start, end: end, asleep: !value.hasSuffix("InBed"))
            }
        } else if starts(s, Self.workout) {
            guard let b = attr(s, "startDate"), starts(b, yearText), let m = minute(b),
                  let type = attr(s, "workoutActivityType"), let d = attr(s, "duration").flatMap(number) else { return }
            records += 1
            let unit = attr(s, "durationUnit").map { String(decoding: $0, as: UTF8.self) } ?? "min"
            builder.addWorkout(WorkoutNames.pretty(String(decoding: type, as: UTF8.self)), minute: m,
                               minutes: unit == "hr" ? d * 60 : unit == "s" ? d / 60 : d)
        }
    }

    private func device(_ s: UnsafeBufferPointer<UInt8>) -> Int {
        guard let n = attr(s, "sourceName") else { return -1 }
        let key = Array(n)
        if let d = devices[key] { return d }
        devices[key] = devices.count
        return devices.count - 1
    }

    private func starts(_ s: UnsafeBufferPointer<UInt8>, _ p: [UInt8]) -> Bool {
        s.count >= p.count && memcmp(s.baseAddress!, p, p.count) == 0
    }

    /// The text of ` name="…"`. Quotes inside a value are written &quot;, so the next quote is always the end.
    private func attr(_ s: UnsafeBufferPointer<UInt8>, _ name: StaticString) -> UnsafeBufferPointer<UInt8>? {
        let n = name.utf8CodeUnitCount, p = name.utf8Start, base = s.baseAddress!
        var at = 0
        while at < s.count, let hit = memchr(base + at, 34, s.count - at) {
            let open = UnsafeRawPointer(hit) - UnsafeRawPointer(base)
            guard let c = memchr(base + open + 1, 34, s.count - open - 1) else { return nil }
            let close = UnsafeRawPointer(c) - UnsafeRawPointer(base)
            if open >= n + 2, s[open - 1] == 61, s[open - n - 2] == 32, memcmp(base + open - 1 - n, p, n) == 0 {
                return UnsafeBufferPointer(start: base + open + 1, count: close - open - 1)
            }
            at = close + 1
        }
        return nil
    }

    private func number(_ b: UnsafeBufferPointer<UInt8>) -> Double? { Double(String(decoding: b, as: UTF8.self)) }

    private func second(_ b: UnsafeBufferPointer<UInt8>) -> Int? {
        b.count >= 19 ? Int(String(decoding: b[17..<19], as: UTF8.self)) : nil
    }

    /// "2026-03-01 07:02:11 +0530", taken as the local time it says
    private func minute(_ b: UnsafeBufferPointer<UInt8>) -> Int? {
        guard b.count >= 16 else { return nil }
        func n(_ i: Int, _ c: Int) -> Int? {
            var v = 0
            for k in i..<(i + c) { guard b[k] >= 48, b[k] <= 57 else { return nil }; v = v * 10 + Int(b[k] - 48) }
            return v
        }
        guard let y = n(0, 4), let mo = n(5, 2), let d = n(8, 2), let h = n(11, 2), let mi = n(14, 2), (1...12).contains(mo) else { return nil }
        return Clock.day(y, mo, d, from: builder.year) * 1440 + h * 60 + mi
    }
}
