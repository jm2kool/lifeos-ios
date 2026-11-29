@preconcurrency import MediaPlayer

/// Searching the whole Apple Music catalogue (iTunes Search API: no key, no MusicKit), and adding what you find
/// to your library through MediaPlayer.
extension AppleCatalog {
    struct CatalogArtist: Identifiable, Hashable, Sendable {
        let id: Int
        let name: String
        let genre: String
    }

    struct SearchResults: Sendable {
        /// The one thing you most likely meant, shown big at the top (like Spotify's and Apple Music's Top Result).
        enum Top: Sendable, Hashable {
            case artist(CatalogArtist), album(Release), song(Track)
        }
        var top: Top?
        var artists: [CatalogArtist] = []
        var albums: [Release] = []
        var songs: [Track] = []
        var isEmpty: Bool { artists.isEmpty && albums.isEmpty && songs.isEmpty }
    }

    /// What you listen to, for nudging search towards it: plays per artist (by normalised name) and the Apple
    /// Music IDs of songs you have.
    struct Taste: Sendable {
        var artistPlays: [String: Int] = [:]
        var owned: Set<Int> = []

        @MainActor init(_ snapshot: LibrarySnapshot) {
            for a in snapshot.artists { artistPlays[SearchRanking.normalise(a.name), default: 0] += a.playCount }
            owned = Set(snapshot.songs.compactMap { Int($0.storeID) })
        }

        init() {}

        func plays(_ artist: String) -> Double { SearchRanking.plays(artistPlays[SearchRanking.normalise(artist)] ?? 0) }
    }

    /// Artists, albums and songs matching the text, best first (see `SearchRanking`), with a top result.
    static func search(_ text: String, taste: Taste = Taste()) async -> SearchResults {
        let term = text.trimmingCharacters(in: .whitespaces)
        guard !term.isEmpty else { return SearchResults() }
        async let a = fetch("search", ["term": term, "entity": "musicArtist", "limit": "12"])
        async let b = fetch("search", ["term": term, "entity": "album", "limit": "50"])
        async let s = fetch("search", ["term": term, "entity": "song", "limit": "80"])
        async let c = AppleCharts.current()
        let artistRows = results(await a)
        let found = SearchPool(query: term, artistRows: artistRows, albums: results(await b).compactMap(release),
                               songs: results(await s).compactMap(track), charts: await c, taste: taste)
        return found.ranked()
    }

    /// Popular songs right now, in chart order, ready to play (for the search page before you type).
    static func popular(limit: Int = 20) async -> [Track] {
        let ids = await AppleCharts.current().songs.prefix(limit).map { String($0.id) }
        guard !ids.isEmpty else { return [] }
        let tracks = results(await fetch("lookup", ["id": ids.joined(separator: ",")])).compactMap(track)
        let byID = Dictionary(tracks.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return ids.compactMap { Int($0).flatMap { byID[$0] } }
    }

    /// Adds a song or album to your Apple Music library by its Apple Music ID (needs a subscription).
    @MainActor static func addToLibrary(_ productID: String, done: @escaping @MainActor @Sendable (Bool) -> Void) {
        MPMediaLibrary.default().addItem(withProductID: productID) { @Sendable entities, error in
            let ok = error == nil && !entities.isEmpty
            Task { @MainActor in done(ok) }
        }
    }
}

extension AppleCatalog.CatalogArtist {
    /// The artist as a page can show it: your library's artist when you have them, otherwise one with only
    /// their Apple Music Page.
    @MainActor func artist(in snapshot: LibrarySnapshot) -> Artist {
        if let mine = snapshot.artist(named: name) { return mine }
        return Artist(id: MediaKey.normalise(name), name: name, albumIDs: [], songCount: 0, playCount: 0, dateAdded: .now, rating: 0)
    }
}
