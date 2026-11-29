import Foundation

/// How search decides what comes first, after how Spotify and Apple Music do it: how well the words match
/// (exact beats starts-with beats somewhere in it, small typos forgiven), how popular it is (Apple Music's
/// charts, and how often an artist or song turns up across the results), what you listen to, and Apple's own
/// order as a tie-breaker. Karaoke, tribute and lullaby versions sink unless you ask for them, and remixes,
/// live and sped-up versions sit under the original.
enum SearchRanking {
    // MARK: Words

    /// Lowercase, no accents or punctuation, single spaces: "Beyoncé — HALO!" → "beyonce halo".
    static func normalise(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacingOccurrences(of: "&", with: " and ")
        let kept = folded.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? Character($0) : " " }
        return String(kept).split(separator: " ").joined(separator: " ")
    }

    /// The title without "(feat. …)", "[Remastered]" and Apple's " - Single", for matching and spotting the same song twice.
    static func core(_ title: String) -> String {
        var t = title
        for marker in [" - Single", " - EP"] where t.hasSuffix(marker) { t = String(t.dropLast(marker.count)) }
        t = t.replacingOccurrences(of: #"\s*[\(\[](feat\.?|ft\.?|with|featuring)[^\)\]]*[\)\]]"#, with: "", options: [.regularExpression, .caseInsensitive])
        t = t.replacingOccurrences(of: #"\s*[\(\[][^\)\]]*(remaster|deluxe|expanded|anniversary|bonus)[^\)\]]*[\)\]]"#, with: "",
                                   options: [.regularExpression, .caseInsensitive])
        return normalise(t)
    }

    /// How well the query matches a name, 0…1: the whole name, the start of it, every word starting a word in it,
    /// somewhere inside it, or near enough with a typo.
    static func match(_ query: String, _ name: String) -> Double {
        let q = normalise(query), n = normalise(name)
        guard !q.isEmpty, !n.isEmpty else { return 0 }
        if n == q { return 1 }
        if n.hasPrefix(q) { return 0.92 - min(0.12, Double(n.count - q.count) * 0.004) }
        let qWords = q.split(separator: " "), nWords = n.split(separator: " ")
        if qWords.allSatisfy({ w in nWords.contains { $0.hasPrefix(w) } }) { return 0.8 }
        if n.contains(q) { return 0.66 }
        let close = qWords.filter { w in nWords.contains { near(String(w), String($0)) } }.count
        return close == qWords.count ? 0.55 : 0.4 * Double(close) / Double(qWords.count)
    }

    /// The query against a song or album and its artist together, so "blinding lights weeknd" finds the song.
    static func match(_ query: String, title: String, artist: String) -> Double {
        let alone = match(query, title)
        let byArtist = match(query, artist) * 0.75
        let both = match(query, title + " " + artist)
        let split = splitMatch(query, title: title, artist: artist)
        return max(alone, byArtist, both * 0.95, split)
    }

    /// Every word found in the title or the artist, the title carrying most of the query.
    private static func splitMatch(_ query: String, title: String, artist: String) -> Double {
        let words = normalise(query).split(separator: " ").map(String.init)
        guard words.count > 1 else { return 0 }
        let t = normalise(title).split(separator: " ").map(String.init), a = normalise(artist).split(separator: " ").map(String.init)
        var inTitle = 0, found = 0
        for w in words {
            if t.contains(where: { $0.hasPrefix(w) || near(w, $0) }) { inTitle += 1; found += 1 }
            else if a.contains(where: { $0.hasPrefix(w) || near(w, $0) }) { found += 1 }
        }
        guard found == words.count, inTitle > 0 else { return 0 }
        return 0.78
    }

    /// One letter out on a short word, two on a long one (a word being typed counts against its start).
    static func near(_ typed: String, _ word: String) -> Bool {
        guard typed.count >= 4 else { return false }
        let allowed = typed.count >= 8 ? 2 : 1
        let target = word.count > typed.count + allowed ? String(word.prefix(typed.count)) : word
        return distance(typed, target, limit: allowed) <= allowed
    }

    /// Edit distance, a swapped pair of letters counting as one ("lihgts" is one away from "lights").
    private static func distance(_ a: String, _ b: String, limit: Int) -> Int {
        let a = Array(a), b = Array(b)
        if abs(a.count - b.count) > limit { return limit + 1 }
        if a.isEmpty || b.isEmpty { return max(a.count, b.count) }
        var before = [Int](repeating: 0, count: b.count + 1)
        var last = Array(0...b.count)
        for i in 1...a.count {
            var row = [Int](repeating: 0, count: b.count + 1)
            row[0] = i
            for j in 1...b.count {
                row[j] = min(last[j] + 1, row[j - 1] + 1, last[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] { row[j] = min(row[j], before[j - 2] + 1) }
            }
            if row.min() ?? 0 > limit { return limit + 1 }
            before = last
            last = row
        }
        return last[b.count]
    }

    // MARK: Versions

    /// Sound-alike versions people rarely mean, anywhere in the song, album or artist name: they sink right down
    /// unless the query asks for them.
    private static let knockoffs = ["karaoke", "tribute", "made famous", "originally performed", "in the style of", "lullaby",
                                    "lullabies", "kidz bop", "rockabye baby", "lullapop", "8 bit", "music box", "string quartet",
                                    "twinkle twinkle little rock star", "mini pop kids", "kids bop", "cover version", "covers", "backing track", "baby sleep", "sleep music"]
    /// Other takes on a song, named in the brackets or after a dash in its title: just under the original unless asked for.
    private static let variants = ["remix", "sped up", "slowed", "reverb", "nightcore", "live", "acoustic", "version", "edit",
                                   "session", "sessions", "demo", "mix", "mashup", "rework", "a cappella", "acapella", "instrumental",
                                   "cover", "piano", "orchestral", "radio"]

    /// How much a version is pushed down for the query: 0 for the original or for what you asked for.
    static func versionPenalty(query: String, title: String, album: String = "", artist: String = "") -> Double {
        let q = " " + normalise(query) + " "
        let everything = " " + normalise("\(title) \(album) \(artist)") + " "
        if knockoffs.contains(where: { everything.contains(" \($0) ") && !q.contains(" \($0) ") }) { return 0.5 }
        let extras = " " + normalise(extrasOf(title)) + " "
        if variants.contains(where: { extras.contains(" \($0) ") && !q.contains(" \($0) ") }) { return 0.12 }
        return 0
    }

    /// The parts of a title in brackets or after " - ": "Blinding Lights (Remix)" → "Remix".
    private static func extrasOf(_ title: String) -> String {
        var parts: [String] = []
        if let dash = title.range(of: " - ") { parts.append(String(title[dash.upperBound...])) }
        for m in title.matches(of: /[\(\[]([^\)\]]*)[\)\]]/) { parts.append(String(m.1)) }
        return parts.joined(separator: " ")
    }

    // MARK: Score

    /// The parts of a result's score, each 0…1.
    struct Signals {
        var text: Double
        var popularity = 0.0
        var personal = 0.0
        /// Where Apple put it, as `position(_:)`: Apple's own order already leans towards what's popular.
        var apple = 0.0
        var penalty = 0.0
    }

    /// Words first, then popularity, then Apple's order, then you. Barely-matching results drop out.
    static func score(_ s: Signals) -> Double {
        guard s.text >= 0.3 else { return -1 }
        return s.text * 0.44 + s.popularity * 0.2 + s.apple * 0.26 + s.personal * 0.1 - s.penalty
    }

    /// Apple's place for a result turned into 0…1, falling away quickly after the first few.
    static func position(_ index: Int) -> Double { exp(-Double(index) / 8) }

    /// Plays turned into 0…1, so a few hundred plays is close to the top.
    static func plays(_ count: Int) -> Double { min(1, log(Double(count) + 1) / log(300)) }

    /// A chart place turned into 0…1: number one is 1, the bottom of a top 100 about 0.35.
    static func chart(_ rank: Int?) -> Double { rank.map { max(0.3, 1 - Double($0) / 150) } ?? 0 }
}
