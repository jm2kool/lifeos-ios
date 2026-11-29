import SwiftUI

/// How the full player shows the line being sung: big behind the person on the cover, or the two small lines
/// above the song's name.
enum PlayerLyricsStyle: String, CaseIterable, Identifiable {
    case behind, lines
    var id: String { rawValue }
    var label: String { self == .behind ? "Behind the cover" : "Small lines" }
    static let key = "playerLyrics"
}

/// What the player needs to set the lyric behind the subject: the cover's cut-out, where the head is, the
/// cover's colours and synced lyrics. Ready only when all of them are there for the song that's playing.
@MainActor @Observable
final class PlayerSubject {
    private(set) var key = ""
    private(set) var cutout: UIImage?
    private(set) var top: CGFloat = 0.3
    private(set) var lyrics: Lyrics?
    private(set) var colours = AlbumColours.black

    func ready(for key: String) -> Bool { self.key == key && cutout != nil && lyrics?.isSynced == true }

    /// The colour of the words: the cover's own, lightened on dark covers so they read.
    var lit: Color { colours.isDark ? colours.primary.mix(with: .white, by: 0.3) : colours.primary }

    func load(_ item: QueueItem?, image: UIImage?) async {
        guard let item, let image else { clear(); return }
        let key = CoverArt.key(for: item)
        if key != self.key { clear() }
        let cut = await SubjectMask.cutout(image, key: key)
        guard let cut else { clear(); return }
        let found = await LyricsStore.lyrics(for: item)
        let palette = await AlbumPalette.colours(for: image, key: key)
        guard !Task.isCancelled else { return }
        withAnimation(.liner) {
            self.key = key
            cutout = cut
            top = SubjectMask.top(for: key) ?? 0.3
            lyrics = found
            colours = palette
        }
    }

    private func clear() { key = ""; cutout = nil; lyrics = nil }
}
