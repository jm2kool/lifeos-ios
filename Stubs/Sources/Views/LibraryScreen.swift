import SwiftUI
import PhotosUI

struct LibraryScreen: View {
    @Environment(Store.self) private var store
    @Environment(Vault.self) private var vault
    @State private var picked: PhotosPickerItem?
    @State private var editing: Stub?
    @State private var showSettings = false
    @State private var loading = false

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                if !vault.isReady { signingBanner.padding(.horizontal).padding(.top, 4) }
                if store.stubs.isEmpty {
                    empty
                } else {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(store.stubs) { stub in
                            Button { editing = stub } label: {
                                LivePassCard(stub: stub, width: 358, compact: true)
                                    .overlay(alignment: .topTrailing) {
                                        if stub.addedToWallet != nil {
                                            Image(systemName: "wallet.bifold.fill")
                                                .font(.caption2).padding(5)
                                                .background(.black.opacity(0.5), in: Circle())
                                                .padding(.top, 26).padding(.trailing, 8)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) { store.delete(stub) } label: { Label("Delete", systemImage: "trash") }
                            }
                        }
                    }
                    .padding()
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Stubs")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: vault.isReady ? "checkmark.seal" : "gearshape") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(selection: $picked, matching: .images) {
                        if loading { ProgressView() } else { Image(systemName: "plus") }
                    }
                }
            }
            .onChange(of: picked) { _, item in
                guard let item else { return }
                Task { await create(from: item) }
            }
            .sheet(item: $editing) { stub in
                EditorScreen(stub: stub)
                    .environment(store).environment(vault)
            }
            .sheet(isPresented: $showSettings) {
                SettingsScreen().environment(vault)
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 18) {
            Image(systemName: "ticket")
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(.tint)
                .padding(.top, 80)
            Text("Keep it in your Wallet").font(.title2.bold())
            Text("Pick a photo from a night worth remembering. Stubs turns it into an Apple Wallet pass, with no QR code needed.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary).padding(.horizontal, 40)
            PhotosPicker(selection: $picked, matching: .images) {
                Label("Choose a photo", systemImage: "photo.on.rectangle").padding(.horizontal, 8).padding(.vertical, 4)
            }
            .buttonStyle(.glassProminent)
        }
        .frame(maxWidth: .infinity)
    }

    private var signingBanner: some View {
        Button { showSettings = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "signature").font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(vault.hasPendingRequest ? "Waiting for your certificate" : "Set up signing").font(.subheadline.bold())
                    Text(vault.problem ?? "Wallet only accepts passes signed with a Pass Type ID certificate. You can design passes now and add them later.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .padding(14)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func create(from item: PhotosPickerItem) async {
        loading = true
        defer { loading = false; picked = nil }
        guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return }
        let info = PhotoInfo(data: data)
        var stub = Stub()
        stub.date = info.date ?? Date()
        stub.showTime = false
        stub.photoFile = store.storePhoto(image, for: stub.id)
        if let photo = store.photo(stub) { stub.tintHex = Color(uiColor: Artwork.averageColor(photo).vivid).hex }
        if let loc = info.location, let place = await PhotoInfo.placeName(for: loc) { stub.venue = place }
        store.upsert(stub)
        editing = stub
    }
}

extension UIColor {
    /// The photo's average colour pushed bright enough to use as an accent.
    var vivid: UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return UIColor(hue: h, saturation: max(s, 0.55), brightness: max(b, 0.85), alpha: 1)
    }
}
