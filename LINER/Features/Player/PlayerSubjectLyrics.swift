import SwiftUI

/// How the full player shows the line being sung: big behind the person on the cover, or the two small lines
/// above the song's name.
enum PlayerLyricsStyle: String, CaseIterable, Identifiable {
    case behind, lines
    var id: String { rawValue }
    var label: String { self == .behind ? "Behind the cover" : "Small lines" }
    static let key = "playerLyrics"
}

/// What the full player does with the line being sung on the cover.
enum PlayerBigLyrics: Equatable {
    /// Set behind the person on the cover.
    case behind
    /// The moving lyric video over the cover: the subject fills too much of it (or there's none to lift out).
    case video
}

/// What the player needs for big lyrics on the cover: the cover's cut-out, where the head is and how much of the
/// cover the subject fills, the cover's colours and synced lyrics.
@MainActor @Observable
final class PlayerSubject {
    private(set) var key = ""
    private(set) var cutout: UIImage?
    private(set) var top: CGFloat = 0.3
    private(set) var coverage = 0.0
    private(set) var lyrics: Lyrics?
    private(set) var colours = AlbumColours.black

    /// Synced lyrics are loaded for this cover.
    func hasLyrics(for key: String) -> Bool { self.key == key && lyrics?.isSynced == true }

    /// The subject is too big for words to fit above it (most of the cover, or right up to its top edge), or
    /// Vision found none: the lyric video goes over the cover instead.
    var massive: Bool { cutout == nil || coverage >= 0.6 || top < 0.03 }

    /// Words can go behind the subject of this cover.
    func fits(for key: String) -> Bool { hasLyrics(for: key) && !massive }

    /// The colour of the words: the cover's own, lightened on dark covers so they read.
    var lit: Color { colours.isDark ? colours.primary.mix(with: .white, by: 0.3) : colours.primary }

    func load(_ item: QueueItem?, image: UIImage?) async {
        guard let item, let image else { clear(); return }
        let key = CoverArt.key(for: item)
        if key != self.key { clear() }
        let cut = await SubjectMask.cutout(image, key: key)
        let found = await LyricsStore.lyrics(for: item)
        let palette = await AlbumPalette.colours(for: image, key: key)
        guard !Task.isCancelled else { return }
        withAnimation(.liner) {
            self.key = key
            cutout = cut
            top = SubjectMask.top(for: key) ?? 0.3
            coverage = SubjectMask.coverage(for: key) ?? 0
            lyrics = found
            colours = palette
        }
    }

    private func clear() { key = ""; cutout = nil; lyrics = nil; coverage = 0 }
}
