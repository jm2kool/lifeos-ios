import Foundation
import UIKit
import Observation

@MainActor
@Observable
final class Store {
    var stubs: [Stub] = []

    private let folder: URL
    private var listURL: URL { folder.appendingPathComponent("stubs.json") }
    private var photos: URL { folder.appendingPathComponent("Photos", isDirectory: true) }

    init() {
        folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: photos, withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: listURL) {
            let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601
            stubs = (try? d.decode([Stub].self, from: data)) ?? []
        }
    }

    func save() {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        if let data = try? e.encode(stubs) { try? data.write(to: listURL, options: .atomic) }
    }

    func upsert(_ stub: Stub) {
        if let i = stubs.firstIndex(where: { $0.id == stub.id }) { stubs[i] = stub } else { stubs.insert(stub, at: 0) }
        save()
    }

    func delete(_ stub: Stub) {
        stubs.removeAll { $0.id == stub.id }
        try? FileManager.default.removeItem(at: photoURL(stub))
        ImageCache.shared.forget(stub.photoFile)
        save()
    }

    func photoURL(_ stub: Stub) -> URL { photos.appendingPathComponent(stub.photoFile) }

    /// Keeps a downsized copy of the photo (long side 2400 px is plenty for a 3x pass).
    func storePhoto(_ image: UIImage, for id: UUID) -> String {
        let name = "\(id.uuidString).jpg"
        let resized = image.resized(maxSide: 2400)
        if let data = resized.jpegData(compressionQuality: 0.9) {
            try? data.write(to: photos.appendingPathComponent(name), options: .atomic)
        }
        ImageCache.shared.forget(name)
        return name
    }

    func photo(_ stub: Stub) -> UIImage? {
        ImageCache.shared.image(stub.photoFile) { UIImage(contentsOfFile: photoURL(stub).path) }
    }
}

final class ImageCache {
    static let shared = ImageCache()
    private let cache = NSCache<NSString, UIImage>()
    func image(_ key: String, load: () -> UIImage?) -> UIImage? {
        if let hit = cache.object(forKey: key as NSString) { return hit }
        guard let img = load() else { return nil }
        cache.setObject(img, forKey: key as NSString)
        return img
    }
    func forget(_ key: String) { cache.removeObject(forKey: key as NSString) }
}

extension UIImage {
    func resized(maxSide: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxSide else { return normalized() }
        let scale = maxSide / longest
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in draw(in: CGRect(origin: .zero, size: target)) }
    }

    /// Bakes in the EXIF orientation so CoreImage and cropping see the photo the right way up.
    func normalized() -> UIImage {
        guard imageOrientation != .up else { return self }
        let format = UIGraphicsImageRendererFormat(); format.scale = scale
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in draw(in: CGRect(origin: .zero, size: size)) }
    }
}
