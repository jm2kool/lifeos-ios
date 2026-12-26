import SwiftUI
import Charts

struct HomeScreen: View {
    @Environment(Store.self) private var store
    @State private var settings = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Period", selection: $store.span.animation(.smooth)) {
                        ForEach(Span.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    hero
                    if store.usage(store.span).isEmpty {
                        empty
                    } else {
                        WorthCard { settings = true }
                        SpendCard()
                        AppsCard().id("apps")
                        ModelsCard()
                        FactsCard().id("end")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color.black)
            .refreshable { await store.refresh() }
            #if DEBUG
            .task { // for the build's screenshots
                if let to = ProcessInfo.processInfo.environment["TAB_SCROLL"], !to.isEmpty {
                    try? await Task.sleep(for: .seconds(1))
                    reader.scrollTo(to, anchor: to == "end" ? .bottom : .top)
                }
            }
            #endif
            }
            .navigationTitle("Tab")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") { settings = true }
                }
            }
            .sheet(isPresented: $settings) { SettingsSheet() }
            .navigationDestination(for: Chat.self) { ChatDetail(chat: $0) }
            .navigationDestination(for: ProjectLink.self) { ChatList(project: $0.name).navigationTitle($0.name) }
        }
    }

    private var hero: some View {
        Button { withAnimation(.smooth) { store.rupees.toggle() } } label: {
            VStack(spacing: 4) {
                Text(store.money(store.total(store.span)))
                    .font(.system(size: 68, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.paper)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                Text("if you'd paid by the API")
                    .font(.subheadline).foregroundStyle(.secondary)
                let guess = store.estimated(store.span)
                if guess > 0 {
                    Text("includes ≈\(store.money(guess)) estimated").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Switches between rupees and dollars")
    }

    @ViewBuilder private var empty: some View {
        if !store.loadedOnce {
            ProgressView().padding(40)
        } else {
            ContentUnavailableView("Nothing on the tab", systemImage: "receipt",
                                   description: Text("When Claude finishes some work, its cost shows up here."))
        }
    }
}

struct ProjectLink: Hashable { let name: String }

/// The ring fills as Claude's work reaches the price of the plan, and stays full once it has paid for itself.
struct WorthCard: View {
    @Environment(Store.self) private var store
    var addPrice: () -> Void

    var body: some View {
        let got = store.total(store.span)
        Card(title: "Is the plan worth it?") {
            if let paid = store.paid(store.span), paid > 0 {
                let times = got / paid
                HStack(spacing: 22) {
                    ZStack {
                        Circle().inset(by: 6).stroke(Color.white.opacity(0.1), lineWidth: 12)
                        Circle().inset(by: 6).trim(from: 0, to: min(1, times))
                            .stroke(Color.paper, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text(times.formatted(.number.precision(.fractionLength(times < 10 ? 1 : 0))) + "×")
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .contentTransition(.numericText())
                            .minimumScaleFactor(0.6).lineLimit(1)
                            .padding(16)
                    }
                    .frame(width: 112, height: 112)
                    VStack(alignment: .leading, spacing: 10) {
                        line("You paid", store.money(paid))
                        line("You got", store.money(got))
                        line(got >= paid ? "Ahead by" : "Still to go", store.money(abs(got - paid)))
                    }
                }
            } else {
                Text("Add what you pay each month to see how many times over Claude earns it back.")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button("Add my plan's price", action: addPrice).buttonStyle(.glass)
            }
        }
    }

    private func line(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold).monospacedDigit()
        }
        .font(.subheadline)
    }
}

struct SpendCard: View {
    @Environment(Store.self) private var store
    @State private var picked: Date?

    var body: some View {
        let bars = store.bars(store.span)
        let unit: Calendar.Component = store.span == .all ? .weekOfYear : .day
        let hit = picked.flatMap { p in bars.last { $0.day <= p } }
        Card(title: store.span == .all ? "Week by week" : "Day by day") {
            Group {
                if let hit {
                    Text("\(store.span == .all ? "Week of " : "")\(hit.day.formatted(.dateTime.day().month())): **\(store.money(hit.usd))**")
                } else if let top = bars.max(by: { $0.usd < $1.usd }), top.usd > 0 {
                    Text("Most in \(store.span == .all ? "the week of " : "a day: ")\(top.day.formatted(.dateTime.day().month())), **\(store.money(top.usd))**")
                }
            }
            .font(.subheadline).foregroundStyle(.secondary)
            Chart(bars) { b in
                BarMark(x: .value("Date", b.day, unit: unit), y: .value("Cost", b.usd), width: .ratio(0.72))
                    .foregroundStyle(Color.paper.opacity(hit == nil || hit?.day == b.day ? 1 : 0.35))
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
                    .accessibilityLabel(b.day.formatted(.dateTime.day().month()))
                    .accessibilityValue(store.money(b.usd))
            }
            .chartXSelection(value: $picked)
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { v in
                    AxisGridLine().foregroundStyle(Color.hairline)
                    AxisValueLabel { if let d = v.as(Double.self) { Text(store.money(d, short: true)) } }
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5)) { _ in
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated), collisionResolution: .greedy)
                }
            }
            .frame(height: 170)
        }
    }
}

struct AppsCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let all = store.byProject(store.span)
        let total = all.reduce(0) { $0 + $1.usd }
        // the coloured ones keep the order their colours were checked in; the rest share one grey piece
        let grey = all.filter { $0.slot == 0 }.reduce(0) { $0 + $1.usd }
        let ring = all.filter { $0.slot > 0 }.sorted { $0.slot < $1.slot }
            + (grey > 0 ? [Store.Slice(name: "Everything else", usd: grey)] : [])
        Card(title: "Where it went") {
            Chart(ring) { s in
                SectorMark(angle: .value("Cost", s.usd), innerRadius: .ratio(0.7), angularInset: 1.5)
                    .cornerRadius(4)
                    .foregroundStyle(Color.slot(s.slot))
                    .accessibilityLabel(s.name)
                    .accessibilityValue(store.money(s.usd))
            }
            .frame(height: 210)
            .overlay {
                if let top = all.first, total > 0 {
                    VStack(spacing: 2) {
                        Text(top.name).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                        Text("\((top.usd / total).formatted(.percent.precision(.fractionLength(0)))) of it")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(width: 120)
                }
            }
            .padding(.vertical, 6)
            VStack(spacing: 0) {
                ForEach(all) { s in
                    NavigationLink(value: ProjectLink(name: s.name)) {
                        HStack(spacing: 12) {
                            Circle().fill(Color.slot(s.slot)).frame(width: 10, height: 10)
                            Text(s.name).lineLimit(1)
                            Spacer()
                            Text(store.money(s.usd)).monospacedDigit().fontWeight(.semibold)
                            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                        }
                        .font(.subheadline)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    if s.id != all.last?.id { Divider().overlay(Color.hairline) }
                }
            }
        }
    }
}

struct ModelsCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let models = store.byModel(store.span)
        let top = models.first?.usd ?? 1
        Card(title: "Which Claude") {
            ForEach(models) { m in
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(m.name)
                        Spacer()
                        Text(store.money(m.usd)).fontWeight(.semibold).monospacedDigit()
                    }
                    .font(.subheadline)
                    Meter(share: top > 0 ? m.usd / top : 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct FactsCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let u = store.usage(store.span)
        let ids = Set(u.map(\.chatId))
        let total = store.total(store.span)
        let sums = u.reduce(into: [String: Double]()) { $0[$1.chatId, default: 0] += $1.costUsd }
        let top = sums.max { $0.value < $1.value }
        Card(title: "In numbers") {
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], spacing: 18) {
                fact("\(ids.count)", ids.count == 1 ? "chat" : "chats")
                fact(store.money(ids.isEmpty ? 0 : total / Double(ids.count)), "average chat")
                fact(Names.tokens(u.reduce(0) { $0 + $1.output }), "tokens written")
                fact(Names.tokens(u.reduce(0) { $0 + $1.input + $1.cacheRead + $1.cacheWrite }), "tokens read")
            }
            if let top, let chat = store.data.chats.first(where: { $0.id == top.key }) {
                Divider().overlay(Color.hairline)
                NavigationLink(value: chat) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Priciest chat").font(.subheadline).foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline) {
                            Text(chat.title).multilineTextAlignment(.leading)
                            Spacer()
                            Text(store.money(top.value, for: chat)).fontWeight(.semibold).monospacedDigit()
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func fact(_ value: String, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(.title2, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            Text(name).font(.subheadline).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
