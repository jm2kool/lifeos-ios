import SwiftUI

/// Done with a chapter mid-dive, and on to the next one. The dive never stops for it.
extension Ship {
    /// What this dive is for, if it's something that can be finished on the way.
    var onNow: Pick? {
        guard let d = captain.dive, d.isUnderway, d.testId == nil, d.blockId != nil || d.chapterId != nil else { return nil }
        // Going for a whole block does every chapter in it.
        return Pick(block: d.blockId, chapter: d.blockId == nil || d.part == true ? d.chapterId : nil, subject: d.subjectId)
    }

    /// What Done goes on to: the next thing on the list. Nothing if this is the last.
    var upNext: Pick? { onNow?.next(in: store.waitingList) }

    /// Ticks off what you're diving for and goes on to the next. The chapter keeps the time that went into it.
    func doneAndOn() {
        guard let p = onNow else { return }
        goOn(from: p) {
            if let b = store.block(p.block), b.status == .planned {
                guard let c = p.chapter else { complete(b, onward: false); return b.id }
                return tickOff(Todo.Item(block: b, chapter: c, span: b.span))
            }
            guard let c = store.chapter(p.chapter ?? captain.dive?.chapterId) else { return nil }
            let now = Date(), told = tell([Tell.ticked(c.name, at: now)], about: [])
            store.goneOver([c], at: now)
            store.toast = .init(text: "") { [weak self] in
                self?.store.put(c)
                self?.untell(told, saying: [Tell.unticked(c.name)], about: [])
            }
            Feel.arrive()
            return nil
        }
    }

    /// Ticked from the plan instead, while you're down there for it. Says whether that was so.
    func goesOn(with i: Todo.Item) -> Bool {
        guard let p = onNow, p.chapter.map({ $0 == i.chapter }) ?? (p.block == i.block.id && store.chapters(in: i.block).count < 2) else { return false }
        goOn(from: p) { tickOff(i) }
        return true
    }

    func goesOn(with b: Block) -> Bool {
        guard let p = onNow, p.block == b.id else { return false }
        goOn(from: Pick(block: b.id, subject: b.subjectId)) { complete(b, onward: false); return b.id }
        return true
    }

    /// `finish` ticks it off and says which block that finished.
    private func goOn(from p: Pick, finish: () -> UUID?) {
        guard let was = captain.dive else { return }
        let next = p.next(in: store.waitingList), name = store.title(p)
        store.toast = nil
        withAnimation(.smooth(duration: 0.5)) { captain.moveOn(to: next ?? Pick(subject: was.subjectId), finish: finish) }
        let undo = store.toast?.undo
        let toast = Store.Toast(text: next.map { "\(name), done. Now it's \(store.title($0))." } ?? "\(name), done. That's the whole list, and the dive goes on.") { [weak self] in
            undo?()
            self?.captain.goBack(to: was)
            self?.updateSea()
        }
        captain.turned = toast.id
        store.toast = toast
        updateSea()
    }
}
