import Foundation

/// Apple Music's most-played charts for your country (Apple's public marketing feed, no key): the top 100 songs
/// and albums, used to lift popular results in search and to show what's popular before you type. Kept for six
/// hours; search works the same without it, only without the chart boost.
enum AppleCharts {
    struct Entry: Sendable, Hashable {
        let id: Int
        let name: String
        let artist: String
        let artistID: Int
    }

    struct Charts: Sendable {
        var songs: [Entry] = []
        var albums: [Entry] = []
        /// Chart places (1 is the top) by Apple ID.
        var songRank: [Int: Int] = [:]
        var albumRank: [Int: Int] = [:]
        /// Each artist's best place on either chart.
        var artistRank: [Int: Int] = [:]
        /// The best place of each song by its title and artist, so another release of a chart song counts too.
        var titleRank: [String: Int] = [:]
    }

    nonisolated(unsafe) private static var cached: (Charts, Date)?
    private static let lock = NSLock()

    /// The charts, fetched at most every six hours.
    static func current() async -> Charts {
        if let hit = lock.withLock({ cached }), Date.now.timeIntervalSince(hit.1) < 6 * 3600 { return hit.0 }
        async let s = entries("songs")
        async let a = entries("albums")
        var charts = Charts(songs: await s, albums: await a)
        guard !charts.songs.isEmpty || !charts.albums.isEmpty else { return lock.withLock { cached?.0 } ?? Charts() }
        for (i, e) in charts.songs.enumerated() {
            charts.songRank[e.id] = i + 1
            let k = key(e.name, e.artist)
            charts.titleRank[k] = min(charts.titleRank[k] ?? .max, i + 1)
            charts.artistRank[e.artistID] = min(charts.artistRank[e.artistID] ?? .max, i + 1)
        }
        for (i, e) in charts.albums.enumerated() {
            charts.albumRank[e.id] = i + 1
            charts.artistRank[e.artistID] = min(charts.artistRank[e.artistID] ?? .max, i + 1)
        }
        let done = charts
        lock.withLock { cached = (done, .now) }
        return done
    }

    /// The key a chart song is known by: its core title and its artist.
    static func key(_ title: String, _ artist: String) -> String { SearchRanking.core(title) + "|" + SearchRanking.normalise(artist) }

    private static func entries(_ kind: String) async -> [Entry] {
        let country = AppleCatalog.country.lowercased()
        guard let url = URL(string: "https://rss.marketingtools.apple.com/api/v2/\(country)/music/most-played/100/\(kind).json") else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        guard let (data, response) = try? await URLSession.shared.data(for: request), (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let feed = json["feed"] as? [String: Any], let results = feed["results"] as? [[String: Any]] else { return [] }
        return results.compactMap { r in
            guard let id = (r["id"] as? String).flatMap(Int.init), let name = r["name"] as? String else { return nil }
            return Entry(id: id, name: name, artist: r["artistName"] as? String ?? "",
                         artistID: (r["artistId"] as? String).flatMap(Int.init) ?? 0)
        }
    }
}
