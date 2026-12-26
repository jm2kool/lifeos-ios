import SwiftUI

@Observable
@MainActor
final class Store {
    enum Phase: Equatable { case connect, signIn, ready }

    var phase: Phase = .connect
    private(set) var api: API?
    private(set) var data = Everything()
    private(set) var loading = false
    private(set) var loadedOnce = false
    var span: Span = .month
    var toast: String?
    var toastFailed = false
    var rupees: Bool { didSet { UserDefaults.standard.set(rupees, forKey: "rupees") } }
    /// Rupees to the dollar.
    private(set) var rate: Double
    private(set) var rateDay: Date?
    private var toastTask: Task<Void, Never>?
    private let demo: Bool

    init() {
        let d = UserDefaults.standard
        rupees = d.object(forKey: "rupees") as? Bool ?? true
        rate = d.object(forKey: "rate") as? Double ?? 92.95 // 26 December 2026, until the first refresh
        rateDay = d.object(forKey: "rateDay") as? Date
        #if DEBUG
        demo = ProcessInfo.processInfo.environment["TAB_DEMO"] != nil
        if demo { data = Demo.everything(); loadedOnce = true; phase = .ready; return }
        #else
        demo = false
        #endif
        if let raw = Cache.load(), let e = try? API.decoder.decode(Everything.self, from: raw) { data = e; loadedOnce = true }
        if let b = Backend.current() { connect(b, save: false) }
    }

    var email: String { api?.session?.email ?? "" }
    var plan: Plan { data.settings ?? Plan() }

    func connect(_ b: Backend, save: Bool = true) {
        if save { b.save() }
        let a = API(backend: b)
        api = a
        phase = a.signedIn ? .ready : .signIn
        if phase == .ready { Task { await refresh() } }
    }

    func signedIn() async {
        withAnimation(.smooth) { phase = .ready }
        await refresh()
    }

    func signOut() {
        api?.signOut()
        data = Everything()
        loadedOnce = false
        Cache.save(nil)
        phase = .signIn
    }

    func refresh() async {
        guard !demo, let api, phase == .ready, !loading else { return }
        loading = true
        defer { loading = false }
        await refreshRate()
        do {
            let raw = try await api.everything()
            let e = try API.decoder.decode(Everything.self, from: raw)
            withAnimation(.smooth) { data = e; loadedOnce = true }
            Cache.save(raw)
        } catch is CancellationError {
        } catch { fail(error) }
    }

    /// Today's exchange rate, at most once every twelve hours. If it can't be reached, the last one stays.
    private func refreshRate() async {
        if let rateDay, Date().timeIntervalSince(rateDay) < 43_200 { return }
        struct R: Decodable { let rates: [String: Double] }
        guard let (d, _) = try? await URLSession.shared.data(from: URL(string: "https://open.er-api.com/v6/latest/USD")!),
              let inr = (try? JSONDecoder().decode(R.self, from: d))?.rates["INR"], inr > 0 else { return }
        rate = inr
        rateDay = Date()
        UserDefaults.standard.set(inr, forKey: "rate")
        UserDefaults.standard.set(rateDay, forKey: "rateDay")
    }

    func save(plan: Plan) {
        let was = data.settings
        withAnimation(.smooth) { data.settings = plan }
        guard let api else { return }
        Task {
            do { try await api.save(plan: plan) }
            catch { data.settings = was; fail(error) }
        }
    }

    // MARK: sums

    struct Slice: Identifiable {
        let name: String
        let usd: Double
        var slot = 0
        var id: String { name }
    }

    var first: Date? { data.usage.map(\.hour).min() }

    func usage(_ s: Span) -> [Usage] {
        let from = s.start(first: first)
        return data.usage.filter { $0.hour >= from }
    }

    func total(_ s: Span) -> Double { usage(s).reduce(0) { $0 + $1.costUsd } }
    func cost(of chat: Chat) -> Double { data.usage.reduce(0) { $1.chatId == chat.id ? $0 + $1.costUsd : $0 } }

    /// How much of a total is estimated rather than counted.
    func estimated(_ s: Span) -> Double {
        let ids = Set(data.chats.filter(\.isEstimate).map(\.id))
        return ids.isEmpty ? 0 : usage(s).reduce(0) { ids.contains($1.chatId) ? $0 + $1.costUsd : $0 }
    }

    /// Every chat's all-time cost, worked out in one pass.
    var chatCosts: [String: Double] { data.usage.reduce(into: [:]) { $0[$1.chatId, default: 0] += $1.costUsd } }

    func slot(_ project: String) -> Int { data.projects.first { $0.name == project }?.slot ?? 0 }

    func byProject(_ s: Span) -> [Slice] {
        let home = Dictionary(uniqueKeysWithValues: data.chats.map { ($0.id, $0.project) })
        let sums = usage(s).reduce(into: [String: Double]()) { $0[home[$1.chatId] ?? "Other", default: 0] += $1.costUsd }
        return sums.map { Slice(name: $0.key, usd: $0.value, slot: slot($0.key)) }.sorted { $0.usd > $1.usd }
    }

    func byModel(_ s: Span) -> [Slice] {
        usage(s).reduce(into: [String: Double]()) { $0[Names.model($1.model), default: 0] += $1.costUsd }
            .map { Slice(name: $0.key, usd: $0.value) }.sorted { $0.usd > $1.usd }
    }

    struct Bar: Identifiable { let day: Date; let usd: Double; var id: Date { day } }

    /// Days, or weeks for all time, with the empty ones left in.
    func bars(_ s: Span) -> [Bar] {
        let cal = Calendar.current
        let unit: Calendar.Component = s == .all ? .weekOfYear : .day
        let sums = usage(s).reduce(into: [Date: Double]()) { $0[cal.dateInterval(of: unit, for: $1.hour)!.start, default: 0] += $1.costUsd }
        var out: [Bar] = []
        var d = cal.dateInterval(of: unit, for: s.start(first: first))!.start
        while d <= Date() {
            out.append(Bar(day: d, usd: sums[d] ?? 0))
            d = cal.date(byAdding: unit, value: 1, to: d)!
        }
        return out
    }

    // MARK: money

    /// What the subscription cost over the same stretch, in dollars. Nil until a price is set.
    func paid(_ s: Span) -> Double? {
        guard plan.planPrice > 0 else { return nil }
        let monthly = plan.planCurrency == "INR" ? plan.planPrice / rate : plan.planPrice
        return monthly * s.payments(first: first)
    }

    /// A chat's cost, with ≈ in front when it is an estimate.
    func money(_ usd: Double, for chat: Chat) -> String { (chat.isEstimate ? "≈" : "") + money(usd) }

    func money(_ usd: Double, short: Bool = false) -> String {
        let v = rupees ? usd * rate : usd
        if short, abs(v) >= 1000 {
            if rupees, abs(v) >= 100_000 { return "₹" + String(format: "%.1fL", v / 100_000) }
            return (rupees ? "₹" : "$") + String(format: abs(v) >= 10_000 ? "%.0fK" : "%.1fK", v / 1000)
        }
        let digits = abs(v) >= 100 || v == 0 ? 0 : 2
        return v.formatted(.currency(code: rupees ? "INR" : "USD").precision(.fractionLength(digits))
            .locale(Locale(identifier: rupees ? "en_IN" : "en_US")))
    }

    // MARK: messages

    func fail(_ error: Error) {
        let e = error as? APIError
        if e?.status == 401 { phase = .signIn }
        show(e?.message ?? error.localizedDescription, failed: true)
    }

    func show(_ text: String, failed: Bool = false) {
        toastTask?.cancel()
        withAnimation(.smooth) { toast = text; toastFailed = failed }
        toastTask = Task {
            try? await Task.sleep(for: .seconds(3.5))
            if !Task.isCancelled { withAnimation(.smooth) { toast = nil } }
        }
    }
}
