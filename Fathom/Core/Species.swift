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

    /// Someone who lives at this depth. New faces first.
    static func sighting(at depth: Int, seed: Seed, seen: Set<String>) -> Species? {
        let here = all.filter { depth >= $0.from && depth <= $0.to }
        let fresh = here.filter { !seen.contains($0.name) }
        var s = seed
        let pool = fresh.isEmpty ? here : fresh
        return pool.isEmpty ? nil : s.pick(pool)
    }
}
