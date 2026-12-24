import Foundation

/// The things aboard that answer when they're touched, by key.
enum GadgetArt {
    /// Standing on (0, 0), in points, drawn in place. `on` is 1 when it was just touched and runs down to 0; `times` counts the touches.
    static func draw(_ b: Brush, _ key: String, _ t: Double, on: Double, times: Int, _ s: CabinDecks.Scene) {
        if let g = Gadget.named(key), g.deck == CabinDecks.below { return lower(b, key, t, on, times, s) }
        upper(b, key, t, on, times, s)
    }
}
