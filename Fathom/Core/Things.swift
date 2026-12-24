import Foundation

/// Something that lives in the sub. Furniture turns up by itself as you get deeper, treasures are hidden aboard and have to
/// be found, and keepsakes come from the wrecks of tests you've sat. None of it can be bought.
struct Thing: Identifiable, Equatable, Sendable {
    enum Kind: Sendable { case furniture, treasure, keepsake }
    var key: String
    var name: String
    var line: String
    var kind: Kind
    /// How deep all your diving has to add up to before it's there. 0 for keepsakes.
    var from = 0
    var id: String { key }

    static func named(_ key: String) -> Thing? { all.first { $0.key == key } }
    static let all = furniture + treasures + keepsakes

    static let furniture: [Thing] = [
        .init(key: "mug", name: "A mug", line: "Always warm. Nobody asks how.", kind: .furniture, from: 60),
        .init(key: "plant", name: "A plant", line: "Thrives on lamplight and gossip.", kind: .furniture, from: 200),
        .init(key: "lights", name: "Fairy lights", line: "Every deep sea needs its own stars.", kind: .furniture, from: 400),
        .init(key: "radio", name: "A radio", line: "Picks up whales, mostly.", kind: .furniture, from: 700),
        .init(key: "cat", name: "The cat", line: "Came with the sub, apparently. Watches the fish.", kind: .furniture, from: 1_000),
        .init(key: "rug", name: "A rug", line: "Ties the whole submarine together.", kind: .furniture, from: 1_400),
        .init(key: "gramophone", name: "A gramophone", line: "Three records. Two are the same.", kind: .furniture, from: 2_000),
        .init(key: "telescope", name: "A telescope", line: "Nothing to see down here. Wonderful nothing.", kind: .furniture, from: 2_700),
        .init(key: "hammock", name: "A hammock", line: "For thinking with your eyes closed.", kind: .furniture, from: 3_500),
        .init(key: "globe", name: "A globe", line: "Mostly blue, when you look properly.", kind: .furniture, from: 4_500),
        .init(key: "lava", name: "A lava lamp", line: "Technically a very small volcano.", kind: .furniture, from: 6_000),
        .init(key: "piano", name: "A tiny piano", line: "How it got through the hatch is private.", kind: .furniture, from: 8_000),
        .init(key: "helmet", name: "A golden helmet", line: "For someone who has been to the bottom of the map.", kind: .furniture, from: 10_935),
    ]

    static let treasures: [Thing] = [
        .init(key: "compass", name: "A brass compass", line: "Points north, and a little bit at the biscuits.", kind: .treasure, from: 100),
        .init(key: "shell", name: "A spiral shell", line: "Hold it up and you hear the kettle.", kind: .treasure, from: 300),
        .init(key: "coin", name: "A silver coin", line: "Heads is a king nobody remembers.", kind: .treasure, from: 550),
        .init(key: "pearl", name: "A pearl", line: "An oyster's idea of making the best of it.", kind: .treasure, from: 850),
        .init(key: "shipbottle", name: "A ship in a bottle", line: "In a ship in the sea. Best not to think about it.", kind: .treasure, from: 1_200),
        .init(key: "map", name: "Half a map", line: "The useful half is somewhere else.", kind: .treasure, from: 1_700),
        .init(key: "spyglass", name: "A spyglass", line: "Makes far things near. No help with Mondays.", kind: .treasure, from: 2_300),
        .init(key: "tooth", name: "A giant tooth", line: "The owner is not expected back.", kind: .treasure, from: 3_000),
        .init(key: "idol", name: "A small stone fish", line: "Somebody loved it once. Now you do.", kind: .treasure, from: 3_800),
        .init(key: "ruby", name: "A red stone", line: "Glows faintly when you've had a good day.", kind: .treasure, from: 5_000),
        .init(key: "clock", name: "A stopped clock", line: "Says twenty past. Refuses to say of what.", kind: .treasure, from: 6_500),
        .init(key: "crown", name: "A coral crown", line: "Fits. Suspicious.", kind: .treasure, from: 8_500),
        .init(key: "star", name: "A fallen star", line: "It had further to go than you did.", kind: .treasure, from: 10_500),
    ]

    static let keepsakes: [Thing] = [
        .init(key: "bell", name: "The ship's bell", line: "Rings once for every paper you've handed in.", kind: .keepsake),
        .init(key: "wheel", name: "The ship's wheel", line: "Somebody steered through all of that. It was you.", kind: .keepsake),
        .init(key: "lantern", name: "A green lantern", line: "Still had a little light left in it.", kind: .keepsake),
        .init(key: "teacup", name: "An unbroken teacup", line: "Survived. So did you.", kind: .keepsake),
        .init(key: "sextant", name: "A sextant", line: "For finding where you are, once you know where you've been.", kind: .keepsake),
        .init(key: "musicbox", name: "A music box", line: "Plays the first half of something lovely.", kind: .keepsake),
        .init(key: "anchor", name: "A little anchor", line: "Too small to hold anything but papers.", kind: .keepsake),
        .init(key: "hat", name: "The captain's hat", line: "Promoted.", kind: .keepsake),
        .init(key: "key", name: "An iron key", line: "The door is gone. The key kept its shape.", kind: .keepsake),
        .init(key: "flag", name: "A faded flag", line: "Nobody surrendered. It just got wet.", kind: .keepsake),
        .init(key: "figurehead", name: "A figurehead", line: "Has seen everything, and is keeping it quiet.", kind: .keepsake),
        .init(key: "quill", name: "A pen that still writes", line: "One less thing to pack.", kind: .keepsake),
    ]

    // MARK: What's aboard

    static func furniture(at reached: Int) -> [Thing] { furniture.filter { $0.from <= reached } }

    /// Hidden somewhere in the sub, waiting to be found.
    static func hidden(at reached: Int, _ finds: [Find]) -> [Thing] {
        let have = Set(finds.filter { $0.deletedAt == nil && $0.kind == .treasure }.map(\.key))
        return treasures.filter { $0.from <= reached && !have.contains($0.key) }
    }

    /// Found already, treasures and keepsakes, in the order they turned up.
    static func found(_ finds: [Find]) -> [(find: Find, thing: Thing)] {
        finds.filter { $0.deletedAt == nil && $0.kind != .party }.sorted { ($0.at, $0.id.uuidString) < ($1.at, $1.id.uuidString) }.compactMap { f in named(f.key).map { (f, $0) } }
    }

    /// What lies in a test's wreck. The same test always has the same one, whichever phone looks, and you don't get two alike
    /// until you've had one of each.
    static func keepsake(for test: UUID, _ finds: [Find]) -> Thing {
        let have = finds.filter { $0.deletedAt == nil && $0.kind == .keepsake }
        if let f = have.first(where: { $0.testId == test }), let t = named(f.key) { return t }
        let least = keepsakes.map { k in have.filter { $0.key == k.key }.count }.min() ?? 0
        var s = Seed(test)
        return s.pick(keepsakes.filter { k in have.filter { $0.key == k.key }.count == least })
    }
}
