import Foundation
import Network
import Observation

/// Carries changes both ways. Sends what's waiting a moment after you make it, listens for the assistant's changes
/// while the app is open, and catches up whenever it comes back.
@MainActor @Observable
final class Courier {
    enum State: Equatable { case idle, busy, offline, problem(String) }
    private(set) var state = State.idle
    private(set) var lastSync: Date?

    @ObservationIgnored let store: Store
    @ObservationIgnored let account: Account
    /// Everything that was waiting has just gone through.
    @ObservationIgnored var synced: (() async -> Void)?
    @ObservationIgnored private var signal: NWPathMonitor?
    @ObservationIgnored private var soon: Task<Void, Never>?
    @ObservationIgnored private var again = false
    @ObservationIgnored private var radio: Radio?
    @ObservationIgnored private var round: Task<Void, Never>?

    init(store: Store, account: Account) {
        self.store = store
        self.account = account
    }

    func open() {
        guard account.signedIn else { return }
        kick(after: 0)
        if radio == nil { radio = Radio(account: account) { [weak self] in self?.kick(after: 0.3) } }
        radio?.connect()
        listenForSignal()
        round?.cancel()
        // A slow heartbeat underneath, in case the radio misses something.
        round = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                if !Task.isCancelled { self?.kick(after: 0) }
            }
        }
    }

    func close() {
        round?.cancel()
        radio?.disconnect()
        signal?.cancel()
        signal = nil
        if !store.book.pending.isEmpty { kick(after: 0) }
    }

    /// Back online: whatever is waiting goes at once, not at the next heartbeat.
    private func listenForSignal() {
        guard signal == nil else { return }
        let m = NWPathMonitor()
        m.pathUpdateHandler = { [weak self] p in
            guard p.status == .satisfied else { return }
            Task { @MainActor in if self?.state == .offline { self?.kick(after: 0.5) } }
        }
        m.start(queue: .main)
        signal = m
    }

    func kick(after seconds: Double = 0.6) {
        guard account.signedIn else { return }
        soon?.cancel()
        soon = Task {
            if seconds > 0 { try? await Task.sleep(for: .seconds(seconds)) }
            if !Task.isCancelled { await sync() }
        }
    }

    func sync() async {
        guard state != .busy else { again = true; return }
        state = .busy
        repeat {
            again = false
            guard let token = await account.accessToken() else {
                state = account.signedIn ? .offline : .idle
                return
            }
            let sent = store.book.outbox, since = store.book.since
            var r = account.request("rest/v1/rpc/fathom_sync")
            r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            r.httpBody = try? JSONSerialization.data(withJSONObject: ["p_since": since, "p_changes": sent])
            do {
                let (data, response) = try await URLSession.shared.data(for: r)
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard status == 200, let reply = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    state = .problem("The server answered \(status).")
                    return
                }
                var refused: [String] = []
                store.absorb { refused = $0.absorb(reply, sent: sent, since: since) }
                lastSync = Date()
                if !refused.isEmpty { again = true }
            } catch {
                state = .offline
                return
            }
        } while again
        state = .idle
        if let synced { Task { await synced() } }
    }

    /// Sends a request and says whether it got there. Gives up after a few seconds: it still goes later, like any change.
    func deliver(_ ask: UUID, within seconds: Double = 8) async -> Bool {
        guard account.signedIn else { return false }
        let end = Date().addingTimeInterval(seconds)
        var tries = 0
        while Date() < end {
            // A refusal is only known once the round is over.
            if state != .busy {
                if store.book.reached(ask) { return true }
                if tries == 2 { return false }
                tries += 1
                Task { await sync() }
            }
            try? await Task.sleep(for: .milliseconds(120))
        }
        return state != .busy && store.book.reached(ask)
    }

    /// Makes a fresh read-only key for the Scriptable widget. The old one stops working.
    func widgetKey() async -> String? {
        guard let token = await account.accessToken() else { return nil }
        var r = account.request("rest/v1/rpc/fathom_new_widget_key")
        r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        r.httpBody = Data("{}".utf8)
        guard let (data, response) = try? await URLSession.shared.data(for: r), (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONDecoder().decode(String.self, from: data)
    }
}

/// Supabase's live channel: says "something changed", and the courier goes and fetches it.
@MainActor
private final class Radio {
    private let account: Account
    private let heard: () -> Void
    private var socket: URLSessionWebSocketTask?
    private var beat: Task<Void, Never>?
    private var count = 0
    private var wait = 2.0
    private var on = false
    private let topic = "realtime:fathom"

    init(account: Account, heard: @escaping () -> Void) {
        self.account = account
        self.heard = heard
    }

    func connect() {
        on = true
        guard socket == nil else { return }
        Task {
            guard let token = await account.accessToken(), on, socket == nil else { return }
            var c = URLComponents(url: Account.server.appending(path: "realtime/v1/websocket"), resolvingAgainstBaseURL: false)!
            c.scheme = "wss"
            c.queryItems = [.init(name: "apikey", value: Account.publishableKey), .init(name: "vsn", value: "1.0.0")]
            let s = URLSession.shared.webSocketTask(with: c.url!)
            socket = s
            s.resume()
            say("phx_join", topic, ["config": ["postgres_changes": [["event": "*", "schema": "fathom"]]], "access_token": token])
            keepAlive()
            await listen(s)
        }
    }

    private func keepAlive() {
        beat = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(25))
                guard let self, !Task.isCancelled else { return }
                self.say("heartbeat", "phoenix", [:])
                if let t = await self.account.accessToken() { self.say("access_token", self.topic, ["access_token": t]) }
            }
        }
    }

    func disconnect() {
        on = false
        hangUp()
    }

    private func hangUp() {
        beat?.cancel()
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
    }

    private func listen(_ s: URLSessionWebSocketTask) async {
        while let message = try? await s.receive() {
            guard case .string(let text) = message, let j = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any], let event = j["event"] as? String else { continue }
            wait = 2
            if event == "postgres_changes" { heard() }
            if event == "phx_error" || event == "phx_close" { break }
        }
        guard socket === s else { return }
        hangUp()
        guard on else { return }
        try? await Task.sleep(for: .seconds(wait))
        wait = min(60, wait * 2)
        if on { connect(); heard() }
    }

    private func say(_ event: String, _ topic: String, _ payload: [String: Any]) {
        count += 1
        guard let d = try? JSONSerialization.data(withJSONObject: ["topic": topic, "event": event, "payload": payload, "ref": "\(count)", "join_ref": "1"]) else { return }
        socket?.send(.string(String(decoding: d, as: UTF8.self))) { _ in }
    }
}
