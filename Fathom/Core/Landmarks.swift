import Foundation

/// Something real at a depth, or as tall as one. Small signs on the way down.
struct Landmark: Identifiable, Equatable, Sendable {
    /// In metres. Whatever isn't exact says "about" and is rounded.
    var depth: Int
    /// Reads on after "You just passed".
    var name: String
    var line: String
    var about = false

    var id: Int { depth }
    /// "about 3,800 m"
    var place: String { "\(about ? "about " : "")\(depth.formatted()) m" }
}

enum Landmarks {
    /// The ones between two depths, on the way down: not the one you start at, but the one you end at.
    static func passed(from: Int, to: Int) -> [Landmark] { all.filter { $0.depth > from && $0.depth <= to } }

    /// From the top down.
    static let all: [Landmark] = [
        .init(depth: 10, name: "the point where the sea weighs as much as the whole sky", line: "Every ten metres adds one more sky.", about: true),
        .init(depth: 40, name: "the limit for holiday scuba divers", line: "Below here it takes special training. Or homework."),
        .init(depth: 60, name: "the bottom of a swimming pool in Dubai", line: "It has a sunken city in it. No diving board."),
        .init(depth: 93, name: "the Statue of Liberty, upside down", line: "Torch first, pedestal and all."),
        .init(depth: 139, name: "the Great Pyramid, upside down", line: "It used to be a little taller. So did everyone.", about: true),
        .init(depth: 214, name: "Herbert Nitsch's record dive on a single breath", line: "In 2007, holding on to a weighted sled."),
        .init(depth: 332, name: "the deepest scuba dive on record", line: "Ahmed Gabr, 2014. Minutes down, over half a day back up. The Eiffel Tower fits too."),
        .init(depth: 443, name: "the Empire State Building, upside down", line: "Right to the tip of its antenna."),
        .init(depth: 560, name: "the deepest dive of any emperor penguin we know of", line: "Dressed for it, too.", about: true),
        .init(depth: 828, name: "the Burj Khalifa, upside down", line: "The tallest building in the world, and all of it wet."),
        .init(depth: 1_000, name: "the last trace of sunlight", line: "Below here it has never been daytime.", about: true),
        .init(depth: 1_640, name: "the bottom of Lake Baikal", line: "The deepest lake there is. The sea carries on.", about: true),
        .init(depth: 1_830, name: "the Grand Canyon, rim to river", line: "The mules stop here.", about: true),
        .init(depth: 2_200, name: "the bottom of the deepest cave anyone has explored", line: "Veryovkina, in Georgia. You took the easy way.", about: true),
        .init(depth: 2_500, name: "the first hot springs found on the sea floor", line: "Near the Galápagos, in 1977. Nobody expected neighbours.", about: true),
        .init(depth: 3_008, name: "Shackleton's ship, the Endurance", line: "Found in 2022, name still on the stern. Beaked whales come down nearly this far on one breath."),
        .init(depth: 3_700, name: "the average depth of the ocean", line: "Officially deeper than average.", about: true),
        .init(depth: 3_800, name: "the Titanic", line: "Found in 1985, after seventy-three years in the dark.", about: true),
        .init(depth: 4_478, name: "the Matterhorn, upside down", line: "Point first."),
        .init(depth: 4_790, name: "the wreck of the Bismarck", line: "Found in 1989, by the man who found the Titanic.", about: true),
        .init(depth: 5_360, name: "Everest Base Camp, upside down", line: "They have soup up there.", about: true),
        .init(depth: 5_895, name: "Kilimanjaro, upside down", line: "Snow and all."),
        .init(depth: 6_500, name: "the limit of the research sub Alvin", line: "Three people and some very thick titanium.", about: true),
        .init(depth: 6_900, name: "one of the deepest shipwrecks ever found", line: "The Samuel B. Roberts, off the Philippines.", about: true),
        .init(depth: 7_200, name: "the deepest part of the Indian Ocean", line: "In the trench off Java.", about: true),
        .init(depth: 8_336, name: "the deepest fish ever filmed", line: "A young snailfish, south of Japan, in 2022. Quite relaxed about it."),
        .init(depth: 8_849, name: "Mount Everest, upside down", line: "The top of the world is behind you."),
        .init(depth: 10_700, name: "an airliner's cruising height, upside down", line: "No snack trolley.", about: true),
        .init(depth: 10_935, name: "Challenger Deep, the bottom of the ocean", line: "Two people got here first, in 1960. They stayed twenty minutes.", about: true),
    ]
}
