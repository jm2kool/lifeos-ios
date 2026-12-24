import Foundation

/// What the title card says about an animal in real life. Only things that are well known about it; the two nobody has named
/// are made up, and say so.
struct SpeciesFacts: Equatable, Sendable {
    var size: String
    var home: String
    var about: String

    static func of(_ s: Species) -> SpeciesFacts { all[s.name] ?? SpeciesFacts(size: "Hard to say", home: "\(s.from) m down and deeper", about: s.fact) }

    static let all: [String: SpeciesFacts] = [
        "Moon jelly": .init(size: "Up to 40 cm across", home: "Coasts all over the world",
            about: "Around 95% water, with no brain, no heart and no blood. The four rings you can see through the top are where its eggs or sperm are made. It drifts with the current and catches plankton on its sticky bell."),
        "Manta ray": .init(size: "Up to 7 m from tip to tip", home: "Warm seas around the world",
            about: "The biggest ray there is, and it lives on some of the smallest food: plankton, filtered through its gills. It has the largest brain of any fish. The spots on its belly are as good as a fingerprint."),
        "Lanternfish": .init(size: "Mostly 5 to 15 cm", home: "Open water in every ocean",
            about: "There are about 250 kinds, and together they may be more than half of all the fish in the deep sea by weight. They hide in the dark by day and swim up hundreds of metres every night to feed. The rows of lights on their sides are different for each kind."),
        "Comb jelly": .init(size: "A few millimetres to 1.5 m", home: "Every ocean, from the surface to the deep",
            about: "Not a true jellyfish, and it doesn't sting. It rows along with eight bands of tiny beating hairs, and is the largest kind of animal that swims that way. The rainbows are ordinary light, split up by the hairs as they move."),
        "Hatchetfish": .init(size: "3 to 12 cm", home: "The twilight zone of most oceans",
            about: "Seen from the front it's hardly there at all, thin as a blade. Lights along its belly match the glow from above, so nothing underneath can make out its shadow."),
        "Firefly squid": .init(size: "About 7 cm", home: "The western Pacific, best known around Japan",
            about: "Covered in hundreds of tiny blue lights, with the brightest at the tips of two of its arms. Every spring huge numbers come up into Toyama Bay in Japan to spawn, and the shore glows. It lives for about a year."),
        "Barreleye": .init(size: "About 15 cm", home: "The North Pacific, 600 to 800 m down",
            about: "The top of its head is a clear shield filled with fluid, and the two green domes inside are its eyes. They usually look straight up, and can swing forward to see what it's eating. What look like eyes on its face are where it smells."),
        "Strawberry squid": .init(size: "About 20 cm", home: "The eastern Pacific",
            about: "Its big left eye looks up for shadows against the last of the daylight. The small right eye looks down for flashes of living light. The red skin is good cover, because red looks black down here."),
        "Glass octopus": .init(size: "Up to 45 cm", home: "Warm and tropical seas, deep down",
            about: "So clear that all you can really make out is its eyes, the nerves behind them and its gut. It's seldom been filmed alive. Much of what's known came from ones found in the stomachs of its predators."),
        "Atolla jelly": .init(size: "Up to about 15 cm across", home: "Deep water all around the world",
            about: "Attacked, it sets off a spinning ring of blue light, which may call in something big enough to eat whatever is bothering it. Scientists built a lure that copies the flash, and it helped them film a giant squid."),
        "Vampire squid": .init(size: "Up to 30 cm", home: "Dark water with very little oxygen",
            about: "Neither a squid nor an octopus, but the last of a very old family of its own. It collects drifting scraps with two long sticky threads. Frightened, it pulls its webbed arms over itself like a cloak."),
        "Gulper eel": .init(size: "Up to about 75 cm", home: "500 to 3,000 m down, around the world",
            about: "Its loose jaw opens into a pouch far bigger than its own body, a bit like an umbrella. Even so, it mostly eats small shrimps and the like. There's a light on the very end of its tail."),
        "Anglerfish": .init(size: "Mostly smaller than a football", home: "The midnight zone of every ocean",
            about: "Only the females carry the lamp, and the light in it is made by bacteria living there. The males are tiny. In some kinds the male bites on to a female and stays for life, joined to her for good."),
        "Stoplight loosejaw": .init(size: "Up to about 25 cm", home: "Deep water nearly everywhere but the poles",
            about: "Most animals down here can't see red. This one makes its own red light and can see by it, like a torch nobody else knows is on. The floor of its mouth is missing, so its jaw can snap shut faster."),
        "Dumbo octopus": .init(size: "Usually 20 to 30 cm", home: "Near the sea floor, in every ocean",
            about: "The deepest living octopuses known, seen almost 7,000 m down. They swim by flapping the two fins that look like ears. They have no ink, since there's hardly anyone to hide from, and swallow their food whole."),
        "Bigfin squid": .init(size: "Maybe 8 m, nearly all of it arms", home: "Very deep water around the world",
            about: "Its arms stick out sideways, then hang straight down from what look like elbows, many times longer than its body. Nobody has ever caught an adult. Nearly everything known about them comes from a few short films taken by deep-sea vehicles."),
        "Tripod fish": .init(size: "About 35 cm, on stilts up to 1 m", home: "The sea floor, 900 to 4,700 m down",
            about: "It stands on three long, stiff fin rays, facing the current, and waits for food to drift by. It can barely see, so it feels for its dinner with its front fins. Each one is both male and female, which helps when neighbours are rare."),
        "Abyssal grenadier": .init(size: "Up to 1 m", home: "The deep sea floor, nearly worldwide",
            about: "A distant cousin of the cod, and one of the commonest fish on the deep plains. It cruises slowly over the bottom and is often the first to turn up when something big sinks down dead."),
        "Deep-sea skate": .init(size: "Up to 1.6 m", home: "Deep in the North Pacific",
            about: "A flat relative of the sharks, with a skeleton of cartilage. Skates lay eggs in tough leathery cases, and in the cold they can take years to hatch. One deep-sea kind has been found keeping its eggs warm beside hot vents."),
        "Cusk eel": .init(size: "About 17 cm", home: "The deepest plains and trenches",
            about: "Not really an eel, just shaped like one. In 1970 one was brought up from around 8,370 m in the Puerto Rico Trench, which was the record for the deepest fish for a very long time."),
        "Trench snailfish": .init(size: "Up to 29 cm", home: "The Mariana Trench, 6,000 to 8,000 m down",
            about: "Soft and pink, with no scales, and still at the top of the food chain where it lives. Being mostly jelly helps with the weight of the water. A close relative was filmed at 8,336 m, the deepest fish ever seen."),
        "Hadal jelly": .init(size: "Nobody has measured many", home: "Ocean trenches",
            about: "Jellies live even in the deepest trenches, and very few have been seen. One filmed near the Mariana Trench in 2016 hung quite still with its long arms spread, probably waiting for food to bump into it. Most of what they do is still a mystery."),
        "Unnamed, long": .init(size: "Longer than the sub, going by the middle", home: "Here, as far as anyone knows",
            about: "This one isn't in any book, because we made it up. That said, most of the deep sea has never been seen by anyone, so don't rule it out. It has no opinion on being discovered."),
        "Unnamed, round": .init(size: "Round", home: "Just outside the window",
            about: "Also made up, and quite relaxed about it. Real new animals turn up on almost every trip to the bottom of the sea. Most of them have to wait years for a name, so this one is in good company."),
    ]
}
