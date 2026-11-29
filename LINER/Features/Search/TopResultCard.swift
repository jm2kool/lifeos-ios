import SwiftUI

/// The big card at the top of search results: the artist, album or song you most likely meant. An artist opens
/// their Page, an album its tracklist, a song plays (with the rest of the results after it).
struct TopResultCard: View {
    let top: AppleCatalog.SearchResults.Top
    /// The results' songs as they play, and as they came from Apple, in the same order.
    let songs: [Song]
    let tracks: [AppleCatalog.Track]
    @Environment(LibraryService.self) private var library
    @Environment(PlaybackCoordinator.self) private var player

    var body: some View {
        switch top {
        case .artist(let a):
            NavigationLink(value: a.artist(in: library.snapshot)) {
                card(kind: "Artist", title: a.name, detail: a.genre) {
                    ArtistPortraitView(name: a.name, fallbackAlbumID: nil).frame(width: 96, height: 96).clipShape(Circle())
                }
            }
            .buttonStyle(.plain)
        case .album(let r):
            NavigationLink(value: r) {
                card(kind: r.isSingleOrEP ? (r.trackCount <= 3 ? "Single" : "EP") : "Album", title: r.title, detail: r.artist) {
                    CatalogArtwork(url: r.artwork, cornerRadius: 8).frame(width: 96, height: 96)
                }
            }
            .buttonStyle(.plain)
        case .song(let t):
            let i = tracks.firstIndex { $0.id == t.id }
            Button {
                if let i, songs.indices.contains(i) { player.play(songs: songs, startAt: i) }
            } label: {
                card(kind: "Song", title: t.name, detail: t.artist) {
                    CatalogArtwork(url: t.artwork, cornerRadius: 8).frame(width: 96, height: 96)
                }
            }
            .buttonStyle(.plain)
            .contextMenu { if let i, songs.indices.contains(i) { CatalogSongMenu(song: songs[i]) } }
        }
    }

    private func card(kind: String, title: String, detail: String, @ViewBuilder art: () -> some View) -> some View {
        HStack(spacing: 16) {
            art()
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 22, weight: .bold)).lineLimit(2).minimumScaleFactor(0.8)
                Text([kind, detail].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.system(size: 14)).foregroundStyle(Palette.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            if case .song = top {
                Image(systemName: "play.fill").font(.system(size: 18)).frame(width: 44, height: 44)
                    .glassEffect(.regular.interactive(), in: .circle).accessibilityHidden(true)
            } else {
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Palette.faint)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white.opacity(0.07)))
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Top result, \(kind): \(title)\(detail.isEmpty ? "" : ", \(detail)")")
    }
}

#Preview {
    let track = AppleCatalog.Track(id: 1, name: "Blinding Lights", artist: "The Weeknd", album: "After Hours", collectionID: 2, artwork: nil,
                                   duration: 200, trackNumber: 9, discNumber: 1, genre: "R&B", releaseDate: nil)
    return NavigationStack {
        TopResultCard(top: .song(track), songs: [], tracks: [track]).padding(16)
    }
    .environment(PreviewData.library).environment(PreviewData.player).preferredColorScheme(.dark)
}
