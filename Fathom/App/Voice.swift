import Foundation

/// How Fathom talks: a dry, kind voice on the radio. It teases the strays, never you.
enum Voice {
    private static func pick(_ lines: [String], _ id: UUID) -> String { lines[Int((Seed(id).value >> 8) % UInt64(lines.count))] }

    static func time(_ b: Block) -> String {
        pick(["It's time. The sub's warm and the kettle's on.", "Hatch is open.", "Going down?", "The lamp's lit. Five minutes is enough to start.", "The water's very still. Good time to go."], b.id)
    }

    static func strayTime(_ b: Block, _ stage: Int, owed: Int) -> String {
        "\(Strays.name(for: b.id)) is hanging on the line. \(worth(b, stage, owed: owed))"
    }

    /// What doing a block you've put off comes to.
    static func worth(_ b: Block, _ stage: Int, owed: Int) -> String {
        if owed > 0 { return "It was moved past the limit, so \(slow(owed))." }
        return "Do this one and you drop an extra \(Rules.lift(pushes: stage) + Rules.plunge(for: b, stage: stage)) m."
    }

    // MARK: Nudges and moves

    static func slow(_ owed: Int) -> String { "its dive sinks at half speed until \(owed) m are made up, about \(Delay.minutes(owed)) min" }

    /// What's left, and what the next move costs. Short enough for a line.
    static func left(_ l: Delay.Left) -> String {
        let have = l.nudges + l.moves == 0 ? "No moves left" : "\(l.nudges) nudge\(l.nudges == 1 ? "" : "s"), \(l.moves) move\(l.moves == 1 ? "" : "s") left"
        return "\(have) · next move \(l.moves > 0 ? "grows its stray" : "−\(l.hit) m")"
    }

    /// The same with room to explain.
    static func explains(_ l: Delay.Left, owed: Int) -> String {
        let small = Int(Delay.small / 60)
        let nudge = l.nudges > 0 ? "Up to \(small) min later is a nudge, and free. Longer is a move" : "The free nudges are used up, so any time later is a move"
        return nudge + (l.moves > 0 ? ", and its stray grows." : " past the limit: \(slow(owed + l.hit)).")
    }

    /// What this move would do, before it's done.
    static func price(_ p: Delay.Price, _ l: Delay.Left) -> String? {
        switch p {
        case .nothing: nil
        case .nudge: "free nudge"
        case .move: l.moves == 1 ? "its last move" : "uses a move"
        case .over(let m): "past the limit, −\(m) m"
        }
    }

    static func late(_ b: Block) -> String {
        let n = Strays.name(for: b.id)
        return pick(["\(n) is eyeing the line. Quick, before it grabs on.", "Something small called \(n) has turned up. Five minutes would shake it.", "\(n) says there's no rush. \(n) always says that."], b.id)
    }

    static func drift(_ d: Dive) -> String {
        pick(["The clock's stopped, nothing's lost. Come back whenever.", "The sub's floating about without you. It's fine. It's humming.", "Lamp's dimmed, clock's stopped. One tap and you're back down."], d.id)
    }

    /// How long you've been down, on the round numbers.
    static func mark(_ d: Dive, _ minutes: Int) -> String {
        d.free ? "\(d.earned(minutes * 60)) min break earned so far." : "\(Words.minutes(d.plannedSeconds / 60 - minutes)) to go."
    }

    static func open(minutesToday: Int, hour: Int) -> String {
        if minutesToday >= 90 { return "A proper day's diving. More is a bonus." }
        if hour >= 22 { return "Late, dark, quiet. The sea doesn't mind." }
        if hour < 9 { return "Nobody else is up. The whole sea's yours." }
        return "Nothing planned. Open water."
    }

    static func stray(_ s: Stray) -> String {
        let how = s.block.pushCount > 0 ? Words.pushes(s.block.pushCount) : "slipped by"
        return "\(how.prefix(1).uppercased())\(how.dropFirst()). \(s.holding ? "Pulling you up \(s.lift) m." : "Along for the ride.")"
    }

    static func name(_ e: Effort) -> String { switch e { case .easy: "Easy"; case .medium: "Medium"; case .hard: "Hard"; case .unknown: "Don't know" } }
    /// What fits on a key.
    static func letter(_ e: Effort) -> String { e == .unknown ? "?" : String(name(e).prefix(1)) }

    static func none(_ e: Effort, in subject: String?) -> String {
        let place = subject.map { " in \($0)" } ?? ""
        return e == .unknown ? "Nothing you don't know\(place)." : "Nothing \(name(e).lowercased())\(place) yet."
    }

    static func beenAWhile(_ c: Chapter, at now: Date) -> String {
        c.isUnknown ? "You don't know \(c.name) yet" : c.daysSince(at: now, .current) < 1 ? "\(c.name), once more" : "\(howLongAgo(c, at: now)) since \(c.name)"
    }

    /// The same where the chapter's name is already there to read.
    static func howLongAgo(_ c: Chapter, at now: Date) -> String {
        if c.isUnknown { return "You don't know this yet" }
        let n = c.daysSince(at: now, .current)
        return n < 1 ? "Fresh from today" : "It's been \(n == 1 ? "a day" : "\(n) days")"
    }

    /// Why a rated chapter isn't coming back.
    static func resting(_ c: Chapter, _ exams: [Exam], at now: Date) -> String {
        exams.contains { $0.chapterIds.contains(c.id) && !$0.isOver(at: now) } ? "Not again before the test" : "Its tests are over"
    }

    static func part(_ p: Rhythm.Part) -> String { switch p { case .morning: "Morning"; case .afternoon: "Afternoon"; case .evening: "Evening"; case .night: "Late" } }

    static func rhythm(_ r: Rhythm) -> String {
        if let b = r.best { return "\(part(b.part)) dives go best. \(b.clean) of \(b.dives) without wandering off or coming up early." }
        return r.ready ? "No time of day is clearly better so far." : "A few more dives at different times, and this says when you focus best."
    }

    static func onceMore(_ c: Chapter) -> String { "Want to go over it again? \(howLong(c))" }

    static func howLong(_ c: Chapter) -> String {
        switch c.effort ?? .medium {
        case .easy: "Easy last time, so \(c.minutes) min is plenty."
        case .medium: "\(c.minutes) min should do it."
        case .hard: "It was hard last time, so it gets \(c.minutes) min."
        case .unknown: "It comes before everything else, and gets \(c.minutes) min."
        }
    }

    static func pointing(_ s: Stray) -> String { "\(s.name) is pointing at something." }

    static func arrived(_ l: Captain.Landing) -> String {
        if l.plunge > 0 { return "All that weight, gone." }
        if l.onTheBell { return "Right on the bell." }
        if l.session.focusedSeconds < 600 { return "Short ones count." }
        return pick(["Softly down.", "Nice and quiet down here.", "That's you, further than before.", "Good dive."], l.session.id)
    }
}
