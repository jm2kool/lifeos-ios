import SwiftUI

/// Making the Shortcut that messages Claude. Off until it's been tried, so nobody gets an error about a missing one.
struct WakeSetup: View {
    @AppStorage("wakeTried") private var tried = false
    @AppStorage("wakesClaude") private var on = false
    @State private var problem: String?

    var body: some View {
        Form {
            Section {
                step("1.circle", "Make the Shortcut", "Copies \(Wake.word) and opens a new one in Shortcuts.", id: "makeShortcut") {
                    UIPasteboard.general.string = Wake.word
                    open(Wake.make)
                }
            }
            Section("In Shortcuts") {
                Text("Search for Claude Duet and add **Send a message to Claude Duet**.")
                Text("Paste \(Wake.word) as the message. If it asks which chat, pick the one you plan your study in.")
                Text("Tap the name at the top and rename it **\(Wake.shortcut)**. It has to be exactly that.")
                Text("To land back here afterwards, add **Open App** under it and choose LiveContainer, or Fathom if you installed it by itself.")
            }
            Section {
                step(tried ? "checkmark.circle.fill" : "2.circle", "Try it", "Runs \(Wake.shortcut) once. Allow it if your phone asks.", id: "tryShortcut") { open(Wake.run) { tried = true } }
                if let problem { Text(problem).font(.footnote).foregroundStyle(.orange) }
            } footer: { Text("It worked if \(Wake.word) shows up in your chat with Claude.") }
            Section {
                Toggle("Wake Claude when I send", isOn: $on).disabled(!tried && !on).accessibilityIdentifier("wakesClaude")
            } footer: { Text(tried ? "Send to Claude then opens Shortcuts for a moment. So does ticking something off, or dragging it to another time, a few seconds later. Offline or during a dive nothing opens: a tick or a drag waits until you're back, and anything else is found next time Claude looks in." : "Try it first.") }
        }
        .scrollContentBackground(.hidden)
        .navigationTitle("Wake Claude").navigationBarTitleDisplayMode(.inline)
    }

    private func open(_ url: URL, then: @escaping () -> Void = {}) {
        UIApplication.shared.open(url) { opened in
            problem = opened ? nil : "Shortcuts didn't open. Is it installed?"
            if opened { then() }
        }
    }

    private func step(_ symbol: String, _ title: String, _ detail: String, id: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.title2).foregroundStyle(Color.lamp)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(Color.foam)
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityIdentifier(id)
    }
}
