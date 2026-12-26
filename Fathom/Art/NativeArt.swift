import Foundation

/// The animals that only live in one subject's sea, in the same glowing glass as `SpeciesArt`: facing right round (0, 0), about radius 1.
enum NativeArt {
    static func draw(_ b: Brush, _ name: String, _ c: RGBA, _ t: Double, glow: Double) {
        b.light(.zero, 2, c.alpha(0.16 * glow))
    }
}
