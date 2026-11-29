import SwiftUI

/// The newest LINER. build that CI published on GitHub (the `liner-latest` release), and downloading its .ipa.
@MainActor @Observable
final class UpdateChecker {
    struct Release: Sendable {
        let version: String
        let build: Int?
        let published: Date?
        let commit: String
        let size: Int
        let download: URL
    }

    enum State { case idle, checking, downloading, failed(String) }

    private(set) var latest: Release?
    private(set) var state = State.idle
    /// The .ipa saved in LINER.'s folder in Files, once downloaded.
    private(set) var saved: URL?

    /// The app source (AltStore format) CI publishes on GitHub Pages: add it under Sources in LiveContainer,
    /// SideStore or Feather and new builds arrive as updates there.
    static let source = "https://jm2kool.github.io/lifeos-ios/liner/source.json"

    private static let api = URL(string: "https://api.github.com/repos/jm2kool/lifeos-ios/releases/tags/liner-latest")!

    /// This app's own build number.
    static var installedBuild: Int? { (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String).flatMap(Int.init) }

    var isNewer: Bool {
        guard let b = latest?.build, let mine = Self.installedBuild else { return false }
        return b > mine
    }

    init() { saved = Self.existing() }

    func check() async {
        state = .checking
        do {
            var req = URLRequest(url: Self.api)
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            req.setValue("LINER/1.0 (personal app)", forHTTPHeaderField: "User-Agent")
            req.timeoutInterval = 15
            let (data, response) = try await URLSession.shared.data(for: req)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            latest = try Self.parse(data)
            state = .idle
        } catch {
            state = .failed("Couldn't reach GitHub. Check your connection and try again.")
        }
    }

    /// Downloads the .ipa into Documents (Files → On My iPhone → LINER.), replacing any older one there.
    func download() async {
        guard let latest else { return }
        state = .downloading
        do {
            let (temp, response) = try await URLSession.shared.download(from: latest.download)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let name = "LINER-\(latest.version)\(latest.build.map { "-\($0)" } ?? "").ipa"
            let dest = URL.documentsDirectory.appending(path: name)
            for old in Self.ipas() { try? FileManager.default.removeItem(at: old) }
            try FileManager.default.moveItem(at: temp, to: dest)
            saved = dest
            state = .idle
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            state = .failed("The download didn't finish. Try again.")
        }
    }

    private static func ipas() -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: URL.documentsDirectory, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension.lowercased() == "ipa" }
    }

    private static func existing() -> URL? { ipas().first }

    private struct Payload: Decodable {
        struct Asset: Decodable { let name: String; let size: Int; let browser_download_url: URL }
        let name: String?
        let published_at: Date?
        let target_commitish: String?
        let assets: [Asset]
    }

    /// Reads "LINER. 1.9.0 (23)" from the release title.
    private static func parse(_ data: Data) throws -> Release {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let p = try decoder.decode(Payload.self, from: data)
        guard let ipa = p.assets.first(where: { $0.name.hasSuffix(".ipa") }) else { throw URLError(.fileDoesNotExist) }
        let title = p.name ?? ""
        let version = title.firstMatch(of: /(\d+\.\d+(?:\.\d+)?)/).map { String($0.1) } ?? "latest"
        let build = title.firstMatch(of: /\((\d+)\)/).flatMap { Int($0.1) }
        return Release(version: version, build: build, published: p.published_at, commit: String((p.target_commitish ?? "").prefix(7)),
                       size: ipa.size, download: ipa.browser_download_url)
    }
}

/// Settings → Updates: what the newest build is, and a button that saves its .ipa straight to Files, ready for
/// your installer app (or Sideloadly).
struct UpdateSection: View {
    @State private var checker = UpdateChecker()
    @State private var moving = false
    @State private var moveFile: URL?
    @State private var movedNote: String?
    @State private var copiedSource = false

    var body: some View {
        Section {
            status
            Button {
                Task {
                    if checker.latest == nil { await checker.check() }
                    await checker.download()
                }
            } label: {
                HStack {
                    Label(checker.isNewer ? "Download the new build" : "Download latest IPA", systemImage: "arrow.down.circle")
                    Spacer()
                    if case .downloading = checker.state { ProgressView() }
                }
            }
            .disabled(isBusy)
            if let saved = checker.saved {
                ShareLink(item: saved) { Label("Open in installer app…", systemImage: "square.and.arrow.up") }
                Button("Save a copy elsewhere in Files…", systemImage: "folder") { moveFile = copy(of: saved); moving = moveFile != nil }
                    .fileMover(isPresented: $moving, file: moveFile) { result in
                        if case .success = result { movedNote = "Saved." }
                    }
                if let movedNote { Text(movedNote).font(.footnote).foregroundStyle(Palette.secondary) }
            }
            Button {
                UIPasteboard.general.string = UpdateChecker.source
                copiedSource = true
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Label(copiedSource ? "Source copied" : "Copy source for LiveContainer", systemImage: copiedSource ? "checkmark" : "doc.on.doc")
                    Text(UpdateChecker.source).font(.caption).foregroundStyle(Palette.secondary).lineLimit(1)
                }
            }
        } header: { Text("Updates") } footer: {
            Text(footer)
        }
        .task { await checker.check() }
    }

    private var isBusy: Bool {
        switch checker.state { case .checking, .downloading: true; default: false }
    }

    @ViewBuilder private var status: some View {
        switch checker.state {
        case .checking where checker.latest == nil:
            HStack { Text("Checking GitHub…"); Spacer(); ProgressView() }
        case .failed(let message):
            VStack(alignment: .leading, spacing: 4) {
                Text(message).font(.footnote)
                Button("Try again") { Task { await checker.check() } }.font(.footnote.weight(.semibold))
            }
        default:
            if let r = checker.latest {
                LabeledContent("Latest build") {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(r.version)\(r.build.map { " (\($0))" } ?? "")").monospacedDigit()
                        Text(detail(r)).font(.caption).foregroundStyle(checker.isNewer ? Color.green : Palette.secondary)
                    }
                }
            }
        }
    }

    private func detail(_ r: UpdateChecker.Release) -> String {
        var parts: [String] = []
        if checker.isNewer { parts.append("New") } else if r.build != nil && r.build == UpdateChecker.installedBuild { parts.append("You have it") }
        if let d = r.published { parts.append(d.formatted(.relative(presentation: .named))) }
        parts.append(ByteCountFormatter.string(fromByteCount: Int64(r.size), countStyle: .file))
        return parts.joined(separator: " · ")
    }

    private var footer: String {
        if let saved = checker.saved {
            return "Saved as \(saved.lastPathComponent) in Files → On My iPhone → LINER. Open it in your installer app, or AirDrop it to your computer for Sideloadly."
        }
        return "Downloads the newest build from GitHub into LINER.'s folder in the Files app. Or add the source to your installer's Sources tab and updates show up there."
    }

    /// `fileMover` moves the file it's given, so it gets a copy and the one in LINER.'s folder stays.
    private func copy(of url: URL) -> URL? {
        let temp = URL.temporaryDirectory.appending(path: url.lastPathComponent)
        try? FileManager.default.removeItem(at: temp)
        return (try? FileManager.default.copyItem(at: url, to: temp)) != nil ? temp : nil
    }
}

#Preview {
    Form { UpdateSection() }.preferredColorScheme(.dark)
}
