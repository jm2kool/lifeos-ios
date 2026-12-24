import Foundation

/// The top deck: the garden, Pinch's shop and the dressing room. See `CabinDecks` for where everything goes.
enum CabinUpper {
    /// The rooms and all that's built into them. Gadgets are drawn afterwards by `GadgetArt`.
    static func draw(_ b: Brush, from: Double, to: Double, _ t: Double, _ s: CabinDecks.Scene) {
        b.fill(CabinRooms.box(from, 0, to - from, 640, 0), RGBA("#2B3F45")); b.fill(CabinRooms.box(from, 640, to - from, 212, 0), RGBA("#6E4A32"))
    }
    /// Whatever hangs or stands nearer than you do.
    static func front(_ b: Brush, from: Double, to: Double, _ t: Double, _ s: CabinDecks.Scene) {}
}
