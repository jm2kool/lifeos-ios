import SwiftUI

/// The artist under an album's title: their logo when there is one (yours from Edit Logo, else TheAudioDB's, joined
/// with an "&" for duos, as on their page), in white or your logo's own tint, and their name in small capitals
/// when there's no logo.
struct ArtistNameLine: View {
    let name: String
    var size: CGFloat = 12
    var coverColor: Color = .white
    @State private var logo: UIImage?

    var body: some View {
        let key = LookKey.artist(name)
        Group {
            if let mine = LookStore.shared.logo(key) {
                TintedLogo(image: mine, tint: LookStore.shared.look(key).tint, coverColor: coverColor)
                    .frame(maxWidth: 220, maxHeight: size * 2.6, alignment: .leading)
            } else if let logo {
                Image(uiImage: logo).renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(.white)
                    .frame(maxWidth: 220, maxHeight: size * 2.6, alignment: .leading)
                    .transition(.opacity)
            } else {
                Text(name).linerLabel(size: size)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .animation(.liner, value: logo != nil)
        .accessibilityElement()
        .accessibilityLabel(name)
        .task(id: name) {
            if let hit = ArtistLogoStore.shared.cached(name) { logo = hit; return }
            guard !ArtistLogoStore.shared.knownMissing(name) else { return }
            logo = await ArtistLogoStore.shared.logo(for: name)
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 20) {
        ArtistNameLine(name: "Charli xcx")
        ArtistNameLine(name: "Someone Without A Logo")
    }
    .padding().background(.black)
}
