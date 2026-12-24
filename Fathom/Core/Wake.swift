import Foundation

/// Waking Claude without a server of our own: an iPhone Shortcut called Recheck messages it, and Fathom runs the Shortcut.
enum Wake {
    static let shortcut = "Recheck"
    /// The word that makes Claude look at Fathom straight away.
    static let word = "/recheck"

    /// Apple's link for running a Shortcut. The word goes along too, for a Shortcut that sends whatever it's given.
    static var run: URL {
        var c = URLComponents()
        c.scheme = "shortcuts"
        c.host = "run-shortcut"
        c.queryItems = [.init(name: "name", value: shortcut), .init(name: "input", value: "text"), .init(name: "text", value: word)]
        return c.url!
    }

    static let make = URL(string: "shortcuts://create-shortcut")!
}
