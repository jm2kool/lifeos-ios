import SwiftUI

/// Renders artwork off the main thread and remembers it, keyed by everything that changes the picture.
@MainActor
final class ArtworkCache {
    static let shared = ArtworkCache()
    private let cache = NSCache<NSString, UIImage>()

    func key(_ stub: Stub, width: CGFloat) -> String {
        "\(stub.photoFile)|\(stub.finish.rawValue)|\(stub.tintHex)|\(stub.crop.zoom)|\(stub.crop.x)|\(stub.crop.y)|\(Int(width))"
    }

    func cached(_ stub: Stub, width: CGFloat) -> UIImage? { cache.object(forKey: key(stub, width: width) as NSString) }

    func render(_ stub: Stub, photo: UIImage, width: CGFloat) async -> UIImage? {
        let k = key(stub, width: width) as NSString
        if let hit = cache.object(forKey: k) { return hit }
        let out = await Task.detached(priority: .userInitiated) { Artwork.render(photo, stub: stub, width: width) }.value
        if let out { cache.setObject(out, forKey: k) }
        return out
    }
}

/// An in-app look at the pass: artwork full-bleed, date on top, details on a frosted panel.
struct PassCard: View {
    let stub: Stub
    let artwork: UIImage?
    var compact = false

    var body: some View {
        ZStack {
            Rectangle().fill(Color(hex: stub.tintHex).opacity(0.35))
            if let artwork {
                Image(uiImage: artwork).resizable().scaledToFill()
            } else {
                ProgressView().tint(.white)
            }
        }
        .aspectRatio(358.0 / 448.0, contentMode: .fit)
        .overlay(alignment: .top) { header }
        .overlay(alignment: .bottom) { panel }
        .clipShape(RoundedRectangle(cornerRadius: compact ? 16 : 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: compact ? 16 : 26, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
    }

    private var header: some View {
        HStack {
            Image(systemName: stub.kind.symbol)
            Spacer()
            Text(stub.dateText)
        }
        .font(.system(size: compact ? 10 : 14, weight: .semibold))
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.45), radius: 6)
        .padding(compact ? 10 : 16)
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: compact ? 2 : 6) {
            Text(stub.kind.label.uppercased())
                .font(.system(size: compact ? 8 : 11, weight: .bold)).tracking(1)
                .foregroundStyle(.white.opacity(0.7))
            Text(stub.title.isEmpty ? "Untitled" : stub.title)
                .font(.system(size: compact ? 15 : 26, weight: .bold))
                .lineLimit(2).minimumScaleFactor(0.7)
            if !stub.venue.isEmpty {
                Text(stub.venue).font(.system(size: compact ? 10 : 15, weight: .medium)).lineLimit(1)
                    .foregroundStyle(.white.opacity(0.85))
            }
            if !stub.footer.isEmpty && !compact {
                Text(stub.footer).font(.system(size: 13)).foregroundStyle(.white.opacity(0.7)).padding(.top, 4)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(compact ? 10 : 18)
        .background(.ultraThinMaterial.opacity(0.9))
        .environment(\.colorScheme, .dark)
    }
}

/// A PassCard that renders its own artwork.
struct LivePassCard: View {
    @Environment(Store.self) private var store
    let stub: Stub
    var width: CGFloat = 358 * 2
    var compact = false
    @State private var artwork: UIImage?

    var body: some View {
        PassCard(stub: stub, artwork: artwork ?? ArtworkCache.shared.cached(stub, width: width), compact: compact)
            .task(id: ArtworkCache.shared.key(stub, width: width)) {
                guard let photo = store.photo(stub) else { return }
                if let img = await ArtworkCache.shared.render(stub, photo: photo, width: width) { artwork = img }
            }
    }
}
