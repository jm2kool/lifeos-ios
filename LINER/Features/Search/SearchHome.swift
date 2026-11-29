import SwiftUI

/// The searches you made, newest first, kept on this iPhone (the last ten).
enum RecentSearches {
    private static let key = "search.recent"

    static var all: [String] { UserDefaults.standard.stringArray(forKey: key) ?? [] }

    static func add(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.count > 1 else { return }
        let rest = all.filter { $0.caseInsensitiveCompare(t) != .orderedSame }
        UserDefaults.standard.set(Array(([t] + rest).prefix(10)), forKey: key)
    }

    static func remove(_ text: String) { UserDefaults.standard.set(all.filter { $0 != text }, forKey: key) }
    static func clear() { UserDefaults.standard.removeObject(forKey: key) }
}

/// Search before you type, like Spotify's and Apple Music's: your recent searches, then what's popular on Apple
/// Music right now (its most-played chart) to play straight away.
struct SearchHome: View {
    let pick: (String) -> Void
    @Environment(LibraryService.self) private var library
    @Environment(PlaybackCoordinator.self) private var player
    @State private var recent = RecentSearches.all
    @State private var popular: [AppleCatalog.Track] = []

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 14) {
            if !recent.isEmpty {
                HStack {
                    SectionLabel("Recent searches")
                    Spacer()
                    Button("Clear") { RecentSearches.clear(); withAnimation { recent = [] } }
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.secondary).buttonStyle(.plain)
                }
                ForEach(recent, id: \.self) { text in
                    HStack(spacing: 12) {
                        Image(systemName: "clock.arrow.circlepath").foregroundStyle(Palette.secondary)
                        Text(text).font(.system(size: 16)).lineLimit(1)
                        Spacer()
                        Button { RecentSearches.remove(text); withAnimation { recent = RecentSearches.all } } label: {
                            Image(systemName: "xmark").font(.caption).foregroundStyle(Palette.faint)
                        }
                        .buttonStyle(.plain).accessibilityLabel("Remove \(text)")
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { pick(text) }
                }
            }
            if !popular.isEmpty {
                SectionLabel("Popular now").padding(.top, recent.isEmpty ? 0 : 10)
                let mine = library.snapshot.songsByStoreID
                let songs = popular.map { $0.song(in: library.snapshot, byStoreID: mine) }
                ForEach(Array(popular.enumerated()), id: \.element.id) { i, track in
                    Button { player.play(songs: songs, startAt: i) } label: {
                        HStack(spacing: 12) {
                            Text("\(i + 1)").font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .foregroundStyle(Palette.secondary).frame(width: 22)
                            CatalogArtwork(url: track.artwork, cornerRadius: 6).frame(width: 46, height: 46)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(track.name).font(.system(size: 16)).lineLimit(1)
                                Text(track.artist).font(.system(size: 13)).foregroundStyle(Palette.secondary).lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .contextMenu { CatalogSongMenu(song: songs[i]) }
                }
            } else if recent.isEmpty {
                EmptyStateView(symbol: "magnifyingglass", title: "Search Apple Music",
                               message: "Any artist, album or song — play it, queue it or add it to your library.")
            }
        }
        .task { if popular.isEmpty { popular = await AppleCatalog.popular() } }
        .onAppear { recent = RecentSearches.all }
    }
}

#Preview {
    ScrollView { SearchHome { _ in }.padding(16) }
        .environment(PreviewData.library).environment(PreviewData.player).preferredColorScheme(.dark)
}
