import Foundation

/// One focus session from start to finish, as plain data. It is saved on every change, so a dive survives the app
/// being closed. Only time spent focusing counts: a pause or a wander stops the clock and never costs what's done.
struct Dive: Codable, Equatable, Sendable {
    enum Phase: String, Codable, Sendable { case down, paused, adrift, arrived, resting }

    var id = UUID()
    var blockId: UUID?
    var subjectId: UUID?
    var chapterId: UUID?
    var title: String
    var startedAt: Date
    /// 0 is a free dive: the clock counts up, and it ends when you say so.
    var plannedSeconds: Int
    var strayPushes = 0
    var fromDepth = 0

    private(set) var phase: Phase = .down
    private(set) var banked: TimeInterval = 0
    private(set) var runningSince: Date?
    private(set) var adriftSince: Date?
    private(set) var driftCount = 0
    private(set) var driftSeconds = 0
    private(set) var endedAt: Date?
    private(set) var restEndsAt: Date?
    /// What you said about the block after landing. The break is asked about next.
    private(set) var answer: Session.Outcome?
    /// Minutes of saved air this break is using. Only for a break that isn't the end of a dive.
    private(set) var fromTank: Int?
    /// How long a break you chose after a dive, and when it began.
    private(set) var rested: Int?
    private(set) var restedAt: Date?
    /// The time after a break this dive put an end to, in case it turns out to be a slip of the finger.
    var lull: Lull?
    /// Straight back from a break, on time.
    var onTime: Bool?
    /// Begun owing air, so it sinks slower.
    var heavy: Bool?
    /// Metres its block has to make up for being moved past the limit.
    var owed: Int?
    /// Straight on from the dive before, so nothing extra for starting on time or for finally starting.
    var carriesOn: Bool?
    /// A past paper for this test.
    var testId: UUID?
    /// Only one of the chapters in its block.
    var part: Bool?
    /// What you had on when you went down.
    var kit: Gear.Kit?
    /// Where this chapter began, if others were finished on the way.
    var leg: Leg?

    init(id: UUID = UUID(), block: Block? = nil, title: String, subjectId: UUID? = nil, chapterId: UUID? = nil, startedAt: Date,
         plannedMinutes: Int, strayPushes: Int = 0, fromDepth: Int = 0) {
        self.id = id
        blockId = block?.id
        self.subjectId = subjectId ?? block?.subjectId
        self.chapterId = chapterId ?? block?.chapterId
        self.title = title
        self.startedAt = startedAt
        plannedSeconds = plannedMinutes * 60
        self.strayPushes = strayPushes
        self.fromDepth = fromDepth
        runningSince = startedAt
    }

    /// A break you'd saved, taken now. It has no dive before it.
    static func breather(minutes: Int, at now: Date, until end: Date? = nil) -> Dive {
        var d = Dive(title: "Break", startedAt: now, plannedMinutes: 0)
        d.phase = .resting
        d.runningSince = nil
        d.fromTank = minutes
        d.restedAt = now
        d.restEndsAt = end ?? now.addingTimeInterval(Double(minutes * 60))
        return d
    }

    var free: Bool { plannedSeconds == 0 }
    private var limit: TimeInterval { Double(free ? Rules.freeLimit : plannedSeconds) }
    var isUnderway: Bool { phase == .down || phase == .paused || phase == .adrift }

    func focused(at now: Date) -> TimeInterval {
        min(limit, banked + (runningSince.map { max(0, now.timeIntervalSince($0)) } ?? 0))
    }

    func remaining(at now: Date) -> TimeInterval { limit - focused(at: now) }
    /// What it has earned so far, or how long a break you chose.
    func breakMinutes(at now: Date) -> Int { fromTank ?? rested ?? earned(Int(focused(at: now).rounded())) }
    /// What the tank gets for a break used to the end: what you earned and didn't take, or below zero for what came out of it.
    var kept: Int { fromTank.map { -$0 } ?? rested.map { earned(Int(banked.rounded())) - $0 } ?? 0 }
    /// The break for so many seconds down, with what's in the tank on your back.
    func earned(_ seconds: Int) -> Int { Rules.breakMinutes(seconds: seconds) + (kit?.minutes(seconds: seconds) ?? 0) }
    /// Whether there's a question about the block or chapter before the one about the break.
    var asksIfDone: Bool { phase == .arrived && answer == nil && (blockId != nil || chapterId != nil) }
    /// What's left of the break, to the nearest minute.
    func restLeft(at now: Date) -> Int {
        guard phase == .resting, let end = restEndsAt, end > now else { return 0 }
        guard let from = restedAt else { return Int((end.timeIntervalSince(now) / 60).rounded()) }
        return max(0, breakMinutes(at: now) - Int((max(0, now.timeIntervalSince(from)) / 60).rounded()))
    }
    /// Metres it's slower by, for owing air.
    func drag(_ seconds: Int) -> Int { heavy == true ? Air.drag(seconds: seconds) : 0 }
    /// And for moving its block too often.
    func fine(_ seconds: Int) -> Int { Delay.slower(seconds, owed: owed ?? 0) }
    /// Whether it has been long enough to count as coming back.
    func cameBack(_ seconds: Int) -> Bool { onTime == true && seconds >= Rules.shakesThemOff }

    struct Mark: Equatable, Sendable { var minutes: Int, at: Date }
    /// When you'll have been down for each round number of minutes, if nothing stops the clock. Not one that's about to end anyway.
    func marks(every step: Int, from now: Date) -> [Mark] {
        guard step > 0, phase == .down else { return [] }
        let done = focused(at: now)
        return stride(from: step, to: Int(limit) / 60, by: step)
            .filter { Double($0 * 60) > done && marked($0) }
            .map { Mark(minutes: $0, at: now.addingTimeInterval(Double($0 * 60) - done)) }
    }
    func marked(_ minutes: Int) -> Bool { free || minutes * 60 <= plannedSeconds - Rules.nearlyThere }

    /// When it will be over if nothing stops it.
    func endsAt(from now: Date) -> Date { now.addingTimeInterval(remaining(at: now)) }
    func depth(at now: Date) -> Int {
        // What the chapters before this one sank is in `fromDepth` already.
        let s = max(before, Int(focused(at: now))), here = s - before
        return fromDepth + Rules.metres(seconds: here) + (free ? Rules.fall(seconds: s) - Rules.fall(seconds: before) : 0) + (kit?.metres(seconds: s) ?? 0) - (kit?.metres(seconds: before) ?? 0)
            - drag(s) + drag(before) - fine(here)
    }

    /// Longer, if it has an end and isn't a past paper.
    var canExtend: Bool { isUnderway && !free && testId == nil && plannedSeconds < Rules.freeLimit }
    mutating func extend(by seconds: Int = Rules.extra) {
        guard canExtend else { return }
        plannedSeconds = min(Rules.freeLimit, plannedSeconds + seconds)
    }
    /// No limit after all, as if it had been from the start.
    mutating func letGo() {
        guard canExtend else { return }
        plannedSeconds = 0
    }

    mutating func pause(at now: Date) {
        guard phase == .down else { return }
        bank(now)
        phase = .paused
    }

    mutating func resume(at now: Date) {
        guard phase == .paused else { return }
        runningSince = now
        phase = .down
    }

    /// You left for another app at `since`: the clock stops there, not when we noticed.
    mutating func wander(since: Date) {
        guard phase == .down, focused(at: since) < limit else { return }
        bank(since)
        phase = .adrift
        adriftSince = since
        driftCount += 1
    }

    /// Back again. Returns how long you were away.
    @discardableResult
    mutating func comeBack(at now: Date) -> TimeInterval {
        guard phase == .adrift, let since = adriftSince else { return 0 }
        let away = max(0, now.timeIntervalSince(since))
        driftSeconds += Int(away)
        adriftSince = nil
        runningSince = now
        phase = .down
        return away
    }

    /// Finishes when the time is up. True once, at the moment it happens.
    mutating func arriveIfDone(at now: Date) -> Bool {
        guard phase == .down, remaining(at: now) <= 0.05, let since = runningSince else { return false }
        endedAt = min(now, since.addingTimeInterval(limit - banked))
        bank(now)
        phase = .arrived
        return true
    }

    /// Coming up early. Whatever you did still counts.
    mutating func surface(at now: Date) {
        guard isUnderway else { return }
        if phase == .adrift, let since = adriftSince { driftSeconds += Int(max(0, now.timeIntervalSince(since))) }
        bank(now)
        adriftSince = nil
        endedAt = now
        phase = .arrived
    }

    mutating func answered(_ outcome: Session.Outcome) {
        guard phase == .arrived else { return }
        answer = outcome
    }

    mutating func rest(from now: Date, minutes: Int? = nil, until end: Date? = nil) {
        guard phase == .arrived else { return }
        let n = minutes ?? breakMinutes(at: now)
        rested = n
        restedAt = now
        phase = .resting
        restEndsAt = end ?? now.addingTimeInterval(Double(n * 60))
    }

    private mutating func bank(_ now: Date) {
        banked = focused(at: now)
        runningSince = nil
    }

    /// What to land with. One that's been put away already, before the app was shut, stays as it is: it may have a score by
    /// now, and working it out again would use the block as it is now, not as it was.
    func landed(saved: Session?, block: Block?) -> Session { saved ?? session(outcome: answer, block: block) }

    func session(outcome: Session.Outcome?, block: Block?) -> Session {
        session(outcome: outcome, block: block, seconds: Int(banked.rounded()), ended: endedAt, goesOn: false)
    }

    /// `whole` is how long the dive has been. This chapter gets what the ones before it didn't. `goesOn` is for one finished on the way.
    func session(outcome: Session.Outcome?, block: Block?, seconds whole: Int, ended: Date?, goesOn: Bool) -> Session {
        let seconds = max(0, whole - before), began = leg?.at ?? startedAt
        // 0 is no limit, so a chapter on a dive with one gets at least a minute.
        let planned = free ? 0 : goesOn ? max(1, seconds / 60) : leg == nil ? plannedSeconds / 60 : max(1, (plannedSeconds - before) / 60)
        var s = Session(id: goesOn ? id(ofLeg: leg?.number ?? 0) : id, blockId: blockId, subjectId: subjectId, chapterId: chapterId, title: title, startedAt: began,
                        endedAt: max(began, ended ?? began), focusedSeconds: seconds, plannedMinutes: planned,
                        driftCount: driftCount - (leg?.drifts ?? 0), driftSeconds: driftSeconds - (leg?.driftSeconds ?? 0), strayPushes: strayPushes, outcome: outcome)
        s.testId = testId
        if goesOn { s.diveSeconds = 0 } else if leg != nil { s.diveSeconds = whole }
        s.bonusM = carriesOn == true ? 0 : Rules.bonus(block: part == true && (block?.pushCount ?? 0) > 0 ? nil : block, startedAt: began, focusedSeconds: seconds)
        if free { s.bonusM += Rules.fall(seconds: whole) - Rules.fall(seconds: before) }
        if var h = kit?.haul(seconds: whole) {
            if before > 0, let had = kit?.haul(seconds: before) { h.m -= had.m; h.dollars = max(0, h.dollars - had.dollars) }
            // The break comes at the end.
            if goesOn { h.air = 0 }
            s.gear = h
            s.bonusM += h.m
        }
        // Coming back on time counts once for the dive, when it lands.
        s.bonusM += (!goesOn && cameBack(whole) ? Air.backMetres : 0) - drag(whole) + drag(before) - fine(seconds)
        if fine(seconds) > 0 { s.fineM = fine(seconds) }
        return s
    }
}
