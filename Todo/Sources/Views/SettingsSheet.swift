import SwiftUI

struct SettingsSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var working = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Ask Claude in the chat to add, tick or clear things. They show up here within a few seconds.",
                          systemImage: "sparkle")
                        .font(.subheadline)
                } header: { Text("Claude") }

                Section {
                    Text("1. Copy the script, open Scriptable, make a new script, paste it and name it To-do.")
                    Button("Copy widget script", systemImage: "doc.on.doc") { copyScript() }
                    Text("2. Copy the key, then run the script once in Scriptable. It reads the key from your clipboard.")
                    Button { Task { await copyKey() } } label: {
                        HStack {
                            Label("Copy widget key", systemImage: "key")
                            if working { Spacer(); ProgressView() }
                        }
                    }
                    .disabled(working)
                    Text("3. Add a Scriptable widget to your Home or Lock Screen and pick the To-do script.")
                    Button("Open Scriptable", systemImage: "arrow.up.forward.app") {
                        if let u = URL(string: "scriptable:///") { openURL(u) }
                    }
                } header: {
                    Text("Widget")
                } footer: {
                    Text("A new key stops the old one working. To open this app from the widget, copy its launch URL in LiveContainer (hold the app, Add to Home Screen) and paste it as the widget's Parameter.")
                }
                .font(.subheadline)

                Section {
                    if !store.email.isEmpty { LabeledContent("Signed in as", value: store.email) }
                    if let t = store.lastSync {
                        LabeledContent("Last synced", value: t.formatted(date: .omitted, time: .shortened))
                    }
                    Button("Sign out", role: .destructive) { store.signOut(); dismiss() }
                } header: { Text("Account") }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private func copyScript() {
        guard let url = Bundle.main.url(forResource: "todo-widget", withExtension: "js"),
              let js = try? String(contentsOf: url, encoding: .utf8) else {
            store.show("The widget script is missing from this build.", failed: true); return
        }
        UIPasteboard.general.string = js
        store.show("Script copied. Paste it into a new Scriptable script.")
    }

    private func copyKey() async {
        guard let api = store.api else { return }
        working = true
        defer { working = false }
        do {
            let token = try await api.newWidgetKey()
            let setup: [String: String] = ["url": api.backend.url.absoluteString, "key": api.backend.key, "token": token]
            let data = try JSONSerialization.data(withJSONObject: setup)
            UIPasteboard.general.string = "TODO-WIDGET " + (String(data: data, encoding: .utf8) ?? "")
            store.show("Key copied. Now run the script in Scriptable.")
        } catch {
            store.fail(error)
        }
    }
}
