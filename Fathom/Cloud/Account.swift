import CryptoKit
import Foundation
import Observation

/// Google sign-in through Supabase, in the system's own browser sheet. The key here is the publishable one: on its
/// own it can't read or change a thing.
@MainActor @Observable
final class Account {
    static let server = URL(string: "https://pryljjakjcswekcwxcog.supabase.co")!
    static let publishableKey = "sb_publishable_I91KuA6XXzqt-li5CCzXFg_u0F7QEOZ"
    /// Already on the project's list of allowed addresses. The sheet catches it, so no other app sees it.
    static let callback = "lumen"

    private struct Pass: Codable {
        var access: String
        var refresh: String
        var expires: Date
        var user: String
        var email: String?
    }

    private var pass: Pass?
    private(set) var problem: String?
    @ObservationIgnored private var refreshing: Task<Bool, Never>?

    var signedIn: Bool { pass != nil }
    var email: String? { pass?.email }

    init() { pass = Keep.read("pass").flatMap { try? JSONDecoder().decode(Pass.self, from: $0) } }

    // MARK: Signing in

    struct Attempt {
        let url: URL
        fileprivate let verifier: String
    }

    func begin() -> Attempt {
        problem = nil
        let verifier = Self.text(Data((0..<48).map { _ in UInt8.random(in: 0...255) }))
        var c = URLComponents(url: Self.server.appending(path: "auth/v1/authorize"), resolvingAgainstBaseURL: false)!
        c.queryItems = [
            .init(name: "provider", value: "google"), .init(name: "redirect_to", value: "\(Self.callback)://auth-callback"),
            .init(name: "code_challenge", value: Self.text(Data(SHA256.hash(data: Data(verifier.utf8))))), .init(name: "code_challenge_method", value: "s256"),
        ]
        return Attempt(url: c.url!, verifier: verifier)
    }

    func finish(_ attempt: Attempt, with url: URL) async {
        let c = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let items = (c?.queryItems ?? []) + (c?.fragment.flatMap { URLComponents(string: "?" + $0)?.queryItems } ?? [])
        guard let code = items.first(where: { $0.name == "code" })?.value else {
            problem = items.first { $0.name == "error_description" }?.value?.replacingOccurrences(of: "+", with: " ") ?? "Google didn't finish signing you in."
            return
        }
        switch await token("pkce", ["auth_code": code, "code_verifier": attempt.verifier]) {
        case .success(let p): keep(p)
        case .failure(let e): problem = e.message
        }
    }

    func failed(_ message: String) { problem = message }

    func signOut() {
        if let pass {
            var r = request("auth/v1/logout?scope=local")
            r.setValue("Bearer \(pass.access)", forHTTPHeaderField: "Authorization")
            URLSession.shared.dataTask(with: r).resume()
        }
        keep(nil)
    }

    // MARK: Staying signed in

    /// A token that's good for a while yet. Being offline never signs you out: only the server can.
    func accessToken() async -> String? {
        guard let p = pass else { return nil }
        if p.expires.timeIntervalSinceNow > 120 { return p.access }
        if refreshing == nil {
            refreshing = Task {
                defer { refreshing = nil }
                let answer = await token("refresh_token", ["refresh_token": p.refresh])
                // Signed out, or signed in again, while this was on its way: it's about a sign-in that's gone.
                guard pass?.refresh == p.refresh else { return false }
                switch answer {
                case .success(let new): keep(new); return true
                case .failure(let e):
                    if [400, 401, 403].contains(e.status) { keep(nil); problem = "Please sign in again." }
                    return false
                }
            }
        }
        _ = await refreshing?.value
        guard let p = pass, p.expires > Date() else { return nil }
        return p.access
    }

    private struct Refusal: Error { var status: Int; var message: String }

    private func token(_ grant: String, _ body: [String: String]) async -> Result<Pass, Refusal> {
        var r = request("auth/v1/token?grant_type=\(grant)")
        r.httpBody = try? JSONEncoder().encode(body)
        do {
            let (data, response) = try await URLSession.shared.data(for: r)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let j = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
            guard status == 200, let access = j["access_token"] as? String, let refresh = j["refresh_token"] as? String else {
                return .failure(.init(status: status, message: j["msg"] as? String ?? j["error_description"] as? String ?? "Sign-in failed (\(status))."))
            }
            let user = j["user"] as? [String: Any]
            return .success(Pass(access: access, refresh: refresh, expires: Date().addingTimeInterval((j["expires_in"] as? NSNumber)?.doubleValue ?? 3600),
                                 user: user?["id"] as? String ?? "", email: user?["email"] as? String))
        } catch {
            return .failure(.init(status: 0, message: "No connection. Try again in a bit."))
        }
    }

    func request(_ path: String) -> URLRequest {
        var r = URLRequest(url: URL(string: path, relativeTo: Self.server)!)
        r.httpMethod = "POST"
        r.timeoutInterval = 20
        r.setValue(Self.publishableKey, forHTTPHeaderField: "apikey")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return r
    }

    private func keep(_ p: Pass?) {
        pass = p
        Keep.write("pass", p.flatMap { try? JSONEncoder().encode($0) })
    }

    private static func text(_ d: Data) -> String {
        d.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
}
