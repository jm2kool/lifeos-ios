import Foundation
import HealthKit

/// Reads the year straight from Health. This only works when the app that holds it (LiveContainer, usually) was signed
/// with the HealthKit entitlement, so every failure here has somewhere else to go.
enum HealthKitSource {
    enum Problem: LocalizedError {
        case unavailable, notSigned, nothing(Int), other(String)
        var errorDescription: String? {
            switch self {
            case .unavailable: "Health isn't available on this device."
            case .notSigned: "This install isn't allowed to open Health: LiveContainer was signed without HealthKit. Use the Health export instead, it has the same numbers."
            case .nothing(let y): "Health gave back nothing for \(y). Check Settings › Privacy & Security › Health, or use the Health export."
            case .other(let m): "Health said: \(m) You can use the Health export instead."
            }
        }
    }

    static func read(year: Int) async throws -> Recap {
        guard HKHealthStore.isHealthDataAvailable() else { throw Problem.unavailable }
        let store = HKHealthStore()
        let q: (HKQuantityTypeIdentifier) -> HKQuantityType = { HKQuantityType($0) }
        let sums: [(YearBuilder.Sum, HKQuantityType, HKUnit)] = [
            (.steps, q(.stepCount), .count()), (.km, q(.distanceWalkingRunning), .meterUnit(with: .kilo)),
            (.kcal, q(.activeEnergyBurned), .kilocalorie()), (.flights, q(.flightsClimbed), .count()),
            (.exercise, q(.appleExerciseTime), .minute()),
        ]
        let heart = q(.heartRate), resting = q(.restingHeartRate), sound = q(.headphoneAudioExposure), sleep = HKCategoryType(.sleepAnalysis)
        var types: Set<HKObjectType> = [heart, resting, sound, sleep, HKObjectType.workoutType()]
        for s in sums { types.insert(s.1) }
        do { try await store.requestAuthorization(toShare: [], read: types) }
        catch {
            let m = error.localizedDescription
            throw m.localizedCaseInsensitiveContains("entitlement") ? Problem.notSigned : Problem.other(m)
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        let from = cal.date(from: DateComponents(year: year, month: 1, day: 1))!
        let to = cal.date(from: DateComponents(year: year + 1, month: 1, day: 1))!
        func minute(_ d: Date) -> Int {
            let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: d)
            return Clock.day(c.year!, c.month!, c.day!, from: year) * 1440 + c.hour! * 60 + c.minute!
        }
        let b = YearBuilder(year: year)
        let within = HKQuery.predicateForSamples(withStart: from, end: to, options: .strictStartDate)

        func hourly(_ type: HKQuantityType, _ options: HKStatisticsOptions, _ use: (HKStatistics) -> Void) async {
            let d = HKStatisticsCollectionQueryDescriptor(predicate: .quantitySample(type: type, predicate: within), options: options,
                                                          anchorDate: from, intervalComponents: DateComponents(hour: 1))
            guard let r = try? await d.result(for: store) else { return }
            for s in r.statistics() { use(s) }
        }
        for (kind, type, unit) in sums {
            await hourly(type, .cumulativeSum) { s in
                if let v = s.sumQuantity()?.doubleValue(for: unit) { b.add(kind, device: 0, minute: minute(s.startDate), value: v) }
            }
        }
        let bpm = HKUnit.count().unitDivided(by: .minute())
        await hourly(heart, [.discreteAverage, .discreteMax]) { s in
            if let v = s.averageQuantity()?.doubleValue(for: bpm) {
                b.addHeart(minute: minute(s.startDate), bpm: v, max: s.maximumQuantity()?.doubleValue(for: bpm))
            }
        }
        await hourly(resting, .discreteAverage) { s in
            if let v = s.averageQuantity()?.doubleValue(for: bpm) { b.addResting(minute: minute(s.startDate), bpm: v) }
        }

        if let s = try? await HKSampleQueryDescriptor(predicates: [.quantitySample(type: sound, predicate: within)],
                                                      sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store) {
            for x in s { b.addListening(minute: minute(x.startDate), seconds: x.endDate.timeIntervalSince(x.startDate)) }
        }

        // from the evening before, so the night into 1 January is whole
        let nights = HKQuery.predicateForSamples(withStart: from.addingTimeInterval(-12 * 3600), end: to, options: [])
        if let s = try? await HKSampleQueryDescriptor(predicates: [.categorySample(type: sleep, predicate: nights)],
                                                      sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store) {
            let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
            for x in s where x.value != HKCategoryValueSleepAnalysis.awake.rawValue {
                b.addSleep(start: minute(x.startDate), end: minute(x.endDate), asleep: asleep.contains(x.value))
            }
        }
        if let w = try? await HKSampleQueryDescriptor(predicates: [.workout(within)],
                                                      sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store) {
            for x in w { b.addWorkout(name(x.workoutActivityType), minute: minute(x.startDate), minutes: x.duration / 60) }
        }
        let r = b.recap(source: "Apple Health")
        if r.isEmpty { throw Problem.nothing(year) }
        return r
    }

    private static func name(_ t: HKWorkoutActivityType) -> String {
        switch t {
        case .walking: "Walking"
        case .running: "Running"
        case .cycling: "Cycling"
        case .swimming: "Swimming"
        case .traditionalStrengthTraining: "Strength"
        case .functionalStrengthTraining: "Functional strength"
        case .highIntensityIntervalTraining: "HIIT"
        case .coreTraining: "Core training"
        case .yoga: "Yoga"
        case .pilates: "Pilates"
        case .soccer: "Football"
        case .basketball: "Basketball"
        case .badminton: "Badminton"
        case .tennis: "Tennis"
        case .tableTennis: "Table tennis"
        case .cricket: "Cricket"
        case .volleyball: "Volleyball"
        case .squash: "Squash"
        case .golf: "Golf"
        case .boxing, .kickboxing: "Boxing"
        case .cardioDance, .socialDance: "Dance"
        case .hiking: "Hiking"
        case .elliptical: "Elliptical"
        case .rowing: "Rowing"
        case .stairClimbing, .stairs: "Stairs"
        case .flexibility: "Flexibility"
        case .cooldown: "Cooldown"
        case .mixedCardio: "Mixed cardio"
        default: "Other"
        }
    }
}
