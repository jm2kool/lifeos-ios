import Foundation

/// Hats, glasses, coats and capes, on you and on their own.
enum CostumeArt {
    /// One on its own for the shop, around (0, 0), about radius 1.
    static func icon(_ b: Brush, _ key: String, _ t: Double) { b.fill(.circle(.zero, 0.8), RGBA("#EDAA45")) }
}
