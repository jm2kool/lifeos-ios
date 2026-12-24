import Foundation

/// Paint, flags and garlands for the outside of the sub. The same measurements as `SubArt`: a hull of radius 1 round (0, 0).
enum SubDecor {
    static func icon(_ b: Brush, _ key: String, _ t: Double) { b.fill(.circle(.zero, 0.8), RGBA("#5CC8FF")) }
    /// What colour the lamp burns.
    static func lamp(_ look: Look, _ t: Double) -> RGBA { .lamp }
}
