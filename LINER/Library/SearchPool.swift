import Foundation

/// One Apple Music search's raw results, scored and put in order (see `SearchRanking`). Popularity comes from
/// Apple Music's charts and from how much each artist and song turns up across the results: a hit is on its
/// album, the deluxe and a few playlists' worth of compilations, a cover is there once.
struct SearchPool {
    typealias Results = AppleCatalog.SearchResults
    let query: String
    let artistRows: [[String: Any]]
    let albums: [AppleCatalog.Release]
    let songs: [AppleCatalog.Track]
    let charts: AppleCharts.Charts
    let taste: AppleCatalog.Taste

    func ranked() -> Results {
        // How often each artist, and each song by its title and artist, turns up.
        var byArtist: [Int: Int] = [:], bySong: [String: Int] = [:], byAlbum: [Int: Int] = [:]
        for t in songs {
            byArtist[t.artistID, default: 0] += 1
            bySong[songKey(t), default: 0] += 1
            byAlbum[t.collectionID, default: 0] += 1
        }
        for r in albums { byArtist[r.artistID, default: 0] += 1 }

        func artistPopularity(_ id: Int) -> Double {
            max(SearchRanking.chart(charts.artistRank[id]), min(1, Double(byArtist[id] ?? 0) / 8) * 0.8)
        }

        // The artist you typed, if you typed one: their songs come first, like an artist's top songs.
        let meant = artistRows.compactMap { row -> (id: Int, text: Double, strength: Double)? in
            guard let id = row["artistId"] as? Int, let name = row["artistName"] as? String else { return nil }
            let text = SearchRanking.match(query, name)
            return text >= 0.85 ? (id, text, text + artistPopularity(id)) : nil
        }.max { $0.strength < $1.strength }

        // Songs: one of each song by each artist, the best-scoring release of it.
        var bestSong: [String: (AppleCatalog.Track, Double, Double)] = [:]
        for (i, t) in songs.enumerated() {
            let chartSong = max(SearchRanking.chart(charts.songRank[t.id]), SearchRanking.chart(charts.titleRank[AppleCharts.key(t.name, t.artist)]) * 0.95)
            let spread = min(1, Double((bySong[songKey(t)] ?? 1) - 1) / 2) * 0.7
            let named = max(SearchRanking.match(query, title: t.name, artist: t.artist),
                            SearchRanking.match(query, title: SearchRanking.core(t.name), artist: t.artist))
            let onAlbum = SearchRanking.match(query, t.album) * 0.7
            var byMeant = 0.0
            if let meant, t.artistID == meant.id { byMeant = 0.8 + 0.15 * meant.text }
            let signals = SearchRanking.Signals(
                text: max(named, onAlbum, byMeant),
                popularity: max(chartSong, spread, artistPopularity(t.artistID) * 0.6),
                personal: taste.owned.contains(t.id) ? 1 : taste.plays(t.artist) * 0.7,
                apple: SearchRanking.position(i),
                penalty: SearchRanking.versionPenalty(query: query, title: t.name, album: t.album, artist: t.artist))
            let score = SearchRanking.score(signals)
            guard score >= 0 else { continue }
            if let have = bestSong[songKey(t)], have.1 >= score { continue }
            bestSong[songKey(t)] = (t, score, signals.text)
        }
        let rankedSongs = bestSong.values.sorted { $0.1 > $1.1 }

        // Albums: the deluxe and the standard edition count as one. Apple's album search can miss the album
        // everyone means (it only finds "BRAT" through its songs), so albums that several songs come from join in.
        var bestAlbum: [String: (AppleCatalog.Release, Double)] = [:]
        for (i, r) in (albums + albumsFromSongs(byAlbum)).enumerated() {
            let key = SearchRanking.core(r.name) + "|\(r.artistID)"
            let signals = SearchRanking.Signals(
                text: SearchRanking.match(query, title: r.title, artist: r.artist),
                popularity: max(SearchRanking.chart(charts.albumRank[r.id]), min(1, Double(byAlbum[r.id] ?? 0) / 3) * 0.7,
                                artistPopularity(r.artistID) * 0.6),
                personal: taste.plays(r.artist) * 0.8,
                apple: SearchRanking.position(i),
                penalty: SearchRanking.versionPenalty(query: query, title: r.name, artist: r.artist))
            let score = SearchRanking.score(signals)
            guard score >= 0 else { continue }
            if let have = bestAlbum[key], have.1 >= score { continue }
            bestAlbum[key] = (r, score)
        }
        let rankedAlbums = bestAlbum.values.sorted { $0.1 > $1.1 }

        // Artists: Apple lists the odd duplicate account under the same name; keep the one people play.
        var bestArtist: [String: Ranked] = [:]
        for (i, row) in artistRows.enumerated() {
            guard let id = row["artistId"] as? Int, let name = row["artistName"] as? String else { continue }
            let artist = AppleCatalog.CatalogArtist(id: id, name: name, genre: row["primaryGenreName"] as? String ?? "")
            let text = SearchRanking.match(query, name)
            let penalty = SearchRanking.versionPenalty(query: query, title: "", artist: name)
            guard penalty < 0.5 else { continue }
            let signals = SearchRanking.Signals(
                text: text < 0.5 ? 0 : text, popularity: artistPopularity(id), personal: taste.plays(name),
                apple: SearchRanking.position(i), penalty: penalty)
            let score = SearchRanking.score(signals)
            let key = SearchRanking.normalise(name)
            guard score >= 0 else { continue }
            if let have = bestArtist[key], have.score >= score { continue }
            bestArtist[key] = Ranked(artist: artist, score: score, text: text, popularity: artistPopularity(id))
        }
        let rankedArtists = bestArtist.values.sorted { $0.score > $1.score }

        return Results(top: top(rankedArtists.first, rankedAlbums.first, rankedSongs.first),
                       artists: rankedArtists.prefix(8).map(\.artist), albums: rankedAlbums.prefix(20).map(\.0),
                       songs: rankedSongs.prefix(30).map(\.0))
    }

    /// An artist scored for the top result.
    private struct Ranked {
        let artist: AppleCatalog.CatalogArtist
        let score: Double
        let text: Double
        let popularity: Double
    }

    /// The artist when you typed their name (or near enough), they're well known, no song has exactly the name you
    /// typed (unless the artist's name is exactly it too) and they're as strong as the best song; otherwise the
    /// best song, or an album that clearly beats it.
    private func top(_ artist: Ranked?, _ album: (AppleCatalog.Release, Double)?,
                     _ song: (AppleCatalog.Track, Double, Double)?) -> Results.Top? {
        let songScore = song?.1 ?? -1, albumScore = album?.1 ?? -1
        if let artist, artist.text >= 0.85, artist.popularity >= 0.35, artist.text >= 0.99 || (song?.2 ?? 0) < 0.95,
           artist.score + 0.08 >= max(songScore, albumScore) { return .artist(artist.artist) }
        if let album, albumScore > songScore + 0.05 { return .album(album.0) }
        if let song { return .song(song.0) }
        if let album { return .album(album.0) }
        return artist.map { .artist($0.artist) }
    }

    /// Albums that at least four of the songs come from and that aren't in the album results already.
    private func albumsFromSongs(_ counts: [Int: Int]) -> [AppleCatalog.Release] {
        let known = Set(albums.map(\.id))
        var made: [Int: AppleCatalog.Release] = [:]
        for t in songs where (counts[t.collectionID] ?? 0) >= 4 && !known.contains(t.collectionID) && made[t.collectionID] == nil {
            made[t.collectionID] = AppleCatalog.Release(id: t.collectionID, name: t.album, artist: t.artist, artwork: t.artwork,
                                                        releaseDate: t.releaseDate, trackCount: max(4, counts[t.collectionID] ?? 4),
                                                        genre: t.genre, artistID: t.artistID)
        }
        return songs.compactMap { made.removeValue(forKey: $0.collectionID) }
    }

    private func songKey(_ t: AppleCatalog.Track) -> String { SearchRanking.core(t.name) + "|\(t.artistID)" }
}
