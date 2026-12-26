import Foundation

/// What each subject's sea looks like, behind everything else. The colour of the water is `World`'s; this is what's in it.
enum SeaArt {
    /// What a scene needs to know about where it is.
    struct Place {
        var size: Pt
        var time: Double
        /// How far down you've gone, in points. Whatever stands in the water moves up by this much as you sink.
        var sunk: Double
        /// How deep it is, in metres.
        var depth: Double
        /// Where the water begins. Nothing goes above it.
        var surface: Double
        /// The subject's own colour.
        var ink: RGBA
        /// Studying: next to nothing should catch the eye.
        var quiet: Bool
        var calm: Bool
    }

    static func draw(_ b: Brush, _ sea: Realm, _ p: Place) {}
}
