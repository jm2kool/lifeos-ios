import Foundation

/// How long to stay down, chosen by how much water is over you. Slide the water up for longer, and right over the
/// brim for no limit.
enum Length {
    static let free = 0
    /// Every five minutes up to an hour, then the lengths people actually sit for.
    static let stops = Array(stride(from: 5, through: 60, by: 5)) + [75, 90, 105, 120, 150, 180]
    /// The ones worth writing next to the water.
    static let marks = [15, 30, 45, 60, 90, 120, 180]

    /// Levels go from 0, the shortest dive, to 1, the longest. Over the brim there's no limit.
    static let brim = 1.1
    /// Once it's over, it takes a little more to bring it back, so it doesn't flicker on the edge.
    private static let back = 1.05
    /// Where the water rests when there's no limit: a short pull from being back in sight.
    static let over = 1.16

    static func level(_ minutes: Int) -> Double {
        guard minutes > 0 else { return over }
        return Double(index(minutes)) / Double(stops.count - 1)
    }

    /// What a level means. `was` is the length it's coming from.
    static func minutes(at level: Double, was: Int) -> Int {
        if level >= (was == free ? back : brim) { return free }
        return stops[max(0, min(stops.count - 1, Int((level * Double(stops.count - 1)).rounded())))]
    }

    /// The nearest one you can pick to any number of minutes.
    static func nearest(_ minutes: Int) -> Int { minutes <= 0 ? free : stops[index(minutes)] }

    /// One step longer or shorter. No limit comes after the longest.
    static func step(_ minutes: Int, longer: Bool) -> Int {
        guard minutes > 0 else { return longer ? free : stops[stops.count - 1] }
        let i = index(minutes) + (longer ? 1 : -1)
        return i >= stops.count ? free : stops[max(0, i)]
    }

    private static func index(_ minutes: Int) -> Int {
        stops.indices.min { abs(stops[$0] - minutes) < abs(stops[$1] - minutes) } ?? 0
    }
}
