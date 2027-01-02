import Observation
import UIKit

/// Runs the dive: starting, pausing, noticing when you wander off, and landing it.
@MainActor @Observable
final class Captain {
    private(set) var dive: Dive?
    private(set) var landing: Landing?
    /// How long you were away, to say welcome back once.
    var welcomeBack: TimeInterval?
    private(set) var now = Date()

    /// What the last dive brought, shown while the sub settles.
    struct Landing: Equatable {
        var session: Session
        /// In the sea it was in.
        var from: Int
        var to: Int
        var dollars = 0
        var met: Species?
        var firstTime = false
        /// The put-off block this was, if it was one.
        var stray: UUID?
        var plunge = 0
        var onTheBell = false
        /// Metres on top, for sinking with no line.
        var fall = 0
        /// What followed you home from a dive with no limit.
        var light: Light?
        var block: Block?
        /// Gear that went up a level on the way.
        var grew: [Ware] = []
        /// The chests it reached.
        var prizes: [Prize] = []
        /// Metres for coming back from a break on time, and what owing air took off.
        var back = 0
        var drag = 0
        /// And for moving its block past the limit.
        var fine = 0
        /// Chapters finished on the way, before the last one, and all of it together.
        var earlier: [Session] = []
        var seconds = 0
        var bell = 0
        var gear: Gear.Haul?
    }

    /// The time since your last break, while you're not back down.
    private(set) var lull: Lull?
    /// How long a break you've picked after a dive. Nothing is the one you earned.
    var wanted: Int?

    @ObservationIgnored let store: Store
    @ObservationIgnored var planAlerts: (() -> Void)?
    /// The one chapter a dive was for was gone over again.
    @ObservationIgnored var wentOver: ((Chapter) -> Void)?
    /// Sends what's waiting, so the widget hears about it even while the app is in the background.
    @ObservationIgnored var send: (() async -> Void)?
    @ObservationIgnored private var ticking: Task<Void, Never>?
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var leftAt: Date?
    @ObservationIgnored private var locked = false
    /// The message about moving on, which can only be taken back during the dive.
    @ObservationIgnored var turned: UUID?
    private static let key = "dive", lullKey = "lull"

    /// Reading on this phone while you study: leaving Fathom isn't wandering off.
    var studiesOnPhone: Bool {
        get { access(keyPath: \.studiesOnPhone); return UserDefaults.standard.bool(forKey: "studiesOnPhone") }
        set { withMutation(keyPath: \.studiesOnPhone) { UserDefaults.standard.set(newValue, forKey: "studiesOnPhone") } }
    }

    init(store: Store) {
        self.store = store
        if let d = UserDefaults.standard.data(forKey: Self.key) { dive = try? JSONDecoder().decode(Dive.self, from: d) }
        if let d = UserDefaults.standard.data(forKey: Self.lullKey) { lull = try? JSONDecoder().decode(Lull.self, from: d) }
        tick()
        if dive != nil { run() }
        mind()
    }

    // MARK: After a break

    /// Lets out the air that has leaked by now.
    func mind() {
        guard dive == nil, let l = lull else { return }
        let date = Date()
        store.leak(l, at: date)
        if date >= l.end(.current) { hold(nil) }
    }

    /// Something came up. It costs nothing, but there are only so many a day.
    func excuse(_ reason: Breath.Reason) {
        guard dive == nil, let l = lull, store.excusesLeft > 0 else { return }
        mind()
        let n = store.lost(l)
        store.excuse(l, for: reason)
        hold(nil)
        Feel.tap()
        store.toast = .init(text: n > 0 ? "Fair enough. \(Words.minutes(n)) of air is back in your tank." : "Fair enough. No air lost.")
    }

    /// Still there, and about to go down: a little longer, once.
    func stillHere() {
        mind()
        let date = Date()
        guard dive == nil, var l = lull, l.asks(at: date, store.today) else { return }
        l.here = date
        hold(l)
        Feel.tap()
    }

    /// It's a break after all, out of the tank. With nothing in there, air goes on leaking.
    func takeBreak() {
        guard lull?.saved == true else { return }
        mind()
        breathe(store.air)
    }

    private func hold(_ l: Lull?) {
        guard l != lull else { return }
        lull = l
        if let l, let data = try? JSONEncoder().encode(l) { UserDefaults.standard.set(data, forKey: Self.lullKey) } else { UserDefaults.standard.removeObject(forKey: Self.lullKey) }
        leakAlert()
    }

    /// When air starts to leak, if you're not down by then. Nothing if there's none left to lose.
    private var leaksAt: Date? {
        let l = dive.flatMap { d in d.phase == .resting ? d.restEndsAt.map { Lull(id: d.id, since: $0) } : nil } ?? (dive == nil ? lull : nil)
        guard store.air > Air.floor, let at = l?.leaks(store.today), at > Date() else { return nil }
        return at
    }
    func leakAlert() { Alerts.leak(at: leaksAt, asks: dive == nil && lull?.saved == true && lull?.here == nil) }

    // MARK: Going down

    /// `minutes` is just for this one dive. 0 is no limit.
    func start(_ block: Block? = nil, subject: UUID? = nil, chapter: Chapter? = nil, part: Bool = false, minutes: Int? = nil, carryingOn: Bool = false, paper: Exam? = nil) {
        guard dive == nil || dive?.phase == .resting else { return }
        if dive != nil { endBreak() }
        var date = Date()
        let after = lull, back = after?.back(at: date, store.today)
        if let after { store.leak(after, at: date) }
#if DEBUG
        // For the checks: as if this dive began so many minutes ago.
        if let m = Double(ProcessInfo.processInfo.environment["FATHOM_AGO"] ?? "") { date -= m * 60 }
#endif
        let title = paper.map { "Past paper: \($0.title)" } ?? (part ? chapter?.name : nil) ?? block.map(store.title) ?? chapter?.name ?? store.subject(subject)?.name ?? "Open water"
        let stage = carryingOn || part ? 0 : block.map { Strays.stage(of: $0, at: date) } ?? 0
        landing = nil
        welcomeBack = nil
        let wanted = minutes.map { max(0, min(240, $0)) }
        // A paper is as long as the real one, even over lunch.
        let long = paper == nil ? store.schedule.diveMinutes(startingAt: date, wanting: wanted) : wanted ?? 120
        var d = Dive(block: block, title: title, subjectId: subject ?? chapter?.subjectId, chapterId: chapter?.id, startedAt: date,
                     plannedMinutes: long, strayPushes: stage)
        d.fromDepth = store.sea.depth(in: d.subjectId)
        if part { d.part = true }
        if carryingOn { d.carriesOn = true }
        d.testId = paper?.id
        d.kit = store.kit
        d.lull = after
        if back == .onTime { d.onTime = true }
        if store.air < 0 { d.heavy = true }
        d.owed = part ? nil : store.owed(block)
        change(d)
        hold(nil)
        if d.free, !carryingOn { Feel.letGo() } else { Feel.dive() }
        run()
        Task { await Alerts.ask(); self.diveAlerts(); self.planAlerts?() }
    }

    /// It's for something else after all. The clock carries on, and so does everything you've done.
    func aim(at p: Pick) {
        guard let was = dive, was.isUnderway, was.testId == nil else { return }
        let block = store.block(p.block), part = store.isPart(p)
        edit {
            $0.blockId = block?.id
            $0.subjectId = p.subject
            $0.chapterId = p.chapter ?? block?.chapterId
            $0.title = store.title(p)
            $0.part = part ? true : nil
            $0.strayPushes = part || $0.carriesOn == true ? 0 : block.map { Strays.stage(of: $0, at: was.startedAt) } ?? 0
            $0.owed = part ? nil : store.owed(block)
            $0.fromDepth = store.sea.depth(in: p.subject)
        }
    }

    /// Done with this one, and straight on to `p`. The dive doesn't stop: only what the time from here on is for changes. `finish`
    /// ticks it off, and says which block that finished.
    func moveOn(to p: Pick, finish: () -> UUID?) {
        guard let d = dive, d.isUnderway, d.testId == nil else { return }
        let date = Date()
        var s = d.finishedLeg(at: date, block: store.block(d.blockId))
        if let done = finish() { s?.blockId = done }
        if let s { store.put(s) }
        edit { $0.moveOn(at: date, counted: s != nil) }
        aim(at: p)
        planAlerts?()
    }

    /// Not done after all. The clock has run on meanwhile, and all of it is that chapter's again.
    func goBack(to was: Dive) {
        guard let d = dive, d.isUnderway, d.id == was.id else { return }
        if (d.leg?.number ?? 0) > (was.leg?.number ?? 0), let s = store.book.sessions.first(where: { $0.id == was.id(ofLeg: was.leg?.number ?? 0) }) { store.delete(s) }
        edit { $0.goBack(to: was) }
    }

    func extend(by seconds: Int = Rules.extra) {
        guard dive?.canExtend == true else { return }
        edit { $0.extend(by: seconds) }
        Feel.tug()
    }
    func letGo() {
        guard dive?.canExtend == true else { return }
        edit { $0.letGo() }
        Feel.letGo()
    }

    func pause() { edit { $0.pause(at: Date()) }; Feel.tap() }
    func resume() { edit { $0.resume(at: Date()) }; Feel.tug() }

    /// Up early. What you did counts; a slip of the finger doesn't.
    func surface() {
        guard var d = dive, d.isUnderway else { return }
        d.surface(at: Date())
        guard d.focused(at: Date()) >= 30 else { return cancel() }
        change(d)
        land()
    }

    private func cancel() {
        // Not a dive, so whatever it interrupted goes on.
        let was = dive?.lull
        change(nil)
        hold(was)
        mind()
        landing = nil
        planAlerts?()
    }

    // MARK: Landing

    private func land() {
        guard var d = dive else { return }
        if let id = turned, store.toast?.id == id { store.toast = nil }
        // Hardly begun on the last chapter: it ends with the one before it, and there's nothing to ask.
        let ended = d.endsBefore.flatMap { id in store.book.sessions.first { $0.id == id && $0.deletedAt == nil } }
        if let s = ended {
            edit { $0.end(with: s) }
            d = dive ?? d
        }
        let block = store.block(d.blockId)
        // There's one already if the app was shut after landing.
        let saved = ended == nil ? store.book.sessions.first { $0.id == d.id } : nil
        var s = ended.map(d.last) ?? d.landed(saved: saved, block: block)
        if saved == nil { store.put(s) }
        let log = store.sea.log, entry = log.last { $0.id == s.id }
        if saved == nil {
            s.met = entry?.sighting?.name
            store.put(s)
        }
        // The chapters finished on the way were part of it too.
        let ids = Set(d.earlier).subtracting([s.id])
        let on = log.filter { ids.contains($0.id) }.map(\.session), all = on + [s], entries = log.filter { ids.contains($0.id) || $0.id == s.id }
        let seconds = all.reduce(0) { $0 + $1.focusedSeconds }, whole = s.wholeSeconds, gear = all.reduce(0) { $0 + ($1.gear?.m ?? 0) }
        let came = d.cameBack(whole), back = came ? Air.backMetres : 0, drag = d.drag(whole), fine = all.reduce(0) { $0 + ($1.fineM ?? 0) }
        if came { store.put(Breath(id: d.id.beside(2), minutes: Air.backMinutes, at: s.endedAt, kind: .back)) }
        wanted = nil
        // What the fall added isn't a bonus for the block. Neither is anything else that's said on a line of its own.
        let fall = s.plannedMinutes == 0 ? Rules.fall(seconds: whole) : 0
        let extra = all.reduce(0) { $0 + $1.bonusM }, bonus = max(0, extra - fall - gear - back + drag + fine), pushes = all.map(\.strayPushes).max() ?? 0
        var haul = s.gear
        haul?.m = gear
        haul?.dollars = all.reduce(0) { $0 + ($1.gear?.dollars ?? 0) }
        let worn = store.sea.worn, grew = (haul?.worn ?? []).compactMap(Ware.named).filter { w in
            Gear.perk(w.slot) != nil && Gear.level(seconds: max(0, (worn[w.key] ?? 0) - seconds)) < store.level(w)
        }
        var l = Landing(session: s, from: entries.first { $0.session.subjectId == s.subjectId }?.seaFrom ?? 0, to: entry?.seaTo ?? 0)
        if let first = entries.first, let last = entries.last { l.dollars = Purse.earned(last.to) - Purse.earned(first.from) + (haul?.dollars ?? 0) }
        l.met = entry?.sighting
        l.firstTime = entry?.firstSighting ?? false
        l.stray = s.strayPushes > 0 ? s.blockId : nil
        l.plunge = pushes > 0 ? bonus : 0
        l.onTheBell = pushes == 0 && bonus > 0
        l.fall = fall
        l.light = Light(s)
        l.block = block
        l.grew = grew
        l.prizes = store.award(for: s)
        (l.back, l.drag, l.fine) = (back, drag, fine)
        (l.earlier, l.seconds, l.bell, l.gear) = (on, seconds, bonus, haul)
        landing = l
        if pushes > 0, bonus > 0 { Feel.plunge(pushes) } else { Feel.arrive() }
        diveAlerts()
    }

    /// The first question, if there was something to finish: is it, or does it need another go? The break comes after.
    func finish(_ outcome: Session.Outcome) {
        guard var d = dive, d.asksIfDone else { return }
        let whole = store.block(d.blockId).flatMap { b in d.part != true || b.chapters.contains { $0 == d.chapterId } ? b : nil }
        if outcome == .done, d.part == true, let b = whole, let split = store.finish(Todo.Item(block: b, chapter: d.chapterId, span: b.span), at: Date()) {
            // Just the one: the others stay on the list, and the dive goes with the one that's finished.
            store.put(split.rest)
            store.put(split.done)
            d.blockId = split.done.id
            landing?.session.blockId = split.done.id
            edit { $0.blockId = split.done.id }
            record(outcome, d)
        } else if outcome == .done, var b = whole {
            record(outcome, d)
            b.status = .done
            b.doneAt = Date()
            store.put(b)
        } else {
            record(outcome, d)
        }
        edit { $0.answered(outcome) }
        planAlerts?()
        Feel.tap()
        guard outcome == .done else { return }
        let over = (d.part == true ? nil : store.block(d.blockId)).map(store.chapters(in:)) ?? [store.chapter(d.chapterId)].compactMap { $0 }
        // One gets the whole screen to say how hard it was. Several are listed on the way up instead.
        if over.count == 1, over[0].doneAt != nil { wentOver?(over[0]) } else { store.goneOver(over, at: Date()) }
    }

    /// The longest break there could be now: what you've just earned and what's in the tank, less anything you owe.
    var longest: Int { dive.map { $0.phase == .arrived ? max(0, $0.breakMinutes(at: now) + store.air) : 0 } ?? 0 }
    /// How long it'll be: what you picked, or what you've earned.
    var length: Int { dive.map { min(longest, max(1, wanted ?? $0.breakMinutes(at: now))) } ?? 0 }

    /// The break, now. What you don't take of it goes in the tank.
    func rest() {
        guard let d = dive, d.phase == .arrived, length > 0 else { return }
        let date = Date(), n = length, end = Air.ends(n, from: date), over = d.breakMinutes(at: date) - n
        if let next = wrapUp(d, from: end) { store.toast = .init(text: next) }
        if over != 0 { store.air(d.id, minutes: over) }
        edit { $0.rest(from: date, minutes: n, until: end) }
        planAlerts?()
        Feel.tap()
    }

    /// The break, later: it goes in the tank until you come up for it.
    func saveBreak() {
        guard let d = dive, d.phase == .arrived else { return }
        let date = Date(), n = d.breakMinutes(at: date)
        let next = wrapUp(d, from: date), said = store.saving(n)
        store.air(d.id, minutes: n)
        close()
        hold(Lull(id: d.id, since: date, saved: true))
        store.toast = .init(text: [said, next].compactMap { $0 }.joined(separator: " "))
        Feel.tug()
    }

    /// Straight back down, on the same thing if it isn't finished. The break is saved.
    func carryOn() {
        guard let d = dive, d.phase == .arrived else { return }
        let n = d.breakMinutes(at: Date()), more = d.answer == .more, said = store.saving(n)
        if d.answer == nil { record(.done, d) }
        store.chosen = nil
        store.again = nil
        store.air(d.id, minutes: n)
        close()
        start(more ? store.block(d.blockId) : nil, subject: d.subjectId, chapter: more ? store.chapter(d.chapterId) : nil, part: more && d.part == true, minutes: d.testId == nil ? d.plannedSeconds / 60 : nil, carryingOn: true)
        store.toast = .init(text: said)
    }

    /// A break you'd saved, now that there's time for it.
    func breathe(_ minutes: Int) {
        // What leaked before you thought of having another one still did.
        mind()
        let n = min(minutes, store.air)
        guard dive == nil, n > 0 else { return }
        let date = Date(), d = Dive.breather(minutes: n, at: date, until: Air.ends(n, from: date))
        store.air(d.id, minutes: -n)
        landing = nil
        change(d)
        hold(nil)
        run()
        Feel.tug()
        Task { await Alerts.ask(); self.diveAlerts() }
    }

    /// Over, or cut short. What's left of it goes in the tank.
    func endBreak() {
        let date = Date(), was = dive
        if let d = was, case let left = d.restLeft(at: date), left > 0 {
            store.air(d.id, minutes: d.kept + left)
            store.toast = .init(text: "\(Words.minutes(left)) left, back in your air tank.")
        }
        close()
        // From when it was over, not from when we noticed.
        if let d = was, d.phase == .resting { hold(Lull(id: d.id, since: min(date, d.restEndsAt ?? date))) }
        mind()
    }

    private func close() {
        change(nil)
        landing = nil
        planAlerts?()
    }

    private func record(_ outcome: Session.Outcome, _ d: Dive) {
        // The saved one first: it may have a score by now.
        guard var s = store.book.sessions.first(where: { $0.id == d.id }) ?? landing?.session else { return }
        s.outcome = outcome
        s.blockId = d.blockId
        store.put(s)
    }

    /// Leaves everything in order behind a dive. If the block needs another go, it's found a time, and this says when.
    private func wrapUp(_ d: Dive, from date: Date) -> String? {
        if d.answer == nil { record(.done, d) }
        store.chosen = nil
        store.again = nil
        guard d.answer == .more, d.part != true, var b = store.block(d.blockId), let next = store.schedule.firstOpening(after: date, length: b.duration, busy: store.busy(except: b.id)) else { return nil }
        // Another go isn't putting it off, so this move doesn't count.
        let long = b.duration
        b.startAt = next
        b.endAt = next.addingTimeInterval(long)
        store.put(b)
        return "\(store.title(b)) is waiting at \(Words.time(next)). That doesn't count as putting it off."
    }

    // MARK: Wandering off

    func left() {
        store.saveNow()
        guard let d = dive, d.phase == .down, !studiesOnPhone else { return }
        let since = Date()
        leftAt = since
        locked = false
        let app = UIApplication.shared
        var task = UIBackgroundTaskIdentifier.invalid
        task = app.beginBackgroundTask { app.endBackgroundTask(task) }
        watch?.cancel()
        // Locking the phone is fine, that's how most people study. Only another app counts, and it takes a few
        // seconds to tell the two apart.
        watch = Task {
            defer { app.endBackgroundTask(task) }
            try? await Task.sleep(for: .seconds(20))
            guard !Task.isCancelled, !locked, app.isProtectedDataAvailable, app.applicationState == .background else { return }
            edit { $0.wander(since: since) }
            store.saveNow()
            await send?()
        }
    }

    func phoneLocked() { locked = true }

    func returned() {
        watch?.cancel()
        watch = nil
        leftAt = nil
        Alerts.clearDelivered()
        if dive?.phase == .adrift {
            var away = 0.0
            edit { away = $0.comeBack(at: Date()) }
            welcomeBack = away
            Feel.tug()
        }
        tick()
    }

    // MARK: Keeping time

    private func run() {
        ticking?.cancel()
        ticking = Task { [weak self] in
            while !Task.isCancelled, let self, self.dive != nil {
                self.tick()
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    func tick() {
        now = Date()
        guard var d = dive else { return }
        if d.arriveIfDone(at: now) {
            change(d)
            land()
            if let end = d.endedAt, now.timeIntervalSince(end) < 3 { Alerts.over(d, next: nextTitle) }
        } else if d.phase == .arrived, landing == nil {
            land()
        } else if d.phase == .resting, let end = d.restEndsAt, now >= end {
            endBreak()
            if now.timeIntervalSince(end) < 3 { Alerts.over(d, next: nextTitle, leaks: leaksAt) }
        }
    }

    private func edit(_ how: (inout Dive) -> Void) {
        guard var d = dive else { return }
        how(&d)
        change(d)
    }

    private func change(_ d: Dive?) {
        guard d != dive else { return }
        dive = d
        now = Date()
        if let d, let data = try? JSONEncoder().encode(d) { UserDefaults.standard.set(data, forKey: Self.key) } else { UserDefaults.standard.removeObject(forKey: Self.key) }
        diveAlerts()
        store.update { $0.dive = live }
    }

    private var live: LiveDive? {
        guard let d = dive, d.phase != .arrived else { return nil }
        let down = d.phase == .down, ends = d.phase == .resting ? d.restEndsAt : down && !d.free ? d.endsAt(from: now) : nil
        return LiveDive(title: d.title, subjectId: d.subjectId, state: d.phase.rawValue, startedAt: d.startedAt, endsAt: ends,
                        since: down && d.free ? now.addingTimeInterval(-d.focused(at: now)) : nil, plannedMinutes: d.plannedSeconds / 60)
    }

    private var nextTitle: String? { Now.after(.open, blocks: store.blocks, now: Date(), calendar: .current).map(store.title) }
    private func diveAlerts() {
        Alerts.dive(dive, now: Date(), meal: store.schedule.nextMeal(after: Date()), next: nextTitle, leaks: leaksAt)
        leakAlert()
    }
}
