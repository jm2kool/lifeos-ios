import SwiftUI
import UniformTypeIdentifiers

struct StartView: View {
    @Environment(Store.self) private var store
    @State private var sheet: Sheet?
    @State private var forgetting = false
    enum Sheet: String, Identifiable { case export, muse; var id: String { rawValue } }

    var body: some View {
        ZStack {
            Backdrop(room: .dawn)
            BubbleField(bubbles: [
                Bubble(id: 0, radius: 84, home: .init(x: 0.8, y: 0.12)), Bubble(id: 1, radius: 46, home: .init(x: 0.52, y: 0.3)),
                Bubble(id: 2, radius: 30, home: .init(x: 0.24, y: 0.08)), Bubble(id: 3, radius: 58, home: .init(x: 0.92, y: 0.38)),
                Bubble(id: 4, radius: 20, home: .init(x: 0.7, y: 0.42)),
            ], merge: 26) { _ in Color.clear }
            VStack(alignment: .leading, spacing: 0) {
                Text("2026").font(.poster(190)).padding(.leading, -4).padding(.bottom, -26)
                Text("Your year in health, wrapped.").font(.wide(24)).padding(.bottom, 24)
                    .fixedSize(horizontal: false, vertical: true)
                switch store.work {
                case .none: choices
                case .health: working("Reading Health", nil, note: "Say yes to everything on Apple's sheet. If nothing appears, LiveContainer can't open Health here: stop, and use the export.")
                case .importing(let p): working("Reading your export", p, note: "A big one can take a minute. Keep the app open.")
                }
            }
            .foregroundStyle(Color(0xFFF6E8))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .padding(.horizontal, 24).padding(.bottom, 12)
        }
        .animation(.smooth, value: store.work)
        .animation(.smooth, value: store.problem)
        .sheet(item: $sheet) { s in
            switch s {
            case .export: ExportSheet()
            case .muse: MuseSheet()
            }
        }
        .confirmationDialog("Delete your numbers from this app?", isPresented: $forgetting, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { store.forget() }
        } message: { Text("Nothing in Apple Health changes.") }
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let p = store.problem {
                Text(p).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(.black.opacity(0.45), in: .rect(cornerRadius: 20))
            }
            GlassEffectContainer(spacing: 10) {
                VStack(spacing: 10) {
                    if let r = store.recap, r.source != Demo.name {
                        row("Play my 2026", "From \(r.source)", "play.fill", strong: true) { store.playing = true }
                    }
                    row("Connect Apple Health", "Quickest, if LiveContainer allows it", "heart.fill", strong: store.recap == nil) { store.connect() }
                    row("Use a Health export", "Always works, and has the whole year", "square.and.arrow.down.fill") { sheet = .export }
                    row("Ask Muse", "Copy a prompt, paste the answer", "text.bubble.fill") { sheet = .muse }
                }
            }
            HStack {
                Button("See it with made-up numbers") { store.demo() }
                Spacer()
                if store.recap != nil, store.recap?.source != Demo.name { Button("Delete mine") { forgetting = true } }
            }
            .font(.subheadline.weight(.bold)).buttonStyle(.plain).frame(minHeight: 44)
            Text("Everything stays on this phone.").font(.footnote.weight(.medium)).opacity(0.8)
        }
    }

    private func row(_ title: String, _ note: String, _ symbol: String, strong: Bool = false, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.system(size: 19, weight: .bold)).frame(width: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.system(size: 17, weight: .bold))
                    Text(note).font(.system(size: 13, weight: .medium)).opacity(0.8)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18).frame(height: 64).contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .foregroundStyle(strong ? Color(0x4A0A2A) : Color(0xFFF6E8))
        .glassEffect((strong ? Glass.regular.tint(Color(0xFFF1DC).opacity(0.9)) : .clear.tint(.black.opacity(0.18))).interactive(), in: .capsule)
    }

    private func working(_ title: String, _ part: Double?, note: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title).font(.system(size: 19, weight: .bold))
                Spacer()
                if let part { Text(part, format: .percent.precision(.fractionLength(0))).font(.poster(30)).monospacedDigit() } else { ProgressView().tint(Color(0xFFF6E8)) }
            }
            if let part { ProgressView(value: part).tint(Color(0xFFF6E8)) }
            Text(note).font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true)
            Button("Stop") { store.cancel() }.font(.system(size: 16, weight: .bold)).buttonStyle(.plain)
                .frame(height: 46).padding(.horizontal, 24).glassEffect(.clear.interactive(), in: .capsule)
        }
        .padding(20)
        .background(.black.opacity(0.28), in: .rect(cornerRadius: 30))
    }
}

private struct ExportSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var picking = false
    @State private var failed: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    step(1, "Open Apple's Health app and tap your picture, top right.")
                    step(2, "Scroll to the bottom and tap Export All Health Data. It can take a few minutes.")
                    step(3, "When the share sheet appears, choose Save to Files.")
                    step(4, "Come back here and choose export.zip.")
                } footer: {
                    Text("The file is read on this phone and isn't uploaded or kept. If the picker won't open the file, hold Wrapped in LiveContainer, open its settings and turn on Fix File Picker. Totals can differ a little from Health's, because an iPhone and a Watch count the same walk.")
                }
                if let failed { Text(failed).foregroundStyle(.red) }
            }
            .navigationTitle("Use a Health export").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark") { dismiss() } } }
            .safeAreaInset(edge: .bottom) {
                Button { picking = true } label: { Text("Choose export.zip").font(.headline).frame(maxWidth: .infinity).frame(height: 36) }
                    .buttonStyle(.glassProminent).tint(Color(0xFF2E63)).padding(.horizontal, 20).padding(.bottom, 8)
            }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.zip, .xml, .data]) { r in
                switch r {
                case .success(let u): dismiss(); store.importExport(u)
                case .failure(let e): failed = e.localizedDescription
                }
            }
        }
        .presentationDetents([.large])
    }
    private func step(_ n: Int, _ t: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text("\(n)").font(.poster(28)).foregroundStyle(Color(0xFF7A3D)).frame(width: 18)
            Text(t)
        }
        .padding(.vertical, 4)
    }
}

private struct MuseSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false
    @State private var text = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { UIPasteboard.general.string = Recap.musePrompt; withAnimation { copied = true } } label: {
                        Label(copied ? "Copied. Send it to Muse." : "Copy the prompt", systemImage: copied ? "checkmark" : "doc.on.doc").font(.headline)
                    }
                    .sensoryFeedback(.success, trigger: copied)
                } footer: {
                    Text("Muse needs to be connected to Apple Health. It may only see recent weeks, so the export gives a fuller year. Your numbers go through Meta if you use this.")
                }
                Section("Its answer") {
                    TextField("Paste what Muse sent back", text: $text, axis: .vertical).lineLimit(4...10).font(.callout.monospaced())
                        .autocorrectionDisabled().textInputAutocapitalization(.never)
                    PasteButton(payloadType: String.self) { s in text = s.first ?? "" }
                }
            }
            .navigationTitle("Ask Muse").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Play", systemImage: "play.fill") { dismiss(); store.paste(text) }.disabled(text.isEmpty)
                }
            }
        }
    }
}
