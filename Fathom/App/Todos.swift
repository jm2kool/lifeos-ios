import SwiftUI

/// The to-do list from the app's side: ticking one chapter at a time, and asking for new times for what wasn't done.
extension Store {
    private func isLive(_ id: UUID) -> Bool { chapter(id).map { $0.deletedAt == nil } ?? false }
    var todo: [Todo.Item] { Todo.items(blocks(on: now), live: isLive) }
    var leftovers: [Todo.Item] { Todo.leftovers(blocks, now: now, calendar: .current, live: isLive) }

    func name(_ i: Todo.Item) -> String { chapter(i.chapter)?.name ?? title(i.block) }
    /// Claude has been asked for a new time for it and hasn't answered yet.
    func isAsked(_ i: Todo.Item) -> Bool { waiting.contains { $0.itemIds.contains(i.block.id) } }

    func askToReplan(_ items: [Todo.Item]) -> UUID? {
        guard !items.isEmpty else { return nil }
        let names = items.map { i in name(i) + (subject(i.block.subjectId).map { " (\($0.name))" } ?? "") }
        var ids: [UUID] = []
        for i in items where !ids.contains(i.block.id) { ids.append(i.block.id) }
        let a = Ask(message: Todo.request(names), itemIds: ids)
        put(a)
        return a.id
    }

    func finish(_ i: Todo.Item, at now: Date) -> (done: Block, rest: Block)? {
        guard let c = i.chapter, let b = block(i.block.id), b.status == .planned else { return nil }
        return Todo.finish(c, in: b, live: isLive, at: now)
    }
}

extension Ship {
    /// One chapter ticked. The others in its block stay on the list, and what's left of its time is a break.
    func tick(_ i: Todo.Item) {
        let now = Date()
        guard let old = store.block(i.block.id), old.status == .planned else { return }
        guard let c = store.chapter(i.chapter), let (done, rest) = store.finish(i, at: now) else {
            let free = Todo.free(old.span, at: now)
            complete(old)
            if let free { store.toast?.text = said(store.name(i), free) }
            return
        }
        withAnimation(.snappy) {
            store.put(rest)
            store.put(done)
            store.goneOver([c], at: now)
        }
        Feel.arrive()
        store.toast = .init(text: Todo.free(done.span, at: now).map { said(c.name, $0) } ?? "\(c.name), done for today.") { [weak self] in
            // Emptied first, so it doesn't look as if the chapter was taken out of the plan.
            var gone = done
            gone.chapters = []
            gone.deletedAt = Date()
            self?.store.put(gone)
            self?.store.put(old)
            self?.store.put(c)
        }
    }

    private func said(_ name: String, _ free: Date) -> String { "\(name), done. The rest is a break, until \(Words.time(free))." }

    func replan(_ items: [Todo.Item]) {
        guard let id = store.askToReplan(items) else { return }
        Feel.ping()
        wake(for: id)
    }
}
