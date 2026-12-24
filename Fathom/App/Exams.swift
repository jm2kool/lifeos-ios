import Foundation

/// Tests from the app's side: when chapters come back because of them, how they went, and the past papers under each.
extension Store {
    /// Days until a chapter comes back, with its tests in mind. Nothing if it isn't coming back.
    func left(_ c: Chapter) -> Int? { c.daysLeft(at: now, .current, tests: book.exams) }
    func exam(_ id: UUID?) -> Exam? { id.flatMap { i in exams.first { $0.id == i } } }

    /// A test that's over and nobody has asked about. After a week it's old news.
    var toDebrief: [Exam] { exams.filter { $0.isFinished(at: now) && $0.debriefedAt == nil && $0.ended > now.addingTimeInterval(-7 * 86_400) }.reversed() }

    /// How it went. The chapters that went badly come back in two days, and nothing else changes.
    func debrief(_ exam: Exam, score: Double?, outOf: Double?, badly: Set<UUID>) {
        let old = self.exam(exam.id) ?? exam, chapters = badly.compactMap { chapter($0) }, now = Date()
        var e = old
        e.score = score
        e.outOf = score == nil ? nil : outOf
        e.debriefedAt = e.debriefedAt ?? now
        e.doneAt = e.doneAt ?? now
        put(e)
        chapters.forEach { put($0.wentBadly(at: now)) }
        guard !chapters.isEmpty else { return }
        toast = Toast(text: "\(chapters.count == 1 ? chapters[0].name : "\(chapters.count) chapters") will be back in \(Revision.gaps[0]) days.") { [weak self] in
            self?.put(old)
            chapters.forEach { self?.put($0) }
        }
    }

    /// Past papers done for a test, the newest first.
    func papers(for exam: Exam) -> [Session] {
        book.sessions.filter { $0.deletedAt == nil && $0.testId == exam.id }.sorted { $0.startedAt > $1.startedAt }
    }

    func mark(_ paper: UUID, score: Double?, outOf: Double?) {
        guard var s = book.sessions.first(where: { $0.id == paper }) else { return }
        s.score = score
        s.outOf = score == nil ? nil : outOf
        put(s)
    }
}

extension Ship {
    /// A past paper, as long as the real one, straight away.
    func paper(_ exam: Exam, minutes: Int) {
        guard captain.dive == nil || captain.dive?.phase == .resting else { return }
        if var e = store.exam(exam.id), e.minutes != minutes {
            e.minutes = minutes
            store.put(e)
        }
        descend { captain.start(subject: exam.subjectId, minutes: minutes, paper: exam) }
    }

    /// Too much today: the two blocks that matter most stay, and the rest find another day.
    func lightDay() {
        store.refresh()
        let now = Date(), left = LightDay.left(store.blocks, now: now, calendar: .current)
        guard left.count >= LightDay.from else { return }
        let ranked = LightDay.ranked(left, chapters: store.book.chapters, exams: store.exams, now: now)
        // The one you're down on stays, whatever it is.
        let diving = captain.dive?.blockId, order = ranked.filter { $0.id == diving } + ranked.filter { $0.id != diving }, kept = Array(order.prefix(LightDay.keeps))
        let events = store.book.events.filter { $0.deletedAt == nil && !$0.allDay }.map(\.span)
        let moves = LightDay.moves(order, keeping: Set(kept.map(\.id)), blocks: store.blocks, events: events, exams: store.exams, schedule: store.schedule, now: now)
        let going = moves.filter { $0.to != nil }, stuck = moves.filter { $0.to == nil }.map { store.title($0.block) }
        guard !going.isEmpty else { return store.toast = .init(text: "There's no room for any of it in time, so it all stays.") }
        for m in going {
            guard let to = m.to else { continue }
            var b = m.block
            b.startAt = to
            b.endAt = to.addingTimeInterval(m.block.duration)
            store.put(b)
        }
        // Study copied from Google Calendar has to move there as well, or the next copy puts it back.
        var ask: Ask?
        if account.signedIn {
            let lines = going.map { "- \(store.title($0.block)): \(LightDay.words($0.block.startAt)) to \(LightDay.words($0.to ?? $0.block.startAt))" }
            let a = Ask(message: "I've made today lighter. These have already moved in Fathom, so please move the ones that came from Google Calendar there too:\n\(lines.joined(separator: "\n"))", itemIds: going.map(\.block.id))
            store.put(a)
            ask = a
        }
        Feel.arrive()
        let stays = stuck.isEmpty ? "" : " \(stuck.joined(separator: " and ")) had nowhere to go in time, so \(stuck.count == 1 ? "it stays" : "they stay")."
        store.toast = .init(text: "\(kept.map(store.title).joined(separator: " and ")) stay\(kept.count == 1 ? "s" : ""). \(going.count) moved, and that doesn't count as putting off.\(stays)") { [weak self] in
            going.forEach { self?.store.put($0.block) }
            if let ask { self?.store.delete(ask) }
        }
    }
}

extension LightDay {
    /// "Thu 24 Dec 16:00", the same whatever language the phone is in, because Claude reads it.
    static func words(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEE d MMM HH:mm"
        return f.string(from: d)
    }
}
