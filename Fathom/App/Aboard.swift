import SwiftUI

/// Going aboard and coming back out. Only from the first screen, and only while no dive or break is on.
extension Ship {
    var canBoard: Bool { captain.dive == nil && place == .now && choice == nil && !aboard && !sailing }

    private static var clock: Double { Date().timeIntervalSinceReferenceDate }

    /// The sea closes in on the window, and the window turns into the room behind it.
    func goAboard() {
        guard canBoard else { return }
        UserDefaults.standard.set(true, forKey: "beenAboard")
        stock()
        cabin.settleIn()
        within = false
        hatch = Hatch()
        hatch.go(1, at: Self.clock, calm: UIAccessibility.isReduceMotionEnabled)
        aboard = true
        Feel.latch()
        crossing?.cancel()
        let long = hatch.length
        crossing = Task { [weak self] in
            try? await Task.sleep(for: .seconds(long))
            guard !Task.isCancelled, let self, self.aboard, self.hatch.to == 1 else { return }
            self.within = true
            #if DEBUG
            if Demo.on, let d = Int(ProcessInfo.processInfo.environment["FATHOM_DECK"] ?? "") { self.cabin.climb(to: d) }
            #endif
        }
    }

    func goAshore() {
        guard aboard, hatch.to == 1 else { return }
        within = false
        hatch.go(0, at: Self.clock, calm: UIAccessibility.isReduceMotionEnabled)
        Feel.latch()
        crossing?.cancel()
        let long = hatch.length
        crossing = Task { [weak self] in
            try? await Task.sleep(for: .seconds(long))
            guard !Task.isCancelled, let self, self.aboard, self.hatch.to == 0 else { return }
            self.aboard = false
        }
    }

    /// Into the aquarium for a break. The same break always finds you sitting the same way, and the next one never does.
    func settleDown(for id: UUID) {
        let d = UserDefaults.standard, last = d.string(forKey: "lounge").flatMap(Lounge.init(rawValue:)), again = d.string(forKey: "loungeBreak") == id.uuidString
        let how = again ? last ?? .crossed : Lounge.next(after: last, id)
        d.set(how.rawValue, forKey: "lounge")
        d.set(id.uuidString, forKey: "loungeBreak")
        stock()
        cabin.rest(how, there: again || UIAccessibility.isReduceMotionEnabled)
    }

    /// Puts everyone and everything where it belongs.
    func stock() {
        let sea = store.sea, finds = store.finds
        cabin.depth = Double(sea.depth)
        cabin.daylight = world.light.sun
        cabin.look = store.look
        cabin.bought = store.boughtRooms
        cabin.met = sea.met
        cabin.furnish(Thing.furniture(at: sea.reached).map(\.key))
        cabin.hide(Thing.hidden(at: sea.reached, finds).map(\.key))
        var had: Set<String> = []
        let all = Thing.found(finds).filter { $0.find.kind == .keepsake || had.insert($0.thing.key).inserted }
        func shelf(_ k: Find.Kind) -> [Cabin.Trinket] { all.filter { $0.find.kind == k }.map { Cabin.Trinket(id: $0.find.id.uuidString, key: $0.thing.key) } }
        cabin.shelve(treasures: shelf(.treasure), keepsakes: shelf(.keepsake))
        cabin.hang(Light.all(store.book.sessions))
        cabin.invite(guests)
    }

    /// The newest pets, and ten of the animals you've met. The ten change from day to day, so everyone gets a turn.
    private var guests: [Cabin.Guest] {
        let sea = store.sea
        let pets = sea.pets.prefix(8).map { Cabin.Guest(id: $0.id.uuidString, who: .pet(StrayLook(id: $0.id, stage: 3, color: store.colorHex($0.subjectId)))) }
        var met = sea.met
        if met.count > 10 {
            let day = Int(Calendar.current.startOfDay(for: Date()).timeIntervalSinceReferenceDate / 86_400), n = ((day * 7) % met.count + met.count) % met.count
            met = Array((met[n...] + met[..<n]).prefix(10))
        }
        // Nobody yet? Somebody always comes to look at a light.
        if pets.isEmpty, met.isEmpty { met = Array(Species.all.prefix(1)) }
        return pets + met.map { Cabin.Guest(id: $0.name, who: .animal($0)) }
    }

    /// A minute of breathing with somebody. From anywhere: a sheet that's in the way goes first, or nothing would come up.
    func calm(with creature: CreatureView.Kind, name: String) {
        let next = Calm(creature: creature, name: name)
        let busy = showsSettings || showsRewards || showsAir || showsShop || showsWardrobe || asking != nil || debriefing != nil
        guard busy else { return calming = next }
        showsSettings = false
        showsRewards = false
        showsAir = false
        showsShop = false
        showsWardrobe = false
        asking = nil
        debriefing = nil
        Task {
            try? await Task.sleep(for: .milliseconds(650))
            calming = next
        }
    }
}
