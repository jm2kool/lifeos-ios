import Foundation

/// The part of a dive that belongs to one chapter. Finishing one mid-dive and going on to the next starts another leg: the clock, the
/// break and everything else carry on, and each chapter gets a session of its own with the time that really went into it.
struct Leg: Codable, Equatable, Sendable {
    /// How many chapters were finished on this dive before it.
    var number: Int
    var at: Date
    /// Focused seconds, wandering off, and seconds away, from the legs before.
    var seconds: Int
    var drifts = 0
    var driftSeconds = 0

    /// Less than this on one chapter is a slip of the finger, and isn't worth a session.
    static let shortest = 30
}

extension Dive {
    /// Seconds that went into the chapters before this one.
    var before: Int { leg?.seconds ?? 0 }
    /// Seconds spent on this one so far.
    func here(at now: Date) -> Int { max(0, Int(focused(at: now).rounded()) - before) }

    /// The session of the nth chapter finished on the way. The dive's own id is for the last one.
    func id(ofLeg n: Int) -> UUID { id.beside(UInt8(0x40 | (n & 0x3f))) }
    var earlier: [UUID] { leg.map { l in (0..<l.number).map(id(ofLeg:)) } ?? [] }

    /// What to put away for the chapter that has just been finished, while the dive goes on. Nothing if it was hardly begun: then
    /// its seconds go to the next one.
    func finishedLeg(at now: Date, block: Block?) -> Session? {
        guard isUnderway, testId == nil, here(at: now) >= Leg.shortest else { return nil }
        return session(outcome: .done, block: block, seconds: Int(focused(at: now).rounded()), ended: now, goesOn: true)
    }

    /// On to the next one. `counted` is whether the one before got a session.
    mutating func moveOn(at now: Date, counted: Bool) {
        guard isUnderway else { return }
        if counted { leg = Leg(number: (leg?.number ?? 0) + 1, at: now, seconds: before + here(at: now), drifts: driftCount, driftSeconds: driftSeconds) }
        // The same as going straight on after landing: nothing extra for starting it on time, or for finally starting.
        carriesOn = true
        strayPushes = 0
    }

    /// Not finished after all: what it's for and where that began are as they were. The clock isn't touched.
    mutating func goBack(to was: Dive) {
        guard isUnderway, was.id == id else { return }
        (blockId, subjectId, chapterId, title) = (was.blockId, was.subjectId, was.chapterId, was.title)
        (part, strayPushes, owed, carriesOn) = (was.part, was.strayPushes, was.owed, was.carriesOn)
        (fromDepth, leg) = (was.fromDepth, was.leg)
    }

    /// Landed with hardly anything done on the last chapter: the dive ends with the one before it, which is finished already.
    var endsBefore: UUID? { phase == .arrived && leg != nil && here(at: endedAt ?? startedAt) < Leg.shortest ? earlier.last : nil }
    mutating func end(with s: Session) {
        (blockId, subjectId, chapterId, title, part) = (s.blockId, s.subjectId, s.chapterId, s.title, nil)
        answered(.done)
    }
    /// That one, with what a dive only gets when it lands.
    func last(_ s: Session) -> Session {
        guard s.wentOn else { return s }
        let whole = Int(focused(at: endedAt ?? startedAt).rounded())
        var s = s
        s.diveSeconds = whole
        s.gear?.air = kit?.minutes(seconds: whole) ?? 0
        if cameBack(whole) { s.bonusM += Air.backMetres }
        return s
    }
}

extension Pick {
    /// What comes after this one: the next line down, or the first that's left. `list` is what's still to do, this one included.
    func next(in list: [Todo.Item]) -> Pick? {
        /// Going for a whole block does everything in it.
        func isThis(_ i: Todo.Item) -> Bool {
            if let chapter { return i.chapter == chapter }
            return block != nil && i.block.id == block
        }
        let left = list.filter { !$0.done }
        let after = left.lastIndex(where: isThis).map { left[($0 + 1)...].first { !isThis($0) } } ?? nil
        return (after ?? left.first { !isThis($0) }).map { Pick($0) }
    }
}
