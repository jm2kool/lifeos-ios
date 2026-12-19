import SwiftUI
import PassKit

struct EditorScreen: View {
    @Environment(Store.self) private var store
    @Environment(Vault.self) private var vault
    @Environment(\.dismiss) private var dismiss

    @State var stub: Stub
    @State private var artwork: UIImage?
    @State private var cropping = false
    @State private var dragStart: Crop?
    @State private var pinchStart: Double?
    @State private var addPass: PKPass?
    @State private var shareURL: URL?
    @State private var working = false
    @State private var errorText: String?
    @State private var showSettings = false
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    preview
                    actions
                    finishPicker
                    details
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(stub.title.isEmpty ? "New stub" : stub.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .destructive) { confirmDelete = true } label: { Image(systemName: "trash") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { store.upsert(stub); dismiss() }.bold()
                }
            }
            .confirmationDialog("Delete this stub?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { store.delete(stub); dismiss() }
            } message: {
                Text("This removes it from Stubs. A pass you already added stays in Wallet until you remove it there.")
            }
            .alert("Couldn't make the pass", isPresented: .constant(errorText != nil)) {
                Button("OK") { errorText = nil }
                if errorText?.contains("certificate") == true { Button("Signing settings") { errorText = nil; showSettings = true } }
            } message: { Text(errorText ?? "") }
            .sheet(item: $addPass) { pass in
                AddPassSheet(pass: pass) { added in
                    if added { stub.addedToWallet = Date(); store.upsert(stub) }
                    addPass = nil
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showSettings) { SettingsScreen().environment(vault) }
            .onChange(of: stub) { _, new in store.upsert(new) }
        }
    }

    // MARK: Preview with drag-to-position and pinch-to-zoom

    private var preview: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                PassCard(stub: stub, artwork: artwork)
                if cropping, let photo = store.photo(stub) {
                    rawPhoto(photo, width: w)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.6), lineWidth: 1))
                }
            }
            .contentShape(Rectangle())
            .gesture(drag(width: w).simultaneously(with: pinch))
        }
        .aspectRatio(358.0 / 448.0, contentMode: .fit)
        .frame(maxWidth: 380)
        .task(id: ArtworkCache.shared.key(stub, width: 358 * 2)) {
            guard let photo = store.photo(stub) else { return }
            if let img = await ArtworkCache.shared.render(stub, photo: photo, width: 358 * 2) { artwork = img }
        }
        .overlay(alignment: .bottom) {
            Text("Drag to move · pinch to zoom").font(.caption2).foregroundStyle(.secondary).offset(y: 22)
        }
        .padding(.bottom, 10)
    }

    /// The untouched photo, placed exactly where the crop puts it, for smooth dragging.
    private func rawPhoto(_ photo: UIImage, width: CGFloat) -> some View {
        let r = Artwork.cropRect(imageSize: photo.size, crop: stub.crop)
        let s = width / r.width
        return Image(uiImage: photo)
            .resizable()
            .frame(width: photo.size.width * s, height: photo.size.height * s)
            .offset(x: -r.minX * s, y: -r.minY * s)
            .frame(width: width, height: width / Artwork.aspect, alignment: .topLeading)
            .clipped()
    }

    private func drag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { v in
                guard let photo = store.photo(stub) else { return }
                if dragStart == nil { dragStart = stub.crop; cropping = true }
                guard let start = dragStart else { return }
                let r = Artwork.cropRect(imageSize: photo.size, crop: start)
                let s = width / r.width
                let spareX = (photo.size.width - r.width) / 2 * s
                let spareY = (photo.size.height - r.height) / 2 * s
                var c = start
                if spareX > 0.5 { c.x = (start.x - v.translation.width / spareX).clampedUnit }
                if spareY > 0.5 { c.y = (start.y - v.translation.height / spareY).clampedUnit }
                stub.crop = c
            }
            .onEnded { _ in dragStart = nil; cropping = false }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { v in
                if pinchStart == nil { pinchStart = stub.crop.zoom; cropping = true }
                stub.crop.zoom = min(max((pinchStart ?? 1) * v.magnification, 1), 5)
            }
            .onEnded { _ in pinchStart = nil; cropping = false }
    }

    // MARK: Add to Wallet

    private var actions: some View {
        VStack(spacing: 10) {
            if vault.isReady {
                AddToWalletButton { Task { await build(forWallet: true) } }
                    .frame(height: 50)
                    .disabled(working)
                    .overlay { if working { ProgressView().tint(.white) } }
                Button { Task { await build(forWallet: false) } } label: {
                    Label("Share .pkpass", systemImage: "square.and.arrow.up").font(.subheadline)
                }
                .disabled(working)
                if let added = stub.addedToWallet {
                    Text("Sent to Wallet \(added.formatted(date: .abbreviated, time: .shortened)). Adding again updates that pass.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else {
                Button { showSettings = true } label: {
                    Label(vault.hasPendingRequest ? "Finish setting up signing" : "Set up signing to add to Wallet", systemImage: "signature")
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
            }
        }
        .padding(.top, 8)
        .sheet(item: $shareURL) { url in ShareSheet(items: [url]) }
    }

    private func build(forWallet: Bool) async {
        guard let signer = vault.signer, let photo = store.photo(stub) else { return }
        working = true
        defer { working = false }
        let current = stub
        do {
            let data = try await Task.detached(priority: .userInitiated) {
                try PassBuilder.build(current, photo: photo, signer: signer)
            }.value
            if forWallet {
                guard PKAddPassesViewController.canAddPasses() else { throw SigningError.signFailed("This device can't add passes to Wallet.") }
                addPass = try PKPass(data: data)
            } else {
                let name = (current.title.isEmpty ? "Stub" : current.title)
                    .components(separatedBy: CharacterSet.alphanumerics.union(.whitespaces).inverted).joined()
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).pkpass")
                try data.write(to: url, options: .atomic)
                shareURL = url
            }
        } catch {
            if let pk = error as? PKPassKitError {
                errorText = "Wallet rejected the pass (\(pk.code.rawValue)). This usually means the certificate isn't a valid Pass Type ID certificate, or Apple's intermediate certificate is missing. Check Signing settings."
            } else {
                errorText = error.localizedDescription
            }
        }
    }

    // MARK: Look

    private var finishPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("FINISH").font(.caption.bold()).foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Finish.allCases) { f in
                        Button { stub.finish = f } label: {
                            VStack(spacing: 6) {
                                FinishThumb(stub: stub, finish: f)
                                    .frame(width: 64, height: 80)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(stub.finish == f ? Color.accentColor : .clear, lineWidth: 2))
                                Text(f.label).font(.caption2).foregroundStyle(stub.finish == f ? .primary : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if stub.finish == .duotone || stub.finish == .neon {
                ColorPicker("Colour", selection: Binding(get: { Color(hex: stub.tintHex) }, set: { stub.tintHex = $0.hex }), supportsOpacity: false)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Words

    private var details: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("ON THE PASS").font(.caption.bold()).foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(StubKind.allCases) { k in
                        Button { stub.kind = k } label: {
                            Label(k.label, systemImage: k.symbol).font(.subheadline)
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(stub.kind == k ? Color.accentColor.opacity(0.9) : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            field("Title", text: $stub.title, prompt: "Fred again..")
            field("Where", text: $stub.venue, prompt: "Jio World Garden, Mumbai")

            VStack(spacing: 0) {
                DatePicker("Date", selection: $stub.date, displayedComponents: stub.showTime ? [.date, .hourAndMinute] : [.date])
                    .padding(14)
                Divider().padding(.leading, 14)
                Toggle("Show time", isOn: $stub.showTime).padding(14)
            }
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            field("Bottom line", text: $stub.footer, prompt: "with Riya · GA")

            VStack(alignment: .leading, spacing: 6) {
                Text("On the back").font(.subheadline).foregroundStyle(.secondary)
                TextField("What you want to remember", text: $stub.note, axis: .vertical)
                    .lineLimit(3...8)
                    .padding(14)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private func field(_ title: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            TextField(prompt, text: text)
                .padding(14)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}

private struct FinishThumb: View {
    @Environment(Store.self) private var store
    let stub: Stub
    let finish: Finish
    @State private var image: UIImage?

    private var variant: Stub { var s = stub; s.finish = finish; return s }

    var body: some View {
        ZStack {
            Color.white.opacity(0.06)
            if let image { Image(uiImage: image).resizable().scaledToFill() }
        }
        .task(id: ArtworkCache.shared.key(variant, width: 128)) {
            guard let photo = store.photo(variant) else { return }
            image = await ArtworkCache.shared.render(variant, photo: photo, width: 128)
        }
    }
}

extension Double {
    var clampedUnit: Double { Swift.min(Swift.max(self, -1), 1) }
}

extension PKPass: @retroactive Identifiable {
    public var id: String { serialNumber }
}

extension URL: @retroactive Identifiable {
    public var id: String { absoluteString }
}
