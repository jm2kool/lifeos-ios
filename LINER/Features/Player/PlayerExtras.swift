import SwiftUI

/// Pieces of the full player that later phases fill in (motion backgrounds, lyrics, passports, hearts).
@MainActor
enum PlayerExtras {
    /// Full-screen background: your motion cover, else a Living Cover, else the still (always filling the screen).
    /// `behind` is set between the cover and its subject, on the Living Cover or the still.
    @ViewBuilder static func background(item: QueueItem?, image: UIImage?, look: ArtworkLook,
                                        behind: LivingCoverView.Behind? = nil) -> some View {
        if let item, let motion = MotionLookup.file(for: item) {
            LoopingVideo(url: MotionCoverFiles.url(motion))
        } else if let image, let song = item?.song, StudioStore.shared.motion(song.albumID) != .off {
            StudioMotionView(image: image, motion: StudioStore.shared.motion(song.albumID), focus: look.focus, key: CoverArt.key(for: .library(song)),
                             behind: behind)
        } else if let image, let item, MotionSettings.livingCoversOn {
            LivingCoverView(image: image, look: look, key: CoverArt.key(for: item), behind: behind)
        } else if let image, let behind {
            LivingCoverView(image: image, look: look, key: item.map { CoverArt.key(for: $0) } ?? "", behind: behind, still: true)
        } else if let image {
            FocusedFillImage(image: image, focus: look.focus)
        } else {
            Color.clear
        }
    }

    /// Whether the background is the cover itself (not a video), so lyrics can go behind its subject. Studio's
    /// motion (Zoom, Drift, Light…) moves the cut-out with the cover, so it counts; only a video cover doesn't.
    static func showsStillCover(_ item: QueueItem) -> Bool {
        MotionLookup.file(for: item) == nil
    }

    @ViewBuilder static func songPassport(for item: QueueItem?) -> some View {
        if let item { SongPassportSheet(item: item) }
    }

    @ViewBuilder static func heartButton(for item: QueueItem) -> some View {
        HeartButton(item: item)
    }

    @ViewBuilder static func moreMenu(item: QueueItem?, dismiss: @escaping () -> Void, share: @escaping () -> Void,
                                      lyrics: @escaping () -> Void, equalizer: @escaping () -> Void) -> some View {
        Menu {
            Button("Share Now Playing", systemImage: "square.and.arrow.up", action: share)
            Button("Lyrics", systemImage: "quote.bubble", action: lyrics)
            Section { PlayerSoundMenu(equalizer: equalizer) }
            PlayerMenuExtras(item: item)
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 16, weight: .semibold)).frame(width: 42, height: 42)
        }
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("More")
    }
}
