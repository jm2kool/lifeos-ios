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

    static func draw(_ b: Brush, _ sea: Realm, _ p: Place) {
        switch sea {
        case .stories: stories(b, p)
        case .words: words(b, p)
        case .verses: verses(b, p)
        case .numbers: numbers(b, p)
        case .forces: forces(b, p)
        case .potions: potions(b, p)
        case .life: life(b, p)
        case .maps: maps(b, p)
        case .ages: ages(b, p)
        case .signals: signals(b, p)
        }
    }

    /// Things standing in the water one below the other, going by as you sink and coming round again for ever. `far` is 0 for right
    /// here and 1 for so far away that it hardly moves. Gives each one's height on the screen and a number that's always the same for it.
    static func passing(_ p: Place, every gap: Double, far: Double, from: Double = 0, _ draw: (Double, Int) -> Void) {
        let gone = p.sunk * (1 - far) - from, first = Int(((gone - gap) / gap).rounded(.down)), last = Int(((gone + p.size.y + gap) / gap).rounded(.up))
        for i in first...last {
            let y = Double(i) * gap - gone
            if y > p.surface - gap, y < p.size.y + gap { draw(y, i) }
        }
    }

    /// The same number between 0 and 1 for the same thing, every time.
    static func any(_ i: Int, _ salt: Double = 0) -> Double { let x = sin(Double(i) * 12.9898 + salt * 78.233 + 4.1) * 43758.5453; return x - x.rounded(.down) }
}
