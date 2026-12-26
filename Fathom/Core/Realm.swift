import Foundation

/// Every subject has a sea of its own, and each kind of sea has its own scene, animals and things to find. Which one a subject gets
/// is worked out from its name, so nothing is stored and every phone agrees.
enum Realm: String, CaseIterable, Sendable {
    case stories, words, verses, numbers, forces, potions, life, maps, ages, signals

    var name: String {
        switch self {
        case .stories: "Story Sea"
        case .words: "Chatter Sea"
        case .verses: "Lantern Sea"
        case .numbers: "Spiral Sea"
        case .forces: "Orbit Sea"
        case .potions: "Potion Sea"
        case .life: "Kelp Sea"
        case .maps: "Compass Sea"
        case .ages: "Sunken City"
        case .signals: "Signal Sea"
        }
    }

    /// What starts a word in the subject's name. Looked through in order, so "Eng Lang" is words and plain "English" is stories.
    private static let signs: [(Realm, [String])] = [
        (.stories, ["lit"]), (.words, ["lang", "grammar", "french", "spanish", "german", "italian", "japanese", "mandarin", "chinese", "arabic", "latin"]),
        (.verses, ["hindi", "sanskrit", "marathi", "gujarati", "tamil", "telugu", "kannada", "malayalam", "bengali", "punjabi", "urdu", "music", "art", "poet"]),
        (.numbers, ["math", "algebra", "geometry", "stat", "calculus", "account", "econ", "commerc"]), (.forces, ["phys", "mechanic", "engineer"]), (.potions, ["chem"]),
        (.life, ["bio", "botan", "zoo", "psych", "environment", "evs"]), (.maps, ["geo"]), (.ages, ["hist", "civic", "politic", "social", "religio", "philos"]),
        (.signals, ["comput", "ict", "program", "coding", "robot", "ai", "informat", "tech"]), (.stories, ["eng", "read", "writ"]), (.life, ["science"]),
    ]

    /// A subject nobody has thought of gets the next one along, by its place in the list.
    static func of(_ subject: String, place: Int = 0) -> Realm {
        let words = subject.lowercased().split { !$0.isLetter }.map(String.init)
        for (r, starts) in signs where words.contains(where: { w in starts.contains { $0.count < 3 ? w == $0 : w.hasPrefix($0) } }) { return r }
        return allCases[((place % allCases.count) + allCases.count) % allCases.count]
    }

    /// The seas opened on this day. Dives before it count for how deep each one is, but nobody missed anything that lives there.
    static let opened = Date(timeIntervalSince1970: 1_798_243_200)
}
