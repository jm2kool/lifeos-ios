import SwiftUI

/// Only shown if the build didn't include the database address.
struct ConnectView: View {
    @Environment(Store.self) private var store
    @State private var url = ""
    @State private var key = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("https://….supabase.co", text: $url)
                        .textInputAutocapitalization(.never).keyboardType(.URL).autocorrectionDisabled()
                    TextField("sb_publishable_…", text: $key)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                } footer: {
                    Text("Use the same database address and publishable key as Pocket Money. You only do this once.")
                }
                Button("Connect") {
                    if let u = URL(string: url.trimmingCharacters(in: .whitespaces)), u.scheme == "https" {
                        store.connect(Backend(url: u, key: key.trimmingCharacters(in: .whitespaces)))
                    } else { store.show("That address doesn't look right.", failed: true) }
                }
                .disabled(url.isEmpty || key.isEmpty)
            }
            .navigationTitle("Connect")
        }
    }
}

struct SignInView: View {
    @Environment(Store.self) private var store
    @State private var email = ""
    @State private var answer = ""
    @State private var sent = false
    @State private var working = false
    @FocusState private var focus: Bool

    private var isLink: Bool { answer.contains("http") }
    private var isLanding: Bool { answer.contains("access_token=") || answer.contains("error_description=") }
    private var canVerify: Bool {
        if isLanding { return true }
        return isLink ? API.tokenHash(in: answer) != nil : answer.filter(\.isNumber).count >= 6
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Image(systemName: "checklist")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(.tint)
                    .padding(.top, 70)
                Text(sent ? "Check your email" : "Sign in")
                    .font(.largeTitle.bold())
                Text(sent ? "I sent an email to \(email). If it shows a code, type it here. If it only has a link, tap it once: Safari opens a page that won't load, and that's fine. Copy the whole address from Safari's address bar and paste it here."
                          : "Use the email you sign in to Pocket Money with. Your list lives in the same database, so Claude can add to it from the chat.")
                    .foregroundStyle(.secondary)

                VStack(spacing: 12) {
                    if sent {
                        TextField("Code, link or address", text: $answer, axis: .vertical)
                            .textContentType(.oneTimeCode)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .font(isLink ? .caption.monospaced() : .title2)
                            .lineLimit(1...4)
                            .focused($focus)
                        if answer.isEmpty {
                            Button("Paste", systemImage: "doc.on.clipboard") {
                                if let s = UIPasteboard.general.string { answer = s.trimmingCharacters(in: .whitespacesAndNewlines) }
                            }
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        TextField("Email", text: $email)
                            .keyboardType(.emailAddress).textContentType(.emailAddress)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .focused($focus)
                    }
                }
                .padding(16)
                .background(.regularMaterial, in: .rect(cornerRadius: 18))

                Button { Task { await go() } } label: {
                    HStack { if working { ProgressView() }; Text(sent ? "Sign in" : "Send email") }
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent).controlSize(.large)
                .disabled(working || (sent ? !canVerify : !email.contains("@")))

                if !sent {
                    Button("I already have the email") { withAnimation(.smooth) { sent = true }; focus = true }
                        .font(.subheadline).foregroundStyle(.secondary)
                        .disabled(!email.contains("@"))
                } else {
                    HStack {
                        Button("Use another email") { sent = false; answer = "" }
                        Spacer()
                        Button("Send again") { Task { sent = false; answer = ""; await go() } }
                    }
                    .font(.subheadline).foregroundStyle(.secondary)
                    Text("Don't press and hold the link: the preview uses it up. Supabase sends only 2 emails an hour, so use the newest one.")
                        .font(.caption).foregroundStyle(.tertiary)
                }
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear { focus = true }
    }

    private func go() async {
        guard let api = store.api else { return }
        working = true
        defer { working = false }
        let address = email.trimmingCharacters(in: .whitespaces).lowercased()
        do {
            if sent {
                if isLanding { try await api.signIn(landing: answer) }
                else if isLink { try await api.verify(link: answer, email: address) }
                else { try await api.verify(email: address, code: answer.filter(\.isNumber)) }
                await store.signedIn()
            } else {
                try await api.sendCode(to: address)
                withAnimation(.smooth) { sent = true }
                focus = true
            }
        } catch {
            store.show((error as? APIError)?.message ?? error.localizedDescription, failed: true)
        }
    }
}
