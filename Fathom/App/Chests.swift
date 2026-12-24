import Foundation

/// What the screens need to know about rewards, and what they can change: the list, never the marks.
extension Store {
    var rewards: [Reward] { Rewards.list(book.rewards) }
    var focused: Int { Rewards.focused(book.sessions) }
    /// Won and not used yet, the newest first.
    var waiting: [Prize] { book.prizes.filter { $0.deletedAt == nil && $0.usedAt == nil }.sorted { $0.mark > $1.mark } }

    /// Hands out any chests this dive reached. Asking again gives the same ones.
    func award(for dive: Session) -> [Prize] {
        for p in Rewards.won(by: dive, sessions: book.sessions, prizes: book.prizes, rewards: book.rewards) { put(p) }
        return book.prizes.filter { $0.sessionId == dive.id && $0.deletedAt == nil && $0.usedAt == nil }.sorted { $0.mark < $1.mark }
    }

    func keep(_ r: Reward) {
        var r = r
        r.title = r.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !r.title.isEmpty else { return }
        put(owned(r))
    }

    func drop(_ r: Reward) {
        let mine = owned(r)
        delete(mine)
        toast = Toast(text: "\(r.title) won't turn up any more.") { [weak self] in self?.put(mine) }
    }

    func use(_ p: Prize) {
        var used = p
        used.usedAt = Date()
        put(used)
        toast = Toast(text: "\(p.title). Enjoy it, you earned it.") { [weak self] in self?.put(p) }
    }

    /// A built-in idea becomes a row of yours the first time you change it.
    private func owned(_ r: Reward) -> Reward {
        guard r.idea != nil, !book.rewards.contains(where: { $0.id == r.id }) else { return r }
        var r = r
        r.id = UUID()
        return r
    }
}
