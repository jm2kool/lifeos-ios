import Foundation

struct APIError: LocalizedError {
    let message: String
    var status: Int = 0
    var errorDescription: String? { message }
}

/// The sign-in Supabase hands back, kept in the Keychain.
struct AuthSession: Codable {
    var accessToken: String
    var refreshToken: String
    var expiresAt: Date
    var userId: String
    var email: String
}

/// A small Supabase client: email sign-in, the todos table over PostgREST and database functions.
@MainActor
final class API {
    let backend: Backend
    private(set) var session: AuthSession?
    private let http = URLSession(configuration: .default)

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .custom { dec in
            let c = try dec.singleValueContainer()
            if let n = try? c.decode(Double.self) { return Date(timeIntervalSince1970: n) }
            let s = try c.decode(String.self)
            guard let date = Stamp.parse(s) else {
                throw DecodingError.dataCorruptedError(in: c, debugDescription: "Unknown date \(s)")
            }
            return date
        }
        return d
    }()

    init(backend: Backend) {
        self.backend = backend
        if let raw = Keychain.get("auth.session"), let data = raw.data(using: .utf8),
           let s = try? JSONDecoder().decode(AuthSession.self, from: data) {
            session = s
        }
    }

    var signedIn: Bool { session != nil }

    private func keep(_ s: AuthSession?) {
        session = s
        if let s, let d = try? JSONEncoder().encode(s) { Keychain.set("auth.session", String(data: d, encoding: .utf8)) }
        else { Keychain.set("auth.session", nil) }
    }

    func signOut() {
        if let token = session?.accessToken {
            var r = URLRequest(url: backend.url.appending(path: "auth/v1/logout"))
            r.httpMethod = "POST"
            r.setValue(backend.key, forHTTPHeaderField: "apikey")
            r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let h = http
            Task { _ = try? await h.data(for: r) }
        }
        keep(nil)
    }

    // MARK: sign-in

    func sendCode(to email: String) async throws {
        // no new accounts: the list belongs to the account that already owns this database
        _ = try await raw("auth/v1/otp", method: "POST", json: ["email": email, "create_user": false], authed: false)
    }

    func verify(email: String, code: String) async throws {
        let data = try await raw("auth/v1/verify", method: "POST", json: ["email": email, "token": code, "type": "email"], authed: false)
        try keepToken(data, email: email)
    }

    /// Signs in with the "Log In" link from Supabase's email, pasted into the app.
    func verify(link: String, email: String) async throws {
        guard let hash = API.tokenHash(in: link) else { throw APIError(message: "That doesn't look like the sign-in link. Copy the link from the email again.") }
        var types: [String] = []
        for t in [API.linkType(in: link), "magiclink", "email"] { if let t, !types.contains(t) { types.append(t) } }
        var lastError: Error?
        for type in types {
            do {
                let data = try await raw("auth/v1/verify", method: "POST", json: ["token_hash": hash, "type": type], authed: false)
                try keepToken(data, email: email)
                return
            } catch { lastError = error }
        }
        throw lastError ?? APIError(message: "That link didn't work. Ask for a new email.")
    }

    /// Signs in from the address Safari lands on after the email's link is opened
    /// (http://localhost:3000/#access_token=…&refresh_token=…). The page never loads; the address carries the sign-in.
    func signIn(landing: String) async throws {
        guard let hashIndex = landing.firstIndex(of: "#") else { throw APIError(message: "That address has no sign-in in it.") }
        var parts: [String: String] = [:]
        for pair in landing[landing.index(after: hashIndex)...].split(separator: "&") {
            let kv = pair.split(separator: "=", maxSplits: 1).map(String.init)
            if kv.count == 2 { parts[kv[0]] = kv[1].removingPercentEncoding ?? kv[1] }
        }
        if let err = parts["error_description"] {
            let text = err.replacingOccurrences(of: "+", with: " ")
            throw APIError(message: text.contains("expired") ? "That link was already used or has expired. Ask for a new email." : text)
        }
        guard let access = parts["access_token"], let refresh = parts["refresh_token"] else {
            throw APIError(message: "That address has no sign-in in it. Copy the whole address from Safari.")
        }
        let exp = parts["expires_at"].flatMap(Double.init).map { Date(timeIntervalSince1970: $0) }
            ?? Date().addingTimeInterval(parts["expires_in"].flatMap(Double.init) ?? 3600)
        var r = URLRequest(url: backend.url.appending(path: "auth/v1/user"))
        r.setValue(backend.key, forHTTPHeaderField: "apikey")
        r.setValue("Bearer \(access)", forHTTPHeaderField: "Authorization")
        struct U: Decodable { let id: String; let email: String? }
        let (data, resp) = try await http.data(for: r)
        guard (resp as? HTTPURLResponse)?.statusCode == 200, let u = try? API.decoder.decode(U.self, from: data) else {
            throw APIError(message: "That sign-in has expired. Ask for a new email.")
        }
        keep(AuthSession(accessToken: access, refreshToken: refresh, expiresAt: exp, userId: u.id, email: u.email ?? ""))
    }

    nonisolated static func linkQuery(in text: String) -> [URLQueryItem] {
        guard let start = text.range(of: "http") else { return [] }
        let url = String(text[start.lowerBound...]).components(separatedBy: .whitespacesAndNewlines).first ?? ""
        return URLComponents(string: url)?.queryItems ?? []
    }
    nonisolated static func tokenHash(in text: String) -> String? {
        linkQuery(in: text).first { $0.name == "token" || $0.name == "token_hash" }?.value
    }
    nonisolated static func linkType(in text: String) -> String? {
        linkQuery(in: text).first { $0.name == "type" }?.value
    }

    private func keepToken(_ data: Data, email: String?) throws {
        struct T: Decodable { let accessToken: String; let refreshToken: String; let expiresIn: Double?; let expiresAt: Double?; let user: U? }
        struct U: Decodable { let id: String; let email: String? }
        let t = try API.decoder.decode(T.self, from: data)
        let exp = t.expiresAt.map { Date(timeIntervalSince1970: $0) } ?? Date().addingTimeInterval(t.expiresIn ?? 3600)
        keep(AuthSession(accessToken: t.accessToken, refreshToken: t.refreshToken, expiresAt: exp,
                         userId: t.user?.id ?? session?.userId ?? "", email: t.user?.email ?? email ?? session?.email ?? ""))
    }

    private func refreshIfNeeded() async throws {
        guard let s = session, s.expiresAt.timeIntervalSinceNow < 120 else { return }
        do {
            let data = try await raw("auth/v1/token", method: "POST", query: [URLQueryItem(name: "grant_type", value: "refresh_token")],
                                     json: ["refresh_token": s.refreshToken], authed: false)
            try keepToken(data, email: s.email)
        } catch let e as APIError where e.status == 400 || e.status == 401 || e.status == 403 {
            keep(nil)
            throw APIError(message: "You've been signed out. Sign in again.", status: 401)
        }
    }

    // MARK: the list

    func todos(since: Date) async throws -> [Todo] {
        let q = [URLQueryItem(name: "select", value: "*"),
                 URLQueryItem(name: "or", value: "(done.is.false,done_at.gte.\(Stamp.iso(since)))"),
                 URLQueryItem(name: "order", value: "created_at.asc")]
        let data = try await raw("rest/v1/todos", method: "GET", query: q)
        return try API.decoder.decode([Todo].self, from: data)
    }

    func insert(_ row: [String: Any]) async throws {
        _ = try await raw("rest/v1/todos", method: "POST", json: row, headers: ["Prefer": "return=minimal"])
    }

    func update(_ id: UUID, _ patch: [String: Any]) async throws {
        _ = try await raw("rest/v1/todos", method: "PATCH", query: [URLQueryItem(name: "id", value: "eq.\(id.db)")],
                          json: patch, headers: ["Prefer": "return=minimal"])
    }

    func delete(_ id: UUID) async throws {
        _ = try await raw("rest/v1/todos", method: "DELETE", query: [URLQueryItem(name: "id", value: "eq.\(id.db)")],
                          headers: ["Prefer": "return=minimal"])
    }

    /// A new key for the Scriptable widget (the old one stops working).
    func newWidgetKey() async throws -> String {
        let data = try await raw("rest/v1/rpc/new_todo_widget_key", method: "POST", json: [:])
        return try API.decoder.decode(String.self, from: data)
    }

    // MARK: transport

    private func raw(_ path: String, method: String, query: [URLQueryItem] = [], json: [String: Any]? = nil,
                     headers: [String: String] = [:], authed: Bool = true) async throws -> Data {
        if authed { try await refreshIfNeeded() }
        var comps = URLComponents(url: backend.url.appending(path: path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty {
            comps.queryItems = query
            // a + in a timestamp would read as a space
            comps.percentEncodedQuery = comps.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        }
        var r = URLRequest(url: comps.url!)
        r.httpMethod = method
        r.timeoutInterval = 20
        r.setValue(backend.key, forHTTPHeaderField: "apikey")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if authed, let t = session?.accessToken { r.setValue("Bearer \(t)", forHTTPHeaderField: "Authorization") }
        for (k, v) in headers { r.setValue(v, forHTTPHeaderField: k) }
        if let json { r.httpBody = try JSONSerialization.data(withJSONObject: json) }
        let (data, resp): (Data, URLResponse)
        do { (data, resp) = try await http.data(for: r) }
        catch { throw APIError(message: "Can't reach your list right now. Check your connection.") }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            struct E: Decodable { let message: String?; let msg: String?; let errorDescription: String?; let error: String? }
            let e = try? API.decoder.decode(E.self, from: data)
            var text = e?.message ?? e?.msg ?? e?.errorDescription ?? e?.error ?? "Something went wrong (\(code))."
            if text.localizedCaseInsensitiveContains("rate limit") {
                text = "Supabase only sends 2 sign-in emails an hour. Use the last email you got, or try again later."
            }
            if text.localizedCaseInsensitiveContains("Signups not allowed") || text.localizedCaseInsensitiveContains("Sign-ups are closed")
                || text.localizedCaseInsensitiveContains("user not found") {
                text = "Use the email you sign in to Pocket Money with. This list belongs to that account."
            }
            if path.contains("verify") && (text.localizedCaseInsensitiveContains("expired") || text.localizedCaseInsensitiveContains("invalid")) {
                text = "That didn't work. It may have expired, so ask for a new email."
            }
            if code == 401, authed { keep(nil); text = "You've been signed out. Sign in again." }
            throw APIError(message: text, status: code)
        }
        return data
    }
}

extension UUID {
    var db: String { uuidString.lowercased() }
}
