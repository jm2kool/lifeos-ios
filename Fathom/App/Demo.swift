#if DEBUG
import Foundation

/// Made-up data for the simulator checks, never in the released build. `FATHOM_DEMO=1` turns it on.
enum Demo {
    static var on: Bool { ProcessInfo.processInfo.environment["FATHOM_DEMO"] != nil }

    static func id(_ n: UInt8) -> UUID { UUID(uuid: (n &* 37 &+ 11, 2, 3, n, 5, 6, 7, 8, 9, 1, 2, 3, 4, 5, 6, 7)) }

    /// `FATHOM_EVE=1` pretends it's seven the evening before a test, `late` half past eleven, and `morning` seven on the day.
    static var evening: Date {
        let how = ProcessInfo.processInfo.environment["FATHOM_EVE"], today = Calendar.current.startOfDay(for: Date())
        return today.addingTimeInterval(how == "late" ? 23.5 * 3600 : how == "morning" ? 7 * 3600 : 19 * 3600)
    }

    @MainActor static func fill(_ store: Store) {
        let env = ProcessInfo.processInfo.environment
        let now = Date(), cal = Calendar.current, day = cal.startOfDay(for: now)
        store.absorb { b in
            let names: [(String, String)] = [("Physics", "#5CC8FF"), ("Biology", "#5BE3A1"), ("History", "#FFB35C"), ("Math", "#C38BFF"), ("Eng Lit", "#FF7A9C")]
            b.subjects = names.enumerated().map { Subject(id: id(UInt8(100 + $0)), name: $1.0, color: $1.1, sort: $0) }
            let titles = [["Force", "Work and Power", "Machines", "Refraction", "Lenses", "Spectrum"], ["Cell Division", "Genetics", "Photosynthesis"], ["The Revolt of 1857", "Nationalism"], ["Quadratics", "Matrices"], ["The Merchant of Venice"]]
            b.chapters = titles.enumerated().flatMap { s, list in
                list.enumerated().map { i, t in Chapter(id: id(UInt8(120 + s * 10 + i)), subjectId: id(UInt8(100 + s)), number: i + 1, title: t, sort: i, doneAt: i < 2 && s < 2 ? now : nil) }
            }
            var s = b.settings
            // The checks can run at any hour, so meals stay out of their way unless asked for.
            s.meals = env["FATHOM_MEALS"] == nil ? [] : Settings.standardMeals
            s.dayStart = "00:00"; s.dayEnd = "24:00"
            s.focusMinutes = Int(env["FATHOM_FOCUS"] ?? "") ?? 45
            b.settingsRows = [s]
            if env["FATHOM_EMPTY"] != nil { b.settingsRows[0].meals = Settings.standardMeals; return }
            if env["FATHOM_BUSY"] != nil {
                // Tomorrow, with a lot of short things in a row and something over lunch.
                b.settingsRows[0].meals = Settings.standardMeals
                b.settingsRows[0].dayStart = "07:00"; b.settingsRows[0].dayEnd = "23:00"
                let t = day.addingTimeInterval(86_400)
                let list: [(String, Double, Double)] = [("Breakfast with Gran", 8.5, 10), ("Swim club", 10, 11.05), ("Tidy desk", 11.05, 11.25), ("Volcano poster", 11.25, 11.9), ("Water the plants", 11.9, 12.08), ("Latin verbs", 12.08, 12.33),
                    ("Rivers of Europe", 12.33, 12.58), ("Call the dentist", 12.58, 12.83), ("Find the bus pass", 12.83, 13), ("Geography test", 13.25, 15.5), ("Walk the dog", 15.5, 16)]
                b.events = list.enumerated().map { i, e in CalendarEvent(id: id(UInt8(60 + i)), title: e.0, startAt: t.addingTimeInterval(e.1 * 3600), endAt: t.addingTimeInterval(e.2 * 3600)) }
                func study(_ n: UInt8, _ subject: UInt8, _ chapter: UInt8, _ hour: Double, _ minutes: Double, _ pushes: Int) -> Block {
                    let start = t.addingTimeInterval(hour * 3600)
                    return Block(id: id(n), subjectId: id(subject), chapterId: id(chapter), startAt: start, endAt: start.addingTimeInterval(minutes * 60), pushCount: pushes, createdAt: day)
                }
                b.blocks = [study(1, 100, 123, 17, 45, 2), study(2, 101, 131, 18, 45, 0), study(3, 103, 150, 19, 10, 0)]
                return
            }
            func block(_ n: UInt8, _ s: UInt8, _ c: UInt8, _ start: Date, pushes: Int = 0, status: Block.Status = .planned) -> Block {
                Block(id: id(n), subjectId: id(100 + s), chapterId: id(120 + s * 10 + c), startAt: start, endAt: start.addingTimeInterval(2700), status: status, pushCount: pushes,
                      pushedAt: pushes > 0 ? now.addingTimeInterval(-3600) : nil, createdAt: day)
            }
            b.exams = [Exam(id: id(90), subjectId: id(100), title: "Physics midterm", heldAt: day.addingTimeInterval(6 * 86_400 + 9 * 3600), chapterIds: [id(123), id(124), id(125)]),
                       Exam(id: id(91), subjectId: id(102), title: "History unit test", heldAt: day.addingTimeInterval(12 * 86_400 + 11 * 3600), chapterIds: [id(140), id(141)])]
            b.blocks = [
                block(1, 0, 3, now.addingTimeInterval(-600), pushes: 2), block(2, 1, 1, now.addingTimeInterval(-9000)), block(3, 3, 0, now.addingTimeInterval(5400), pushes: 1),
                block(4, 2, 0, now.addingTimeInterval(12_600)), block(5, 0, 4, now.addingTimeInterval(86_400), pushes: 0), block(6, 4, 0, now.addingTimeInterval(90_000)),
                block(7, 0, 5, now.addingTimeInterval(2 * 86_400)), block(8, 2, 1, now.addingTimeInterval(4 * 86_400), pushes: 3),
            ]
            if env["FATHOM_TODAY"] != nil {
                // Two at noon-ish whatever the hour is: one with two chapters, and one nobody has named any for.
                var two = block(9, 0, 0, day.addingTimeInterval(11 * 3600)), none = block(10, 4, 0, day.addingTimeInterval(12 * 3600))
                two.title = "Physics revision"; two.chapters = [id(120), id(122)]
                none.title = "Read a bit"; none.chapters = []
                // Yesterday's, which wasn't done.
                b.blocks = [two, none, block(5, 0, 4, now.addingTimeInterval(86_400)), block(11, 1, 2, day.addingTimeInterval(-7 * 3600))]
                b.chapters[0] = b.chapters[0].unrated().goneOver(.medium, at: now.addingTimeInterval(-4 * 86_400))
            }
            if env["FATHOM_ORDER"] != nil {
                // Three short ones coming up, a quarter of an hour apart. The first has a meeting straight after it.
                func short(_ n: UInt8, _ s: UInt8, _ c: UInt8, _ minutes: Double) -> Block {
                    var b = block(n, s, c, Date(timeIntervalSinceReferenceDate: ((now.timeIntervalSinceReferenceDate + minutes * 60) / 300).rounded(.up) * 300))
                    b.endAt = b.startAt.addingTimeInterval(600)
                    return b
                }
                b.blocks = [short(1, 0, 3, 10), short(2, 2, 0, 35), short(3, 3, 0, 50)]
                b.events = [CalendarEvent(id: id(61), title: "Call Gran", startAt: b.blocks[0].endAt, endAt: b.blocks[1].startAt)]
            }
            if env["FATHOM_TESTS"] != nil {
                // One test handed in this morning, and more on today than anyone needs.
                b.exams.append(Exam(id: id(92), subjectId: id(101), title: "Biology test", heldAt: now.addingTimeInterval(-4 * 3600), chapterIds: [id(130), id(131)]))
                b.blocks = [block(1, 0, 3, now, pushes: 1), block(2, 2, 0, now.addingTimeInterval(60)), block(3, 3, 0, now.addingTimeInterval(120)), block(4, 4, 0, now.addingTimeInterval(180))]
            }
            if env["FATHOM_AGAIN"] != nil {
                // Finished four days ago, so it's time to go over it again.
                b.chapters[0] = b.chapters[0].goneOver(.medium, at: now.addingTimeInterval(-4 * 86_400))
                b.chapters[0].gapDays = 4
            }
            if env["FATHOM_RATED"] != nil {
                b.chapters[0] = b.chapters[0].goneOver(.medium, at: now.addingTimeInterval(-5 * 86_400))
                b.chapters[1] = b.chapters[1].unrated().goneOver(.hard, at: now)
                b.chapters[6] = b.chapters[6].unrated().goneOver(.easy, at: now)
            }
            if env["FATHOM_CROWD"] != nil {
                // Five put off in one sea, and three won over.
                b.blocks = (0..<5).map { i in block(UInt8(1 + i), 0, UInt8(i), now.addingTimeInterval(Double(i + 1) * 3600), pushes: 3) }
            }
            if env["FATHOM_EVE"] != nil {
                // A test at nine tomorrow, or today for the morning, with two hard chapters on it.
                b.exams[0].heldAt = cal.date(bySettingHour: 9, minute: 0, second: 0, of: evening.addingTimeInterval(env["FATHOM_EVE"] == "morning" ? 0 : 86_400)) ?? evening
                b.exams[0].chapterIds = [id(120), id(121), id(122)]
                b.chapters[0] = b.chapters[0].unrated().goneOver(.hard, at: now.addingTimeInterval(-3 * 86_400))
                b.chapters[1] = b.chapters[1].unrated().goneOver(.hard, at: now.addingTimeInterval(-6 * 86_400))
            }
            b.events = [CalendarEvent(id: id(80), title: "Tuition", startAt: now.addingTimeInterval(8400), endAt: now.addingTimeInterval(11_400))]
            b.sessions = (0..<14).map { i in
                let start = now.addingTimeInterval(Double(i - 14) * 43_000 - 20_000)
                let mins = [45, 45, 25, 45, 12, 45, 45, 38, 45, 45, 20, 45, 45, 45][i]
                return Session(id: id(UInt8(20 + i)), subjectId: id(UInt8(100 + i % 4)), title: titles[i % 4][0], startedAt: start, endedAt: start.addingTimeInterval(Double(mins * 60)),
                               focusedSeconds: mins * 60, bonusM: i % 5 == 0 ? 60 : 0, strayPushes: i == 7 || (env["FATHOM_CROWD"] != nil && i > 11) ? 2 : 0, outcome: .done)
            }
            // Nine hours so far: four chests, two of them used.
            b.prizes = Rewards.won(by: b.sessions[13], sessions: b.sessions, prizes: [], rewards: []).map { p in
                var p = p
                p.wonAt = now.addingTimeInterval(Double(p.mark - 5) * 90_000)
                p.usedAt = p.mark < 3 ? now.addingTimeInterval(-80_000) : nil
                return p
            }
            if env["FATHOM_RICH"] != nil {
                // Deep enough for everything here, with some sand dollars left. Bonus metres, so no chests come of it.
                for i in b.sessions.indices { b.sessions[i].bonusM += 400 }
                let bought = ["beanie", "cape", "sunny", "duck", "aurora", "beanbag", "disco"].compactMap { Ware.named($0) }
                b.purchases = bought.enumerated().map { i, w in Purchase(id: id(UInt8(41 + i)), key: w.key, price: w.price, at: now.addingTimeInterval(Double(i) * 60 - 9_000)) }
                b.settingsRows[0].look = Look(bought.map(\.key)).saved
            }
            if let n = Int(env["FATHOM_AIR"] ?? "") { b.air = [Breath(id: id(33), minutes: n, at: now)] }
            // A break that was over so many minutes ago, or saved then.
            if let m = Double(env["FATHOM_LATE"] ?? ""), let data = try? JSONEncoder().encode(Lull(id: id(34), since: now.addingTimeInterval(-m * 60), saved: env["FATHOM_SAVED"] == nil ? nil : true)) {
                b.events = []
                UserDefaults.standard.set(data, forKey: "lull")
            }
            // One more minute and the next one's yours.
            if env["FATHOM_PRIZE"] != nil {
                let start = now.addingTimeInterval(-9000)
                b.sessions.append(Session(id: id(40), subjectId: id(101), title: titles[1][0], startedAt: start, endedAt: start.addingTimeInterval(3240), focusedSeconds: 3240, outcome: .done))
            }
        }
        store.refresh()
    }
}
#endif
