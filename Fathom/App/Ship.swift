import Observation
import SwiftUI

/// The whole app in one place: the screens, notifications, links and Siri all talk to this.
@MainActor @Observable
final class Ship {
    static let shared: Ship = {
        #if DEBUG
        if Demo.on {
            for k in ["dive", "lull", "dayScale", "clashesTold", "untold", "againHidden"] { UserDefaults.standard.removeObject(forKey: k) }
            let store = Store(file: nil)
            Demo.fill(store)
            let ship = Ship(store: store), open = ProcessInfo.processInfo.environment["FATHOM_OPEN"]
            ship.showsShop = open == "shop"
            ship.showsWardrobe = open == "wardrobe"
            return ship
        }
        #endif
        return Ship()
    }()

    let store: Store
    let captain: Captain
    let account = Account()
    let courier: Courier
    /// Tells Claude about every tick and drag.
    @ObservationIgnored private(set) var herald: Herald!
    @ObservationIgnored let world = World()
    @ObservationIgnored let cabin = Cabin()

    enum Place: Equatable { case plan, now, log }
    var place: Place = .now {
        didSet {
            if place != .now { choice = nil }
            if aboard { aboard = false }
            if place == .plan, oldValue != .plan { page = .days }
            leafing = false
        }
    }
    /// Which page of the plan is open. It starts at the days.
    var page = PlanScreen.Page.days
    /// The calendar button has opened into the plan's pages.
    var leafing = false
    /// The dock's side buttons: there, and back again.
    func toggle(_ p: Place) { place = place == p ? .now : p }
    var showsSettings = false
    /// A newer Fathom to download, until it's waved away. It's back the next time the app is opened.
    var update: Update?
    /// Something's being scrolled over the sea, so it waits.
    var still = false
    /// The sheet for asking Claude something: about a clash, for a plan to go over chapters again, or anything else.
    struct Asking: Identifiable {
        let id = UUID()
        var clash: Clash?
        var revise: [Chapter] = []
    }
    var asking: Asking?
    /// A test that's over, to say how it went.
    var debriefing: Exam?
    var showsRewards = false
    var showsAir = false
    var showsYear = false
    /// Pinch's shop, and what's in your wardrobe.
    var showsShop = false
    var showsWardrobe = false
    /// Inside the sub, walking about. Only while no dive or break is on.
    var aboard = false { didSet { if !aboard { within = false } } }
    /// How far through the hatch, and whether you're right through it.
    var hatch = Hatch()
    var within = false
    @ObservationIgnored var crossing: Task<Void, Never>?
    /// A test's wreck being explored.
    var exploring: Exam?
    /// The one to go to as soon as the sheet about how it went has closed.
    @ObservationIgnored var exploreNext: Exam?
    /// The last test is over: this is the one it was.
    var partying: Exam?
    /// Someone to breathe with for a minute.
    struct Calm: Identifiable {
        let id = UUID()
        var creature: CreatureView.Kind
        var name: String
    }
    var calming: Calm?
    /// Parking a thought mid-dive, and what's typed so far. See `park`.
    var writing = false
    var draft = ""
    /// A chapter just gone over again. Its next time is already set; this asks how hard it was.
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
    /// Whoever you just touched on their way past.
    private(set) var spotted: Species?
    @ObservationIgnored private var forget: Task<Void, Never>?

    /// The sea you went to yourself. Without one, you're in the sea you need next.
    struct Berth: Equatable { var subject: UUID? }
    var visited: Berth?
    /// On the way to another one, with nothing written on the water.
    var sailing = false
    @ObservationIgnored private var closedAt: Date?

    /// Choosing how deep to go, and what for if you picked something.
    struct Choice: Equatable {
        var pick: Pick?
        /// Going over something again takes as long as it needs. It starts there, and your usual length is left alone.
        var suggested: Int?
    }
    var choice: Choice?
    /// Where the water stands, in minutes. 0 is no limit.
    private(set) var length = 45
    /// How long it would really be: a dive comes up in time for a meal.
    var actual: Int { store.schedule.diveMinutes(startingAt: store.now, wanting: length) }

    /// The app is on the screen, so it may make a sound.
    @ObservationIgnored private var open = false
    @ObservationIgnored private var playSince: Date?
    @ObservationIgnored private var lastPlay: Date?
    @ObservationIgnored private var hush: Task<Void, Never>?
    @ObservationIgnored private var alertsSoon: Task<Void, Never>?

    init(store: Store? = nil) {
        let s = store ?? Store()
        self.store = s
        captain = Captain(store: s)
        courier = Courier(store: s, account: account)
        herald = Herald(owed: (UserDefaults.standard.stringArray(forKey: "untold") ?? []).compactMap(UUID.init(uuidString:)), ways: .init(
            find: { id in s.book.asks.first { $0.id == id } },
            save: { s.put($0) },
            deliver: { [weak self] in await self?.courier.deliver($0) ?? false },
            wakes: { UserDefaults.standard.bool(forKey: "wakesClaude") },
            free: { [weak self] in self?.mayLeave ?? false },
            wake: { await UIApplication.shared.open(Wake.run) },
            keep: { UserDefaults.standard.set($0.map(\.uuidString), forKey: "untold") },
            stuck: { if s.toast == nil { s.toast = .init(text: "Claude can't be told just now. It goes by itself once you're back online.") } }))
        courier.synced = { [weak self] in await self?.herald.online() }
        captain.planAlerts = { [weak self] in self?.planAlerts() }
        captain.wentOver = { [weak self] in self?.wentOver($0) }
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
        dive(block.map { Pick($0) } ?? subject.map { Pick(subject: $0) } ?? resting, minutes: minutes)
    }

    func dive(_ p: Pick, minutes: Int? = nil) {
        guard captain.dive == nil || captain.dive?.phase == .resting else { return }
        let block = store.block(p.block), part = store.isPart(p)
        descend { captain.start(block, subject: p.subject, chapter: block == nil || part ? store.chapter(p.chapter) : nil, part: part, minutes: minutes ?? store.minutes(for: p)) }
    }

    /// Landed, and going straight back down.
    func carryOn() {
        guard captain.dive?.phase == .arrived else { return }
        descend { captain.carryOn() }
    }

    func descend(_ start: () -> Void) {
        place = .now
        showsSettings = false
        showsRewards = false
        showsAir = false
        showsShop = false
        showsWardrobe = false
        aboard = false
        touched = nil
        choice = nil
        visited = nil
        world.charge = 0
        world.clampUp()
        world.drop(0.9)
        withAnimation(.smooth(duration: 0.7), start)
        if captain.dive?.free == true { world.unleash(); world.drop(1.5) }
        updateSea()
    }

    /// Time for a break you'd saved.
    func breathe(_ minutes: Int) {
        place = .now
        showsAir = false
        choice = nil
        withAnimation(.smooth(duration: 0.7)) { captain.breathe(minutes) }
        updateSea()
    }

    // MARK: How deep?

    /// No limit is something you decide each time, never where it starts.
    var usualLength: Int {
        let usual = store.settings.dialled, last = UserDefaults.standard.integer(forKey: "lastLength")
        return usual != Length.free ? usual : last > 0 ? last : 45
    }

    func begin(at minutes: Int) {
        length = minutes
        world.level = length == Length.free ? nil : Length.level(length)
        world.sliding = false
    }

    func choose() {
        guard captain.dive == nil, !sailing else { return }
        leafing = false
        let suggested = store.minutes(for: resting)
        begin(at: suggested ?? usualLength)
        withAnimation(.smooth(duration: 0.45)) { choice = Choice(suggested: suggested) }
        updateSea()
    }

    func stopChoosing() {
        withAnimation(.smooth(duration: 0.45)) { choice = nil }
        updateSea()
    }

    func go(minutes: Int? = nil) {
        guard !sailing else { return }
        dive(aim, minutes: minutes ?? length)
    }

    /// The water follows your finger.
    func slide(to level: Double) {
        let m = Length.minutes(at: level, was: length)
        world.sliding = true
        world.level = m == Length.free ? nil : level < 0 ? level * 0.35 : level
        set(m)
    }

    /// Let go: it comes to rest on the length it's nearest, and that's remembered for next time.
    func settle() {
        world.sliding = false
        world.level = length == Length.free ? nil : Length.level(length)
        guard choice?.suggested == nil else { return }
        guard length != Length.free else { return }
        UserDefaults.standard.set(length, forKey: "lastLength")
        if store.settings.dialled != length { store.update { $0.diveMinutes = length } }
    }

    func pick(_ minutes: Int) {
        set(minutes)
        settle()
    }

    /// You let go of the button before the line let go of you: no limit is lined up, and the clamps are still shut.
    func almost() {
        if choice == nil { choose() }
        if choice != nil, length != Length.free { pick(Length.free) }
    }

    /// No limit, or back to the length before it.
    func toggleLimit() {
        let last = UserDefaults.standard.integer(forKey: "lastLength")
        if length != Length.free, choice?.suggested == nil { UserDefaults.standard.set(length, forKey: "lastLength") }
        pick(length == Length.free ? choice?.suggested ?? (last > 0 ? last : 45) : Length.free)
    }

    private func set(_ m: Int) {
        guard m != length else { return }
        if m == Length.free { Feel.unbound() } else { Feel.tick() }
        length = m
        updateSea()
    }

    // MARK: Chapters

    /// Gone over once more. The time to the next one starts now, then it asks how hard it was.
    private func wentOver(_ c: Chapter) {
        let now = Date()
        withAnimation(.snappy) { store.put(c.goneOver(c.effort ?? .medium, at: now)) }
        rating = Rating(before: c, at: now)
    }

    /// How hard a chapter is, whenever you like. It doesn't mean you've finished it, or gone over it. Nothing takes it back.
    func rate(_ c: Chapter, _ e: Effort?) {
        Feel.tap(0.8)
        withAnimation(.snappy) { store.put(e.map { c.rated($0, at: Date()) } ?? c.unrated()) }
        if e == nil { store.toast = .init(text: "\(c.name) isn't rated any more, so it won't come back round.") { [weak self] in self?.store.put(c) } }
    }

    /// One of today's blocks, done. Its chapters have been gone over, as hard as you last said they were.
    func complete(_ block: Block, onward: Bool = true) {
        guard let old = store.block(block.id), old.status == .planned else { return }
        if onward, goesOn(with: old) { return }
        let before = store.chapters(in: old), now = Date()
        var b = old
        b.status = .done
        b.doneAt = now
        withAnimation(.snappy) {
            store.put(b)
            store.goneOver(before, at: now)
        }
        Feel.arrive()
        let name = store.title(b), told = tell([Tell.ticked(name, old.span, at: now)], about: [b.id])
        store.toast = .init(text: "\(name), done for today.") { [weak self] in
            self?.store.put(old)
            before.forEach { self?.store.put($0) }
            self?.untell(told, saying: [Tell.unticked(name, old.span)], about: [old.id])
        }
    }

    /// Not done after all.
    func reopen(_ block: Block) {
        guard var b = store.block(block.id), b.status == .done else { return }
        b.status = .planned
        b.doneAt = nil
        Feel.tick()
        withAnimation(.snappy) { store.put(b) }
        tell([Tell.unticked(store.title(b), b.span)], about: [b.id])
    }

    /// Lines a chapter up to be gone over again. The Dive button does the rest.
    func goOver(_ c: Chapter) {
        guard captain.dive == nil || captain.dive?.phase == .resting else { return }
        if captain.dive != nil { captain.endBreak() }
        withAnimation(.snappy) { store.again = c.id; visited = nil }
        showsSettings = false
        rating = nil
        place = .now
        updateSea()
    }

    func notToday(_ c: Chapter) {
        let later = c.notToday(at: Date(), .current)
        withAnimation(.snappy) {
            store.again = nil
            store.put(later)
        }
        store.toast = .init(text: store.left(later).map { "\(c.name) comes back up \(Words.again($0))." } ?? "\(c.name) won't come up again before the test.") { [weak self] in self?.store.put(c) }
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

    /// What you did with "Are you still here?", or with a dive that's nearly over.
    func answer(_ action: String) async {
        store.refresh()
        switch action {
        case Alerts.addTime: captain.extend()
        case Alerts.imHere: captain.stillHere()
        case Alerts.takeBreak: captain.takeBreak()
        default: return place = .now
        }
        updateSea()
        store.saveNow()
        await courier.sync()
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

    /// A pet turns a somersault, and you're reminded how you met.
    func greet(_ id: UUID) {
        world.cheer(id)
        Feel.tug()
        guard captain.dive == nil, let p = store.sea.pets.first(where: { $0.id == id }) else { return }
        withAnimation(.snappy) { store.toast = .init(text: "\(p.name). You did \(p.title) in the end, and it stayed.") }
    }

    func played() {
        let now = Date()
        if lastPlay.map({ now.timeIntervalSince($0) > 25 }) ?? true { playSince = now }
        lastPlay = now
        guard captain.dive == nil, let since = playSince, now.timeIntervalSince(since) > 30, !strays.isEmpty, !pointing else { return }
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

    /// They light up and leave, and you learn who it was.
    func spot(_ id: Int) {
        guard let s = world.startle(id) else { return }
        Feel.ping()
        withAnimation(.smooth) { spotted = s }
        forget?.cancel()
        forget = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation(.smooth) { spotted = nil }
        }
    }

    func ping() {
        guard pingReady else { return Feel.tap(0.4) }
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
        let choosing = choice != nil && place == .now && captain.dive == nil
        // While you choose, the water is already the colour of where you'd end up.
        // A dive keeps its sea until its break is over. Saved air has no dive, so no sea of its own.
        let subject: UUID?
        if let d = captain.dive, d.fromTank == nil { subject = d.subjectId } else { subject = choosing ? aim.subject : berth }
        world.realm = store.realm(subject)
        world.hue = store.realm(subject) == nil ? nil : store.colorHex(subject)
        world.depth = choosing ? Double(sea.reached(in: subject) + (length == Length.free ? 700 : Rules.metres(seconds: length * 60)))
            : Double(captain.dive.flatMap { $0.isUnderway ? $0.depth(at: captain.now) : nil } ?? sea.depth(in: subject))
        world.unbound = choosing ? length == Length.free : captain.dive.map { $0.free && $0.isUnderway } ?? false
        world.follower = captain.landing?.light.map { ($0.id, Double($0.seconds)) } ?? captain.dive.flatMap { $0.free && $0.isUnderway ? ($0.id, $0.focused(at: captain.now)) : nil }
        world.light = Daylight.at(Date(), .current)
        world.look = store.look
        switch captain.dive?.phase {
        case .down: world.mode = .diving
        case .paused: world.mode = .paused
        case .adrift: world.mode = .adrift
        case .arrived: world.mode = .arrived
        case .resting: world.mode = place == .now ? .resting : place == .plan ? .planning : .reading
        case nil: world.mode = choosing ? .choosing : place == .now ? .drifting : place == .plan ? .planning : .reading
        }
        let shaken = captain.dive.map { $0.isUnderway && $0.focused(at: captain.now) >= Double(Rules.shakesThemOff) } ?? false
        var guests = shaken ? [] : sea.strays(in: subject).map { World.Guest(id: $0.id, look: look($0.block, $0.stage), holding: $0.holding) }
        if let l = captain.landing, let id = l.stray, let b = l.block { guests = [World.Guest(id: id, look: look(b, l.session.strayPushes), holding: false)] }
        // Two at most, one each side, or there's no water left to look at. The rest still count, and the number's on the sea's button.
        if guests.count > 2 {
            let lined = guests.dropFirst(2).first { $0.id == store.chosen }
            guests = Array(guests.prefix(lined == nil ? 2 : 1)) + (lined.map { [$0] } ?? [])
        }
        world.invite(guests)
        // Everyone who stayed has grown into a hat.
        world.keep(sea.pets.prefix(max(1, 3 - guests.count)).map { World.Guest(id: $0.id, look: StrayLook(id: $0.id, stage: 3, color: store.colorHex($0.subjectId))) })
        if let l = captain.landing {
            if l.stray != nil { world.befriend(l.stray!) }
        } else {
            world.welcome(nil)
        }
        world.chosen = store.chosen
        Hum.shared.play(open && Hum.wanted, depth: world.depth)
    }

    func landed(_ l: Captain.Landing) {
        // Arriving mid-sentence doesn't lose the sentence.
        park()
        world.drop(l.plunge > 0 ? 0.5 + Double(l.session.strayPushes) * 0.3 : 0.25)
        world.welcome(l.met)
        if l.light != nil { world.unleash() }
        updateSea()
    }

    func look(_ b: Block, _ stage: Int) -> StrayLook { StrayLook(id: b.id, stage: stage, color: store.colorHex(b.subjectId)) }

    func planAlerts() {
        alertsSoon?.cancel()
        alertsSoon = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            Alerts.plan(store.blocks.map { ($0, store.title($0), store.revision($0) == nil ? nil : store.chapter($0.chapterId), store.owed($0) ?? 0) }, diving: captain.dive?.blockId, now: Date())
            captain.leakAlert()
            Alerts.clashes(store.openClashes, now: Date())
            Alerts.again(Revision.reminders(store.rated, blocks: store.book.blocks, tests: store.book.exams, schedule: store.schedule, busy: store.busy(), now: Date()), diving: captain.dive?.isUnderway == true, now: Date())
            Alerts.bedtime(Eve.nextBed(store.exams, now: Date(), calendar: .current), now: Date())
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

    /// Leaving for Shortcuts would stop the clock on a dive, and only an app on the screen may open another.
    private var mayLeave: Bool { UIApplication.shared.applicationState == .active && captain.dive?.isUnderway != true }

    /// A request you've just sent. If the Shortcut is set up, Claude is woken once the request is really there to be found.
    func wake(for ask: UUID) {
        let later = "Claude picks it up next time it looks in."
        guard UserDefaults.standard.bool(forKey: "wakesClaude"), captain.dive?.isUnderway != true else { return store.toast = .init(text: "Sent. \(later)") }
        store.toast = .init(text: "Sending, then waking Claude.")
        Task {
            guard await courier.deliver(ask) else { return store.toast = .init(text: "Couldn't send it just now. It goes by itself later, and \(later)") }
            guard mayLeave, await UIApplication.shared.open(Wake.run) else { return store.toast = .init(text: "Sent, but Shortcuts didn't open. \(later)") }
            store.toast = nil
        }
    }

    // MARK: Coming and going

    func opened() {
        // Pulling down the notifications and letting go isn't opening it.
        if !open { lookForUpdate() }
        open = true
        // Back after a while, it opens in the sea you need next.
        if let away = closedAt, Date().timeIntervalSince(away) > 15 * 60, captain.dive == nil { visited = nil }
        closedAt = nil
        captain.returned()
        store.refresh()
        captain.mind()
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
        open = false
        closedAt = Date()
        Hum.shared.play(false, depth: world.depth)
        captain.left()
        courier.close()
    }

    /// fathom://dive, dive?block=…&minutes=…, dive?chapter=…, dip, plan, log, now. The widget and LiveContainer use these.
    func follow(_ url: URL) {
        guard url.scheme?.lowercased() == "fathom" else { return }
        let c = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let id = c?.queryItems?.first { $0.name == "block" }?.value.flatMap(UUID.init(uuidString:))
        let minutes = c?.queryItems?.first { $0.name == "minutes" }?.value.flatMap(Int.init)
        store.refresh()
        switch (url.host() ?? "").lowercased() {
        case "dive":
            let over = c?.queryItems?.first { $0.name == "chapter" }?.value.flatMap(UUID.init(uuidString:))
            if let over = store.chapter(over), over.doneAt != nil { goOver(over); dive(minutes: minutes) } else { dive(store.block(id), minutes: minutes) }
        case "dip": dive(store.block(id), minutes: 5)
        case "plan": place = .plan
        case "log": place = .log
        default: place = .now
        }
        updateSea()
    }
}
