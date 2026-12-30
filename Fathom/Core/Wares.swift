import Foundation

/// Something to wear, to put on the sub, to swim along with it, or to stand in it. Hats, what's on your back, toppers, trails, lamps and
/// auras help a dive along too, see `Gear`; the rest is only for looks. Most is sold in Pinch's shop for sand dollars, and the rest turns up in the sea.
struct Ware: Identifiable, Equatable, Sendable {
    /// Only one thing at a time goes in each slot, apart from `room`: all of that is simply there once it's yours.
    enum Slot: String, Codable, CaseIterable, Sendable { case hat, face, outfit, back, paint, topper, trim, aura, trail, lamp, room }
    enum Aisle: String, CaseIterable, Sendable { case costume, sub, dive, room }

    var key: String
    var name: String
    var line: String
    var slot: Slot
    /// In sand dollars. 0 can't be bought, only found.
    var price = 0
    /// How deep all your diving has to add up to before it can turn up. Only for what's found.
    var from = 0
    /// Only drifts by in this subject's sea. `from` is then how deep that one sea has to be.
    var sea: Realm?
    var id: String { key }
    /// Rare gear: only on a dive of at least this many minutes, and never sold.
    var long: Int?
    var isFound: Bool { price == 0 }
    var isRare: Bool { long != nil }

    static func named(_ key: String?) -> Ware? { key.flatMap { byKey[$0] } }
    private static let byKey = Dictionary(uniqueKeysWithValues: all.map { ($0.key, $0) })

    static let all: [Ware] = [
        // On your head
        .init(key: "beanie", name: "Red beanie", line: "Regulation knitwear for serious ocean people.", slot: .hat, price: 15),
        .init(key: "partyhat", name: "Party hat", line: "For no reason. That's the reason.", slot: .hat, price: 20),
        .init(key: "buckethat", name: "Bucket hat", line: "Keeps the drips off.", slot: .hat, price: 25),
        .init(key: "tophat", name: "Top hat", line: "Adds thirty centimetres and a title.", slot: .hat, price: 60),
        .init(key: "jellyhat", name: "Jellyfish hat", line: "Not a real jellyfish. Probably.", slot: .hat, price: 90),
        .init(key: "souwester", name: "Yellow sou'wester", line: "Somebody lost this in a storm. Finders keepers.", slot: .hat, from: 50),
        .init(key: "kelpwreath", name: "Kelp wreath", line: "The sea made it. You only had to pick it up.", slot: .hat, from: 300),
        .init(key: "tricorn", name: "Pirate's tricorn", line: "Smells faintly of parrot.", slot: .hat, from: 900),
        .init(key: "divehelm", name: "Copper diving helmet", line: "Heavy. Heroic. Very hard to scratch your nose.", slot: .hat, from: 3_000),
        // On your face
        .init(key: "roundglasses", name: "Round glasses", line: "Makes every book look finished.", slot: .face, price: 15),
        .init(key: "shades", name: "Sunglasses", line: "There's no sun here. That isn't the point.", slot: .face, price: 25),
        .init(key: "moustache", name: "A moustache", line: "Stuck on. Mostly.", slot: .face, price: 30),
        .init(key: "snorkel", name: "Mask and snorkel", line: "Works down to about thirty centimetres.", slot: .face, price: 35),
        .init(key: "eyepatch", name: "Eyepatch", line: "Both your eyes are fine. It's a mood.", slot: .face, from: 600),
        .init(key: "monocle", name: "Monocle", line: "For reading the small print on fish.", slot: .face, from: 2_000),
        // What you've got on
        .init(key: "stripes", name: "Sailor stripes", line: "Twenty-one stripes, one for each thing you nearly did today.", slot: .outfit, price: 30),
        .init(key: "pyjamas", name: "Moon pyjamas", line: "Technically it's always night down here.", slot: .outfit, price: 40),
        .init(key: "raincoat", name: "Yellow raincoat", line: "Underwater, it's more of a statement.", slot: .outfit, price: 45),
        .init(key: "octohoodie", name: "Octopus hoodie", line: "Eight sleeves. You'll use two.", slot: .outfit, price: 80),
        .init(key: "tuxedo", name: "Penguin suit", line: "Dressed for dinner, or for the ice.", slot: .outfit, price: 120),
        .init(key: "wetsuit", name: "Wetsuit", line: "Drifted past, inflated and waving.", slot: .outfit, from: 150),
        .init(key: "captaincoat", name: "Captain's coat", line: "Gold buttons, one missing. It has a story.", slot: .outfit, from: 1_500),
        .init(key: "starsuit", name: "Suit of small lights", line: "Something down here has been sewing.", slot: .outfit, from: 5_000),
        // On your back
        .init(key: "airtank", name: "Air tank", line: "Full of breaks.", slot: .back, price: 35),
        .init(key: "cape", name: "Red cape", line: "Moves beautifully in the current.", slot: .back, price: 70),
        .init(key: "turtleshell", name: "Turtle shell", line: "Home is where you are.", slot: .back, price: 100),
        .init(key: "sharkfin", name: "Shark fin", line: "Clears a corridor.", slot: .back, from: 400),
        .init(key: "mantawings", name: "Manta wings", line: "On loan from nobody.", slot: .back, from: 2_500),
        // The hull
        .init(key: "sunny", name: "Sunny yellow", line: "Yes, like the song.", slot: .paint, price: 40),
        .init(key: "coralpaint", name: "Coral pink", line: "Camouflage, if you park by a reef.", slot: .paint, price: 40),
        .init(key: "mint", name: "Sea glass green", line: "Polished by about a hundred years of waves.", slot: .paint, price: 40),
        .init(key: "koi", name: "Koi", line: "White and orange, and very calm about it.", slot: .paint, price: 90),
        .init(key: "starry", name: "Night sky", line: "Every star hand painted. One's a crumb.", slot: .paint, price: 120),
        .init(key: "goldhull", name: "Solid gold", line: "It isn't solid. Don't tell anyone.", slot: .paint, price: 300),
        // On top of it
        .init(key: "flagtop", name: "A pirate flag", line: "Flies in any current.", slot: .topper, price: 30),
        .init(key: "periscope", name: "A periscope", line: "For looking at the ceiling of the sea.", slot: .topper, price: 35),
        .init(key: "duck", name: "A rubber duck", line: "Bigger than you'd think. Judges no one.", slot: .topper, price: 50),
        .init(key: "palm", name: "A tiny island", line: "One palm, one crab, no signal.", slot: .topper, price: 80),
        .init(key: "lighthouse", name: "A lighthouse", line: "Tells other lighthouses you're here.", slot: .topper, price: 110),
        // Round it
        .init(key: "stickers", name: "Stickers", line: "Been everywhere. Has proof.", slot: .trim, price: 25),
        .init(key: "kelpgarland", name: "Kelp garland", line: "Goes with everything green.", slot: .trim, price: 35),
        .init(key: "hulllights", name: "Hull lights", line: "The anglerfish are impressed.", slot: .trim, price: 45),
        .init(key: "sharkteeth", name: "Shark face", line: "Grins at whoever's in the way.", slot: .trim, price: 75),
        .init(key: "barnacles", name: "Barnacles and starfish", line: "They've voted. You're a reef now.", slot: .trim, from: 250),
        // Round it on a dive
        .init(key: "bubblering", name: "Bubble rings", line: "Dolphins do this for fun.", slot: .aura, price: 50),
        .init(key: "ember", name: "Fire", line: "It burns underwater. Nobody's told it.", slot: .aura, price: 90),
        .init(key: "frost", name: "Ice", line: "Snowflakes, no two alike. Checked.", slot: .aura, price: 90),
        .init(key: "storm", name: "Lightning", line: "Borrowed from an eel.", slot: .aura, price: 90),
        .init(key: "blossom", name: "Blossom", line: "Spring, at four thousand metres.", slot: .aura, price: 110),
        .init(key: "aurora", name: "Northern lights", line: "A long way south, and a long way down.", slot: .aura, price: 160),
        .init(key: "galaxy", name: "A small galaxy", line: "Two hundred stars, and you in the middle.", slot: .aura, price: 240),
        // Behind it
        .init(key: "hearts", name: "Heart bubbles", line: "The engine's fond of you.", slot: .trail, price: 40),
        .init(key: "stardust", name: "Stardust", line: "Sweeps up after itself.", slot: .trail, price: 40),
        .init(key: "musicnotes", name: "Music", line: "Leaves a tune hanging in the water.", slot: .trail, price: 45),
        .init(key: "minifish", name: "A little shoal", line: "They think you're in charge.", slot: .trail, price: 70),
        // The lamp
        .init(key: "roselamp", name: "Rose lamp", line: "Everyone looks better in it. Even the anglerfish.", slot: .lamp, price: 30),
        .init(key: "aqualamp", name: "Aqua lamp", line: "Cool, clear, and a bit mysterious.", slot: .lamp, price: 30),
        .init(key: "violetlamp", name: "Violet lamp", line: "Makes plankton feel like a disco.", slot: .lamp, price: 30),
        .init(key: "rainbowlamp", name: "Rainbow lamp", line: "Can't decide. Doesn't have to.", slot: .lamp, price: 120),
        // Inside
        .init(key: "beanbag", name: "A beanbag", line: "Getting in is easy.", slot: .room, price: 30),
        .init(key: "popcorn", name: "A popcorn cart", line: "Pops at a depth of its own choosing.", slot: .room, price: 55),
        .init(key: "rocker", name: "A seahorse rocker", line: "Rated for ages four to captain.", slot: .room, price: 60),
        .init(key: "trampoline", name: "A trampoline", line: "Mind the pipes.", slot: .room, price: 75),
        .init(key: "disco", name: "A disco ball", line: "Every fish is a dance floor.", slot: .room, price: 90),
        .init(key: "arcade", name: "An arcade machine", line: "The high score belongs to a crab.", slot: .room, price: 140),
        // Rare
        .init(key: "abysslamp", name: "Lamp from the deep", line: "Nobody lit it. It's been waiting.", slot: .lamp, from: 200, long: 30),
        .init(key: "goldtrail", name: "Spilled treasure", line: "Somewhere there's a chest with a hole in it.", slot: .trail, from: 500, long: 30),
        .init(key: "trident", name: "A golden trident", line: "The owner hasn't asked for it back. Yet.", slot: .topper, from: 1_000, long: 45),
        .init(key: "whirlpool", name: "A tame whirlpool", line: "House-trained. Mostly.", slot: .aura, from: 1_800, long: 45),
        .init(key: "comet", name: "Comet tail", line: "Passed by once in seventy-six years. You were down here.", slot: .trail, from: 3_000, long: 60),
        // Only in one subject's sea
        .init(key: "quillcap", name: "Cap with a quill", line: "For writing things down before you forget them.", slot: .hat, from: 100, sea: .stories),
        .init(key: "bookstop", name: "An open book", line: "Turns its own pages. No spoilers.", slot: .topper, from: 450, sea: .stories),
        .init(key: "paperhat", name: "Newspaper hat", line: "Yesterday's news. Still fits.", slot: .hat, from: 100, sea: .words),
        .init(key: "megaphone", name: "A megaphone", line: "Every word counts. Some count twice.", slot: .topper, from: 450, sea: .words),
        .init(key: "pagri", name: "Marigold turban", line: "Tied by an expert. Don't ask it to do it again.", slot: .hat, from: 100, sea: .verses),
        .init(key: "diya", name: "A diya", line: "A little flame that isn't bothered by the ocean.", slot: .topper, from: 450, sea: .verses),
        .init(key: "cubehat", name: "Puzzle cube hat", line: "Solved, apart from one side.", slot: .hat, from: 100, sea: .numbers),
        .init(key: "abacus", name: "An abacus", line: "Counts the bubbles.", slot: .topper, from: 450, sea: .numbers),
        .init(key: "atomhat", name: "Atom hat", line: "Mostly empty space. The hat, not you.", slot: .hat, from: 100, sea: .forces),
        .init(key: "orrery", name: "A tiny solar system", line: "The planets go round. Gravity said so.", slot: .topper, from: 450, sea: .forces),
        .init(key: "labgoggles", name: "Lab goggles", line: "Safety first, even at depth.", slot: .hat, from: 100, sea: .potions),
        .init(key: "flask", name: "A bubbling flask", line: "Don't ask what's in it. It might answer.", slot: .topper, from: 450, sea: .potions),
        .init(key: "mushroomcap", name: "Toadstool cap", line: "Grew overnight.", slot: .hat, from: 100, sea: .life),
        .init(key: "helix", name: "A spiral of DNA", line: "Instructions for a submarine, probably.", slot: .topper, from: 450, sea: .life),
        .init(key: "explorerhat", name: "Explorer's hat", line: "Has been lost in eleven countries.", slot: .hat, from: 100, sea: .maps),
        .init(key: "globe", name: "A globe", line: "Mostly blue. That's your bit.", slot: .topper, from: 450, sea: .maps),
        .init(key: "crestedhelm", name: "Crested helmet", line: "Two thousand years old. One careful owner.", slot: .hat, from: 100, sea: .ages),
        .init(key: "column", name: "A ruined column", line: "It held up a temple. Now it holds up a starfish.", slot: .topper, from: 450, sea: .ages),
        .init(key: "antennahat", name: "Antenna hat", line: "Full bars, all the way down.", slot: .hat, from: 100, sea: .signals),
        .init(key: "dish", name: "A satellite dish", line: "Listening. Nobody's said anything yet.", slot: .topper, from: 450, sea: .signals),
    ]
}

extension Ware.Slot {
    var aisle: Ware.Aisle {
        switch self {
        case .hat, .face, .outfit, .back: .costume
        case .paint, .topper, .trim: .sub
        case .aura, .trail, .lamp: .dive
        case .room: .room
        }
    }
}

/// What's on, slot by slot. An empty one is how it always was: headphones, the yellow jumper, a steel hull.
struct Look: Equatable, Sendable {
    private(set) var worn: [Ware.Slot: String] = [:]

    init(_ keys: [String] = []) { for k in keys { put(on: k) } }

    /// As it's saved: slot to key. Anything unknown, or in the wrong slot, is ignored.
    init(saved: [String: String]?) {
        for (s, k) in saved ?? [:] { if let w = Ware.named(k), w.slot.rawValue == s, w.slot != .room { worn[w.slot] = k } }
    }
    var saved: [String: String] { Dictionary(uniqueKeysWithValues: worn.map { ($0.key.rawValue, $0.value) }) }

    subscript(_ s: Ware.Slot) -> String? { worn[s] }
    func has(_ key: String) -> Bool { worn.values.contains(key) }
    mutating func put(on key: String) { if let w = Ware.named(key), w.slot != .room { worn[w.slot] = key } }
    mutating func take(off slot: Ware.Slot) { worn[slot] = nil }
    /// Without anything that isn't yours.
    func only(_ owned: Set<String>) -> Look { var l = self; l.worn = worn.filter { owned.contains($0.value) }; return l }
}

/// Something you bought. What it cost is kept with it, so a change of price later changes nothing you've already paid.
struct Purchase: SyncRow {
    static let table = "purchases"
    static var shelf: WritableKeyPath<Book, [Self]> { \.purchases }
    var id = UUID()
    var key = ""
    var price = 0
    var at = Date()
    var deletedAt: Date?
}

/// Sand dollars: one for every ten metres you've ever sunk. Like the depth itself they're worked out from the dives, so nothing
/// can lose them. Only what you've spent is written down.
enum Purse {
    static let metresEach = 10
    static func earned(_ metres: Int) -> Int { max(0, metres) / metresEach }

    /// The same thing bought on two phones is only paid for once.
    static func bought(_ rows: [Purchase]) -> [Purchase] {
        var seen: Set<String> = []
        return rows.filter { $0.deletedAt == nil }.sorted { ($0.at, $0.id.uuidString) < ($1.at, $1.id.uuidString) }.filter { seen.insert($0.key).inserted }
    }
    /// `extra` is what gear brought in on top.
    static func left(_ metres: Int, _ rows: [Purchase], extra: Int = 0) -> Int { max(0, earned(metres) + extra - bought(rows).reduce(0) { $0 + $1.price }) }
}

/// Costumes that drift past. Any dive of fifteen minutes might bring one up, and which one is decided by the dive's id, so every phone agrees.
enum Drift {
    static let chance = 0.45
    static func find(on dive: Session, reached: Int, had: Set<String>) -> Ware? {
        guard dive.focusedSeconds >= Rules.sightingNeeds else { return nil }
        let left = Ware.all.filter { $0.isFound && !$0.isRare && $0.sea == nil && $0.from <= reached && !had.contains($0.key) }.sorted { ($0.from, $0.key) < ($1.from, $1.key) }
        guard !left.isEmpty else { return nil }
        var s = Seed(dive.id)
        // Its own luck, apart from who turns up on the same dive.
        for _ in 0..<7 { _ = s.unit() }
        // The first long dive always brings something, so you know it can.
        guard had.isEmpty || s.unit() < chance * (1 + Double(dive.gear?.luck ?? 0) / 100) else { return nil }
        return s.pick(left)
    }

    /// Something that only drifts by in this sea, which comes before anything else. The hat turns up as soon as it's deep enough there.
    static func find(on dive: Session, in sea: Realm, depth: Int, had: Set<String>) -> Ware? {
        guard dive.focusedSeconds >= Rules.sightingNeeds else { return nil }
        let home = Ware.all.filter { $0.sea == sea }
        guard let w = home.first(where: { $0.from <= depth && !had.contains($0.key) }) else { return nil }
        var s = Seed(dive.id)
        for _ in 0..<11 { _ = s.unit() }
        return w == home.first || s.unit() < 0.6 * (1 + Double(dive.gear?.luck ?? 0) / 100) ? w : nil
    }

    /// Rare gear, on long dives: the longer and deeper, the better. Only since gear began, so nothing found before then changes.
    /// The first dive that could bring some always does.
    static func rare(on dive: Session, reached: Int, had: Set<String>) -> Ware? {
        guard let g = dive.gear else { return nil }
        let all = Ware.all.filter(\.isRare), left = all.filter { $0.from <= reached && ($0.long ?? 0) * 60 <= dive.focusedSeconds && !had.contains($0.key) }
        guard let best = left.max(by: { ($0.from, $0.key) < ($1.from, $1.key) }) else { return nil }
        var s = Seed(dive.id)
        for _ in 0..<17 { _ = s.unit() }
        return !all.contains { had.contains($0.key) } || s.unit() < 0.18 * (1 + Double(g.luck) / 100) ? best : nil
    }
}
