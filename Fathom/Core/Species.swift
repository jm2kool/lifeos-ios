import Foundation

enum BodyPlan: String, Codable, Sendable, CaseIterable { case jelly, fish, eel, octopus, ray, squid }

/// Real animals, met at the depths they really live at.
struct Species: Equatable, Sendable {
    var name: String
    var plan: BodyPlan
    var from: Int
    var to: Int
    var color: String
    var fact: String
    /// Only met in this subject's sea. The depths are that sea's own.
    var sea: Realm? = nil

    static let all: [Species] = [
        .init(name: "Moon jelly", plan: .jelly, from: 0, to: 700, color: "#B9D8FF", fact: "No brain, no heart, 500 million years of doing fine."),
        .init(name: "Manta ray", plan: .ray, from: 0, to: 900, color: "#7FA8D9", fact: "Has the biggest brain of any fish."),
        .init(name: "Lanternfish", plan: .fish, from: 100, to: 1_300, color: "#8DF0FF", fact: "Swims up a kilometre every night for dinner, then back."),
        .init(name: "Comb jelly", plan: .jelly, from: 150, to: 1_600, color: "#C9A7FF", fact: "Rows by scattering rainbows."),
        .init(name: "Hatchetfish", plan: .fish, from: 200, to: 1_500, color: "#D5E4F2", fact: "Lights its own belly to erase its shadow."),
        .init(name: "Firefly squid", plan: .squid, from: 200, to: 1_200, color: "#5FB4FF", fact: "Every arm ends in a blue lamp."),
        .init(name: "Barreleye", plan: .fish, from: 600, to: 1_800, color: "#9BFFC9", fact: "Looks up through the top of its own see-through head."),
        .init(name: "Strawberry squid", plan: .squid, from: 500, to: 2_000, color: "#FF8B9E", fact: "One big eye for looking up, one small one for looking down."),
        .init(name: "Glass octopus", plan: .octopus, from: 700, to: 2_300, color: "#D7F3FF", fact: "Almost entirely see-through, apart from the thinking parts."),
        .init(name: "Atolla jelly", plan: .jelly, from: 1_000, to: 4_000, color: "#FF6F7D", fact: "When grabbed, it lights up like a burglar alarm."),
        .init(name: "Vampire squid", plan: .octopus, from: 900, to: 3_000, color: "#E0566B", fact: "Eats falling dust. Named by someone dramatic."),
        .init(name: "Gulper eel", plan: .eel, from: 1_000, to: 3_000, color: "#A08BFF", fact: "Mostly mouth."),
        .init(name: "Anglerfish", plan: .fish, from: 1_000, to: 4_000, color: "#FFC46B", fact: "Carries its own reading lamp."),
        .init(name: "Stoplight loosejaw", plan: .eel, from: 1_000, to: 4_000, color: "#FF5E4D", fact: "Has a red torch that almost nobody else down here can see."),
        .init(name: "Dumbo octopus", plan: .octopus, from: 2_500, to: 7_000, color: "#FFB3A0", fact: "Flies with its ears."),
        .init(name: "Bigfin squid", plan: .squid, from: 2_800, to: 6_300, color: "#C6D2E8", fact: "Only a couple of dozen sightings, ever. Plus yours."),
        .init(name: "Tripod fish", plan: .fish, from: 1_000, to: 4_700, color: "#CFE3C4", fact: "Stands on stilts and waits. Patience as a career."),
        .init(name: "Abyssal grenadier", plan: .fish, from: 2_000, to: 6_500, color: "#8BA2C4", fact: "Finds its dinner in the dark by smell."),
        .init(name: "Deep-sea skate", plan: .ray, from: 1_200, to: 4_000, color: "#9DB0C9", fact: "Its eggs can take years to hatch. No rush."),
        .init(name: "Cusk eel", plan: .eel, from: 5_200, to: 8_400, color: "#E6D9C2", fact: "Long held the record for the deepest fish."),
        .init(name: "Trench snailfish", plan: .fish, from: 6_000, to: 8_300, color: "#FFC9DC", fact: "Soft, pink, and top predator down here."),
        .init(name: "Hadal jelly", plan: .jelly, from: 6_800, to: 11_200, color: "#FFD98A", fact: "Hangs perfectly still in the dark, arms out."),
        .init(name: "Unnamed, long", plan: .eel, from: 9_000, to: .max, color: "#8FFFE0", fact: "Not in any book. Yours to name."),
        .init(name: "Unnamed, round", plan: .octopus, from: 9_800, to: .max, color: "#E8B8FF", fact: "Looked at you for a while. Then went on with its evening."),
    ]

    /// Two for each sea. The first is there from the start, the second a bit further down.
    static let natives: [Species] = [
        .init(name: "Narwhal", plan: .fish, from: 0, to: .max, color: "#B9C8E8", fact: "That horn is a tooth. People once sold them as unicorns'.", sea: .stories),
        .init(name: "Sperm whale", plan: .fish, from: 250, to: .max, color: "#8E9BC9", fact: "Moby-Dick was one. It has the biggest brain there is.", sea: .stories),
        .init(name: "Pistol shrimp", plan: .fish, from: 0, to: .max, color: "#FF9A8A", fact: "Snaps one claw so fast that the bubble flashes and bangs.", sea: .words),
        .init(name: "Humpback whale", plan: .fish, from: 250, to: .max, color: "#8FB3D9", fact: "Learns new songs from its neighbours.", sea: .words),
        .init(name: "Olive ridley turtle", plan: .ray, from: 0, to: .max, color: "#A9C77E", fact: "Comes ashore in Odisha to nest, thousands at a time.", sea: .verses),
        .init(name: "Peacock mantis shrimp", plan: .fish, from: 250, to: .max, color: "#4FE0B0", fact: "Dressed for a wedding. Punches like a bullet.", sea: .verses),
        .init(name: "Chambered nautilus", plan: .fish, from: 0, to: .max, color: "#FFC79A", fact: "Adds a room to its shell as it grows, in a perfect spiral.", sea: .numbers),
        .init(name: "Sunflower sea star", plan: .octopus, from: 250, to: .max, color: "#FFA94D", fact: "Starts with five arms and keeps counting, up to about twenty-four.", sea: .numbers),
        .init(name: "Archerfish", plan: .fish, from: 0, to: .max, color: "#D8E6A8", fact: "Shoots down insects with a jet of water, and allows for how light bends.", sea: .forces),
        .init(name: "Torpedo ray", plan: .ray, from: 250, to: .max, color: "#8FC7FF", fact: "Makes its own electricity. Doctors in ancient Rome used it for headaches.", sea: .forces),
        .init(name: "Blue sea dragon", plan: .fish, from: 0, to: .max, color: "#6FA0FF", fact: "Eats stinging things and saves the stings for later.", sea: .potions),
        .init(name: "Blue-ringed octopus", plan: .octopus, from: 250, to: .max, color: "#FFD98A", fact: "Golf-ball small. The rings mean leave me alone, and they mean it.", sea: .potions),
        .init(name: "Leafy seadragon", plan: .octopus, from: 0, to: .max, color: "#C9D96A", fact: "Looks like seaweed. The dads carry the eggs.", sea: .life),
        .init(name: "Immortal jellyfish", plan: .jelly, from: 250, to: .max, color: "#FF9FB0", fact: "When life gets too much, it turns back into a baby and starts again.", sea: .life),
        .init(name: "Green turtle", plan: .ray, from: 0, to: .max, color: "#7FCB9A", fact: "Finds its way home by feeling the Earth's magnetic field.", sea: .maps),
        .init(name: "Whale shark", plan: .fish, from: 250, to: .max, color: "#7FA6C9", fact: "The biggest fish there is, with a map of spots all its own.", sea: .maps),
        .init(name: "Horseshoe crab", plan: .ray, from: 0, to: .max, color: "#C99A6B", fact: "Older than the dinosaurs, and hasn't changed its mind since.", sea: .ages),
        .init(name: "Coelacanth", plan: .fish, from: 250, to: .max, color: "#7F9BE0", fact: "Everyone thought it died out with the dinosaurs. It turned up in 1938.", sea: .ages),
        .init(name: "Bottlenose dolphin", plan: .fish, from: 0, to: .max, color: "#A9C4DA", fact: "Sees with sound, and has a whistle that works like a name.", sea: .signals),
        .init(name: "Cuttlefish", plan: .fish, from: 250, to: .max, color: "#E0A8FF", fact: "Its skin is a screen, and it can't see the colours on it.", sea: .signals),
    ]
    /// Everyone there is.
    static let every = all + natives

    /// Someone who only lives in this sea and hasn't been met. The first comes on your first good dive there, the next takes some luck.
    static func native(of sea: Realm, at depth: Int, seed: Seed, seen: Set<String>, luck more: Int = 0) -> Species? {
        let home = natives.filter { $0.sea == sea }
        guard let s = home.first(where: { depth >= $0.from && !seen.contains($0.name) }) else { return nil }
        var luck = seed
        for _ in 0..<3 { _ = luck.unit() }
        return s == home.first || luck.unit() < 0.6 * (1 + Double(more) / 100) ? s : nil
    }

    /// Someone who lives at this depth. New faces first.
    static func sighting(at depth: Int, seed: Seed, seen: Set<String>) -> Species? {
        let here = all.filter { depth >= $0.from && depth <= $0.to }
        let fresh = here.filter { !seen.contains($0.name) }
        var s = seed
        let pool = fresh.isEmpty ? here : fresh
        return pool.isEmpty ? nil : s.pick(pool)
    }
}
