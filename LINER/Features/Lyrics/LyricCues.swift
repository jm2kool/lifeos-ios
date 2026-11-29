import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// A little picture for a lyric line: an emoji and how it moves while the line is sung ("fire" rises in flames,
/// "rain" falls, "boom" bursts out of the words).
struct LyricCue: Codable, Equatable, Sendable {
    enum Effect: String, Codable, CaseIterable, Sendable { case rise, rain, burst, twinkle, drift, pulse, spin }
    var emoji: String
    var effect: Effect
}

/// Pictures for the lines of a song: straight away from the words themselves, then (with Apple Intelligence on the
/// iPhone) from the on-device model reading the whole song, which also catches what a line means rather than only
/// what it names. The model's picks are kept per song, so it reads each song once. Nothing leaves the iPhone.
@MainActor @Observable
final class LyricCueStore {
    private(set) var key = ""
    /// By line id.
    private(set) var cues: [Int: LyricCue] = [:]

    func load(_ item: QueueItem?, _ lyrics: Lyrics?) async {
        guard let item, let lyrics, lyrics.isSynced else { key = ""; cues = [:]; return }
        let key = "\(item.id)-\(lyrics.lines.count)-\(lyrics.lines.first?.text.count ?? 0)"
        guard key != self.key else { return }
        self.key = key
        var found: [Int: LyricCue] = [:]
        for line in lyrics.lines { if let cue = LyricKeywords.cue(for: line.text) { found[line.id] = cue } }
        cues = found
        if let saved = Self.saved(key) {
            cues = found.merging(saved) { _, ai in ai }
            return
        }
        guard let ai = await LyricCueAI.cues(for: lyrics), !Task.isCancelled, self.key == key else { return }
        Self.save(ai, key)
        cues = found.merging(ai) { _, ai in ai }
    }

    private static func saved(_ key: String) -> [Int: LyricCue]? {
        guard let data = UserDefaults.standard.data(forKey: "lyricCues.\(key)") else { return nil }
        return try? JSONDecoder().decode([Int: LyricCue].self, from: data)
    }

    private static func save(_ cues: [Int: LyricCue], _ key: String) {
        if let data = try? JSONEncoder().encode(cues) { UserDefaults.standard.set(data, forKey: "lyricCues.\(key)") }
    }
}

/// Pictures for words that name something you can see.
enum LyricKeywords {
    private static let table: [(words: [String], cue: LyricCue)] = [
        (["fire", "flame", "flames", "burn", "burning", "burns", "lit", "blaze", "hot"], LyricCue(emoji: "🔥", effect: .rise)),
        (["rain", "raining", "rainy", "storm", "pouring"], LyricCue(emoji: "💧", effect: .rain)),
        (["tears", "tear", "cry", "crying", "cried"], LyricCue(emoji: "😢", effect: .rain)),
        (["love", "lover", "loving", "heart", "hearts", "darling"], LyricCue(emoji: "❤️", effect: .rise)),
        (["heartbreak", "broken", "heartbroken", "breakup"], LyricCue(emoji: "💔", effect: .pulse)),
        (["kiss", "kisses", "kissing", "lips"], LyricCue(emoji: "💋", effect: .twinkle)),
        (["star", "stars", "starry", "shine", "shining", "glow", "sparkle"], LyricCue(emoji: "✨", effect: .twinkle)),
        (["moon", "moonlight", "midnight"], LyricCue(emoji: "🌙", effect: .drift)),
        (["sun", "sunshine", "sunlight", "summer", "sunrise", "sunset"], LyricCue(emoji: "☀️", effect: .pulse)),
        (["money", "cash", "dollar", "dollars", "rich", "racks", "bands", "paid"], LyricCue(emoji: "💸", effect: .rain)),
        (["diamond", "diamonds", "ice", "jewels"], LyricCue(emoji: "💎", effect: .twinkle)),
        (["gold", "golden", "trophy", "champion", "win", "winning"], LyricCue(emoji: "🏆", effect: .pulse)),
        (["crown", "king", "queen", "royal", "throne"], LyricCue(emoji: "👑", effect: .pulse)),
        (["party", "dance", "dancing", "dancefloor", "club"], LyricCue(emoji: "🪩", effect: .spin)),
        (["music", "song", "songs", "sing", "singing", "melody", "radio"], LyricCue(emoji: "🎶", effect: .drift)),
        (["car", "drive", "driving", "ride", "riding", "highway", "road"], LyricCue(emoji: "🚗", effect: .drift)),
        (["ocean", "sea", "wave", "waves", "beach", "tide"], LyricCue(emoji: "🌊", effect: .drift)),
        (["snow", "cold", "winter", "freezing", "frozen"], LyricCue(emoji: "❄️", effect: .rain)),
        (["flower", "flowers", "rose", "roses", "bloom", "garden"], LyricCue(emoji: "🌹", effect: .rise)),
        (["fly", "flying", "wings", "sky", "skies", "free", "freedom"], LyricCue(emoji: "🕊️", effect: .drift)),
        (["dream", "dreams", "dreaming", "sleep", "asleep"], LyricCue(emoji: "💭", effect: .rise)),
        (["heaven", "angel", "angels", "cloud", "clouds"], LyricCue(emoji: "☁️", effect: .drift)),
        (["devil", "demon", "demons", "hell", "sin", "sinner"], LyricCue(emoji: "😈", effect: .pulse)),
        (["ghost", "haunt", "haunted", "haunting"], LyricCue(emoji: "👻", effect: .drift)),
        (["smoke", "smoking", "high"], LyricCue(emoji: "💨", effect: .rise)),
        (["drink", "drinking", "drunk", "wine", "champagne", "cheers", "toast"], LyricCue(emoji: "🥂", effect: .burst)),
        (["boom", "bang", "explode", "blow"], LyricCue(emoji: "💥", effect: .burst)),
        (["thunder", "lightning", "electric", "shock"], LyricCue(emoji: "⚡️", effect: .burst)),
        (["time", "clock", "forever", "tonight", "minute", "hours"], LyricCue(emoji: "⏳", effect: .spin)),
        (["world", "earth", "planet", "globe"], LyricCue(emoji: "🌍", effect: .spin)),
        (["eyes", "eye", "look", "watching", "stare"], LyricCue(emoji: "👀", effect: .twinkle)),
        (["smile", "smiling", "happy", "laugh", "laughing"], LyricCue(emoji: "😊", effect: .rise)),
        (["phone", "call", "calling", "text", "ring"], LyricCue(emoji: "📱", effect: .pulse)),
        (["home", "house"], LyricCue(emoji: "🏠", effect: .pulse)),
        (["alone", "lonely", "lonesome"], LyricCue(emoji: "🥀", effect: .rain)),
        (["butterfly", "butterflies"], LyricCue(emoji: "🦋", effect: .drift)),
        (["baby", "babe", "honey", "sugar", "sweet"], LyricCue(emoji: "💕", effect: .rise)),
    ]

    private static let index: [String: LyricCue] = {
        var map: [String: LyricCue] = [:]
        for entry in table { for w in entry.words where map[w] == nil { map[w] = entry.cue } }
        return map
    }()

    /// The first word in the line with a picture, if any.
    static func cue(for text: String) -> LyricCue? {
        let words = text.lowercased().split { !$0.isLetter && $0 != "'" }.map { $0.replacingOccurrences(of: "'", with: "") }
        for w in words { if let cue = index[w] { return cue } }
        return nil
    }
}

/// Apple Intelligence's pick of pictures for a song's lines, worked out on the iPhone.
@MainActor
enum LyricCueAI {
    static func cues(for lyrics: Lyrics) async -> [Int: LyricCue]? {
        #if canImport(FoundationModels)
        guard MoodAI.state == .available else { return nil }
        let lines = lyrics.lines.filter { !$0.isBackground && !$0.text.isEmpty }
        guard !lines.isEmpty else { return nil }
        var out: [Int: LyricCue] = [:]
        // The model has a small context, so the song goes in pieces of 40 lines.
        for start in stride(from: 0, to: lines.count, by: 40) {
            let chunk = Array(lines[start..<min(lines.count, start + 40)])
            let list = chunk.enumerated().map { "\($0.offset + 1). \($0.element.text)" }.joined(separator: "\n")
            let session = LanguageModelSession(instructions: """
                You decorate song lyrics with a single emoji per line, for an animated lyric video. Pick an emoji only for \
                lines with a clear image, object, feeling or action, and skip the rest (most lines need none). Effects: \
                rise (floats up), rain (falls), burst (bursts out), twinkle (sparkles in place), drift (glides across), \
                pulse (one big emoji beating), spin (turns).
                """)
            guard let r = try? await session.respond(to: "Lyrics:\n\(list)", generating: GeneratedLyricCues.self).content else { continue }
            for c in r.cues {
                guard chunk.indices.contains(c.line - 1), isEmoji(c.emoji), let effect = LyricCue.Effect(rawValue: c.effect.lowercased()) else { continue }
                out[chunk[c.line - 1].id] = LyricCue(emoji: c.emoji, effect: effect)
            }
            if Task.isCancelled { return nil }
        }
        return out
        #else
        return nil
        #endif
    }

    /// One emoji, and nothing else (the model sometimes adds words).
    static func isEmoji(_ s: String) -> Bool {
        guard s.count == 1, let first = s.unicodeScalars.first else { return false }
        return first.properties.isEmojiPresentation || (first.properties.isEmoji && s.unicodeScalars.count > 1)
    }
}

#if canImport(FoundationModels)
@Generable
struct GeneratedLyricCue {
    @Guide(description: "The line's number")
    var line: Int
    @Guide(description: "Exactly one emoji")
    var emoji: String
    @Guide(description: "One of: rise, rain, burst, twinkle, drift, pulse, spin")
    var effect: String
}

@Generable
struct GeneratedLyricCues {
    @Guide(description: "Emoji for the lines that have a clear image; leave the others out")
    var cues: [GeneratedLyricCue]
}
#endif
