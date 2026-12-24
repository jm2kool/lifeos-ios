import Foundation

/// The ways you settle down in the aquarium. A break picks one, and never the same one twice running.
enum Lounge: String, CaseIterable, Sendable {
    /// Cross-legged; flat on your back; on your tummy, chin in your hands; sunk in a cushion; hugging your knees; asleep on one side
    /// under a blanket; in a rubber ring; standing on your hands; on a little stool with something hot to drink.
    case crossed, back, tummy, slump, knees, nap, ring, handstand, tea

    var line: String {
        switch self {
        case .crossed: "Cross-legged, best seat in the sea."
        case .back: "Flat on your back. The ceiling's nice too."
        case .tummy: "Chin in your hands. Level with the shrimp."
        case .slump: "Sunk into a cushion. Don't get up."
        case .knees: "Knees up. Just watching."
        case .nap: "Eyes closed. The fish are keeping watch."
        case .ring: "In a rubber ring, on dry land. Very safe."
        case .handstand: "Upside down. The fish look the same."
        case .tea: "Something hot, and nothing to do."
        }
    }

    static func next(after last: Lounge?, _ id: UUID) -> Lounge {
        var s = Seed(id)
        return s.pick(allCases.filter { $0 != last })
    }
}
