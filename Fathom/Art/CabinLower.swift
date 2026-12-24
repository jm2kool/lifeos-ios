import Foundation

/// The bottom deck: the engines, the aquarium and the moon pool. See `CabinDecks` for where everything goes.
enum CabinLower {
    static func draw(_ b: Brush, from: Double, to: Double, _ t: Double, _ s: CabinDecks.Scene) {
        b.fill(CabinRooms.box(from, 0, to - from, 640, 0), RGBA("#1C2B38")); b.fill(CabinRooms.box(from, 640, to - from, 212, 0), RGBA("#33434C"))
        let g = CabinDecks.glass
        b.fill(CabinRooms.box(g.x.lowerBound, g.y.lowerBound, 588, 456, 40), s.water.0)
    }
    static func front(_ b: Brush, from: Double, to: Double, _ t: Double, _ s: CabinDecks.Scene) {}
}
