import SwiftUI

struct SettingsView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var resetDay = 1
    @State private var allowance = ""
    @State private var restartAmount = ""
    @State private var showRestart = false
    @State private var editing: Category?
    @State private var adding = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Resets on day", selection: $resetDay) { ForEach(1...31, id: \.self) { Text("\($0)").tag($0) } }
                    HStack {
                        Text("Monthly money")
                        TextField("₹", text: $allowance).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                    }
                    Button("Save cycle") {
                        Task { await store.updateCycle(resetDay: resetDay, allowance: Money.paise(from: allowance) ?? store.settings?.resetAmountPaise ?? 0) }
                    }
                    Button("Start fresh from today…") { showRestart = true }
                } header: { Text("Cycle") } footer: {
                    Text("Start fresh sets what's left right now and counts from this moment. Payments stay in your history.")
                }

                Section {
                    ForEach(store.active) { c in
                        Button { editing = c } label: {
                            HStack {
                                Image(systemName: c.symbol).foregroundStyle(Color(hex: c.colorHex)).frame(width: 24)
                                VStack(alignment: .leading) {
                                    Text(c.name).foregroundStyle(Theme.ink)
                                    if !c.details.isEmpty { Text(c.details).font(.caption).foregroundStyle(Theme.faint).lineLimit(1) }
                                }
                            }
                        }
                    }
                    .onDelete { idx in for i in idx { let c = store.active[i]; Task { await store.removeCategory(c) } } }
                    .onMove { from, to in
                        var list = store.active; list.move(fromOffsets: from, toOffset: to)
                        Task { await store.moveCategories(list) }
                    }
                    Button("Add a category", systemImage: "plus") { adding = true }
                } header: { Text("Categories") } footer: {
                    Text("The words under each name help Apple Intelligence sort payments. Swipe to remove; old payments keep their category.")
                }

                Section {
                    keyRow(scope: "log", title: "Back Tap and share sheet key", detail: "Lets the Shortcut log payments. It can't read anything.")
                    keyRow(scope: "read", title: "Widget key", detail: "Lets the Scriptable widget read your balance, daily limit and last few payments. It can't change anything.")
                    LabeledContent("Database address") { copyText(store.api?.backend.url.absoluteString ?? "") }
                    LabeledContent("Public key") { copyText(store.api?.backend.key ?? "") }
                } header: { Text("Shortcut and widget") } footer: {
                    Text("Copy these into the Shortcut and the widget script. A key shows in full only here on this phone; turn one off below if a phone is lost.")
                }

                let live = store.tokens.filter { $0.revokedAt == nil }
                if !live.isEmpty {
                    Section("Keys in use") {
                        ForEach(live) { t in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(t.label)
                                    Text(t.lastUsedAt.map { "Last used \($0.formatted(.relative(presentation: .named)))" } ?? "Not used yet")
                                        .font(.caption).foregroundStyle(Theme.faint)
                                }
                                Spacer()
                                Button("Turn off", role: .destructive) { Task { await store.revoke(t) } }.font(.footnote)
                            }
                        }
                    }
                }

                Section {
                    ShareLink(item: store.csv()) { Label("Export payments as CSV", systemImage: "square.and.arrow.up") }
                    Button("Turn on reminders") { Task { await Notifier.ask(); Notifier.schedule(paybacks: store.paybacks, upcoming: store.upcoming) } }
                }

                Section {
                    if let e = store.api?.session?.email { LabeledContent("Signed in as", value: e) }
                    Button("Sign out", role: .destructive) { dismiss(); store.signOut() }
                }
            }
            .haloScreen()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .topBarLeading) { EditButton() }
            }
            .onAppear {
                resetDay = store.settings?.resetDay ?? 1
                allowance = store.settings.map { Money.number($0.resetAmountPaise).replacingOccurrences(of: ",", with: "") } ?? ""
            }
            .sheet(item: $editing) { CategoryEditor(category: $0) }
            .sheet(isPresented: $adding) { CategoryEditor(category: nil) }
            .alert("Start fresh from today", isPresented: $showRestart) {
                TextField("What's left now", text: $restartAmount).keyboardType(.decimalPad)
                Button("Start fresh") { Task { await store.restart(leftNow: Money.paise(from: restartAmount) ?? 0) } }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Check Google Pay and type what's left right now.") }
        }
    }

    @ViewBuilder private func keyRow(scope: String, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
            Text(detail).font(.caption).foregroundStyle(Theme.faint)
            if let k = store.savedKey(scope) {
                copyText(k)
            }
            Button(store.savedKey(scope) == nil ? "Make a key" : "Make a new key") {
                Task { _ = await store.makeKey(scope: scope, label: scope == "log" ? "Back Tap Shortcut" : "Scriptable widget") }
            }
            .font(.footnote.weight(.semibold))
        }
        .padding(.vertical, 4)
    }

    private func copyText(_ s: String) -> some View {
        Button {
            UIPasteboard.general.string = s
            store.show("Copied")
        } label: {
            HStack {
                Text(s).font(.caption.monospaced()).lineLimit(1).truncationMode(.middle).foregroundStyle(Theme.soft)
                Image(systemName: "doc.on.doc").font(.caption)
            }
        }
        .buttonStyle(.borderless)
    }
}

struct CategoryEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let category: Category?
    @State private var name = ""
    @State private var details = ""
    @State private var color = Color(hex: "#D6B38E")
    @State private var symbol = "circle.fill"

    static let symbols = ["fork.knife", "cup.and.saucer.fill", "tram.fill", "car.fill", "book.closed.fill", "pencil", "popcorn.fill", "gamecontroller.fill",
                          "bag.fill", "tshirt.fill", "bolt.fill", "iphone", "gift.fill", "heart.fill", "cross.case.fill", "dumbbell.fill",
                          "music.note", "airplane", "house.fill", "graduationcap.fill", "pawprint.fill", "leaf.fill", "star.fill", "circle.fill"]
    static let colors = ["#D6B38E", "#8FB2C8", "#A6BE93", "#C39BB7", "#CF8E7C", "#9DA0D4", "#D9A3A3", "#8C8C87", "#E8C886", "#7FC4B8", "#E0A96D", "#B5A1E0"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                TextField("What goes here, like canteen, chai, Swiggy", text: $details, axis: .vertical)
                Section("Colour") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(Self.colors, id: \.self) { h in
                            Circle().fill(Color(hex: h)).frame(width: 34, height: 34)
                                .overlay(Circle().stroke(.white, lineWidth: color.hexString == h ? 2 : 0))
                                .onTapGesture { color = Color(hex: h) }
                        }
                    }
                    ColorPicker("Any colour", selection: $color, supportsOpacity: false)
                }
                Section("Symbol") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
                        ForEach(Self.symbols, id: \.self) { s in
                            Image(systemName: s).font(.title3).foregroundStyle(symbol == s ? color : Theme.soft)
                                .frame(width: 40, height: 40)
                                .background(symbol == s ? color.opacity(0.18) : .clear, in: .circle)
                                .onTapGesture { symbol = s }
                        }
                    }
                }
            }
            .haloScreen()
            .navigationTitle(category == nil ? "New category" : "Edit category").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            if var c = category {
                                c.name = name; c.details = details; c.colorHex = color.hexString; c.symbol = symbol
                                await store.updateCategory(c)
                            } else {
                                await store.addCategory(name: name, details: details, color: color.hexString, symbol: symbol)
                            }
                            dismiss()
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let c = category { name = c.name; details = c.details; color = Color(hex: c.colorHex); symbol = c.symbol }
            }
        }
    }
}
