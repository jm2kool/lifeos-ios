import SwiftUI

struct SettingsSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var plan = Plan()
    @State private var price = ""
    @State private var leaving = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("Price a month", text: $price).keyboardType(.decimalPad)
                        Picker("Currency", selection: $plan.planCurrency) {
                            Text("₹").tag("INR"); Text("$").tag("USD")
                        }
                        .pickerStyle(.segmented).labelsHidden().frame(width: 110)
                    }
                    TextField("Plan name (optional)", text: $plan.planName)
                } header: { Text("Your Claude plan") } footer: {
                    Text("Include tax. All time assumes you paid this every month since your first chat here.")
                }
                Section {
                    Picker("Show amounts in", selection: $store.rupees) {
                        Text("Rupees").tag(true); Text("Dollars").tag(false)
                    }
                } footer: { Text("$1 is \(store.rate.formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN")))). The rate updates by itself.") }
                Section("How it's worked out") {
                    Text("Claude counts the tokens each chat used and prices them at Anthropic's API rates, before tax. It covers Claude Code chats that log their work, not chats on claude.ai.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Section {
                    Button("Sign out", role: .destructive) { leaving = true }
                } footer: { Text(store.email) }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", systemImage: "checkmark") { save() } }
            }
            .confirmationDialog("Sign out of Tab?", isPresented: $leaving, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { dismiss(); store.signOut() }
            }
            .onAppear {
                plan = store.plan
                price = plan.planPrice > 0 ? plan.planPrice.formatted(.number.grouping(.never)) : ""
            }
        }
    }

    private func save() {
        let text = price.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "")
        guard let value = text.isEmpty ? 0 : Double(text), value >= 0 else {
            store.show("That price doesn't look right.", failed: true)
            return
        }
        plan.planPrice = value
        plan.planName = plan.planName.trimmingCharacters(in: .whitespaces)
        if plan != store.plan { store.save(plan: plan) }
        dismiss()
    }
}
