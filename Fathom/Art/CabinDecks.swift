import Foundation

/// The sub has three decks, each as tall as the screen: 0 is up top (the garden, the shop and the dressing room), 1 is where you
/// live, 2 is down below (the engines, the aquarium and the moon pool). Every deck uses the same measurements as `CabinRooms`:
/// x along the sub, y from 0 at the ceiling to 852, walls down to 640 and the floor from there to 768.
enum CabinDecks {
    static let top = 0, home = 1, below = 2
    /// How far each one reaches, end to end.
    static let spans: [ClosedRange<Double>] = [260...1760, 0...CabinRooms.width, 760...2560]
    static func walk(_ deck: Int) -> (x: ClosedRange<Double>, y: ClosedRange<Double>) { ((spans[deck].lowerBound + 62)...(spans[deck].upperBound - 62), 676.0...736.0) }
    static func air(_ deck: Int) -> (x: ClosedRange<Double>, y: ClosedRange<Double>) { ((spans[deck].lowerBound + 60)...(spans[deck].upperBound - 60), 215.0...585.0) }

    // MARK: Rooms on the new decks

    static let garden = 260.0...760.0, shop = 760.0...1260.0, dressing = 1260.0...1760.0
    static let engines = 760.0...1180.0, aquarium = 1180.0...1880.0, pool = 1880.0...2560.0
    /// The big window in the aquarium. It's all glass, with the fish you've met behind it.
    static let glass = (x: 1236.0...1824.0, y: 150.0...606.0)
    /// Where you settle down in front of it.
    static let lounge = Pt(1540, 712)

    // MARK: Ladders

    struct Ladder: Equatable, Sendable {
        var id: Int, x: Double
        /// The deck it stands on, and the one above, where it comes up through the floor.
        var foot: Int
        var head: Int { foot - 1 }
        static let half = 24.0
        /// Where you hold on to it.
        static let hold = 688.0
    }
    static let ladders = [Ladder(id: 0, x: 520, foot: 1), Ladder(id: 1, x: 1960, foot: 2)]
    static func ladder(from a: Int, to b: Int) -> Ladder? { ladders.first { $0.foot == max(a, b) && $0.head == min(a, b) } }

    /// What the rooms need to know to draw themselves.
    struct Scene {
        var depth = 0.0, daylight = 1.0
        var calm = false
        /// Animals you've met, for the aquarium.
        var met: [Species] = []
        /// What the sea looks like at this depth: the top and the bottom.
        var water = (RGBA("#17628F"), RGBA("#082F4C"))
        /// Each gadget that's been touched: 1 the moment it was, down to 0 when it's done.
        var on: [String: Double] = [:]
        /// How many times each has been touched since you came aboard.
        var times: [String: Int] = [:]
        /// Room things you've bought.
        var bought: Set<String> = []
        /// Where you are, and on which deck, for things that watch you.
        var you = Pt.zero, deck = 1
    }

    /// The ladder on the deck it stands on, going up through the ceiling.
    static func foot(_ b: Brush, _ l: Ladder) {
        // The hole it goes through.
        b.fill(CabinRooms.box(l.x - 42, 40, 84, 74, 8), .linear([Stop(RGBA("#FFDDA0", 0.42), 0), Stop(RGBA("#2A2118"), 1)], from: Pt(0, 40), to: Pt(0, 114)))
        b.stroke(CabinRooms.box(l.x - 42, 40, 84, 76, 8), CabinRooms.brass.darker(0.2), 5)
        b.fill(.polygon([Pt(l.x - 38, 114), Pt(l.x + 38, 114), Pt(l.x + 86, 640), Pt(l.x - 86, 640)]), .linear([Stop(RGBA("#FFDDA0", 0.13), 0), Stop(RGBA("#FFDDA0", 0), 1)], from: Pt(0, 114), to: Pt(0, 560)), glow: true)
        rails(b, l.x, from: 0, to: 676)
        CabinRooms.shadow(b, Pt(l.x, 678), 36, 6)
    }

    /// And the end of it that comes up through the floor above.
    static func head(_ b: Brush, _ l: Ladder) {
        let brass = CabinRooms.brass
        // The shaft, where the deck is cut open.
        b.fill(CabinRooms.box(l.x - 42, 764, 84, 92, 0), .linear([Stop(RGBA("#0E0A08"), 0), Stop(RGBA("#4A3720"), 1)], from: Pt(0, 764), to: Pt(0, 856)))
        rails(b, l.x, from: 764, to: 856)
        b.fill(.ellipse(Pt(l.x, 690), 58, 17), brass.darker(0.45))
        b.fill(.ellipse(Pt(l.x, 688), 58, 16), .linear([Stop(brass.lighter(0.25), 0), Stop(brass.darker(0.3), 1)], from: Pt(l.x - 58, 0), to: Pt(l.x + 58, 0)))
        b.fill(.ellipse(Pt(l.x, 689), 49, 12), .linear([Stop(RGBA("#120C08"), 0), Stop(RGBA("#6A4A22"), 1)], from: Pt(0, 677), to: Pt(0, 701)))
        // The lid, leaning back.
        b.fill(.smooth([Pt(l.x + 50, 684), Pt(l.x + 58, 640), Pt(l.x + 74, 612), Pt(l.x + 86, 626), Pt(l.x + 80, 668), Pt(l.x + 62, 692)], closed: true), CabinRooms.down(CabinRooms.iron, 612, 80, light: 0.2, dark: 0.45))
        b.stroke(.arc(Pt(l.x + 72, 650), 6, 0, 2 * .pi), brass, 2.4)
        rails(b, l.x, from: 560, to: 694)
        // Curved at the top, to hold on to.
        for s in [-1.0, 1] { b.stroke(.smooth([Pt(l.x + s * Ladder.half, 566), Pt(l.x + s * (Ladder.half + 1), 548), Pt(l.x + s * (Ladder.half + 12), 540), Pt(l.x + s * (Ladder.half + 20), 552)]), brass.lighter(0.1), 6) }
    }

    private static func rails(_ b: Brush, _ x: Double, from: Double, to: Double) {
        let c = CabinRooms.brass, w = Ladder.half
        let rungs = stride(from: from + 14, to: to - 8, by: 34).map { (Pt(x - w, $0), Pt(x + w, $0)) }
        b.stroke(CabinRooms.lines(rungs.map { ($0.0 + Pt(0, 2.5), $0.1 + Pt(0, 2.5)) }), RGBA.black.alpha(0.35), 7)
        b.stroke(CabinRooms.lines(rungs), c.darker(0.28), 6.5)
        b.stroke(CabinRooms.lines(rungs.map { ($0.0 + Pt(0, -1.6), $0.1 + Pt(0, -1.6)) }), c.lighter(0.35).alpha(0.8), 1.8)
        for s in [-1.0, 1] {
            b.fill(CabinRooms.box(x + s * w - 4.5, from, 9, to - from, 4), CabinRooms.across(c, x + s * w - 4.5, 9))
        }
    }
}

/// Something aboard that does something when you touch it. You walk over, use it, and it answers.
struct Gadget: Identifiable, Equatable, Sendable {
    enum Move: Sendable {
        /// Puts a hand on it; bends to look through it; climbs on and bounces; gets on and rocks; dances; sits down in front of the fish.
        case touch, peer, hop, ride, dance, lounge
        var long: Double { switch self { case .touch: 0.7; case .peer: 3.2; case .hop: 3.6; case .ride: 4.5; case .dance: 5; case .lounge: 0 } }
    }
    enum Opens: Sendable { case shop, wardrobe }

    var key: String
    var name: String
    var deck: Int
    /// The middle of its foot.
    var at: Pt
    /// Where a finger finds it, and how near counts.
    var touch: Pt
    var reach = 44.0
    var move = Move.touch
    var opens: Opens?
    /// A room thing that has to be bought first.
    var needs: String?
    /// It's part of the room already, so there's nothing to draw.
    var built = false
    /// How long it goes on for once it's been touched.
    var long = 3.0
    /// Said one after the other, a new one each time.
    var says: [String]
    var id: String { key }

    /// Where you stand to use it.
    var stand: Pt {
        switch move {
        case .hop, .ride: Pt(at.x, min(736, at.y + 2))
        case .lounge: CabinDecks.lounge
        default: Pt(at.x < CabinDecks.spans[deck].lowerBound + 130 ? at.x + 56 : at.x - 56, 692)
        }
    }

    static func named(_ key: String) -> Gadget? { all.first { $0.key == key } }

    static let all: [Gadget] = [
        // Up top: the garden
        .init(key: "periscoper", name: "The periscope", deck: 0, at: Pt(372, 656), touch: Pt(372, 500), reach: 62, move: .peer, says: [
            "Water. More water. A fish, looking back.", "Up there it's raining. Down here it's always raining.", "A whale's eye. It blinked first.", "Your own sub, somehow. Best not to think about it."]),
        .init(key: "kelp", name: "The kelp pots", deck: 0, at: Pt(640, 656), touch: Pt(640, 540), reach: 64, says: [
            "It's ticklish.", "It leans towards you. It likes the company.", "One leaf has been folded into a boat.", "It's grown since you last looked. So have you."]),
        .init(key: "orrery", name: "The star machine", deck: 0, at: Pt(712, 330), touch: Pt(700, 330), reach: 46, long: 7, says: [
            "The whole sky, for when you've forgotten it.", "That bright one's a planet. That one's a drip.", "It's running eleven minutes fast. Nobody up there minds."]),
        // The shop
        .init(key: "shop", name: "Pinch's shop", deck: 0, at: Pt(1010, 656), touch: Pt(1010, 520), reach: 96, opens: .shop, says: ["Pinch taps the counter with a claw."]),
        .init(key: "gumball", name: "The fortune machine", deck: 0, at: Pt(1186, 656), touch: Pt(1186, 560), reach: 48, says: [
            "\"You will meet a tall dark trench.\"", "\"Someone small believes in you. It may be a shrimp.\"", "\"The answer is on the page you skipped.\"", "\"Today's lucky number is deep.\"", "\"Start with five minutes. The rest will follow you down.\"", "\"Drink some water. Not this water.\""]),
        // The dressing room
        .init(key: "mirror", name: "The mirror", deck: 0, at: Pt(1420, 656), touch: Pt(1420, 500), reach: 84, opens: .wardrobe, says: ["Looking good."]),
        .init(key: "rail", name: "The clothes rail", deck: 0, at: Pt(1590, 656), touch: Pt(1590, 520), reach: 72, opens: .wardrobe, says: ["Something for every depth."]),
        .init(key: "camera", name: "The camera", deck: 0, at: Pt(1702, 656), touch: Pt(1702, 510), reach: 46, move: .dance, long: 5, says: [
            "Flash! That's the one.", "Flash! You blinked. It's lovely.", "Flash! Somebody swam through it."]),

        // Where you live. These have been there all along, and now they answer.
        .init(key: "tubes", name: "The speaking tubes", deck: 1, at: Pt(86, 650), touch: Pt(86, 470), reach: 30, built: true, says: [
            "\"Hello?\" says the tube. It's you, a second ago.", "The engine room says glug.", "Somebody down below is humming. It might be the pipes."]),
        .init(key: "sonar", name: "The sonar", deck: 1, at: Pt(446, 650), touch: Pt(446, 330), reach: 44, built: true, says: [
            "Ping. Something very big, very far off, very polite.", "Ping. A shoal, spelling nothing in particular.", "Ping. That one's a sandwich. It's behind you."]),
        .init(key: "stove", name: "The stove", deck: 1, at: Pt(596, 650), touch: Pt(596, 590), reach: 46, built: true, says: [
            "The kettle's nearly there. It's always nearly there.", "Warm hands. That's the whole trick.", "It crackles. Somebody's put a pine cone in."]),
        .init(key: "wheel2", name: "The red valve", deck: 1, at: Pt(2482, 650), touch: Pt(2482, 372), reach: 34, built: true, says: [
            "Something, somewhere, goes clonk.", "The leak stops. Then it remembers.", "Righty tighty. The pipe disagrees."]),

        // Down below: the engines
        .init(key: "engine", name: "The engine", deck: 2, at: Pt(940, 656), touch: Pt(940, 500), reach: 92, long: 6, says: [
            "It purrs, then it roars, then it's embarrassed.", "Runs on finished chapters.", "Eleven pistons. One's just there for the company."]),
        .init(key: "organ", name: "The steam organ", deck: 2, at: Pt(1108, 656), touch: Pt(1108, 520), reach: 58, long: 5, says: [
            "Toot.", "Toot toot. The jellies are swaying.", "That was very nearly a tune."]),
        // The aquarium
        .init(key: "feeder", name: "The fish food", deck: 2, at: Pt(1262, 656), touch: Pt(1262, 590), reach: 44, long: 9, says: [
            "Dinner! Everybody's here.", "The little ones get there first.", "One flake each. There's always one who takes two."]),
        .init(key: "cushions", name: "The cushions", deck: 2, at: CabinDecks.lounge, touch: Pt(1540, 660), reach: 70, move: .lounge, says: ["Best seat in the sea."]),
        .init(key: "octopus", name: "The octopus", deck: 2, at: Pt(1786, 656), touch: Pt(1786, 560), reach: 50, long: 5, says: [
            "It waves. With all of them.", "It's gone the exact colour of your jumper.", "It's undone the lid again. It only wants a chat."]),
        // The moon pool
        .init(key: "suit", name: "The old diving suit", deck: 2, at: Pt(2068, 656), touch: Pt(2068, 520), reach: 56, long: 4, says: [
            "It waves back. There's nobody in it.", "Knock knock. Very hollow.", "Something inside has made a nest, and would like some quiet."]),
        .init(key: "pool", name: "The moon pool", deck: 2, at: Pt(2330, 700), touch: Pt(2330, 690), reach: 84, move: .peer, long: 6, says: [
            "Splash! A seal, wondering if you've any fish.", "Splash! A turtle. It's older than the sub.", "Splash! Just a wave, showing off.", "Splash! A penguin. It's very lost, and very well dressed."]),
        .init(key: "gearboard", name: "The gear board", deck: 2, at: Pt(2296, 640), touch: Pt(2296, 470), reach: 52, opens: .wardrobe, says: ["Everything on it makes a dive go better."]),
        .init(key: "crane", name: "The crane", deck: 2, at: Pt(2490, 656), touch: Pt(2490, 470), reach: 56, long: 6, says: [
            "Up comes a boot. That's one of a pair.", "Up comes a teapot. Still warm. Don't ask.", "Up comes the other boot. Different size.", "Up comes a sign: no fishing."]),

        // Bought
        .init(key: "rocker", name: "The seahorse rocker", deck: 0, at: Pt(846, 700), touch: Pt(846, 650), reach: 44, move: .ride, needs: "rocker", long: 4.5, says: ["Giddy up.", "Going nowhere, beautifully.", "It neighs, a little."]),
        .init(key: "arcade", name: "The arcade machine", deck: 0, at: Pt(446, 656), touch: Pt(446, 560), reach: 40, needs: "arcade", long: 6, says: ["Game over. The crab's still winning.", "New high score! For you, anyway.", "Insert coin. It takes biscuits."]),
        .init(key: "popcorn", name: "The popcorn cart", deck: 2, at: Pt(1372, 660), touch: Pt(1372, 600), reach: 48, needs: "popcorn", long: 5, says: ["Pop.", "Salted, by the sea itself.", "One's floated off. Somebody will be pleased."]),
        .init(key: "disco", name: "The disco ball", deck: 2, at: Pt(1690, 232), touch: Pt(1690, 232), reach: 44, move: .dance, needs: "disco", long: 9, says: ["The fish know this one.", "Nobody's watching. Forty of them are watching.", "That's a move. That's definitely a move."]),
        .init(key: "trampoline", name: "The trampoline", deck: 2, at: Pt(2160, 706), touch: Pt(2160, 690), reach: 46, move: .hop, needs: "trampoline", long: 3.6, says: ["Boing.", "Boing. Mind the pipes.", "Higher! That's a crane. Lower!"]),
        .init(key: "beanbag", name: "The beanbag", deck: 1, at: Pt(1398, 712), touch: Pt(1398, 690), reach: 40, move: .ride, needs: "beanbag", long: 4.5, says: ["You're in. That's you for the day.", "It sighs. So do you.", "Getting out is tomorrow's problem."]),
    ]

    static func on(_ deck: Int, _ bought: Set<String>) -> [Gadget] { all.filter { $0.deck == deck && ($0.needs.map(bought.contains) ?? true) } }
}
