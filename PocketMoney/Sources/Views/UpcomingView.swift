import SwiftUI

/// Money that's already spoken for: what you owe friends, and bills that repeat.
struct UpcomingView: View {
    @Environment(Store.self) private var store
    @State private var page = 0
    @State private var addPayback = false
    @State private var addBill = false
    @State private var showPaid = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("", selection: $page) { Text("Paybacks").tag(0); Text("Bills").tag(1) }
                        .pickerStyle(.segmented).listRowBackground(Color.clear)
                    if let s = store.summary, s.aside > 0 {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("SET ASIDE BEFORE \(s.resetDate.map { Day.short($0).uppercased() } ?? "RESET")").haloLabel()
                            Text(Money.text(s.aside)).font(Theme.serif(30)).foregroundStyle(Theme.ink)
                            Text("Already taken out of your daily limit.").font(.caption).foregroundStyle(Theme.faint)
                        }
                        .listRowBackground(Color.white.opacity(0.05))
                    }
                }
                if page == 0 { paybacks } else { bills }
            }
            .listStyle(.insetGrouped)
            .haloScreen()
            .navigationTitle("Upcoming")
            .refreshable { await store.refresh() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { if page == 0 { addPayback = true } else { addBill = true } } label: { Image(systemName: "plus") }
                        .accessibilityLabel(page == 0 ? "Add a payback" : "Add a bill")
                }
            }
            .sheet(isPresented: $addPayback) { AddPaybackSheet() }
            .sheet(isPresented: $addBill) { AddBillSheet() }
        }
    }

    @ViewBuilder private var paybacks: some View {
        let owed = store.paybacks.filter { $0.paidAt == nil }.sorted { $0.due < $1.due }
        let paid = store.paybacks.filter { $0.paidAt != nil }.sorted { ($0.paidAt ?? .now) > ($1.paidAt ?? .now) }
        Section {
            if owed.isEmpty {
                Text("You don't owe anyone. Add one when a friend covers you.").font(.footnote).foregroundStyle(Theme.faint)
                    .listRowBackground(Color.white.opacity(0.05))
            }
            ForEach(owed) { b in
                HStack(spacing: 12) {
                    Circle().fill(verdict(b).1).frame(width: 8, height: 8)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(b.name).foregroundStyle(Theme.ink)
                        Text([b.reason, "by \(Day.friendly(b.due))", verdict(b).0].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(Theme.faint)
                    }
                    Spacer()
                    Text(Money.text(b.amountPaise, exact: true)).font(Theme.serif(17)).foregroundStyle(Theme.ink)
                }
                .listRowBackground(Color.white.opacity(0.05))
                .swipeActions(edge: .leading) {
                    Button { Task { await store.markPaid(b) } } label: { Label("Paid", systemImage: "checkmark") }.tint(Theme.gold)
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) { Task { await store.delete(b) } } label: { Label("Delete", systemImage: "trash") }
                }
            }
        } header: { Text("YOU OWE").haloLabel() } footer: {
            if !owed.isEmpty { Text("Swipe right when you've paid someone back.").font(.caption).foregroundStyle(Theme.faint) }
        }
        if !paid.isEmpty {
            Section {
                if showPaid {
                    ForEach(paid.prefix(20)) { b in
                        HStack {
                            Text(b.name).foregroundStyle(Theme.soft)
                            Spacer()
                            Text(Money.text(b.amountPaise)).foregroundStyle(Theme.faint).strikethrough()
                        }
                        .listRowBackground(Color.white.opacity(0.03))
                        .swipeActions { Button { Task { await store.markPaid(b, paid: false) } } label: { Label("Not paid", systemImage: "arrow.uturn.backward") } }
                    }
                }
            } header: {
                Button(showPaid ? "Hide paid back" : "Show paid back (\(paid.count))") { withAnimation { showPaid.toggle() } }
                    .font(.footnote).textCase(nil)
            }
        }
    }

    /// How this payback sits against the cycle.
    private func verdict(_ b: Payback) -> (String, Color) {
        let today = Day.today
        if b.due < today { return ("overdue", Theme.alert) }
        if let r = store.summary?.resetDate, b.due >= r { return ("after reset, from next month", Theme.good) }
        if let s = store.summary, s.balance - s.aside < 0 { return ("tight, you're short before reset", Theme.warm) }
        return ("set aside from this cycle", Theme.gold)
    }

    @ViewBuilder private var bills: some View {
        Section {
            if store.upcoming.isEmpty {
                Text("Add Spotify, a recharge or anything that repeats, and it's set aside before it's due.")
                    .font(.footnote).foregroundStyle(Theme.faint).listRowBackground(Color.white.opacity(0.05))
            }
            ForEach(store.upcoming.sorted { $0.next < $1.next }) { u in
                let c = store.category(u.categoryId)
                HStack(spacing: 12) {
                    Image(systemName: c?.symbol ?? "calendar").font(.footnote).foregroundStyle(c.map { Color(hex: $0.colorHex) } ?? Theme.gold).frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(u.name).foregroundStyle(Theme.ink)
                        Text("\(Day.friendly(u.next)) · \(u.repeatText)").font(.caption).foregroundStyle(Theme.faint)
                    }
                    Spacer()
                    Text(Money.text(u.amountPaise, exact: true)).font(Theme.serif(17)).foregroundStyle(Theme.ink)
                }
                .listRowBackground(Color.white.opacity(0.05))
                .swipeActions(edge: .leading) {
                    Button { Task { await store.billPaid(u) } } label: { Label("Paid", systemImage: "checkmark") }.tint(Theme.gold)
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) { Task { await store.delete(u) } } label: { Label("Delete", systemImage: "trash") }
                }
            }
        } header: { Text("BILLS").haloLabel() } footer: {
            if !store.upcoming.isEmpty { Text("Swipe right when it's paid to move it to the next date.").font(.caption).foregroundStyle(Theme.faint) }
        }
    }
}

struct AddPaybackSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var reason = ""
    @State private var amount = ""
    @State private var due = Day.calendar.date(byAdding: .day, value: 7, to: .now) ?? .now

    var body: some View {
        NavigationStack {
            Form {
                TextField("Who", text: $name)
                TextField("What for", text: $reason)
                TextField("Amount", text: $amount).keyboardType(.decimalPad)
                DatePicker("Pay back by", selection: $due, displayedComponents: .date)
            }
            .haloScreen()
            .navigationTitle("You owe someone").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { Task { await store.addPayback(name: name, reason: reason, amount: Money.paise(from: amount) ?? 0, due: due); dismiss() } }
                        .disabled(name.isEmpty || (Money.paise(from: amount) ?? 0) <= 0)
                }
            }
        }
    }
}

struct AddBillSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var amount = ""
    @State private var next = Date()
    @State private var rep = "monthly"
    @State private var category: UUID?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name, like Spotify", text: $name)
                TextField("Amount", text: $amount).keyboardType(.decimalPad)
                DatePicker("Next due", selection: $next, displayedComponents: .date)
                Picker("Repeats", selection: $rep) { ForEach(Upcoming.repeats.indices, id: \.self) { i in Text(Upcoming.repeats[i].1).tag(Upcoming.repeats[i].0) } }
                Picker("Category", selection: $category) {
                    Text("None").tag(UUID?.none)
                    ForEach(store.active) { Text($0.name).tag(UUID?.some($0.id)) }
                }
            }
            .haloScreen()
            .navigationTitle("Add a bill").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { Task { await store.addBill(name: name, amount: Money.paise(from: amount) ?? 0, next: next, repeat: rep, category: category); dismiss() } }
                        .disabled(name.isEmpty || (Money.paise(from: amount) ?? 0) <= 0)
                }
            }
        }
    }
}
