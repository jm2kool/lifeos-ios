import SwiftUI

/// Halo home: what's left in plain sight, today's limit under it, then where the money went.
struct HomeView: View {
    @Environment(Store.self) private var store
    @State private var adding = false
    @State private var toppingUp = false
    @State private var settings = false
    @State private var picked: Store.Slice?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    if let s = store.summary { header(s); today(s); topUpCard(s) }
                    donut
                    categoryList
                    NavigationLink { SummaryView() } label: { cycleTile }.buttonStyle(.plain)
                    if let d = store.lastSynced {
                        Text("Updated \(d.formatted(.relative(presentation: .named)))").font(.caption2).foregroundStyle(Theme.faint)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 30)
            }
            .refreshable { await store.refresh() }
            .haloScreen(tight: store.summary?.tight ?? false)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { settings = true } label: { Image(systemName: "gearshape") }.accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { adding = true } label: { Image(systemName: "plus") }.accessibilityLabel("Add a payment")
                }
            }
            .sheet(isPresented: $adding) { AddPaymentSheet() }
            .sheet(isPresented: $toppingUp) { AddPaymentSheet(flow: .topUp) }
            .sheet(isPresented: $settings) { SettingsView() }
            .navigationDestination(item: $picked) { slice in CategoryDetail(slice: slice) }
        }
    }

    private func header(_ s: Summary) -> some View {
        VStack(spacing: 6) {
            Text("LEFT THIS CYCLE").haloLabel().padding(.top, 8)
            Amount(paise: s.balance, size: 84, color: s.balance < 0 ? Theme.alert : Theme.ink)
            Text("of \(Money.text(s.reset))\(s.toppedUp > 0 ? " + \(Money.text(s.toppedUp)) topped up" : "")\(s.resetDate.map { " · resets \(Day.short($0))" } ?? "")")
                .font(.subheadline).foregroundStyle(Theme.soft)
        }
        .frame(maxWidth: .infinity)
    }

    private func today(_ s: Summary) -> some View {
        let frac = s.safe > 0 ? min(Double(s.todaySpent) / Double(s.safe), 1) : (s.todaySpent > 0 ? 1 : 0)
        let over = s.todaySpent > s.safe
        return HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Theme.line, lineWidth: 6)
                Circle().trim(from: 0, to: frac).stroke(over ? Theme.warm : Theme.gold, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.smooth(duration: 0.9), value: frac)
                Text("\(Int((frac * 100).rounded()))%").font(.caption2.monospacedDigit()).foregroundStyle(Theme.soft)
            }
            .frame(width: 66, height: 66)
            VStack(alignment: .leading, spacing: 4) {
                Text("Daily limit").font(.footnote).foregroundStyle(Theme.soft)
                Text(Money.text(s.safe)).font(Theme.serif(32)).foregroundStyle(Theme.ink).contentTransition(.numericText())
                Text(over ? "\(Money.text(s.todaySpent - s.safe)) over today" : "\(Money.text(s.todaySpent)) spent today")
                    .font(.footnote).foregroundStyle(over ? Theme.warm : Theme.faint)
            }
            Spacer()
            Text("\(s.days) \(s.days == 1 ? "day" : "days")").font(.footnote.weight(.medium)).foregroundStyle(Theme.gold)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .glassEffect(.regular, in: .capsule)
        }
        .haloCard()
    }

    /// Top ups: money added on top of the allowance, with the last few and a quick way to add one.
    private func topUpCard(_ s: Summary) -> some View {
        let recent = store.cycleTopUps.prefix(3)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOP UPS").haloLabel()
                    Text(Money.text(s.toppedUp)).font(Theme.serif(30)).foregroundStyle(Theme.ink).contentTransition(.numericText())
                    Text(s.famSpent > 0 ? "this cycle · \(Money.text(s.famSpent)) spent with Fam" : "added this cycle")
                        .font(.footnote).foregroundStyle(Theme.faint)
                }
                Spacer()
                Button { toppingUp = true } label: { Label("Top up", systemImage: "plus") }
                    .buttonStyle(.glass).tint(Theme.gold)
            }
            if !recent.isEmpty {
                VStack(spacing: 8) {
                    ForEach(recent) { p in
                        HStack {
                            Text(p.title).foregroundStyle(Theme.ink).lineLimit(1)
                            Text(Day.friendly(p.paidAt)).font(.caption).foregroundStyle(Theme.faint)
                            Spacer()
                            Text("+" + Money.text(p.amountPaise, exact: true)).font(Theme.serif(17)).foregroundStyle(Theme.good)
                        }
                    }
                }
            }
            NavigationLink { TopUpsView() } label: {
                HStack {
                    Text("All top ups and Fam payments").font(.footnote).foregroundStyle(Theme.soft)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.faint)
                }
            }
            .buttonStyle(.plain)
        }
        .haloCard()
    }

    private var donut: some View {
        let slices = store.slices
        let total = slices.reduce(0) { $0 + $1.paise }
        return ZStack {
            Circle().stroke(Theme.line, lineWidth: 15)
            if total > 0 {
                ForEach(Array(segments(slices, total: total).enumerated()), id: \.offset) { _, seg in
                    Circle().trim(from: seg.from, to: seg.to)
                        .stroke(seg.color, style: StrokeStyle(lineWidth: 15, lineCap: .butt))
                        .rotationEffect(.degrees(-90))
                }
            }
            VStack(spacing: 2) {
                Text("spent").font(.caption).foregroundStyle(Theme.faint)
                Text(Money.text(total)).font(Theme.serif(30)).foregroundStyle(Theme.ink)
                if let r = store.summary?.reset, r > 0 { Text("of \(Money.text(r))").font(.caption).foregroundStyle(Theme.faint) }
            }
        }
        .frame(width: 236, height: 236)
        .padding(.top, 8)
        .animation(.smooth(duration: 0.9), value: total)
    }

    private struct Seg { let from: CGFloat; let to: CGFloat; let color: Color }
    private func segments(_ s: [Store.Slice], total: Int64) -> [Seg] {
        var at: CGFloat = 0
        let gap: CGFloat = s.count > 1 ? 0.006 : 0
        return s.map { sl in
            let w = CGFloat(sl.paise) / CGFloat(total)
            defer { at += w }
            return Seg(from: at + gap / 2, to: max(at + w - gap / 2, at + gap / 2), color: sl.color)
        }
    }

    @ViewBuilder private var categoryList: some View {
        let slices = store.slices
        let total = max(slices.reduce(0) { $0 + $1.paise }, 1)
        if slices.isEmpty {
            Text("Nothing spent yet this cycle. Back Tap a Google Pay receipt and it lands here.")
                .font(.footnote).foregroundStyle(Theme.faint).multilineTextAlignment(.center).padding(.horizontal, 20)
        } else {
            VStack(spacing: 14) {
                ForEach(slices) { sl in
                    Button { picked = sl } label: {
                        VStack(spacing: 7) {
                            HStack {
                                Image(systemName: sl.symbol).font(.footnote).foregroundStyle(sl.color).frame(width: 22)
                                Text(sl.name).foregroundStyle(Theme.ink)
                                Spacer()
                                Text(Money.text(sl.paise)).font(Theme.serif(17)).foregroundStyle(Theme.ink)
                            }
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Theme.line)
                                    Capsule().fill(sl.color).frame(width: g.size.width * CGFloat(sl.paise) / CGFloat(total))
                                }
                            }
                            .frame(height: 3)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .haloCard()
        }
    }

    private var cycleTile: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("This cycle").font(Theme.serif(20)).foregroundStyle(Theme.ink)
                if let s = store.summary {
                    Text("\(Money.text(s.spentPaise ?? 0)) out · \(Money.text(s.receivedPaise ?? 0)) in · \(Money.text(s.toppedUp)) topped up · \(Money.text(s.aside)) set aside")
                        .font(.footnote).foregroundStyle(Theme.soft)
                }
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Theme.faint)
        }
        .haloCard()
    }
}

extension Store.Slice: Hashable {
    static func == (a: Store.Slice, b: Store.Slice) -> Bool { a.id == b.id && a.paise == b.paise }
    func hash(into h: inout Hasher) { h.combine(id); h.combine(paise) }
}

/// Every payment in one category this cycle.
struct CategoryDetail: View {
    @Environment(Store.self) private var store
    let slice: Store.Slice
    @State private var open: Payment?

    var body: some View {
        let list = store.cyclePayments.filter { $0.categoryId == slice.id && !$0.isCredit }
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("THIS CYCLE").haloLabel()
                    Amount(paise: slice.paise, size: 48)
                    Text("\(list.count) payments").font(.footnote).foregroundStyle(Theme.soft)
                }
                .listRowBackground(Color.clear)
            }
            Section {
                ForEach(list) { p in PaymentRow(p: p).contentShape(.rect).onTapGesture { open = p } }
            }
            .listRowBackground(Color.white.opacity(0.05))
        }
        .navigationTitle(slice.name)
        .haloScreen()
        .sheet(item: $open) { PaymentSheet(payment: $0) }
    }
}

/// One payment as a line: who, when, how much.
struct PaymentRow: View {
    @Environment(Store.self) private var store
    let p: Payment
    var showCategory = true

    var body: some View {
        let c = store.category(p.categoryId)
        HStack(spacing: 12) {
            ZStack {
                Circle().fill((c.map { Color(hex: $0.colorHex) } ?? Color.white.opacity(0.2)).opacity(0.18))
                Image(systemName: p.isTopUp ? "plus" : (p.isCredit ? "arrow.down.left" : (c?.symbol ?? "questionmark")))
                    .font(.footnote).foregroundStyle(c.map { Color(hex: $0.colorHex) } ?? Theme.soft)
            }
            .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(p.title).foregroundStyle(Theme.ink).lineLimit(1)
                Text(subtitle(c))
                    .font(.caption).foregroundStyle(Theme.faint).lineLimit(1)
            }
            Spacer()
            Text((p.isCredit ? "+" : "") + Money.text(p.amountPaise, exact: true))
                .font(Theme.serif(17)).foregroundStyle(p.isCredit ? Theme.good : (p.counts ? Theme.ink : Theme.faint))
                .strikethrough(!p.counts)
        }
        .padding(.vertical, 2)
    }

    private func subtitle(_ c: Category?) -> String {
        var parts: [String] = [Day.friendly(p.paidAt) + ", " + p.paidAt.formatted(date: .omitted, time: .shortened)]
        if p.isTopUp { parts.append("Top up") }
        if p.viaFam { parts.append("Fam") }
        if showCategory {
            if let c { parts.append(c.name) } else if !p.isCredit { parts.append("No category") }
        }
        if let n = p.note, !n.isEmpty { parts.append(n) }
        return parts.joined(separator: " · ")
    }
}

/// Every top up, and what went out through Fam.
struct TopUpsView: View {
    @Environment(Store.self) private var store
    @State private var adding = false
    @State private var open: Payment?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOPPED UP THIS CYCLE").haloLabel()
                    Amount(paise: store.summary?.toppedUp ?? 0, size: 48)
                    if let f = store.summary?.famSpent, f > 0 {
                        Text("\(Money.text(f)) spent with Fam this cycle").font(.footnote).foregroundStyle(Theme.soft)
                    }
                }
                .listRowBackground(Color.clear)
            }
            Section("Top ups") {
                if store.topUps.isEmpty {
                    Text("None yet. Tap + when you get money on top of your allowance.").font(.footnote).foregroundStyle(Theme.faint)
                }
                ForEach(store.topUps) { p in PaymentRow(p: p).contentShape(.rect).onTapGesture { open = p } }
            }
            .listRowBackground(Color.white.opacity(0.05))
            if !store.famPayments.isEmpty {
                Section("Paid with Fam") {
                    ForEach(store.famPayments) { p in PaymentRow(p: p).contentShape(.rect).onTapGesture { open = p } }
                }
                .listRowBackground(Color.white.opacity(0.05))
            }
        }
        .navigationTitle("Top ups")
        .haloScreen()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { adding = true } label: { Image(systemName: "plus") }.accessibilityLabel("Add a top up")
            }
        }
        .sheet(isPresented: $adding) { AddPaymentSheet(flow: .topUp) }
        .sheet(item: $open) { PaymentSheet(payment: $0) }
    }
}
