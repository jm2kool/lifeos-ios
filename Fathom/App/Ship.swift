import Observation
import SwiftUI

/// The whole app in one place: the screens, notifications, links and Siri all talk to this.
@MainActor @Observable
final class Ship {
    static let shared: Ship = {
        #if DEBUG
        if Demo.on {
            for k in ["dive", "dayScale", "clashesTold"] { UserDefaults.standard.removeObject(forKey: k) }
            let store = Store(file: nil)
            Demo.fill(store)
            return Ship(store: store)
        }
        #endif
        return Ship()
    }()

    let store: Store
    let captain: Captain
    let account = Account()
    let courier: Courier
    @ObservationIgnored let world = World()

    enum Place: Equatable { case plan, now, log }
    var place: Place = .now
    /// The dock's side buttons: there, and back again.
    func toggle(_ p: Place) { place = place == p ? .now : p }
    var showsSettings = false
    /// The sheet for asking Claude something, about a clash or anything else.
    struct Asking: Identifiable {
        let id = UUID()
        var clash: Clash?
    }
    var asking: Asking?
    var showsRewards = false
    /// A chapter just finished, or gone over again. Its next time is already set; this asks how hard it was.
    struct Rating: Identifiable {
        let id = UUID()
        /// The chapter as it was, so the answer can be changed or taken back.
        var before: Chapter
        var at: Date
    }
    var rating: Rating?
    /// The stray you last touched, and what it said.
    private(set) var touched: Stray?
    private(set) var pointing = false
    private(set) var pingReady = true

    @ObservationIgnored private var playSince: Date?
    @ObservationIgnored private var lastPlay: Date?
    @ObservationIgnored private var hush: Task<Void, Never>?
    @ObservationIgnored private var alertsSoon: Task<Void, Never>?

    init(store: Store? = nil) {
        let s = store ?? Store()
        self.store = s
        captain = Captain(store: s)
        courier = Courier(store: s, account: account)
        captain.planAlerts = { [weak self] in self?.planAlerts() }
        captain.wentOver = { [weak self] in self?.finished($0) }
        captain.send = { [weak self] in await self?.courier.sync() }
        s.changed = { [weak self] in
            self?.courier.kick()
            self?.planAlerts()
        }
        s.arrived = { [weak self] in self?.planAlerts() }
        updateSea()
    }

    // MARK: Starting

    /// The big button. Whatever you picked, or whatever the plan says, or just open water.
    func dive(_ block: Block? = nil, subject: UUID? = nil, minutes: Int? = nil) {
        guard captain.dive == nil || captain.dive?.phase == .resting else { return }
        place = .now
        showsSettings = false
        showsRewards = false
        touched = nil
        world.drop(0.9)
        let target = subject == nil ? block ?? store.target : block
        let over = subject == nil && target == nil ? store.chapter(store.again) : nil
        let long = minutes ?? target.flatMap(store.revision) ?? over?.minutes
        withAnimation(.smooth(duration: 0.7)) { captain.start(target, subject: subject, chapter: over, minutes: long) }
        updateSea()
    }

    // MARK: Chapters

    /// Ticked off, or gone over once more. The time to the next one starts now, then it asks how hard it was.
    func finished(_ c: Chapter) {
        let now = Date()
        withAnimation(.snappy) { store.put(c.goneOver(c.effort ?? .medium, at: now)) }
        rating = Rating(before: c, at: now)
    }

    func notDone(_ c: Chapter) {
        withAnimation(.snappy) { store.put(c.notDone()) }
        store.toast = .init(text: "\(c.name) isn't done any more, so it won't come back round.") { [weak self] in self?.store.put(c) }
    }

    /// Lines a chapter up to be gone over again. The Dive button does the rest.
    func goOver(_ c: Chapter) {
        guard captain.dive == nil || captain.dive?.phase == .resting else { return }
        if captain.dive != nil { captain.endBreak() }
        withAnimation(.snappy) { store.again = c.id }
        showsSettings = false
        rating = nil
        place = .now
        updateSea()
    }

    func notToday(_ c: Chapter) {
        withAnimation(.snappy) {
            store.again = nil
            store.put(c.notToday(at: Date(), .current))
        }
        store.toast = .init(text: "\(c.name) comes back up tomorrow.") { [weak self] in self?.store.put(c) }
    }

    /// What you did with a notification about going over something again.
    func remind(_ id: UUID, _ action: String) async {
        store.refresh()
        guard let c = store.chapter(id), c.doneAt != nil else { return }
        switch action {
        case Alerts.notToday:
            notToday(c)
            await courier.sync()
        case Alerts.diveNow:
            goOver(c)
            dive()
        default: goOver(c)
        }
    }

    // MARK: Playing. Nice for a moment, then they send you to work.

    func touch(_ id: UUID) {
        world.poke(id)
        Feel.tug()
        guard captain.dive == nil else { return }
        withAnimation(.snappy) {
            touched = store.sea.strays.first { $0.id == id }
            store.chosen = id
        }
        world.chosen = id
    }

    func played() {
        let now = Date()
        if lastPlay.map({ now.timeIntervalSince($0) > 25 }) ?? true { playSince = now }
        lastPlay = now
        guard captain.dive == nil, let since = playSince, now.timeIntervalSince(since) > 16, !store.sea.strays.isEmpty, !pointing else { return }
        withAnimation(.snappy) { pointing = true }
        world.pointing = true
        Feel.tick()
        hush?.cancel()
        hush = Task {
            try? await Task.sleep(for: .seconds(9))
            withAnimation(.snappy) { pointing = false }
            world.pointing = false
            playSince = nil
        }
    }

    func ping() {
        guard pingReady else { return }
        pingReady = false
        world.ping()
        Feel.ping()
        let wait = captain.dive == nil ? 12.0 : 60
        Task {
            try? await Task.sleep(for: .seconds(wait))
            pingReady = true
        }
    }

    // MARK: Keeping the sea in step with everything else

    func updateSea() {
        let sea = store.sea
        world.depth = Double(captain.dive.map { $0.isUnderway ? $0.depth(at: captain.now) : sea.depth } ?? sea.depth)
        let h = Calendar.current.component(.hour, from: Date())
        world.daylight = (7..<18).contains(h) ? 1 : (5..<20).contains(h) ? 0.6 : 0.2
        switch captain.dive?.phase {
        case .down: world.mode = .diving
        case .paused: world.mode = .paused
        case .adrift: world.mode = .adrift
        case .arrived: world.mode = .arrived
        case .resting: world.mode = place == .now ? .resting : place == .plan ? .planning : .reading
        case nil: world.mode = place == .now ? .drifting : place == .plan ? .planning : .reading
        }
        let shaken = captain.dive.map { $0.isUnderway && $0.focused(at: captain.now) >= Double(Rules.shakesThemOff) } ?? false
        var guests = shaken ? [] : sea.strays.map { World.Guest(id: $0.id, look: look($0.block, $0.stage), holding: $0.holding) }
        if let l = captain.landing, let id = l.stray, let b = l.block { guests = [World.Guest(id: id, look: look(b, l.session.strayPushes), holding: false)] }
        world.invite(guests)
        if let l = captain.landing {
            if l.stray != nil { world.befriend(l.stray!) }
        } else {
            world.welcome(nil)
        }
        world.chosen = store.chosen
    }

    func landed(_ l: Captain.Landing) {
        world.drop(l.plunge > 0 ? 0.5 + Double(l.session.strayPushes) * 0.3 : 0.25)
        world.welcome(l.met)
        updateSea()
    }

    func look(_ b: Block, _ stage: Int) -> StrayLook { StrayLook(id: b.id, stage: stage, color: store.colorHex(b.subjectId)) }

    func planAlerts() {
        alertsSoon?.cancel()
        alertsSoon = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            Alerts.plan(store.blocks.map { ($0, store.title($0), store.revision($0) == nil ? nil : store.chapter($0.chapterId)) }, diving: captain.dive?.blockId, now: Date())
            Alerts.clashes(store.openClashes, now: Date())
            Alerts.again(Revision.reminders(store.finished, blocks: store.book.blocks, schedule: store.schedule, busy: store.busy(), now: Date()), diving: captain.dive?.isUnderway == true, now: Date())
        }
    }

    /// What you did with a notification about a clash.
    func sort(_ id: String, _ action: String) async {
        store.refresh()
        let clash = store.clashes.first { $0.id == id }
        switch action {
        case Alerts.letClaude:
            guard let clash else { return }
            store.ask(.decide, about: clash, note: "")
            await courier.sync()
        case Alerts.itsFine:
            store.settle(id)
            planAlerts()
        default:
            showsSettings = false
            asking = Asking(clash: clash)
        }
    }

    // MARK: Coming and going

    func opened() {
        captain.returned()
        store.refresh()
        // The plan follows you when you travel.
        let here = TimeZone.current
        if account.signedIn, courier.lastSync != nil, TimeZone(identifier: store.settings.timezone)?.secondsFromGMT() != here.secondsFromGMT() {
            store.update { $0.timezone = here.identifier }
        }
        courier.open()
        planAlerts()
        updateSea()
    }

    func closed() {
        captain.left()
        courier.close()
    }

    /// fathom://dive, dive?block=…&minutes=…, dip, plan, log, now. The widget and LiveContainer use these.
    func follow(_ url: URL) {
        guard url.scheme?.lowercased() == "fathom" else { return }
        let c = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let id = c?.queryItems?.first { $0.name == "block" }?.value.flatMap(UUID.init(uuidString:))
        let minutes = c?.queryItems?.first { $0.name == "minutes" }?.value.flatMap(Int.init)
        store.refresh()
        switch (url.host() ?? "").lowercased() {
        case "dive": dive(store.block(id), minutes: minutes)
        case "dip": dive(store.block(id), minutes: 5)
        case "plan": place = .plan
        case "log": place = .log
        default: place = .now
        }
        updateSea()
    }
}
