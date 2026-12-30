import Foundation

/// What the things you wear do for a dive. One of each kind goes on, and it grows from level 1 to 5 with the time you've focused in it.
/// Everything a dive's gear did is written down with the dive, so changing hats later changes nothing that's been.
enum Gear {
    enum Perk: String, CaseIterable, Sendable {
        /// Metres on top for the time focused; sand dollars on top; minutes on the break; how much less strays pull; how much more often
        /// things turn up; and metres on top for the time after the first half hour.
        case sink, coins, air, calm, luck, deep
    }

    static func perk(_ s: Ware.Slot) -> Perk? {
        switch s {
        case .trail: .sink
        case .hat: .coins
        case .back: .air
        case .topper: .calm
        case .lamp: .luck
        case .aura: .deep
        case .face, .outfit, .paint, .trim, .room: nil
        }
    }

    /// At level 1. In per cent, apart from air, which is in minutes.
    private static let base: [String: Int] = [
        "hearts": 8, "stardust": 10, "musicnotes": 11, "minifish": 14, "goldtrail": 17, "comet": 20,
        "beanie": 6, "partyhat": 7, "buckethat": 8, "tophat": 15, "jellyhat": 18, "souwester": 10, "kelpwreath": 12, "tricorn": 16, "divehelm": 22,
        "airtank": 2, "sharkfin": 2, "cape": 3, "turtleshell": 3, "mantawings": 4,
        "flagtop": 25, "periscope": 26, "duck": 30, "palm": 34, "lighthouse": 38, "trident": 45,
        "roselamp": 10, "aqualamp": 10, "violetlamp": 10, "rainbowlamp": 20, "abysslamp": 30,
        "bubblering": 12, "ember": 20, "frost": 20, "storm": 20, "blossom": 22, "aurora": 26, "galaxy": 32, "whirlpool": 36,
    ]

    static let top = 5
    /// Minutes focused in something before it's level 1, 2, 3, 4 and 5.
    static let steps = [0, 60, 180, 360, 600]
    static func level(seconds: Int) -> Int { max(1, steps.filter { seconds >= $0 * 60 }.count) }
    /// How long until the next level, in minutes. Nothing at the top.
    static func toNext(seconds: Int) -> Int? { steps.first { seconds < $0 * 60 }.map { $0 - seconds / 60 } }

    /// Twice as good at level 5 as at level 1.
    static func power(_ w: Ware, level: Int) -> Int {
        guard perk(w.slot) != nil else { return 0 }
        // What only drifts by in one sea is all as good as each other.
        let b = base[w.key] ?? (w.slot == .hat ? 14 : 32)
        return Int((Double(b) * (1 + 0.25 * Double(max(1, min(top, level)) - 1))).rounded())
    }

    // MARK: Sets

    struct Kin: Equatable, Sendable { var name: String, keys: Set<String> }
    /// Any three from one of these go together.
    static let sets = [
        Kin(name: "Pirate", keys: ["tricorn", "eyepatch", "captaincoat", "flagtop", "goldtrail", "sharkteeth"]),
        Kin(name: "Storm", keys: ["souwester", "raincoat", "storm", "lighthouse", "trident", "whirlpool"]),
        Kin(name: "Party", keys: ["partyhat", "shades", "musicnotes", "rainbowlamp", "stickers", "duck"]),
        Kin(name: "Starlight", keys: ["starsuit", "starry", "stardust", "galaxy", "violetlamp", "comet"]),
        Kin(name: "Reef", keys: ["kelpwreath", "kelpgarland", "barnacles", "coralpaint", "bubblering", "turtleshell", "minifish"]),
        Kin(name: "Black tie", keys: ["tophat", "monocle", "moustache", "tuxedo", "goldhull", "frost"]),
        Kin(name: "Old salt", keys: ["divehelm", "wetsuit", "airtank", "periscope", "snorkel", "abysslamp"]),
        Kin(name: "Sweetheart", keys: ["hearts", "roselamp", "blossom", "coralpaint", "cape", "pyjamas"]),
    ]
    static let match = 3, matched = 5
    static func set(_ worn: Set<String>) -> Kin? { sets.first { $0.keys.intersection(worn).count >= match } }

    /// However much is on, never more than this on top, in per cent.
    static let most = 50, calmest = 75

    /// Everything that's on, added up. A dive takes this down with it.
    struct Kit: Codable, Equatable, Sendable {
        var worn: [String] = []
        var sink = 0, coins = 0, air = 0, calm = 0, luck = 0, deep = 0

        init() {}

        /// `time` is how many seconds you've focused in each thing.
        init(_ look: Look, time: [String: Int]) {
            worn = look.worn.values.sorted()
            for k in worn {
                guard let w = Ware.named(k), let p = Gear.perk(w.slot) else { continue }
                let n = Gear.power(w, level: Gear.level(seconds: time[k] ?? 0))
                switch p {
                case .sink: sink += n
                case .coins: coins += n
                case .air: air += n
                case .calm: calm += n
                case .luck: luck += n
                case .deep: deep += n
                }
            }
            if Gear.set(Set(worn)) != nil { sink += Gear.matched; coins += Gear.matched }
            calm = min(Gear.calmest, calm)
        }

        /// Metres on top. Only time spent focusing counts, never a bonus.
        func metres(seconds: Int) -> Int {
            let whole = Double(Rules.metres(seconds: seconds)), long = Double(Rules.metres(seconds: max(0, seconds - Gear.long)))
            return Int(min(whole * Double(Gear.most) / 100, (whole * Double(sink) + long * Double(deep)) / 100).rounded())
        }

        /// Sand dollars on top, less room for the ones the extra metres bring by themselves.
        func dollars(seconds: Int) -> Int {
            let whole = Double(Rules.metres(seconds: seconds)) / Double(Purse.metresEach), own = Double(metres(seconds: seconds)) / Double(Purse.metresEach)
            return Int(max(0, min(whole * Double(coins) / 100, whole * Double(Gear.most) / 100 - own)).rounded())
        }

        /// Minutes on the break. A quick dip doesn't earn any.
        func minutes(seconds: Int) -> Int { seconds >= Rules.sightingNeeds ? air : 0 }

        func haul(seconds: Int) -> Haul { Haul(worn: worn, m: metres(seconds: seconds), dollars: dollars(seconds: seconds), air: minutes(seconds: seconds), luck: luck) }
    }
    static let long = 30 * 60
    /// Animals come by on shorter dives with a lamp on.
    static let lampNeeds = 10 * 60

    /// What the gear did on one dive, kept with it.
    struct Haul: Codable, Equatable, Sendable {
        var worn: [String] = []
        /// Part of the dive's `bonusM` already.
        var m = 0
        var dollars = 0, air = 0, luck = 0
        /// What brought the metres, for saying so.
        func names(_ p: [Perk]) -> [String] { worn.compactMap(Ware.named).filter { w in Gear.perk(w.slot).map(p.contains) ?? false }.map(\.name) }
    }
}
