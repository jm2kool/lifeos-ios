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

    var free: Bool { plannedSeconds == 0 }
    private var limit: TimeInterval { Double(free ? Rules.freeLimit : plannedSeconds) }
    var isUnderway: Bool { phase == .down || phase == .paused || phase == .adrift }

    func focused(at now: Date) -> TimeInterval {
        min(limit, banked + (runningSince.map { max(0, now.timeIntervalSince($0)) } ?? 0))
    }

    func remaining(at now: Date) -> TimeInterval { limit - focused(at: now) }
    /// What it has earned so far.
    func breakMinutes(at now: Date) -> Int { Rules.breakMinutes(seconds: Int(focused(at: now).rounded())) }
    /// When it will be over if nothing stops it.
    func endsAt(from now: Date) -> Date { now.addingTimeInterval(remaining(at: now)) }
    func depth(at now: Date) -> Int { fromDepth + Rules.metres(seconds: Int(focused(at: now))) }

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

    mutating func rest(from now: Date) {
        guard phase == .arrived else { return }
        phase = .resting
        restEndsAt = now.addingTimeInterval(Double(breakMinutes(at: now) * 60))
    }

    private mutating func bank(_ now: Date) {
        banked = focused(at: now)
        runningSince = nil
    }

    func session(outcome: Session.Outcome?, block: Block?) -> Session {
        let seconds = Int(banked.rounded())
        var s = Session(id: id, blockId: blockId, subjectId: subjectId, chapterId: chapterId, title: title, startedAt: startedAt,
                        endedAt: max(startedAt, endedAt ?? startedAt), focusedSeconds: seconds, plannedMinutes: plannedSeconds / 60,
                        driftCount: driftCount, driftSeconds: driftSeconds, strayPushes: strayPushes, outcome: outcome)
        s.bonusM = Rules.bonus(block: block, startedAt: startedAt, focusedSeconds: seconds)
        return s
    }
}
