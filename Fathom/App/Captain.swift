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
        var from: Int
        var to: Int
        var met: Species?
        var firstTime = false
        /// The put-off block this was, if it was one.
        var stray: UUID?
        var plunge = 0
        var onTheBell = false
        var block: Block?
        /// The chests it reached.
        var prizes: [Prize] = []
    }

    @ObservationIgnored let store: Store
    @ObservationIgnored var planAlerts: (() -> Void)?
    /// A finished chapter was gone over again.
    @ObservationIgnored var wentOver: ((Chapter) -> Void)?
    /// Sends what's waiting, so the widget hears about it even while the app is in the background.
    @ObservationIgnored var send: (() async -> Void)?
    @ObservationIgnored private var ticking: Task<Void, Never>?
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var leftAt: Date?
    @ObservationIgnored private var locked = false
    private static let key = "dive"

    /// Reading on this phone while you study: leaving Fathom isn't wandering off.
    var studiesOnPhone: Bool {
        get { access(keyPath: \.studiesOnPhone); return UserDefaults.standard.bool(forKey: "studiesOnPhone") }
        set { withMutation(keyPath: \.studiesOnPhone) { UserDefaults.standard.set(newValue, forKey: "studiesOnPhone") } }
    }

    init(store: Store) {
        self.store = store
        if let d = UserDefaults.standard.data(forKey: Self.key) { dive = try? JSONDecoder().decode(Dive.self, from: d) }
        tick()
        if dive != nil { run() }
    }

    // MARK: Going down

    /// `minutes` goes over the dial for this one dive. 0 is no limit.
    func start(_ block: Block? = nil, subject: UUID? = nil, chapter: Chapter? = nil, minutes: Int? = nil) {
        guard dive == nil || dive?.phase == .resting else { return }
        let date = Date()
        let title = block.map(store.title) ?? chapter?.name ?? store.subject(subject)?.name ?? "Open water"
        let stage = block.map { Strays.stage(of: $0, at: date) } ?? 0
        landing = nil
        welcomeBack = nil
        change(Dive(block: block, title: title, subjectId: subject ?? chapter?.subjectId, chapterId: chapter?.id, startedAt: date,
                    plannedMinutes: store.schedule.diveMinutes(startingAt: date, wanting: minutes.map { max(0, min(240, $0)) }), strayPushes: stage, fromDepth: store.sea.depth))
        Feel.dive()
        run()
        Task { await Alerts.ask(); self.diveAlerts(); self.planAlerts?() }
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
        change(nil)
        landing = nil
        planAlerts?()
    }

    // MARK: Landing

    private func land() {
        guard let d = dive else { return }
        let block = store.block(d.blockId)
        var s = d.session(outcome: nil, block: block)
        store.put(s)
        let entry = store.sea.log.last { $0.id == s.id }
        s.met = entry?.sighting?.name
        store.put(s)
        landing = Landing(session: s, from: entry?.from ?? 0, to: entry?.to ?? 0, met: entry?.sighting, firstTime: entry?.firstSighting ?? false,
                          stray: s.strayPushes > 0 ? s.blockId : nil, plunge: s.strayPushes > 0 ? s.bonusM : 0, onTheBell: s.strayPushes == 0 && s.bonusM > 0, block: block, prizes: store.award(for: s))
        if s.strayPushes > 0, s.bonusM > 0 { Feel.plunge(s.strayPushes) } else { Feel.arrive() }
        diveAlerts()
    }

    /// The one question: finished it, or does it need another go?
    func finish(_ outcome: Session.Outcome) {
        guard let d = dive, d.phase == .arrived else { return }
        let date = Date()
        if var s = landing?.session ?? store.book.sessions.first(where: { $0.id == d.id }) {
            s.outcome = outcome
            store.put(s)
        }
        if var b = store.block(d.blockId) {
            if outcome == .done {
                b.status = .done
                b.doneAt = date
                store.put(b)
            } else if let next = store.schedule.firstOpening(after: date.addingTimeInterval(Double(d.breakMinutes(at: date) * 60)), length: b.duration, busy: store.busy(except: b.id)) {
                // Another go isn't putting it off, so this move doesn't count.
                let long = b.duration
                b.startAt = next
                b.endAt = next.addingTimeInterval(long)
                store.put(b)
                store.toast = .init(text: "\(store.title(b)) is waiting at \(Words.time(next)). That doesn't count as putting it off.")
            }
        }
        store.chosen = nil
        store.again = nil
        edit { $0.rest(from: date) }
        planAlerts?()
        Feel.tap()
        if outcome == .done, let c = store.chapter(d.chapterId), c.doneAt != nil { wentOver?(c) }
    }

    func endBreak() {
        change(nil)
        landing = nil
        planAlerts?()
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
        } else if d.phase == .arrived, landing == nil {
            land()
        } else if d.phase == .resting, let end = d.restEndsAt, now >= end {
            endBreak()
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

    private func diveAlerts() { Alerts.dive(dive, now: Date(), meal: store.schedule.nextMeal(after: Date()), next: Now.after(.open, blocks: store.blocks, now: Date(), calendar: .current).map(store.title)) }
}
