import Foundation

/// Sand dollars, what they've bought, and what's on.
extension Store {
    var sandDollars: Int { Purse.left(sea.reached, book.purchases, extra: sea.extraDollars) }
    /// What everything that's on adds up to.
    var kit: Gear.Kit { Gear.Kit(look, time: sea.worn) }
    func level(_ w: Ware) -> Int { Gear.level(seconds: sea.worn[w.key] ?? 0) }

    /// Everything that's yours, bought or drifted in, by key.
    var owned: Set<String> { Set(Purse.bought(book.purchases).map(\.key)).union(sea.washedUp.map(\.key)) }

    /// What's on you, the sub and the dive.
    var look: Look { Look(saved: settings.look).only(owned) }

    /// The things from the shop that stand in the sub.
    var boughtRooms: Set<String> { owned.filter { Ware.named($0)?.slot == .room } }

    // These change what's saved, not `look`: something bought on another phone may be on before it's heard of here.
    func wear(_ key: String) {
        var l = Look(saved: settings.look)
        l.put(on: key)
        wear(l)
    }

    func takeOff(_ slot: Ware.Slot) {
        var l = Look(saved: settings.look)
        l.take(off: slot)
        wear(l)
    }

    /// All of it at once.
    func wear(_ look: Look) { update { $0.look = look.saved } }

    /// How many more metres until there are enough sand dollars. 0 when there are.
    func metres(until w: Ware) -> Int {
        let short = w.price - sandDollars
        return short <= 0 ? 0 : short * Purse.metresEach - sea.reached % Purse.metresEach
    }

    /// Pays for it and puts it on. False if it can't be bought, is yours already, or costs too much.
    @discardableResult
    func buy(_ w: Ware) -> Bool {
        guard !w.isFound, !owned.contains(w.key), sandDollars >= w.price else { return false }
        put(Purchase(key: w.key, price: w.price))
        if w.slot != .room { wear(w.key) }
        return true
    }
}
