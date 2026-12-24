import Foundation

/// What the real clock does to the sea: how much sun comes down, the warm light at either end of the day, the moon, and
/// the small things that glow when everyone's asleep. It's the same all year, because Fathom never asks where you are.
struct Daylight: Equatable, Sendable {
    /// 0 is the middle of the night, 1 is the day.
    var sun = 1.0
    /// Pink and gold, first thing.
    var dawn = 0.0
    /// Amber and violet, last thing.
    var dusk = 0.0
    var moon = 0.0
    /// How awake the glowing plankton is. It's at its best well after midnight.
    var glow = 0.0

    static let day = Daylight()

    /// The light at an hour from 0 to 24. Every part of it moves smoothly, so the sea never jumps.
    static func at(hour: Double) -> Daylight {
        // Counted from noon, so that a night is all in one piece.
        let h = ((hour + 12).truncatingRemainder(dividingBy: 24) + 24).truncatingRemainder(dividingBy: 24)
        func rise(_ a: Double, _ b: Double) -> Double {
            let k = max(0, min(1, (h - a) / (b - a)))
            return k * k * (3 - 2 * k)
        }
        return Daylight(sun: 1 - rise(5, 8) + rise(17, 20.5),
                        dawn: rise(16.6, 18.2) * (1 - rise(18.7, 20.6)),
                        dusk: rise(4.6, 6.3) * (1 - rise(6.7, 8.4)),
                        moon: rise(7.2, 9.4) * (1 - rise(15.8, 17.4)),
                        glow: rise(7.4, 12.8) * (1 - rise(15.5, 17.6)))
    }

    static func at(_ d: Date, _ calendar: Calendar) -> Daylight {
        let c = calendar.dateComponents([.hour, .minute], from: d)
        return at(hour: Double(c.hour ?? 12) + Double(c.minute ?? 0) / 60)
    }

    /// Part of the way to another light.
    func mix(_ o: Daylight, _ k: Double) -> Daylight {
        Daylight(sun: sun + (o.sun - sun) * k, dawn: dawn + (o.dawn - dawn) * k, dusk: dusk + (o.dusk - dusk) * k, moon: moon + (o.moon - moon) * k, glow: glow + (o.glow - glow) * k)
    }
}
