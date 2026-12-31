import AuthenticationServices
import SwiftUI

struct SettingsScreen: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    @Environment(\.dismiss) private var dismiss
    @State private var alerts = Alerts.wanted
    @State private var every = Alerts.every
    @AppStorage(Hum.key) private var hums = false
    /// Whether the trial notification got through, once it's been tried.
    @State private var heard: Bool?

    var body: some View {
        @Bindable var captain = captain
        NavigationStack {
            Form {
                AccountSection()
                Section {
                    NavigationLink { WidgetSetup() } label: { Label("Set up the widget", systemImage: "square.grid.2x2") }.disabled(!ship.account.signedIn)
                } footer: { Text(ship.account.signedIn ? "The sea on your Home Screen, through Scriptable. Every size, up to a whole page." : "Sign in first, so the widget has something to show.") }
                Section {
                    NavigationLink { WakeSetup() } label: { Label("Wake Claude when I send", systemImage: "bell.and.waves.left.and.right") }
                } footer: { Text("Claude looks in about once an hour. With a Shortcut, it hears about a request straight away.") }
                Section {
                    ForEach(Rules.breaks, id: \.from) { b in
                        LabeledContent(b.from == 0 ? "Any dive" : "\(Words.minutes(b.from)) or more", value: "\(b.rest) min")
                    }
                } header: { Text("Breaks you earn") } footer: { Text("It's the time you really spent down that counts, whatever you'd planned. A break you save waits in your air tank, on the first screen. Come back from one within 2 minutes and you get a minute of air and \(Air.backMetres) m. Stay up and it leaks, a minute for a minute, down to \(-Air.floor) min owed. It never leaks over meals, your calendar, bedtime, or time you'd planned to have off.") }
                Section {
                    NavigationLink { RewardsScreen().navigationTitle("Rewards") } label: { Label("Rewards", systemImage: "gift") }
                } footer: { Text("Bigger than a break: every \(Rewards.hours(.nice)) hours of focus brings one up.") }
                Section {
                    Stepper("New blocks are \(store.settings.focusMinutes) min", value: bind(\.focusMinutes), in: 10...180, step: 5)
                }
                Section {
                    Toggle("I study on this phone", isOn: $captain.studiesOnPhone)
                } footer: { Text("Normally the clock stops when you switch to another app. Locking the phone never counts as wandering off.") }
                Section {
                    ForEach(Array(store.settings.meals.enumerated()), id: \.offset) { i, m in
                        HStack {
                            Text(m.name)
                            Spacer()
                            clock("\(m.name) starts", m.start) { t in store.update { $0.meals[i].start = t } }
                            Text("to").foregroundStyle(.secondary)
                            clock("\(m.name) ends", m.end) { t in store.update { $0.meals[i].end = t } }
                        }
                    }
                    // Days Claude has changed.
                    ForEach(otherDays, id: \.self) { key in
                        LabeledContent(Words.day(store.schedule.date(key) ?? store.now)) {
                            Text((store.settings.mealDays?[key] ?? []).map { "\($0.name) \(Words.time(store.schedule.time($0.start, on: store.now)))" }.joined(separator: "\n")).font(.footnote).multilineTextAlignment(.trailing)
                        }
                        .swipeActions { Button("Usual times") { store.update { $0.mealDays?[key] = nil } } }
                    }
                } header: { Text("Meals stay free") } footer: { Text("Nothing gets planned over these, and a dive comes up in time for them.") }
                Section {
                    Toggle("Tell me when it's time", isOn: $alerts).onChange(of: alerts) { _, on in
                        Alerts.wanted = on
                        if on { Task { await Alerts.ask() } }
                        ship.planAlerts()
                    }
                    if alerts {
                        Picker("Say how long I've been down", selection: $every) {
                            ForEach(Alerts.steps, id: \.self) { Text($0 == 0 ? "Never" : $0 == 60 ? "Every hour" : "Every \($0) min") }
                        }
                        .onChange(of: every) { _, m in Alerts.every = m }
                        Button("Send me one now") { Task { heard = await Alerts.trial() } }.accessibilityIdentifier("trial")
                    }
                } footer: {
                    switch heard {
                    case nil: Text("When a block starts, when a dive or a break is over, and how long you've been down.")
                    case true?: Text("It's coming in five seconds. Lock the phone to see it there. If nothing comes, hold Fathom in LiveContainer, open its settings and turn on Fix Local Notifications.")
                    case false?: Text("The phone said no. In LiveContainer, hold Fathom, open its settings and turn on Fix Local Notifications. Then allow notifications for LiveContainer in the phone's own Settings.").foregroundStyle(.orange)
                    }
                }
                Section {
                    Toggle("Ocean sound", isOn: $hums).onChange(of: hums) { ship.updateSea() }.accessibilityIdentifier("ocean-sound")
                } footer: { Text("A soft hum that gets darker and quieter as you sink. It plays under your music, follows the silent switch, and stops when you leave the app or lock the phone.") }
                Section {
                    LabeledContent("Version", value: "\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""))")
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") { dismiss() } } }
        }
        .presentationDragIndicator(.visible)
    }

    private var otherDays: [String] { (store.settings.mealDays ?? [:]).keys.filter { $0 >= store.schedule.key(store.now) }.sorted() }

    private func bind(_ path: WritableKeyPath<Settings, Int>) -> Binding<Int> {
        Binding(get: { store.settings[keyPath: path] }, set: { v in store.update { $0[keyPath: path] = v } })
    }

    private func clock(_ name: String, _ text: String, _ set: @escaping (String) -> Void) -> some View {
        DatePicker(name, selection: Binding(get: { store.schedule.time(text, on: store.now) }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            set(String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0))
        }), displayedComponents: .hourAndMinute).labelsHidden()
    }
}

private struct AccountSection: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(\.webAuthenticationSession) private var web
    @State private var busy = false
    @State private var asks = false

    var body: some View {
        let account = ship.account
        Section {
            if account.signedIn {
                LabeledContent(account.email ?? "Signed in") {
                    switch ship.courier.state {
                    case .busy: ProgressView()
                    case .offline: Text("Offline")
                    case .problem: Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                    case .idle: Text(ship.courier.lastSync.map { "Synced \(Words.time($0))" } ?? "")
                    }
                }
                if case .problem(let p) = ship.courier.state { Text(p).font(.footnote).foregroundStyle(.secondary) }
                Button("Sign out", role: .destructive) { asks = true }
                    .confirmationDialog("Sign out?", isPresented: $asks) {
                        Button("Sign out", role: .destructive) {
                            Task {
                                await ship.courier.sync()
                                ship.courier.close()
                                account.signOut()
                                store.wipe()
                            }
                        }
                    } message: { Text(store.book.pending.isEmpty ? "Everything is saved to your account." : "\(store.book.pending.count) changes haven't been sent yet and would be lost if you're offline.") }
            } else {
                Button { Task { await signIn() } } label: {
                    HStack { Label("Sign in with Google", systemImage: "person.crop.circle"); Spacer(); if busy { ProgressView() } }
                }
                .disabled(busy)
                if let p = account.problem { Text(p).font(.footnote).foregroundStyle(.orange) }
            }
        } footer: { if !account.signedIn { Text("The same account as Lumen. It brings your subjects and chapters, and lets Claude plan with you. Everything works without it too.") } }
    }

    private func signIn() async {
        busy = true
        defer { busy = false }
        let attempt = ship.account.begin()
        do {
            let url = try await web.authenticate(using: attempt.url, callback: .customScheme(Account.callback), preferredBrowserSession: nil, additionalHeaderFields: [:])
            await ship.account.finish(attempt, with: url)
            if ship.account.signedIn { ship.courier.open(); Feel.arrive() }
        } catch ASWebAuthenticationSessionError.canceledLogin {
        } catch { ship.account.failed("The sign-in page couldn't open.") }
    }
}

/// Two taps here, two in Scriptable.
struct WidgetSetup: View {
    @Environment(Ship.self) private var ship
    @Environment(\.openURL) private var openURL
    @State private var step = 0
    @State private var busy = false
    @State private var problem: String?

    var body: some View {
        Form {
            Section {
                row(1, "Copy the widget", "Then in Scriptable, tap + and paste it in. Name it Fathom.", done: step > 0) {
                    guard let u = Bundle.main.url(forResource: "fathom-widget", withExtension: "js"), let s = try? String(contentsOf: u, encoding: .utf8) else { problem = "The widget's missing from this build."; return }
                    UIPasteboard.general.string = s
                    step = max(step, 1)
                    if let u = URL(string: "scriptable:///add") { openURL(u) }
                }
                row(2, "Copy its key", "Then tap ▶ in Scriptable. It finds the key by itself.", done: step > 1) {
                    busy = true
                    Task {
                        defer { busy = false }
                        guard let key = await ship.courier.widgetKey() else { problem = "Couldn't make a key. Check your connection."; return }
                        UIPasteboard.general.setItems([["public.utf8-plain-text": key]], options: [.expirationDate: Date().addingTimeInterval(600), .localOnly: true])
                        problem = nil
                        step = 2
                        Feel.tug()
                        if let u = URL(string: "scriptable:///") { openURL(u) }
                    }
                }
                if let problem { Text(problem).font(.footnote).foregroundStyle(.orange) }
            } footer: { Text("The key can only read what the widget shows. It can't change anything, and copying a new one switches the old one off.") }
            Section("3. Add it to your Home Screen") {
                Text("Hold the Home Screen, add a Scriptable widget in any size, hold it, tap Edit Widget and choose Fathom.")
            }
            Section("Make its Dive button open Fathom") {
                Text("In LiveContainer, hold Fathom, tap Add to Home Screen, then Copy Launch URL. Paste that into the widget's Parameter. If you sideloaded Fathom by itself, you can skip this and type fathom instead.")
            }
        }
        .scrollContentBackground(.hidden)
        .navigationTitle("Widget").navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ n: Int, _ title: String, _ detail: String, done: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            HStack(spacing: 14) {
                Image(systemName: done ? "checkmark.circle.fill" : "\(n).circle").font(.title2).foregroundStyle(Color.lamp)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(Color.foam)
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                if n == 2, busy { ProgressView() }
            }
        }
        .disabled(busy)
    }
}
