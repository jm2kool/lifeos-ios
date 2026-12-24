import Foundation

/// Everything in `Thing.all`, drawn by its key.
enum ThingArt {
    /// Around (0, 0), about radius 1, standing on y = 1. Things that hang (lights, map, flag, clock, hammock, bell) fill the same space.
    static func draw(_ b: Brush, _ key: String, _ t: Double, glow: Double = 1) {
        b.fill(.circle(.zero, 0.8), .lamp)
    }
}
