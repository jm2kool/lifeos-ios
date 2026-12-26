import SwiftUI

/// A sea for every subject: which one you're in, what a dive there is for, and the way to the others.
extension Store {
    func realm(_ subject: UUID?) -> Realm? { subject.flatMap { realms[$0] } }
    /// Every sea there is, in the order of your subjects. Open water is there too once you've dived in it, or if there's nothing else.
    var seas: [UUID?] { subjects.map(\.id) + (sea.reached(in: nil) > 0 || subjects.isEmpty ? [nil] : []) }
    func seaName(_ subject: UUID?) -> String { self.subject(subject)?.name ?? "Open water" }

    /// What's still to do: today's first, then what was missed.
    var waitingList: [Todo.Item] { todo.filter { !$0.done } + leftovers }

    /// What the plan says to do, or what you lined up yourself.
    var planned: Pick? { target.map { Pick($0) } ?? chapter(again).map { Pick(chapter: $0.id, subject: $0.subjectId) } }

    /// The sea you need next: the plan's, whatever comes up first after today, or the last one you were in.
    var nextSea: UUID? {
        if let p = planned { return known(p.subject) }
        if let b = blocks.filter({ $0.status == .planned && $0.startAt > now }).min(by: { $0.startAt < $1.startAt }), let s = known(b.subjectId) { return s }
        if let last = sea.log.last, last.session.subjectId == nil || known(last.session.subjectId) != nil { return last.session.subjectId }
        return subjects.first?.id
    }
    private func known(_ id: UUID?) -> UUID? { subjects.contains { $0.id == id } ? id : nil }

    /// The first thing waiting in this subject, or just the subject.
    func pick(in subject: UUID?) -> Pick { waitingList.first { $0.block.subjectId == subject && subject != nil }.map { Pick($0) } ?? Pick(subject: subject) }

    func title(_ p: Pick) -> String { chapter(p.chapter)?.name ?? block(p.block).map(title) ?? subject(p.subject)?.name ?? "Open water" }

    /// Only one of several chapters in a block, so only that one gets ticked off.
    func isPart(_ p: Pick) -> Bool {
        guard let c = p.chapter, let b = block(p.block) else { return false }
        let all = chapters(in: b)
        return all.count > 1 && all.contains { $0.id == c }
    }

    /// Going over something again takes as long as it needs.
    func minutes(for p: Pick) -> Int? {
        if let b = block(p.block) { return isPart(p) ? nil : revision(b) }
        return chapter(p.chapter).flatMap { $0.doneAt == nil ? nil : $0.minutes }
    }
}

extension Ship {
    /// The sea you're in: the one you went to, or the one you need next.
    var berth: UUID? {
        guard let v = visited, store.seas.contains(v.subject) else { return store.nextSea }
        return v.subject
    }

    /// What Dive is for before you've picked anything.
    var resting: Pick {
        if let p = store.planned, visited == nil || p.subject == berth { return p }
        return store.pick(in: berth)
    }

    var aim: Pick { choice?.pick ?? resting }

    /// In a sea the plan has nothing to say about right now.
    var isVisiting: Bool { store.planned.map { visited != nil && $0.subject != berth } ?? (berth != nil) }

    /// Only the ones that go with this sea hold on to the line.
    var strays: [Stray] { store.sea.strays(in: berth) }

    func sail(by n: Int) {
        let all = store.seas
        guard all.count > 1 else { return }
        guard let i = all.firstIndex(of: berth) else { return sail(to: n > 0 ? all[0] : all[all.count - 1], way: n) }
        sail(to: all[((i + n) % all.count + all.count) % all.count], way: n)
    }

    /// Up to the surface, across, and down into another sea.
    func sail(to subject: UUID?, way: Int? = nil) {
        guard captain.dive == nil, choice == nil, place == .now, !aboard, !sailing, subject != berth else { return }
        let all = store.seas, from = all.firstIndex(of: berth) ?? 0, to = all.firstIndex(of: subject) ?? 0
        Feel.latch()
        world.sail(Double(way ?? (to < from ? -1 : 1)))
        withAnimation(.smooth(duration: 0.35)) { sailing = true; visited = Berth(subject: subject) }
        updateSea()
        let long = world.sailing ? 2.5 : 0.5
        Task {
            try? await Task.sleep(for: .seconds(long))
            withAnimation(.smooth(duration: 0.5)) { sailing = false }
            Feel.tug()
        }
    }

    /// Picked something else while choosing how deep. The length goes with it, unless you've set it yourself.
    func take(_ p: Pick) {
        guard let was = choice else { return }
        let usual = usualLength
        withAnimation(.smooth(duration: 0.45)) { choice = Choice(pick: p, suggested: store.minutes(for: p)) }
        if length == was.suggested ?? usual { begin(at: choice?.suggested ?? usual) }
        updateSea()
    }
}
