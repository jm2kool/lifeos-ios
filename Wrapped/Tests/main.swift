import Foundation

var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok   " : "FAIL ", what); if !ok { failed += 1 } }
func near(_ a: Double?, _ b: Double, _ e: Double = 0.01) -> Bool { a.map { abs($0 - b) <= e } ?? false }

let xml = """
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE HealthData [
<!ATTLIST Record type CDATA #REQUIRED value CDATA #IMPLIED>
]>
<HealthData locale="en_IN">
 <Record type="HKQuantityTypeIdentifierStepCount" sourceName="jm’s iPhone" sourceVersion="26" device="&lt;&lt;HKDevice: 0x1&gt;, name:iPhone&gt;" unit="count" creationDate="2026-03-01 08:10:00 +0530" startDate="2026-03-01 08:00:00 +0530" endDate="2026-03-01 08:09:00 +0530" value="900"/>
 <Record type="HKQuantityTypeIdentifierStepCount" sourceName="Watch &quot;x&quot;" unit="count" startDate="2026-03-01 08:01:00 +0530" endDate="2026-03-01 08:09:00 +0530" value="1000"/>
 <Record type="HKQuantityTypeIdentifierStepCount" sourceName="jm’s iPhone" unit="count" startDate="2026-03-01 09:00:00 +0530" endDate="2026-03-01 09:09:00 +0530" value="500"/>
 <Record type="HKQuantityTypeIdentifierStepCount" sourceName="jm’s iPhone" unit="count" startDate="2025-12-31 23:00:00 +0530" endDate="2025-12-31 23:09:00 +0530" value="7777"/>
 <Record type="HKQuantityTypeIdentifierStepCount" sourceName="jm’s iPhone" unit="count" startDate="2026-12-31 23:59:00 +0530" endDate="2027-01-01 00:01:00 +0530" value="50"/>
 <Record type="HKQuantityTypeIdentifierDistanceWalkingRunning" sourceName="a" unit="mi" startDate="2026-03-01 08:00:00 +0530" endDate="2026-03-01 08:09:00 +0530" value="1"/>
 <Record type="HKQuantityTypeIdentifierHeartRate" sourceName="w" unit="count/min" startDate="2026-03-01 08:00:00 +0530" endDate="2026-03-01 08:00:00 +0530" value="180">
  <MetadataEntry key="HKMetadataKeyHeartRateMotionContext" value="0"/>
 </Record>
 <Record type="HKQuantityTypeIdentifierHeartRate" sourceName="w" unit="count/min" startDate="2026-03-01 08:01:00 +0530" endDate="2026-03-01 08:01:00 +0530" value="160"/>
 <Record type="HKQuantityTypeIdentifierHeartRate" sourceName="w" unit="count/min" startDate="2026-03-01 12:01:00 +0530" endDate="2026-03-01 12:01:00 +0530" value="70"/>
 <Record type="HKQuantityTypeIdentifierHeadphoneAudioExposure" sourceName="p" unit="dBASPL" startDate="2026-03-01 10:00:30 +0530" endDate="2026-03-01 11:30:30 +0530" value="71.2"/>
 <Record type="HKQuantityTypeIdentifierRestingHeartRate" sourceName="w" unit="count/min" startDate="2026-03-01 00:01:00 +0530" endDate="2026-03-01 12:01:00 +0530" value="58"/>
 <Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="w" startDate="2025-12-31 23:00:00 +0530" endDate="2026-01-01 03:00:00 +0530" value="HKCategoryValueSleepAnalysisAsleepCore"/>
 <Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="w" startDate="2026-01-01 03:00:00 +0530" endDate="2026-01-01 03:20:00 +0530" value="HKCategoryValueSleepAnalysisAwake"/>
 <Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="w" startDate="2026-01-01 03:20:00 +0530" endDate="2026-01-01 07:20:00 +0530" value="HKCategoryValueSleepAnalysisAsleepREM"/>
 <Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="other app" startDate="2025-12-31 23:30:00 +0530" endDate="2026-01-01 02:00:00 +0530" value="HKCategoryValueSleepAnalysisAsleepUnspecified"/>
 <Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="p" startDate="2025-12-31 21:00:00 +0530" endDate="2026-01-01 09:00:00 +0530" value="HKCategoryValueSleepAnalysisInBed"/>
 <Workout workoutActivityType="HKWorkoutActivityTypeTraditionalStrengthTraining" duration="45.5" durationUnit="min" sourceName="w" startDate="2026-05-01 18:00:00 +0530" endDate="2026-05-01 18:45:00 +0530">
 </Workout>
 <Workout workoutActivityType="HKWorkoutActivityTypeTraditionalStrengthTraining" duration="45" durationUnit="min" sourceName="hevy" startDate="2026-05-01 18:01:00 +0530" endDate="2026-05-01 18:45:00 +0530">
 </Workout>
</HealthData>
"""

func verify(_ r: Recap, _ how: String) {
    check(r.totalSteps == 1550, "\(how): the larger device wins each hour, other years stay out")
    check(r.dailySteps?[59] == 1500 && r.dailySteps?[364] == 50, "\(how): 1 March and 31 December land on their days")
    check(r.bestDay == .init(date: "2026-03-01", value: 1500), "\(how): best day")
    check(r.monthlySteps?[2] == 1500 && r.hourlySteps?[8] == 1000, "\(how): month and hour")
    check(near(r.distanceKm, 1.609344, 0.001), "\(how): miles become km")
    check(near(r.heart?.average, 120) && r.heart?.peak == 180 && r.heart?.resting == 58, "\(how): heart")
    check(near(r.sleep?.averageHours, 8) && r.sleep?.nights == 1, "\(how): sleep joins sources, skips awake")
    check(near(r.sleep?.bedtime, 1380) && near(r.sleep?.wake, 440), "\(how): bed and wake times")
    check(near(r.headphoneHours, 1.5), "\(how): listening is how long, not how loud")
    check(r.workouts == [.init(name: "Strength", count: 1, minutes: 45.5)], "\(how): the same workout from two apps counts once")
}

// every split point size, so a value cut across two pieces still reads
let bytes = Array(xml.utf8)
for size in [1, 7, 64, 100_000] {
    let p = HealthXML(year: 2026)
    var i = 0
    while i < bytes.count {
        let part = Array(bytes[i..<min(i + size, bytes.count)])
        part.withUnsafeBufferPointer(p.feed)
        i += size
    }
    verify(p.finish(), "xml in \(size)s")
}

check(near(YearBuilder.roundClock([1410, 30]).truncatingRemainder(dividingBy: 1440), 0, 0.01)
      || near(YearBuilder.roundClock([1410, 30]), 1440, 0.01), "23:30 and 00:30 average to midnight")
check(Recap.streak([9000, 9000, 9000, 9000]) == .init(days: 4, goal: 8000), "streak finds the highest goal kept")

let muse = "Sure! Here you go:\n```json\n{“year”: 2026, \"daysCovered\": 30, \"totalSteps\": \"1,234\", \"distanceKm\": null, \"monthlySteps\": [1,2,3], \"sleep\": {\"averageHours\": 7.5, \"nights\": 10}, \"heart\": null, \"workouts\": [{\"name\":\"Running\",\"count\":2,\"minutes\":60}]}\n```"
do {
    let r = try Recap.fromPaste(muse)
    check(r.totalSteps == 1234 && r.distanceKm == nil && r.monthlySteps == nil && r.daysCovered == 30, "muse: loose numbers, nulls, short lists")
    check(near(r.sleep?.totalHours, 75) && r.workouts?.count == 1, "muse: sleep total worked out")
} catch { check(false, "muse: \(error)") }
check((try? Recap.fromPaste("no idea")) == nil, "muse: plain text is refused")
check((try? Recap.fromPaste(Recap.musePrompt)) == nil, "muse: the empty template is refused")

if let to = ProcessInfo.processInfo.environment["WRITE_XML"] { try! xml.write(toFile: to, atomically: true, encoding: .utf8) }
#if canImport(Compression)
if CommandLine.arguments.count > 1 {
    do { verify(try HealthExport.read(URL(fileURLWithPath: CommandLine.arguments[1]), year: 2026) { _ in }, "zip") }
    catch { check(false, "zip: \(error)") }
}
#endif
if failed > 0 { print("\(failed) failed"); exit(1) }
