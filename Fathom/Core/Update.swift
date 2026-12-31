import Foundation

/// A newer Fathom than this one. The build puts its number and what's new in the notes of the release it publishes, and that's what's read here.
struct Update: Equatable, Sendable {
    var build: Int
    /// What's new, a line for each.
    var news: [String]

    /// The build made with Xcode 27 has a release and build numbers of its own, so each only ever hears about its own kind.
    #if compiler(>=6.4)
    static let release = "fathom-27-latest"
    #else
    static let release = "fathom-latest"
    #endif
    static let page = URL(string: "https://api.github.com/repos/jm2kool/lifeos-ios/releases/tags/\(release)")!
    static let link = "https://github.com/jm2kool/lifeos-ios/releases/download/\(release)/Fathom.ipa"

    /// Nothing if it's this one, an older one, or makes no sense.
    static func find(in data: Data, running: Int) -> Update? {
        struct Release: Decodable { var body: String?; var assets: [Asset]?; struct Asset: Decodable { var name: String } }
        // For a moment during a build the release is there and the app isn't.
        guard let r = try? JSONDecoder().decode(Release.self, from: data), let body = r.body, r.assets?.contains(where: { $0.name == "Fathom.ipa" }) == true else { return nil }
        let lines = body.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard let first = lines.first, let at = first.range(of: "build ") else { return nil }
        guard let n = Int(first[at.upperBound...].prefix { $0.isNumber }), n > running else { return nil }
        return Update(build: n, news: Array(lines.dropFirst().prefix(4)))
    }
}
