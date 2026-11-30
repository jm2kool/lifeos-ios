import SwiftUI

/// Only shown if the build didn't include the database address.
struct ConnectView: View {
    @Environment(Store.self) private var store
    @State private var url = ""
    @State private var key = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Connect your database").font(Theme.serif(34)).foregroundStyle(Theme.ink).padding(.top, 60)
                Text("Paste your Supabase project URL and its publishable key. You only do this once.")
                    .foregroundStyle(Theme.soft)
                VStack(spacing: 12) {
                    TextField("https://….supabase.co", text: $url).textInputAutocapitalization(.never).keyboardType(.URL).autocorrectionDisabled()
                    Divider().overlay(Theme.line)
                    TextField("sb_publishable_…", text: $key).textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                .haloCard()
                Button {
                    if let u = URL(string: url.trimmingCharacters(in: .whitespaces)), u.scheme == "https" {
                        store.connect(Backend(url: u, key: key.trimmingCharacters(in: .whitespaces)))
                    } else { store.show("That address doesn't look right.", failed: true) }
                } label: { Text("Connect").frame(maxWidth: .infinity) }
                .buttonStyle(.glassProminent).controlSize(.large)
                .disabled(url.isEmpty || key.isEmpty)
            }
            .padding(24)
        }
        .haloScreen()
    }
}

struct SignInView: View {
    @Environment(Store.self) private var store
    @State private var email = ""
    @State private var answer = ""
    @State private var sent = false
    @State private var working = false
    @FocusState private var focus: Bool

    /// The email can hold a 6 to 8 digit code or only a "Log In" link; either works here.
    private var isLink: Bool { answer.contains("http") }
    private var isLanding: Bool { answer.contains("access_token=") || answer.contains("error_description=") }
    private var canVerify: Bool {
        if isLanding { return true }
        return isLink ? API.tokenHash(in: answer) != nil : answer.filter(\.isNumber).count >= 6
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Spacer(minLength: 90)
                Text("POCKET MONEY").haloLabel()
                Text(sent ? "Check your email" : "Sign in").font(Theme.serif(40)).foregroundStyle(Theme.ink)
                Text(sent ? "I sent an email to \(email). Tap its link once. Safari opens a page that won't load, and that's fine: tap Safari's address bar, copy the whole address, and paste it here. If the email shows a code, type the code instead."
                          : "Your payments are kept in your own database, so they're on every device you sign in on.")
                    .foregroundStyle(Theme.soft)
                VStack(spacing: 12) {
                    if sent {
                        TextField("Paste the link or type the code", text: $answer, axis: .vertical)
                            .textContentType(.oneTimeCode)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .font(isLink ? .caption.monospaced() : Theme.serif(26))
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
                .haloCard()
                Button { Task { await go() } } label: {
                    HStack { if working { ProgressView() }; Text(sent ? "Sign in" : "Send email") }.frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent).controlSize(.large)
                .disabled(working || (sent ? !canVerify : !email.contains("@")))
                if !sent {
                    Button("I already have the email") { withAnimation(.smooth) { sent = true }; focus = true }
                        .font(.subheadline).foregroundStyle(Theme.soft)
                        .disabled(!email.contains("@"))
                }
                if sent {
                    HStack {
                        Button("Use another email") { sent = false; answer = "" }
                        Spacer()
                        Button("Send again") { Task { sent = false; answer = ""; await go() } }
                    }
                    .font(.subheadline).foregroundStyle(Theme.soft)
                    Text("Don't press and hold the link: the preview uses it up. Supabase sends only 2 emails an hour, so use the newest one you have.")
                        .font(.caption).foregroundStyle(Theme.faint)
                }
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
        .haloScreen()
        .onAppear { focus = true }
    }

    private func go() async {
        guard let api = store.api else { return }
        working = true; defer { working = false }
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

/// Three questions so the app starts from a clean slate: when it resets, how much comes in, and what's left now.
struct OnboardingView: View {
    @Environment(Store.self) private var store
    @State private var step = 0
    @State private var resetDay = 1
    @State private var allowance = ""
    @State private var left = ""
    @FocusState private var focus: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<3) { i in Capsule().fill(i <= step ? Theme.gold : Theme.line).frame(height: 3) }
            }
            .padding(.top, 20)
            Spacer(minLength: 40)
            Group {
                switch step {
                case 0: dayStep
                case 1: amountStep(title: "How much do you get each month?", hint: "Your pocket money, the amount that comes in on the reset day.", text: $allowance)
                default: amountStep(title: "How much is left right now?", hint: "Open Google Pay and check. I'll count from here, so nothing before today is needed.", text: $left)
                }
            }
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            Spacer()
            HStack {
                if step > 0 { Button("Back") { withAnimation(.smooth) { step -= 1 } }.buttonStyle(.glass).controlSize(.large) }
                Button { next() } label: {
                    HStack { if store.busy { ProgressView() }; Text(step == 2 ? "Start" : "Next") }.frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent).controlSize(.large)
                .disabled(!ready || store.busy)
            }
        }
        .padding(24)
        .background { HaloBackground() }
        .onChange(of: step) { _, s in focus = s > 0 }
    }

    private var ready: Bool {
        switch step {
        case 0: true
        case 1: (Money.paise(from: allowance) ?? 0) > 0
        default: Money.paise(from: left) != nil
        }
    }

    private func next() {
        if step < 2 {
            if step == 1, left.isEmpty { left = allowance }
            withAnimation(.smooth) { step += 1 }
        } else {
            Task {
                await Notifier.ask()
                await store.setUp(resetDay: resetDay, allowance: Money.paise(from: allowance) ?? 0, leftNow: Money.paise(from: left) ?? 0)
            }
        }
    }

    private var dayStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("1 OF 3").haloLabel()
            Text("Which day does your money reset?").font(Theme.serif(34)).foregroundStyle(Theme.ink)
            Text("The day your pocket money comes in each month.").foregroundStyle(Theme.soft)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 8) {
                ForEach(1...31, id: \.self) { d in
                    Button { resetDay = d } label: {
                        Text("\(d)").font(Theme.serif(17)).frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(d == resetDay ? .black : Theme.ink)
                            .background(d == resetDay ? Theme.gold : .clear, in: .circle)
                    }
                    .buttonStyle(.plain)
                }
            }
            .haloCard(padding: 12)
            if resetDay > 28 { Text("In shorter months it resets on the last day.").font(.footnote).foregroundStyle(Theme.faint) }
        }
    }

    private func amountStep(title: String, hint: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(step + 1) OF 3").haloLabel()
            Text(title).font(Theme.serif(34)).foregroundStyle(Theme.ink)
            Text(hint).foregroundStyle(Theme.soft)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("₹").font(Theme.serif(36)).foregroundStyle(Theme.soft)
                TextField("0", text: text).keyboardType(.decimalPad).font(Theme.serif(64)).foregroundStyle(Theme.ink).focused($focus)
            }
            .haloCard()
        }
    }
}
