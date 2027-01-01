import SwiftUI

/// What a finger does to the plan by itself: dragging, swiping, and Claude hearing about it.
extension Ship {
    /// Says it to Claude, if there's anyone signed in to say it for.
    @discardableResult
    func tell(_ lines: [String], about items: [UUID]) -> Herald.Told? {
        account.signedIn || playing ? herald.say(lines, about: items) : nil
    }

    /// Undo takes back what was said as well.
    func untell(_ told: Herald.Told?, saying lines: [String], about items: [UUID]) {
        if let told { herald.takeBack(told, saying: lines, about: items) }
    }

    /// Dragged to another time.
    func move(_ block: Block, to start: Date) {
        guard abs(start.timeIntervalSince(block.startAt)) >= 60 else { return }
        store.move(block, to: start)
        guard let new = store.block(block.id), new.startAt != block.startAt else { return }
        let name = store.title(new), undo = store.toast?.undo
        let told = tell([Tell.moved(name, from: block.span, to: new.span)], about: [block.id])
        store.toast?.undo = { [weak self] in
            undo?()
            self?.untell(told, saying: [Tell.back(name, from: new.span, to: block.span)], about: [block.id])
        }
    }

    /// Dropped onto another block in Days: it takes that one's place, and the times change to match.
    func swap(_ block: Block, moves: [Reorder.Move]) {
        let now = Date()
        var prices: [(Block, Delay.Price)] = []
        let new = settle(moves, for: block.id, at: now, &prices)
        new.forEach { store.put($0) }
        let pairs = zip(moves.map(\.block), new).sorted { $0.0.id == block.id && $1.0.id != block.id }
        let lines = pairs.map { old, b in old.id == block.id ? Tell.moved(store.title(b), from: old.span, to: b.span) : Tell.shifted(store.title(b), from: old.span, to: b.span) }
        let back = pairs.map { old, b in Tell.back(store.title(b), from: b.span, to: old.span) }
        let ids = new.map(\.id), told = tell(lines, about: ids)
        store.toast = .init(text: said(pairs.map { ($0.0.id == block.id, store.title($0.1), $0.1.startAt) }, prices)) { [weak self] in
            moves.forEach { self?.store.put($0.block) }
            self?.untell(told, saying: back, about: ids)
        }
    }

    /// The blocks at their new times. Only the one that was dragged can count as put off: the rest just make room.
    private func settle(_ moves: [Reorder.Move], for id: UUID, at now: Date, _ prices: inout [(Block, Delay.Price)]) -> [Block] {
        moves.map { m in
            var b = m.block
            if b.id == id { prices.append((b, b.move(to: m.to, finished: store.finished, now: now))) } else { b.shift(to: m.to) }
            return b
        }
    }

    /// A row on today's list was dropped in front of another, or at the end. The times change to match.
    func rearrange(_ row: String, before next: String?) {
        guard row != next else { return }
        store.refresh()
        let was = store.todo, now = Date()
        guard let from = was.firstIndex(where: { $0.id == row }) else { return }
        let item = was[from]
        guard !item.done else { return store.toast = .init(text: "\(store.name(item)) is done already, so it stays where it is.") }
        var rows = was
        rows.remove(at: from)
        rows.insert(item, at: next.flatMap { n in rows.firstIndex { $0.id == n } } ?? rows.count)

        var old: [Block] = [], new: [Block] = [], prices: [(Block, Delay.Price)] = []
        let mine = rows.indices.filter { rows[$0].block.id == item.block.id }
        if mine.count > 1, mine.last! - mine.first! == mine.count - 1, was.filter({ $0.block.id == item.block.id }).map(\.id) != mine.map({ rows[$0].id }) {
            // Still among the others of its own block, so only the order inside it changes.
            var b = item.block
            let order = mine.compactMap { rows[$0].chapter }
            b.chapters = order + b.chapters.filter { !order.contains($0) }
            old = [item.block]
            new = [b]
        } else {
            // A block goes where the row that was dragged is. Its other chapters come along.
            var order: [UUID] = []
            for r in rows where !order.contains(r.block.id) && (r.block.id != item.block.id || r.id == item.id) { order.append(r.block.id) }
            let events = store.events(on: now).filter { !$0.allDay }.map(\.span)
            guard let moves = Reorder.moves(item.block.id, order: order, blocks: store.blocks(on: now), events: events, schedule: store.schedule, now: now) else {
                Feel.tap(0.4)
                return store.toast = .init(text: "There's no room for that order today, so nothing moved.")
            }
            old = moves.map(\.block)
            new = settle(moves, for: item.block.id, at: now, &prices)
        }
        guard !new.isEmpty else { return }
        withAnimation(.snappy) { new.forEach { store.put($0) } }
        if prices.contains(where: { $0.1.counts }) { Feel.plunge(1) } else { Feel.tap() }

        // By chapter, because that's what a line on the list is.
        let after = store.todo
        let changed = was.compactMap { w in after.first { $0.id == w.id && $0.span != w.span }.map { (was: w, now: $0) } }.sorted { $0.was.id == row && $1.was.id != row }
        let ids = new.map(\.id)
        let lines = changed.map { c in c.was.id == row ? Tell.moved(store.name(c.was), from: c.was.span, to: c.now.span) : Tell.shifted(store.name(c.was), from: c.was.span, to: c.now.span) }
        let back = changed.map { Tell.back(store.name($0.was), from: $0.now.span, to: $0.was.span) }
        let told = tell(lines, about: ids)
        store.toast = .init(text: said(changed.map { ($0.was.id == row, store.name($0.was), $0.now.span.start) }, prices)) { [weak self] in
            old.forEach { self?.store.put($0) }
            self?.untell(told, saying: back, about: ids)
        }
    }

    private func said(_ changed: [(Bool, String, Date)], _ prices: [(Block, Delay.Price)]) -> String {
        var out: [String] = []
        if let first = changed.first { out.append("\(first.1) is at \(Words.time(first.2)) now.") }
        if changed.count > 1 { out.append("\(changed.count - 1) more moved to fit.") }
        let put = prices.filter { $0.1 == .move }.map { store.title($0.0) }
        if !put.isEmpty { out.append("Used a move: \(put.joined(separator: ", ")).") }
        for (b, p) in prices { if case .over(let m) = p { out.append("\(store.title(b)) is past the limit, −\(m) m.") } }
        return out.joined(separator: " ")
    }

    /// Off the list. Out of a block with several, only that chapter goes.
    func remove(_ i: Todo.Item) {
        guard let old = store.block(i.block.id) else { return }
        let name = store.name(i)
        withAnimation(.snappy) {
            if let c = i.chapter, store.chapters(in: old).count > 1 {
                var b = old
                b.chapters.removeAll { $0 == c }
                // Its title named all of them.
                b.title = ""
                store.put(b)
            } else {
                store.delete(old)
            }
        }
        store.toast = .init(text: "Deleted \(name).") { [weak self] in self?.store.put(old) }
    }
}
