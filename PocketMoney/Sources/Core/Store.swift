import SwiftUI

enum Phase: Equatable { case connect, signIn, loading, onboarding, ready }

/// Where a pocketmoney:// link asks to go: the widget's Log, Top up and Inbox buttons use these
/// (inside LiveContainer they arrive through the launch URL's open-url).
enum DeepLink: Equatable {
    case home, add, topUp, inbox

    init?(_ url: URL) {
        guard url.scheme?.lowercased() == "pocketmoney" else { return nil }
        let where_ = (url.host ?? url.path.replacingOccurrences(of: "/", with: "")).lowercased()
        switch where_ {
        case "add", "log", "pay", "payment": self = .add
        case "topup", "top-up": self = .topUp
        case "inbox": self = .inbox
        default: self = .home
        }
    }
}

struct Toast: Equatable, Identifiable {
    let id = UUID()
    var text: String
    var failed = false
}

/// Everything the app shows, loaded from Supabase and kept on the phone for when you're offline.
@MainActor
@Observable
final class Store {
    var phase: Phase = .loading
    var api: API?
    var categories: [Category] = []
    var payments: [Payment] = []
    var paybacks: [Payback] = []
    var upcoming: [Upcoming] = []
    var rules: [PayeeRule] = []
    var tokens: [DeviceToken] = []
    var settings: CycleSettings?
    var summary: Summary?
    var toast: Toast?
    /// A link from the widget waiting to be acted on once the app is ready.
    var deepLink: DeepLink?
    var busy = false
    var lastSynced: Date?
    var aiSummary: String?

    init() {
        restoreCache()
        if let b = Backend.current() { api = API(backend: b) }
        phase = api == nil ? .connect : (api!.signedIn ? (summary?.setUp == true ? .ready : .loading) : .signIn)
    }

    // MARK: derived

    var active: [Category] { categories.filter { !$0.archived }.sorted { $0.sortOrder < $1.sortOrder } }
    func category(_ id: UUID?) -> Category? { id.flatMap { i in categories.first { $0.id == i } } }

    var inbox: [Payment] { payments.filter { $0.inboxState != "done" } }
    var inboxCount: Int { inbox.count }

    /// When this cycle's counting began: the reset day, or the moment you started if that's later.
    var cycleBegan: Date {
        let start = summary?.start ?? Day.calendar.date(byAdding: .month, value: -1, to: .now) ?? .now
        if let s = settings?.startedAt, s > start { return s }
        return start
    }
    var cyclePayments: [Payment] { payments.filter { $0.paidAt >= cycleBegan && $0.counts } }
    /// Every top up, newest first, and the ones in this cycle.
    var topUps: [Payment] { payments.filter { $0.isTopUp && $0.counts } }
    var cycleTopUps: [Payment] { cyclePayments.filter(\.isTopUp) }
    var famPayments: [Payment] { payments.filter { $0.viaFam && !$0.isCredit && $0.counts } }

    struct Slice: Identifiable { let id: UUID?; let name: String; let color: Color; let symbol: String; let paise: Int64 }

    /// Spending this cycle by category, biggest first.
    var slices: [Slice] {
        var by: [UUID?: Int64] = [:]
        for p in cyclePayments where !p.isCredit { by[p.categoryId, default: 0] += p.amountPaise }
        return by.map { key, v in
            if let c = category(key) { return Slice(id: c.id, name: c.name, color: Color(hex: c.colorHex), symbol: c.symbol, paise: v) }
            return Slice(id: nil, name: "Not sorted yet", color: Color.white.opacity(0.25), symbol: "questionmark", paise: v)
        }
        .sorted { $0.paise > $1.paise }
    }

    // MARK: lifecycle

    func connect(_ b: Backend) {
        b.save()
        api = API(backend: b)
        phase = .signIn
    }

    func signedIn() async {
        phase = .loading
        await refresh()
    }

    func signOut() {
        api?.signOut()
        categories = []; payments = []; paybacks = []; upcoming = []; rules = []; tokens = []; settings = nil; summary = nil
        try? FileManager.default.removeItem(at: Self.cacheURL)
        phase = .signIn
    }

    /// Loads everything. Safe to call often.
    func refresh() async {
        guard let api else { phase = .connect; return }
        guard api.signedIn else { phase = .signIn; return }
        do {
            async let s: Summary = api.rpc("cycle_summary")
            async let set: [CycleSettings] = api.select("cycle_settings")
            async let cats: [Category] = api.select("categories", ["order": "sort_order.asc"])
            async let pays: [Payment] = api.select("payments", ["order": "paid_at.desc", "limit": "600"])
            async let pbs: [Payback] = api.select("paybacks", ["order": "due_date.asc"])
            async let ups: [Upcoming] = api.select("upcoming", ["order": "next_date.asc"])
            async let rs: [PayeeRule] = api.select("payee_rules")
            async let ts: [DeviceToken] = api.select("device_tokens", ["order": "created_at.desc"])
            let (s1, set1, c1, p1, b1, u1, r1, t1) = try await (s, set, cats, pays, pbs, ups, rs, ts)
            summary = s1; settings = set1.first; categories = c1; payments = p1; paybacks = b1; upcoming = u1; rules = r1; tokens = t1
            lastSynced = .now
            saveCache()
            phase = s1.setUp ? .ready : .onboarding
            Notifier.schedule(paybacks: paybacks, upcoming: upcoming)
            await sortUnsorted()
        } catch let e as APIError where e.status == 401 {
            phase = .signIn
            show(e.message, failed: true)
        } catch {
            if summary?.setUp == true { phase = .ready } else if phase == .loading { phase = .ready }
            show((error as? APIError)?.message ?? "Couldn't refresh. Showing what's saved on your phone.", failed: true)
        }
    }

    func show(_ text: String, failed: Bool = false) {
        withAnimation(.smooth) { toast = Toast(text: text, failed: failed) }
    }

    private func run(_ what: String, _ body: () async throws -> Void) async {
        busy = true
        defer { busy = false }
        do { try await body() } catch { show((error as? APIError)?.message ?? "Couldn't \(what). Try again.", failed: true) }
    }

    // MARK: setup

    /// The three first questions: reset day, monthly allowance, what's left now.
    func setUp(resetDay: Int, allowance: Int64, leftNow: Int64) async {
        guard let api else { return }
        await run("save that") {
            try await api.insert("cycle_settings", [
                "reset_day": resetDay, "reset_amount_paise": allowance, "start_balance_paise": leftNow,
                "started_at": Stamp.string(.now), "tz": TimeZone.current.identifier == "GMT" ? "Asia/Kolkata" : TimeZone.current.identifier
            ], upsertOn: "user_id", as: CycleSettings.self)
            await refresh()
        }
    }

    func updateCycle(resetDay: Int, allowance: Int64) async {
        guard let api else { return }
        await run("save that") {
            try await api.insert("cycle_settings", ["reset_day": resetDay, "reset_amount_paise": allowance], upsertOn: "user_id", as: CycleSettings.self)
            await refresh()
        }
    }

    /// Start again from a clean slate with what you have now.
    func restart(leftNow: Int64) async {
        guard let api else { return }
        await run("save that") {
            try await api.insert("cycle_settings", ["start_balance_paise": leftNow, "started_at": Stamp.string(.now),
                                                    "reset_day": settings?.resetDay ?? 1, "reset_amount_paise": settings?.resetAmountPaise ?? 0],
                                 upsertOn: "user_id", as: CycleSettings.self)
            await refresh()
        }
    }

    // MARK: payments

    func save(_ p: Payment, category: UUID?, always: Bool, note: String, amount: Int64, flow: Flow, date: Date) async {
        guard let api else { return }
        await run("save it") {
            var patch: [String: Any] = ["inbox_state": "done", "note": note.isEmpty ? NSNull() as Any : note as Any,
                                        "amount_paise": amount, "direction": flow.isIn ? "credit" : "debit", "kind": flow.kind,
                                        "paid_at": Stamp.string(date)]
            if let category { patch["category_id"] = category.db; patch["category_source"] = "you" } else { patch["category_id"] = NSNull() }
            try await api.update("payments", id: p.id, patch)
            if always, let category { try await addRule(for: p, category: category) }
            await refresh()
        }
    }

    private func addRule(for p: Payment, category: UUID) async throws {
        guard let api else { return }
        let kind: String, value: String
        if let u = p.payeeUpi, !u.isEmpty { kind = "upi_id"; value = u }
        else if let n = p.payeeName, !n.isEmpty { kind = "name_contains"; value = n }
        else { return }
        for old in rules where old.matchKind == kind && old.value.caseInsensitiveCompare(value) == .orderedSame {
            try await api.delete("payee_rules", id: old.id)
        }
        try await api.insert("payee_rules", ["match_kind": kind, "value": value, "category_id": category.db], as: PayeeRule.self)
        // sort the others from the same payee that are still waiting
        let same = inbox.filter { $0.id != p.id && $0.categoryId == nil && (kind == "upi_id" ? $0.payeeUpi == value : ($0.payeeName ?? "").localizedCaseInsensitiveContains(value)) }
        try await api.update("payments", ids: same.map(\.id), ["category_id": category.db, "category_source": "rule"])
    }

    func clear(_ list: [Payment]) async {
        guard let api else { return }
        await run("clear them") {
            try await api.update("payments", ids: list.map(\.id), ["inbox_state": "done"])
            await refresh()
        }
    }

    func delete(_ p: Payment) async {
        guard let api else { return }
        await run("delete it") {
            try await api.delete("payments", id: p.id)
            payments.removeAll { $0.id == p.id }
            await refresh()
        }
    }

    func addManual(amount: Int64, payee: String, category: UUID?, note: String, date: Date, flow: Flow, viaFam: Bool = false) async {
        guard let api else { return }
        await run("add it") {
            var row: [String: Any] = ["amount_paise": amount, "direction": flow.isIn ? "credit" : "debit", "kind": flow.kind,
                                      "payee_name": payee, "paid_at": Stamp.string(date), "inbox_state": "done", "source": "manual", "confidence": 1]
            if viaFam && flow == .paid { row["paid_with"] = "fam" }
            if !note.isEmpty { row["note"] = note }
            if let category { row["category_id"] = category.db; row["category_source"] = "you" }
            try await api.insert("payments", row, as: Payment.self)
            await refresh()
            show(flow == .topUp ? "Topped up \(Money.text(amount))" : "Added \(Money.text(amount))")
        }
    }

    /// A screenshot picked inside the app goes through the same reader as Back Tap.
    func logReceipt(text: String) async {
        guard let api else { return }
        await run("read that screenshot") {
            let r: IngestResult = try await api.rpc("log_receipt_self", ["receipt": text])
            show(r.message ?? (r.ok ? "Logged" : "Couldn't read it"), failed: !r.ok)
            await refresh()
        }
    }

    /// Uses the on-device model to suggest a category for payments that came in without one.
    func sortUnsorted() async {
        guard let api, Brain.available else { return }
        let waiting = payments.filter { $0.categoryId == nil && $0.inboxState != "done" && $0.categorySource == nil }.prefix(12)
        guard !waiting.isEmpty, !active.isEmpty else { return }
        var changed = false
        for p in waiting {
            guard let c = await Brain.pickCategory(for: p, from: active) else { continue }
            var patch: [String: Any] = ["category_id": c.id.db, "category_source": "ai"]
            if p.inboxState == "needs_category" && p.confidence >= 0.7 { patch["inbox_state"] = "to_confirm" }
            if (try? await api.update("payments", id: p.id, patch)) != nil {
                changed = true
                if let i = payments.firstIndex(where: { $0.id == p.id }) {
                    payments[i].categoryId = c.id; payments[i].categorySource = "ai"
                    if let s = patch["inbox_state"] as? String { payments[i].inboxState = s }
                }
            }
        }
        if changed { saveCache() }
    }

    // MARK: categories

    func addCategory(name: String, details: String, color: String, symbol: String) async {
        guard let api else { return }
        await run("add it") {
            try await api.insert("categories", ["name": name, "details": details, "color_hex": color, "symbol": symbol,
                                                "sort_order": (categories.map(\.sortOrder).max() ?? 0) + 1], as: Category.self)
            await refresh()
        }
    }

    func updateCategory(_ c: Category) async {
        guard let api else { return }
        await run("save it") {
            try await api.update("categories", id: c.id, ["name": c.name, "details": c.details, "color_hex": c.colorHex, "symbol": c.symbol])
            await refresh()
        }
    }

    /// Removing keeps old payments' colour and name, it just stops offering the category.
    func removeCategory(_ c: Category) async {
        guard let api else { return }
        await run("remove it") {
            try await api.update("categories", id: c.id, ["archived": true])
            await refresh()
        }
    }

    func moveCategories(_ ordered: [Category]) async {
        guard let api else { return }
        await run("reorder") {
            for (i, c) in ordered.enumerated() where c.sortOrder != i { try await api.update("categories", id: c.id, ["sort_order": i]) }
            await refresh()
        }
    }

    // MARK: paybacks and bills

    func addPayback(name: String, reason: String, amount: Int64, due: Date) async {
        guard let api else { return }
        await run("add it") {
            try await api.insert("paybacks", ["name": name, "reason": reason, "amount_paise": amount, "due_date": Day.string(due)], as: Payback.self)
            await refresh()
        }
    }

    func markPaid(_ b: Payback, paid: Bool = true) async {
        guard let api else { return }
        await run("save it") {
            try await api.update("paybacks", id: b.id, ["paid_at": paid ? Stamp.string(.now) as Any : NSNull() as Any])
            await refresh()
        }
    }

    func delete(_ b: Payback) async {
        guard let api else { return }
        await run("delete it") { try await api.delete("paybacks", id: b.id); await refresh() }
    }

    func addBill(name: String, amount: Int64, next: Date, repeat r: String, category: UUID?) async {
        guard let api else { return }
        await run("add it") {
            var row: [String: Any] = ["name": name, "amount_paise": amount, "next_date": Day.string(next), "repeat": r, "is_subscription": r != "once"]
            if let category { row["category_id"] = category.db }
            try await api.insert("upcoming", row, as: Upcoming.self)
            await refresh()
        }
    }

    /// Moves a bill to its next date, or removes a one-off.
    func billPaid(_ u: Upcoming) async {
        guard let api else { return }
        await run("save it") {
            if let n = u.following() { try await api.update("upcoming", id: u.id, ["next_date": Day.string(n)]) }
            else { try await api.delete("upcoming", id: u.id) }
            await refresh()
        }
    }

    func delete(_ u: Upcoming) async {
        guard let api else { return }
        await run("delete it") { try await api.delete("upcoming", id: u.id); await refresh() }
    }

    // MARK: keys for the Shortcut and the widget

    func makeKey(scope: String, label: String) async -> String? {
        guard let api else { return nil }
        var out: String?
        await run("make a key") {
            let t: String = try await api.rpc("create_device_token", ["label": label, "scope": scope])
            Keychain.set("key.\(scope)", t)
            out = t
            await refresh()
        }
        return out
    }

    func savedKey(_ scope: String) -> String? { Keychain.get("key.\(scope)") }

    func revoke(_ t: DeviceToken) async {
        guard let api else { return }
        await run("turn it off") {
            try await api.update("device_tokens", id: t.id, ["revoked_at": Stamp.string(.now)])
            if tokens.filter({ $0.scope == t.scope && $0.revokedAt == nil }).count <= 1 { Keychain.set("key.\(t.scope)", nil) }
            await refresh()
        }
    }

    // MARK: export

    func csv() -> URL {
        var rows = ["date,time,amount,direction,payee,upi_id,category,note,status,upi_txn_id"]
        let df = DateFormatter(); df.locale = Locale(identifier: "en_US_POSIX"); df.timeZone = Day.calendar.timeZone
        for p in payments.sorted(by: { $0.paidAt < $1.paidAt }) {
            df.dateFormat = "yyyy-MM-dd"; let d = df.string(from: p.paidAt)
            df.dateFormat = "HH:mm"; let t = df.string(from: p.paidAt)
            let f: (String?) -> String = { s in "\"\((s ?? "").replacingOccurrences(of: "\"", with: "\"\""))\"" }
            rows.append([d, t, String(format: "%.2f", Double(p.amountPaise) / 100), p.direction, f(p.payeeName), f(p.payeeUpi),
                         f(category(p.categoryId)?.name), f(p.note), p.status, f(p.upiTxnId)].joined(separator: ","))
        }
        let url = FileManager.default.temporaryDirectory.appending(path: "Pocket Money \(Day.string(.now)).csv")
        try? rows.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    // MARK: offline copy

    private struct Cache: Codable {
        var categories: [Category]; var payments: [Payment]; var paybacks: [Payback]; var upcoming: [Upcoming]
        var settings: CycleSettings?; var summary: Summary?; var synced: Date?
    }
    private static var cacheURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: "cache.json")
    }
    private func saveCache() {
        let c = Cache(categories: categories, payments: payments, paybacks: paybacks, upcoming: upcoming, settings: settings, summary: summary, synced: lastSynced)
        if let d = try? JSONEncoder().encode(c) { try? d.write(to: Self.cacheURL, options: .atomic) }
    }
    private func restoreCache() {
        guard let d = try? Data(contentsOf: Self.cacheURL), let c = try? JSONDecoder().decode(Cache.self, from: d) else { return }
        categories = c.categories; payments = c.payments; paybacks = c.paybacks; upcoming = c.upcoming
        settings = c.settings; summary = c.summary; lastSynced = c.synced
    }
}
