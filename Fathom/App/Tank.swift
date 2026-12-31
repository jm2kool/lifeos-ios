import Foundation

/// Breaks saved for later, and taken when there's time for one. And what leaks out when a break goes on and on.
extension Store {
    /// Minutes of saved break. Below zero is owed.
    var air: Int { Air.balance(book.air) }
    var streak: Int { Air.streak(book.air) }
    var excusesLeft: Int { Air.excusesLeft(book.air, now: Date(), calendar: .current) }
    var today: Lull.Day { Lull.Day(schedule: schedule, blocks: book.blocks, events: book.events, exams: book.exams) }

    /// Puts a dive's break in the tank, or says how much a break took out. The same id again corrects it.
    func air(_ id: UUID, minutes: Int) {
        var b = book.air.first { $0.id == id } ?? Breath(id: id, at: Date())
        b.minutes = minutes
        put(b)
    }

    /// What a break that's saved does, in words. Say it before saving.
    func saving(_ n: Int) -> String {
        let owed = max(0, -air)
        if owed == 0 { return "\(Words.minutes(n)) saved in your air tank." }
        if n < owed { return "\(Words.minutes(n)) paid back. \(Words.minutes(owed - n)) still owed." }
        return n == owed ? "That's all your air paid back." : "\(Words.minutes(owed)) paid back, and \(Words.minutes(n - owed)) saved in your air tank."
    }

    /// Minutes a lull has taken out so far.
    func lost(_ l: Lull) -> Int { book.air.first { $0.id == l.leak && $0.deletedAt == nil }.map { -$0.minutes } ?? 0 }

    /// Keeps the tank in step with how long you've been away. A plan that changes can give some of it back.
    func leak(_ l: Lull, at now: Date) {
        let late = l.late(at: now, today), old = book.air.first { $0.id == l.leak }
        guard old?.kind != .excused, old != nil || late > 0 else { return }
        let room = Air.balance(book.air.filter { $0.id != l.leak }) - Air.floor
        var b = old ?? Breath(id: l.leak, at: l.since.addingTimeInterval(Air.grace), kind: .late)
        b.minutes = -min(late, max(0, room))
        b.deletedAt = late > 0 ? nil : b.deletedAt ?? now
        if b != old { put(b) }
    }

    /// Something came up: what leaked goes back in.
    func excuse(_ l: Lull, for reason: Breath.Reason) {
        put(Breath(id: l.leak, minutes: 0, at: l.since.addingTimeInterval(Air.grace), kind: .excused, reason: reason))
    }
}
