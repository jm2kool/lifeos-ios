import PhotosUI
import SwiftUI

/// Your own video for an artist (Edit → Choose Video… on their page): it loops silently in place of their photo at
/// the top of the page. Its first frame becomes their photo too, so lists, pins and the page's colour match it.
/// Kept with the motion covers, cut to a 20-second loop.
@MainActor @Observable
final class ArtistVideos {
    static let shared = ArtistVideos()
    private var revision = 0
    private let defaults = UserDefaults.standard

    private func key(_ name: String) -> String { "artistVideo.\(MediaKey.normalise(name))" }

    /// The artist's video, if you gave them one.
    func url(for name: String) -> URL? {
        _ = revision
        guard let file = defaults.string(forKey: key(name)) else { return nil }
        let url = MotionCoverFiles.url(file)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Imports the picked video. Returns false when it couldn't be read.
    func choose(_ item: PhotosPickerItem, for name: String) async -> Bool {
        let id = "artist-\(MediaKey.normalise(name))"
        guard let file = await MotionCoverImport.importVideo(item, id: id) else { return false }
        remove(name, keepPhoto: true)
        defaults.set(file, forKey: key(name))
        let url = MotionCoverFiles.url(file)
        if let still = await MotionCoverImport.firstFrame(url), let jpeg = still.jpegData(compressionQuality: 0.9) {
            await ArtistImageStore.shared.setOwn(jpeg, for: name)
            ArtistPhotos.shared.bump(name)
        }
        revision += 1
        return true
    }

    /// Takes the video away (and the photo made from it, unless you're replacing it).
    func remove(_ name: String, keepPhoto: Bool = false) {
        guard let file = defaults.string(forKey: key(name)) else { return }
        try? FileManager.default.removeItem(at: MotionCoverFiles.url(file))
        defaults.removeObject(forKey: key(name))
        revision += 1
        if !keepPhoto { Task { await ArtistPhotos.shared.reset(name) } }
    }
}

extension View {
    /// The artist's video over their photo, when they have one, filling the same frame.
    func artistVideo(_ name: String) -> some View {
        overlay {
            if let url = ArtistVideos.shared.url(for: name) {
                LoopingVideo(url: url).allowsHitTesting(false).transition(.opacity)
            }
        }
    }
}
