import Foundation
import Observation

@MainActor @Observable
final class Store {
    nonisolated static let year = 2026
    enum Work: Equatable { case none, health, importing(Double) }

    var recap: Recap?
    var work = Work.none
    var problem: String?
    var playing = false
    private var job: Task<Void, Never>?

    private static var file: URL {
        let dir = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: "wrapped.json")
    }

    init() {
        let env = ProcessInfo.processInfo.environment
        if env["WRAPPED_DEMO"] != nil { recap = Demo.recap; playing = env["WRAPPED_PAGE"] != nil || env["WRAPPED_PLAY"] != nil; return }
        if let d = try? Data(contentsOf: Self.file) { recap = try? JSONDecoder().decode(Recap.self, from: d) }
    }

    func demo() { cancel(); problem = nil; recap = Demo.recap; playing = true }

    func connect() {
        begin(.health) { try await HealthKitSource.read(year: Self.year) }
    }

    /// `ours` is a copy made for the app, so it goes once it's been read
    func importExport(_ url: URL, ours: Bool = false) {
        let open = !ours && url.startAccessingSecurityScopedResource()
        begin(.importing(0)) { [weak self] in
            defer {
                if open { url.stopAccessingSecurityScopedResource() }
                if ours { try? FileManager.default.removeItem(at: url) }
            }
            let read = Task.detached(priority: .userInitiated) {
                var shown = 0.0
                return try HealthExport.read(url, year: Self.year) { p in
                    guard p - shown >= 0.01 || p >= 1 else { return }
                    shown = p
                    Task { @MainActor in if case .importing = self?.work { self?.work = .importing(p) } }
                }
            }
            return try await withTaskCancellationHandler { try await read.value } onCancel: { read.cancel() }
        }
    }

    func paste(_ text: String) {
        cancel()
        do { finish(try Recap.fromPaste(text)) } catch { problem = error.localizedDescription }
    }

    func cancel() { job?.cancel(); job = nil; work = .none }

    func forget() {
        cancel()
        recap = nil
        try? FileManager.default.removeItem(at: Self.file)
    }

    private func begin(_ w: Work, _ read: @escaping () async throws -> Recap) {
        cancel()
        problem = nil
        work = w
        job = Task {
            do {
                let r = try await read()
                if Task.isCancelled { return }
                finish(r)
            } catch {
                if Task.isCancelled || error is CancellationError { return }
                problem = error.localizedDescription
            }
            work = .none
        }
    }

    private func finish(_ r: Recap) {
        problem = nil
        recap = r
        if let d = try? JSONEncoder().encode(r) { try? d.write(to: Self.file, options: [.atomic, .completeFileProtection]) }
        playing = true
    }
}
