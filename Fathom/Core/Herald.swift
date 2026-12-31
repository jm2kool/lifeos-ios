import Foundation

/// Tells Claude about ticks and drags by itself. What changes within a few seconds goes in one request, Claude is woken once for it, and a request Claude
/// hasn't been woken for is remembered until that works, however long the phone is offline.
@MainActor
final class Herald {
    /// How it reaches the rest of the app.
    struct Ways {
        var find: (UUID) -> Ask?
        var save: (Ask) -> Void
        /// Whether the request is really there to be found.
        var deliver: (UUID) async -> Bool
        /// Whether Claude is to be woken at all, or finds it next time it looks in.
        var wakes: () -> Bool
        /// Leaving for Shortcuts is fine just now.
        var free: () -> Bool
        var wake: () async -> Bool
        /// The requests Claude hasn't been woken for, to survive the app being closed.
        var keep: ([UUID]) -> Void
        /// It couldn't be sent just now.
        var stuck: () -> Void
    }

    /// What was said, so that Undo can take it back.
    struct Told: Equatable, Sendable {
        var ask: UUID
        var lines: [String]
    }

    private struct Open {
        var ask: UUID
        var lines: [String] = []
        var items: [UUID] = []
    }

    private let ways: Ways
    private let pause: Duration
    /// The request that can still get another line.
    private var open: Open?
    private(set) var owed: [UUID] { didSet { if owed != oldValue { ways.keep(owed) } } }
    private var soon: Task<Void, Never>?
    private var going = false
    private var again = false

    init(owed: [UUID], pause: Duration = .seconds(3), ways: Ways) {
        self.owed = owed
        self.pause = pause
        self.ways = ways
    }

    private func isOpen(_ id: UUID) -> Bool { ways.find(id).map { $0.deletedAt == nil && $0.status == .open } ?? false }

    @discardableResult
    func say(_ lines: [String], about items: [UUID]) -> Told? {
        guard !lines.isEmpty else { return nil }
        var o = open.flatMap { isOpen($0.ask) ? $0 : nil } ?? Open(ask: UUID())
        o.lines += lines
        for i in items where !o.items.contains(i) { o.items.append(i) }
        write(o)
        if !owed.contains(o.ask) { owed.append(o.ask) }
        goSoon()
        return Told(ask: o.ask, lines: lines)
    }

    /// Undone. If Claude hasn't been woken yet it's as if nothing was said, and otherwise it hears that too.
    func takeBack(_ t: Told, saying lines: [String], about items: [UUID]) {
        guard var o = open, o.ask == t.ask, isOpen(o.ask) else { say(lines, about: items); return }
        for l in t.lines { if let i = o.lines.lastIndex(of: l) { o.lines.remove(at: i) } }
        guard o.lines.isEmpty else { return write(o) }
        if var a = ways.find(o.ask) {
            a.deletedAt = Date()
            ways.save(a)
        }
        open = nil
        owed.removeAll { $0 == o.ask }
    }

    /// Something just got through, so whatever is still owed can go too.
    func online() async {
        guard soon == nil, !going, !owed.isEmpty else { return }
        await go()
    }

    private func write(_ o: Open) {
        var a = ways.find(o.ask) ?? Ask(id: o.ask)
        a.message = Tell.request(o.lines)
        a.itemIds = o.items
        open = o
        ways.save(a)
    }

    private func goSoon() {
        soon?.cancel()
        soon = Task { [weak self, pause] in
            try? await Task.sleep(for: pause)
            guard !Task.isCancelled, let self else { return }
            self.soon = nil
            await self.go()
        }
    }

    private func go() async {
        guard !going else { again = true; return }
        going = true
        repeat {
            again = false
            await send()
        } while again
        going = false
    }

    private func send() async {
        // Taken back, or answered already.
        owed = owed.filter(isOpen)
        let now = owed, sealed = open
        guard !now.isEmpty else { return }
        // What changes from here on goes in the next one.
        open = nil
        for id in now {
            guard await ways.deliver(id) else {
                if open == nil { open = sealed }
                return ways.stuck()
            }
        }
        if ways.wakes() {
            let woken = ways.free() ? await ways.wake() : false
            guard woken else {
                if open == nil { open = sealed }
                return
            }
        }
        owed.removeAll(where: now.contains)
    }
}
