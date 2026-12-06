import SwiftUI
import PhotosUI

/// What came in and needs a look. Back Tap payments are already saved; they sit here only so you can glance and fix.
struct InboxView: View {
    @Environment(Store.self) private var store
    @State private var open: Payment?
    @State private var pick: PhotosPickerItem?
    @State private var reading = false

    var body: some View {
        let needs = store.inbox.filter { $0.inboxState == "needs_category" }
        let sorted = store.inbox.filter { $0.inboxState == "to_confirm" }
        let auto = store.inbox.filter { $0.inboxState == "auto_logged" }
        NavigationStack {
            List {
                if store.inbox.isEmpty {
                    Section {
                        VStack(spacing: 10) {
                            Image(systemName: "checkmark.circle").font(.system(size: 34)).foregroundStyle(Theme.gold)
                            Text("All caught up").font(Theme.serif(22)).foregroundStyle(Theme.ink)
                            Text("New payments from Back Tap, the share sheet or a screenshot show up here.")
                                .font(.footnote).foregroundStyle(Theme.faint).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 40)
                        .listRowBackground(Color.clear)
                    }
                }
                if !needs.isEmpty {
                    Section {
                        ForEach(needs) { row($0) }
                    } header: { header("Needs a category", count: needs.count) }
                }
                if !sorted.isEmpty {
                    Section {
                        ForEach(sorted) { row($0) }
                    } header: {
                        HStack {
                            header("Sorted for you", count: sorted.count)
                            Spacer()
                            Button("Confirm all") { Task { await store.clear(sorted) } }.font(.footnote.weight(.semibold)).textCase(nil)
                        }
                    }
                }
                if !auto.isEmpty {
                    Section {
                        ForEach(auto) { row($0) }
                    } header: {
                        HStack {
                            header("Logged automatically", count: auto.count)
                            Spacer()
                            Button("Looks right") { Task { await store.clear(auto) } }.font(.footnote.weight(.semibold)).textCase(nil)
                        }
                    } footer: {
                        Text("Already counted. Tap one only if something's off.").font(.caption).foregroundStyle(Theme.faint)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .haloScreen()
            .navigationTitle("Inbox")
            .refreshable { await store.refresh() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(selection: $pick, matching: .screenshots) {
                        if reading { ProgressView() } else { Image(systemName: "photo.badge.plus") }
                    }
                    .accessibilityLabel("Add from a screenshot")
                }
            }
            .onChange(of: pick) { _, item in
                guard let item else { return }
                Task {
                    reading = true
                    defer { reading = false; pick = nil }
                    if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data),
                       let text = await Reader.text(from: img) {
                        await store.logReceipt(text: text)
                    } else {
                        store.show("Couldn't read that screenshot.", failed: true)
                    }
                }
            }
            .sheet(item: $open) { PaymentSheet(payment: $0) }
        }
    }

    private func header(_ t: String, count: Int) -> some View {
        Text("\(t)  \(count)").font(Theme.label).tracking(1.2).foregroundStyle(Theme.faint)
    }

    private func row(_ p: Payment) -> some View {
        PaymentRow(p: p)
            .contentShape(.rect)
            .onTapGesture { open = p }
            .listRowBackground(Color.white.opacity(0.05))
            .swipeActions(edge: .trailing) {
                Button(role: .destructive) { Task { await store.delete(p) } } label: { Label("Delete", systemImage: "trash") }
            }
            .swipeActions(edge: .leading) {
                if p.categoryId != nil {
                    Button { Task { await store.clear([p]) } } label: { Label("Done", systemImage: "checkmark") }.tint(Theme.gold)
                }
            }
    }
}

/// Fix one payment: category, amount, note. "Always for this payee" makes a rule.
struct PaymentSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let payment: Payment
    @State private var category: UUID?
    @State private var always = false
    @State private var note = ""
    @State private var amount = ""
    @State private var flow: Flow = .paid
    @State private var date = Date()
    @State private var showRaw = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(payment.title).font(Theme.serif(26)).foregroundStyle(Theme.ink)
                        if let u = payment.payeeUpi { Text(u + (payment.viaFam ? " · Fam" : "")).font(.footnote).foregroundStyle(Theme.faint) }
                        else if payment.viaFam { Text("Paid with Fam").font(.footnote).foregroundStyle(Theme.faint) }
                    }
                    VStack(spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("₹").font(Theme.serif(28)).foregroundStyle(Theme.soft)
                            TextField("0", text: $amount).keyboardType(.decimalPad).font(Theme.serif(46)).foregroundStyle(Theme.ink)
                        }
                        Picker("", selection: $flow) { ForEach(Flow.allCases) { Text($0.label).tag($0) } }.pickerStyle(.segmented)
                    }
                    .haloCard()
                    DatePicker("When", selection: $date).haloCard(padding: 14)

                    if !flow.isIn {
                        Text("CATEGORY").haloLabel()
                        CategoryChips(selected: $category)
                        Toggle("Always for this payee", isOn: $always).haloCard(padding: 14)
                            .disabled(category == nil || (payment.payeeName == nil && payment.payeeUpi == nil))
                    }
                    TextField("Note", text: $note, axis: .vertical).haloCard(padding: 14)

                    if payment.source != "manual" {
                        HStack {
                            Text(sourceText).font(.caption).foregroundStyle(Theme.faint)
                            Spacer()
                            if payment.rawText != nil { Button(showRaw ? "Hide text" : "Show what was read") { showRaw.toggle() }.font(.caption) }
                        }
                        if showRaw, let r = payment.rawText {
                            Text(r).font(.caption.monospaced()).foregroundStyle(Theme.soft).haloCard(padding: 12)
                        }
                    }
                    Button(role: .destructive) { Task { await store.delete(payment); dismiss() } } label: {
                        Label("Delete payment", systemImage: "trash").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass).padding(.top, 8)
                }
                .padding(20)
            }
            .haloScreen()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await store.save(payment, category: flow.isIn ? nil : category, always: always, note: note,
                                             amount: Money.paise(from: amount) ?? payment.amountPaise, flow: flow, date: date)
                            dismiss()
                        }
                    }
                    .disabled((Money.paise(from: amount) ?? 0) <= 0)
                }
            }
        }
        .presentationDetents([.large])
        .onAppear {
            category = payment.categoryId; note = payment.note ?? ""; flow = payment.flow; date = payment.paidAt
            amount = Money.text(payment.amountPaise, exact: true).replacingOccurrences(of: "₹", with: "").replacingOccurrences(of: ",", with: "")
        }
    }

    private var sourceText: String {
        let how = ["back_tap": "Back Tap", "share": "the share sheet", "app": "a screenshot", "statement": "a statement"][payment.source] ?? payment.source
        let sort = ["rule": " · sorted by your rule", "ai": " · sorted by Apple Intelligence", "you": ""][payment.categorySource ?? ""] ?? ""
        return "From \(how)\(sort)"
    }
}

/// Category picker as wrapping glass chips.
struct CategoryChips: View {
    @Environment(Store.self) private var store
    @Binding var selected: UUID?

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(store.active) { c in
                let on = selected == c.id
                Button { selected = on ? nil : c.id } label: {
                    Label(c.name, systemImage: c.symbol)
                        .font(.subheadline)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .foregroundStyle(on ? .black : Theme.ink)
                        .background(on ? Color(hex: c.colorHex) : Color.white.opacity(0.06), in: .capsule)
                        .overlay(Capsule().stroke(Color(hex: c.colorHex).opacity(on ? 0 : 0.35), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Lays chips out in rows that wrap.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > w, x > 0 { x = 0; y += row + spacing; row = 0 }
            x += s.width + spacing; row = max(row, s.height)
        }
        return CGSize(width: w, height: y + row)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX, y = b.minY, row: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > b.maxX, x > b.minX { x = b.minX; y += row + spacing; row = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing; row = max(row, s.height)
        }
    }
}

/// Add a cash payment or anything Back Tap missed.
struct AddPaymentSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""
    @State private var payee = ""
    @State private var category: UUID?
    @State private var note = ""
    @State private var date = Date()
    @State private var flow: Flow
    @State private var fam = false
    @FocusState private var focus: Bool

    init(flow: Flow = .paid) { _flow = State(initialValue: flow) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("", selection: $flow) { ForEach(Flow.allCases) { Text($0.label).tag($0) } }.pickerStyle(.segmented)
                    HStack(alignment: .firstTextBaseline) {
                        Text("₹").font(Theme.serif(30)).foregroundStyle(Theme.soft)
                        TextField("0", text: $amount).keyboardType(.decimalPad).font(Theme.serif(54)).foregroundStyle(Theme.ink).focused($focus)
                    }
                    .haloCard()
                    if flow == .topUp {
                        Text("Money on top of your monthly allowance. It adds to what's left this cycle.")
                            .font(.footnote).foregroundStyle(Theme.soft)
                    }
                    TextField(placeholder, text: $payee).haloCard(padding: 14)
                    if flow == .paid {
                        Toggle("Paid with Fam", isOn: $fam).haloCard(padding: 14)
                        Text("CATEGORY").haloLabel()
                        CategoryChips(selected: $category)
                    }
                    DatePicker("When", selection: $date).haloCard(padding: 14)
                    TextField("Note", text: $note).haloCard(padding: 14)
                }
                .padding(20)
            }
            .haloScreen()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        Task {
                            await store.addManual(amount: Money.paise(from: amount) ?? 0, payee: payee.isEmpty ? fallbackName : payee,
                                                  category: flow == .paid ? category : nil, note: note, date: date, flow: flow, viaFam: fam)
                            dismiss()
                        }
                    }
                    .disabled((Money.paise(from: amount) ?? 0) <= 0)
                }
            }
            .onAppear { focus = true }
        }
    }

    private var title: String {
        switch flow {
        case .paid: "Add a payment"
        case .received: "Money in"
        case .topUp: "Top up"
        }
    }
    private var placeholder: String {
        switch flow {
        case .paid: "To"
        case .received: "From"
        case .topUp: "From (Mum, Dad, birthday…)"
        }
    }
    private var fallbackName: String {
        switch flow {
        case .paid: "Cash"
        case .received: "Money in"
        case .topUp: "Top up"
        }
    }
}
