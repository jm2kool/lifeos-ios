import SwiftUI

/// The to-do list from the app's side: ticking one chapter at a time, and asking for new times for what wasn't done.
extension Store {
    private func isLive(_ id: UUID) -> Bool { chapter(id).map { $0.deletedAt == nil } ?? false }
    var todo: [Todo.Item] { Todo.items(blocks(on: now), live: isLive) }
    var leftovers: [Todo.Item] { Todo.leftovers(blocks, now: now, calendar: .current, live: isLive) }

    func name(_ i: Todo.Item) -> String { chapter(i.chapter)?.name ?? title(i.block) }
    /// Ticked, and not one you still don't know: that doesn't count until you do.
    func isDone(_ i: Todo.Item) -> Bool { i.done && chapter(i.chapter)?.isUnknown != true }
    /// Claude has been asked for a new time for it and hasn't answered yet.
    func isAsked(_ i: Todo.Item) -> Bool { waiting.contains { !$0.isTelling && $0.itemIds.contains(i.block.id) } }

    func askToReplan(_ items: [Todo.Item]) -> UUID? {
        guard !items.isEmpty else { return nil }
        let names = items.map { i in name(i) + (subject(i.block.subjectId).map { " (\($0.name))" } ?? "") }
        var ids: [UUID] = []
        for i in items where !ids.contains(i.block.id) { ids.append(i.block.id) }
        let a = Ask(message: Todo.request(names), itemIds: ids)
        put(a)
        return a.id
    }

    /// The same line as it is now, for a button that may have been drawn a while ago.
    func fresh(_ i: Todo.Item) -> Todo.Item? { (todo + leftovers).first { $0.id == i.id } }

    func finish(_ i: Todo.Item, at now: Date) -> (done: Block, rest: Block)? {
        guard let c = i.chapter, let b = block(i.block.id), b.status == .planned else { return nil }
        return Todo.finish(c, in: b, live: isLive, at: now)
    }

    func reopen(_ i: Todo.Item, at now: Date) -> (open: Block, rest: Block)? {
        guard let b = block(i.block.id), b.status == .done else { return nil }
        return Todo.reopen(i, in: b, live: isLive, at: now)
    }
}

extension Ship {
    /// One chapter ticked. The others in its block stay on the list, and what's left of its time is a break.
    /// If you're down there for it, the dive goes on to the next.
    func tick(_ i: Todo.Item) { if !goesOn(with: i) { _ = tickOff(i) } }

    /// The ticking itself, dive or no dive. Says which block it finished.
    func tickOff(_ i: Todo.Item) -> UUID? {
        let now = Date()
        guard let old = store.block(i.block.id), old.status == .planned else { return nil }
        guard let c = store.chapter(i.chapter), let (done, rest) = store.finish(i, at: now) else {
            let free = Todo.free(old.span, at: now)
            complete(old, onward: false)
            if let free { store.toast?.text = said(store.name(i), free) }
            return old.id
        }
        withAnimation(.snappy) {
            store.put(rest)
            store.put(done)
            store.goneOver([c], at: now)
        }
        Feel.arrive()
        let told = tell([Tell.ticked(c.name, done.span, at: now)], about: [done.id, rest.id])
        store.toast = .init(text: Todo.free(done.span, at: now).map { said(c.name, $0) } ?? "\(c.name), done for today.") { [weak self] in
            // Emptied first, so it doesn't look as if the chapter was taken out of the plan.
            var gone = done
            gone.chapters = []
            gone.deletedAt = Date()
            self?.store.put(gone)
            self?.store.put(old)
            self?.store.put(c)
            self?.untell(told, saying: [Tell.unticked(c.name, done.span)], about: [old.id])
        }
        return done.id
    }

    /// Not done after all: that chapter, and no other.
    func untick(_ i: Todo.Item) {
        guard let (open, rest) = store.reopen(i, at: Date()) else { return reopen(i.block) }
        Feel.tick()
        withAnimation(.snappy) {
            store.put(rest)
            store.put(open)
        }
        tell([Tell.unticked(store.name(i), open.span)], about: [open.id, rest.id])
    }

    private func said(_ name: String, _ free: Date) -> String { "\(name), done. The rest is a break, until \(Words.time(free))." }

    /// The simulator checks have nobody signed in.
    var playing: Bool {
        #if DEBUG
        return Demo.on
        #else
        return false
        #endif
    }

    func replan(_ items: [Todo.Item]) {
        guard account.signedIn || playing else { return store.toast = .init(text: "Sign in from Settings first, or this can't reach Claude.") }
        guard let id = store.askToReplan(items) else { return }
        Feel.ping()
        wake(for: id)
    }
}
