import Foundation

/// One dry line about each day. The most interesting thing that happened wins, and an empty day is only ever an empty day.
/// It's worked out from what's already in the book, and the same day always reads the same.
enum CaptainsLog {
    struct Entry: Identifiable, Equatable, Sendable {
        /// The day, or the last of a run of them.
        var day: Date
        var line: String
        /// Nothing happened. How many days like that in a row this stands for.
        var empty = 0
        var id: Date { day }
    }

    /// What happened on one day.
    struct Facts: Equatable, Sendable {
        var dives = 0
        var seconds = 0
        var first = false
        var tamed: [String] = []
        var met: [String] = []
        var zone: String?
        var tests: [String] = []
        var party = false
        var found: [String] = []
        var chests = 0
        var over: [String] = []
        var papers = 0
        /// Every dive was on this.
        var subject: String?
        var longest = 0
        /// The hour the first dive began, and the last.
        var early = 12, late = 12

        var nothing: Bool { self == Facts() }
    }

    static let longest = 90
    /// Empty days in a row that fold into one line.
    static let folds = 3
    /// Today stays blank until something happens, or until this hour.
    static let evening = 20

    // MARK: Which days

    /// The newest first. It starts on the first day anything happened.
    static func entries(_ book: Book, _ sea: Sea, now: Date, calendar cal: Calendar) -> [Entry] {
        let facts = facts(book, sea, now: now, calendar: cal), today = cal.startOfDay(for: now)
        guard let first = facts.keys.min(), first <= today else { return [] }
        var out: [Entry] = [], run: [Date] = [], day = first
        func flush() {
            if run.count >= folds, let last = run.last { out.append(Entry(day: last, line: quiet(from: run[0], to: last, days: run.count, cal), empty: run.count)) }
            else { out += run.map { Entry(day: $0, line: line(Facts(), on: $0, cal), empty: 1) } }
            run = []
        }
        while day <= today {
            if let f = facts[day] { flush(); out.append(Entry(day: day, line: line(f, on: day, cal))) }
            else if day < today || cal.component(.hour, from: now) >= evening { run.append(day) }
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = cal.startOfDay(for: next)
        }
        flush()
        return out.reversed()
    }

    static func facts(_ book: Book, _ sea: Sea, now: Date, calendar cal: Calendar) -> [Date: Facts] {
        var all: [Date: Facts] = [:]
        func on(_ d: Date?, _ change: (inout Facts) -> Void) {
            guard let d, d <= now else { return }
            change(&all[cal.startOfDay(for: d), default: Facts()])
        }
        let names = Dictionary(book.subjects.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        let chapters = Dictionary(book.chapters.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        /// Only counts once it had been rated before that day, or it was the first time round.
        func went(over id: UUID?, _ at: Date) {
            guard let id, let c = chapters[id], c.deletedAt == nil, let begun = c.doneAt, cal.startOfDay(for: begun) < cal.startOfDay(for: at) else { return }
            on(at) { if !$0.over.contains(c.name) { $0.over.append(c.name) } }
        }
        for (i, e) in sea.log.enumerated() {
            let s = e.session, hour = cal.component(.hour, from: s.startedAt), subject = s.subjectId.flatMap { names[$0] }
            on(s.startedAt) { f in
                f.subject = f.seconds == 0 || f.subject == subject ? subject : nil
                if f.seconds == 0 { f.early = hour }
                f.late = hour
                if !s.wentOn { f.dives += 1 }
                f.seconds += s.focusedSeconds
                f.longest = max(f.longest, s.wholeSeconds)
                f.first = f.first || i == 0
                if let t = e.tamed { f.tamed.append(Strays.name(for: t)) }
                if e.firstSighting, let m = e.sighting { f.met.append(m.name) }
                if Zone.at(e.to) != Zone.at(e.from) { f.zone = Zone.at(e.to).name }
                if s.testId != nil { f.papers += 1 }
            }
            if s.outcome == .done { went(over: s.chapterId, s.startedAt) }
        }
        for b in book.blocks where b.deletedAt == nil && b.status == .done { for c in b.chapters { if let at = b.doneAt { went(over: c, at) } } }
        for c in book.chapters { if let at = c.revisedAt { went(over: c.id, at) } }
        for t in book.exams where t.deletedAt == nil && t.isFinished(at: now) { on(t.ended) { $0.tests.append(t.title) } }
        for p in book.prizes where p.deletedAt == nil { on(p.wonAt) { $0.chests += 1 } }
        for f in book.finds where f.deletedAt == nil {
            on(f.at) { if f.kind == .party { $0.party = true } else if let t = Thing.named(f.key) { $0.found.append(small(t.name)) } }
        }
        return all
    }

    // MARK: Words

    static let weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    static func weekday(_ d: Date, _ cal: Calendar) -> String { weekdays[(cal.component(.weekday, from: d) - 1) % 7] }

    static func number(_ n: Int) -> String {
        let small = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
        return small.indices.contains(n) ? small[n] : "\(n)"
    }

    static func count(_ n: Int, _ one: String) -> String { "\(number(n)) \(one)\(n == 1 ? "" : "s")" }
    private static func big(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }
    private static func small(_ s: String) -> String { s.prefix(1).lowercased() + s.dropFirst() }
    /// "Later", "Later and Monday", "Later, Monday and Soonish"
    private static func list(_ a: [String]) -> String { a.count < 2 ? a.first ?? "" : a.dropLast().joined(separator: ", ") + " and " + a[a.count - 1] }

    static func line(_ f: Facts, on day: Date, _ cal: Calendar) -> String {
        let name = weekday(day, cal)
        guard !f.nothing else { return "\(name). \(pick(empty, day, cal))" }
        let dives = f.dives == 0 || f.first && f.dives == 1 ? nil : big(count(f.dives, "dive"))
        let (said, plain) = best(f, day, cal)
        // The dives first if they fit, then without them, then without anybody's name.
        let tries = [[name, dives, said], [name, said], [name, dives, plain], [name, plain]].map { $0.compactMap { $0 }.joined(separator: ". ") }
        return tries.first { $0.count <= longest } ?? tries[3]
    }

    /// The best thing to say about a day, and the same with no names in it, in case they're long.
    private static func best(_ f: Facts, _ day: Date, _ cal: Calendar) -> (String, String) {
        func one(_ named: [String], _ plain: String) -> (String, String) { (pick(named, day, cal), plain) }
        if f.first { let l = pick(first, day, cal); return (l, l) }
        if f.party { return one(["The last test is over. Fireworks, and nobody complained.", "No more tests. Surfaced, and stayed up there a while.", "Last test done. The whole sea came up to see."], "The last test is over.") }
        if !f.tamed.isEmpty {
            let who = list(f.tamed), many = f.tamed.count > 1
            return one(many ? ["\(who) let go at last.", "\(who) gave up and came along.", "\(who) changed sides.", "\(who) have stopped arguing."]
                : ["\(who) let go at last.", "\(who) gave up and came along.", "\(who) has stopped arguing.", "\(who) is one of the crew now.", "\(who) ran out of excuses.", "\(who) turned out to be quite nice.", "Finally had it out with \(who). Friends now.", "\(who) let go of the line and stayed for tea."],
                many ? "A few old excuses let go at last." : "An old excuse let go at last.")
        }
        if !f.tests.isEmpty {
            let what = list(f.tests)
            return one(["\(what), done and behind you.", "Sat the \(what). The sea carried on.", "\(what). It's a wreck now, in a good way.", "\(what) is over. Kettle on.", "\(what), handed in and gone."], f.tests.count > 1 ? "Test day, more than once. Behind you now." : "Test day. Behind you now.")
        }
        if let z = f.zone {
            let to = z.hasPrefix("The ") ? small(z) : z
            if z == Zone.all.last?.name { return one(["Went off the bottom of the map. It's quiet here.", "The map ran out. Kept going."], "The map ran out.") }
            return one(["Down into \(to) for the first time.", "Reached \(to). It's darker, and nicer.", "First day in \(to). Nobody took our coats.", "Crossed into \(to). No customs.", "\(z), at last. Kept the lamp on."], "Down into \(to).")
        }
        if !f.met.isEmpty {
            let who = f.met.first { !$0.hasPrefix("Unnamed") }
            guard let who else { return one(["Met something that isn't in any book.", "Someone came by who doesn't have a name yet."], "Met someone new.") }
            if f.met.count > 1 { return one(["New faces: \(list(f.met)).", "\(list(f.met)) dropped by.", "Met \(count(f.met.count, "stranger")). Now they're neighbours."], "Met \(count(f.met.count, "stranger")).") }
            return one(["New face: \(who).", "\(who) at the window. Waved. It didn't.", "First \(who). It seemed busy.", "\(who) came by for a look.", "\(who) swam past twice, to be sure.", "Met: \(who). Exchanged nods.", "\(who) spotted. The feeling was mutual."], "Someone new came by.")
        }
        if !f.found.isEmpty {
            let what = list(f.found)
            return one(["Found \(what). Finders keepers.", "Turned up: \(what).", "Found \(what) and told no one.", "Brought home \(what)."], "Found something. Kept it.")
        }
        if f.papers > 0 { return one(["\(big(count(f.papers, "past paper"))), and the desk survived.", "\(big(count(f.papers, "past paper"))). The real one has less seaweed.", "\(big(count(f.papers, "past paper"))), sat with a straight back."], big(count(f.papers, "past paper")) + ".") }
        if f.chests > 0 {
            let l = f.chests == 1 ? pick(["A chest came up. It wasn't empty.", "A chest on the line. Heavier than it looked.", "One chest, opened with ceremony.", "A chest turned up, as they do.", "Something with hinges came up."], day, cal)
                : "\(big(count(f.chests, "chest"))) came up. Running out of floor."
            return (l, l)
        }
        if f.dives > 0, f.seconds >= 3 * 3600 {
            let h = count(f.seconds / 3600, "hour")
            return one(["\(big(h)) under. Came up blinking.", "\(big(h)) down there. The tea went cold twice.", "\(big(h)) in the quiet. Good water.", "\(big(h)). Even the fish were impressed."], "A long one.")
        }
        if f.over.count > 1 {
            return one(["Went back over \(list(f.over)).", "\(big(count(f.over.count, "chapter"))) gone over. The reef looks well.", "\(big(count(f.over.count, "old friend"))) revisited: \(list(f.over)).", "\(big(count(f.over.count, "coral"))) lit up again."], "\(big(count(f.over.count, "chapter"))) gone over.")
        }
        if let c = f.over.first {
            return one(["Went back over \(c). Still there.", "\(c), once more, with feeling.", "\(c) again. It's getting shorter.", "Had another look at \(c). It looked back.", "\(c) is glowing again.", "Dusted off \(c)."], "Went back over an old chapter.")
        }
        if f.dives > 0, f.late >= 22 || f.late < 4 { let l = pick(["The moon was up as well.", "Late one. The plankton kept the lights on.", "Last one down, lamp out after.", "Dived in the dark. It was dark anyway."], day, cal); return (l, l) }
        if f.dives > 0, (4..<7).contains(f.early) { let l = pick(["Down before the gulls were up.", "Early one. The sea was still in its pyjamas.", "Had the whole ocean before breakfast."], day, cal); return (l, l) }
        if f.dives == 1, f.longest >= 90 * 60 { let l = pick(["A long one. Forgot which way was up.", "One, but it went on for ages.", "Went down and rather liked it there."], day, cal); return (l, l) }
        if let s = f.subject {
            let l = pick(["\(s), and nothing but.", "\(s) all the way down.", "Mostly \(s), some bubbles.", "\(s). It put up a fair fight.", "\(s), by lamplight.", "\(s) and a biscuit."] + plain, day, cal)
            return (l, pick(plain, day, cal))
        }
        let l = pick(plain, day, cal)
        return (l, l)
    }

    private static let first = ["The very first dive. The water was fine.", "First time under. It had to start somewhere.", "First dive. The sub floats, which is a relief."]

    private static let plain = [
        "Calm water, good light.", "Nothing to report, and that's the report.", "The kettle held up.", "Steady as she goes.", "A whale said something. Didn't catch it.",
        "Quiet water, busy pencil.", "No leaks.", "Came up smiling, more or less.", "The sea kept its hands to itself.", "Some bubbles. All ours.", "Smooth going, one odd noise.",
        "Tidy work. The lamp barely flickered.", "Good depth, better biscuits.",
    ]

    private static let empty = [
        "No dives. The sea was still there.", "Stayed ashore. The fish coped.", "No dives. The sub had a nap.", "A dry day. The tide came in anyway.", "Nothing to log. The kettle rested.",
        "Shore leave.", "No dives. The barnacles send their regards.", "Land, mostly.", "The sub bobbed about and enjoyed itself.", "No dives. Somewhere, a jellyfish did the same.",
        "Let the water settle.", "Dry socks all day.", "The sea got on with things.",
    ]

    /// A run of empty days, as one line.
    private static func quiet(from: Date, to: Date, days: Int, _ cal: Calendar) -> String {
        let long = days < 14 ? big(count(days, "day")) : big(count(days / 7, "week"))
        let when = days <= 7 ? "\(weekday(from, cal)) to \(weekday(to, cal))" : long
        return when + ". " + pick((days <= 7 ? ["\(long) ashore, nothing sank."] : []) + ["Shore leave. The sea kept your place.", "Calm all round. The lamp stayed warm.", "The tide went in and out without us.", "Somewhere dry, presumably nice.", "The fish had the place to themselves."], to, cal)
    }

    /// Goes through all of them in a shuffled order before any comes round again, so two days running never read the same.
    static func pick(_ lines: [String], _ day: Date, _ cal: Calendar) -> String {
        let n = lines.count
        guard n > 1 else { return lines.first ?? "" }
        let start = cal.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let days = cal.dateComponents([.day], from: start, to: cal.startOfDay(for: day)).day ?? 0
        let at = (days % n + n) % n, round = (days - at) / n
        func order(_ round: Int) -> [Int] {
            var s = Seed(UInt64(bitPattern: Int64(round)) &* 31 &+ UInt64(n)), a = Array(0..<n)
            for i in stride(from: n - 1, to: 0, by: -1) { a.swapAt(i, Int(s.next() % UInt64(i + 1))) }
            return a
        }
        var now = order(round)
        // With two or three lines the last of one round can be the first of the next.
        if n > 2, order(round - 1)[n - 1] == now[0] { now.swapAt(0, 1) }
        return n == 2 ? lines[at] : lines[now[at]]
    }
}
