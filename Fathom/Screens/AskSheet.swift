import SwiftUI

/// Ask Claude to change something. It looks in every so often, does it, and writes back here.
struct AskSheet: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var clash: Clash?
    @State private var wish = Ask.Wish.decide
    @State private var note = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(clash?.headline ?? "Ask Claude").font(.story(28, .medium)).foregroundStyle(Color.foam)
                    if let clash { times(clash) } else {
                        Text("Move lunch, shift tomorrow's study, add a test. Say it however you like.").font(.subheadline).foregroundStyle(Color.haze)
                    }
                }
                if let clash { wishes(clash) }
                TextField(clash == nil ? "What should change?" : "Anything else? You don't have to", text: $note, axis: .vertical)
                    .lineLimit(clash == nil ? 3...8 : 1...5).foregroundStyle(Color.foam)
                    .padding(16).key(in: RoundedRectangle(cornerRadius: 18))
                    .accessibilityIdentifier("note")
                if !ship.account.signedIn {
                    Label("Sign in from Settings first, or this can't reach Claude.", systemImage: "exclamationmark.circle").font(.footnote).foregroundStyle(Color.coral)
                }
                if clash == nil { history }
            }
            .padding(.horizontal, 22).padding(.top, 34).padding(.bottom, 24)
        }
        // What's below fades out above the button, so it never shows through it.
        .mask { VStack(spacing: 0) { Color.black; LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 24) } }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 2) {
                SheetButton(title: "Send to Claude") {
                    store.ask(wish, about: clash, note: note)
                    store.toast = .init(text: "Sent. Claude picks it up next time it looks in.")
                    Feel.ping()
                    dismiss()
                }
                .disabled(clash == nil && note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if let clash {
                    Button {
                        store.settle(clash.id)
                        ship.planAlerts()
                        Feel.tick()
                        dismiss()
                    } label: {
                        Text("It's fine as it is").font(.subheadline.weight(.medium)).foregroundStyle(Color.haze).padding(.horizontal, 20).frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("fine")
                }
            }
        }
        .presentationDetents([.fraction(0.6), .large]).presentationDragIndicator(.visible)
        .scrollDismissesKeyboard(.interactively)
        .onAppear { for a in store.news { store.settle(a.id.uuidString) } }
    }

    private func times(_ c: Clash) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(Words.day(c.begins)).label()
            row(c.meal.name, c.meal.span, "fork.knife", .coral)
            ForEach(c.items) { row($0.title, $0.span, "book.closed", .haze) }
        }
    }

    private func row(_ title: String, _ s: Span, _ symbol: String, _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 9) {
            Image(systemName: symbol).font(.footnote).foregroundStyle(color).frame(width: 18)
            Text(title).foregroundStyle(Color.foam).lineLimit(2)
            Spacer(minLength: 8)
            Text(Words.span(s)).monospacedDigit().foregroundStyle(Color.haze).fixedSize()
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }

    private func wishes(_ c: Clash) -> some View {
        HStack(spacing: 8) {
            ForEach([Ask.Wish.decide, .moveMeal, .moveStudy], id: \.self) { w in
                let name = w == .decide ? "You decide" : w == .moveMeal ? "Move \(c.meal.name.lowercased())" : "Move study"
                Button { withAnimation(.snappy(duration: 0.2)) { wish = w }; Feel.tick() } label: {
                    Text(name).font(.subheadline.weight(.medium)).foregroundStyle(wish == w ? Color(hex: "#241503") : .foam).lineLimit(1).minimumScaleFactor(0.75)
                        .padding(.horizontal, 5).frame(maxWidth: .infinity, minHeight: 44).key(wish != w)
                }
                .buttonStyle(.plain).lampGlass(wish == w)
                .accessibilityAddTraits(wish == w ? .isSelected : [])
            }
        }
    }

    @ViewBuilder private var history: some View {
        let past = store.waiting + store.answered.prefix(8)
        if !past.isEmpty {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(past) { a in
                    VStack(alignment: .leading, spacing: 5) {
                        if a.status == .open {
                            HStack {
                                Label("Waiting for Claude", systemImage: "hourglass").font(.footnote).foregroundStyle(Color.lamp)
                                Spacer()
                                Button { withAnimation(.snappy) { store.delete(a) } } label: {
                                    Text("Take it back").font(.footnote.weight(.medium)).foregroundStyle(Color.foam).padding(.horizontal, 12).frame(height: 32).key()
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Text(a.message).font(.subheadline).foregroundStyle(Color.haze)
                        if a.status != .open {
                            Label(a.reply?.nonEmpty ?? (a.status == .done ? "Done." : "Couldn't do that one."), systemImage: a.status == .done ? "checkmark" : "xmark").font(.subheadline.weight(.medium)).foregroundStyle(Color.foam)
                        }
                    }
                }
            }
            .padding(.top, 4)
        }
    }
}

/// One line when a meal is being run into, when Claude has written back, or when a finished chapter is due again.
struct Notices: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    /// Only this day's. Without one, whatever's coming up by tomorrow night.
    var day: Date?

    var body: some View {
        Group {
            if let a = store.news.first {
                line("checkmark.bubble", .lamp, a.reply?.nonEmpty ?? (a.status == .done ? "Claude's done it." : "Claude couldn't do that one."), "OK") { store.settle(a.id.uuidString) }
            } else if let c = open.first {
                line("fork.knife", .coral, open.count > 1 ? "\(c.headline), and \(open.count - 1) more" : c.headline, "Sort it") { ship.asking = .init(clash: c) }
            } else if day == nil, store.again == nil, !eating, let c = store.due.first {
                line("arrow.counterclockwise", store.color(c.subjectId), "\(Voice.beenAWhile(c, at: store.now)). Go over it again?", "Let's", id: "again") { ship.goOver(c) }
            }
        }
        .animation(.snappy, value: store.news.count + open.count)
        .animation(.snappy, value: store.due.first?.id)
    }

    private var eating: Bool { if case .meal = store.focus { true } else { false } }

    private var open: [Clash] {
        if let day { return store.openClashes(on: day) }
        return store.openClashes(on: store.now) + store.openClashes(on: store.now.addingTimeInterval(86_400))
    }

    private func line(_ symbol: String, _ color: Color, _ text: String, _ button: String, id: String = "notice", _ act: @escaping () -> Void) -> some View {
        Button { Feel.tick(); act() } label: {
            HStack(spacing: 11) {
                Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(color)
                Text(text).font(.subheadline).foregroundStyle(Color.foam).lineLimit(3).multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                Text(button).font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp)
            }
            .padding(.horizontal, 16).padding(.vertical, 11).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 20))
        .transition(.scale(scale: 0.95).combined(with: .opacity))
        .accessibilityIdentifier(id)
    }
}
