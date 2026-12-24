import Foundation

extension GadgetArt {
    /// What stands on the top deck, and the beanbag on yours.
    static func upper(_ b: Brush, _ key: String, _ t: Double, _ on: Double, _ times: Int, _ s: CabinDecks.Scene) {
        b.fill(.box(-24, -80, 48, 80, 10), CabinRooms.brass.lighter(0.4 * on))
    }
}
