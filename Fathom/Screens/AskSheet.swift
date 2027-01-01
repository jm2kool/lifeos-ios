import SwiftUI

/// Ask Claude to change something. It looks in every so often, or straight away if the Shortcut is set up, and writes back here.
struct AskSheet: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var clash: Clash?
    /// Chapters to make a plan for.
    var revise: [Chapter] = []
    @State private var wish = Ask.Wish.decide
    @State private var note = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(clash?.headline ?? (revise.isEmpty ? "Ask Claude" : "Plan my revision")).font(.story(28, .medium)).foregroundStyle(Color.foam)
                    if let clash { times(clash) } else {
                        Text(revise.isEmpty ? "Move lunch, shift tomorrow's study, add a test. Say it however you like." : "Claude gets how hard each one was, when it's time again and how long it needs, then finds the times.").font(.subheadline).foregroundStyle(Color.haze)
                    }
                }
                if let clash { wishes(clash) }
                TextField(free ? "What should change?" : revise.isEmpty ? "Anything else? You don't have to" : "When suits you? Or leave it to Claude", text: $note, axis: .vertical)
                    .lineLimit(free ? 3...8 : 1...5).foregroundStyle(Color.foam)
                    .padding(16).key(in: RoundedRectangle(cornerRadius: 18))
                    .accessibilityIdentifier("note")
                if !ship.account.signedIn {
                    Label("Sign in from Settings first, or this can't reach Claude.", systemImage: "exclamationmark.circle").font(.footnote).foregroundStyle(Color.coral)
                }
                if !revise.isEmpty { chapters }
                if free { history }
            }
            .padding(.horizontal, 22).padding(.top, 34).padding(.bottom, 24)
        }
        // What's below fades out above the button, so it never shows through it.
        .mask { VStack(spacing: 0) { Color.black; LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 24) } }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 2) {
                SheetButton(title: "Send to Claude") {
                    if let id = revise.isEmpty ? store.ask(wish, about: clash, note: note) : store.askForPlan(revise, note: note) { ship.wake(for: id) }
                    Feel.ping()
                    dismiss()
                }
                .disabled(free && note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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

    /// Nothing to go on but what you write.
    private var free: Bool { clash == nil && revise.isEmpty }

    private var chapters: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(revise) { c in
                let left = store.left(c) ?? 0
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Circle().fill(store.color(c.subjectId)).frame(width: 7, height: 7)
                    Text(c.name).foregroundStyle(Color.foam).lineLimit(2)
                    Spacer(minLength: 8)
                    Text("\(Voice.name(c.felt ?? .medium)) · \(left > 0 ? Words.again(left) : "due now")").foregroundStyle(left > 0 ? Color.haze : .lamp).fixedSize()
                }
                .font(.subheadline)
                .accessibilityElement(children: .combine)
            }
        }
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
        let past = store.waiting + store.answered.filter { !$0.isTelling || $0.status == .declined }.prefix(8)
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
                        Text(a.message).font(.subheadline).foregroundStyle(Color.haze).lineLimit(a.wish == .planRevision ? 5 : nil)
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

/// One line when a meal is being run into, when Claude has written back, when a chapter is due again, or when a wreck is waiting.
struct Notices: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    /// Only this day's. Without one, whatever's coming up by tomorrow night.
    var day: Date?
    /// The last year whose story you've seen or waved away.
    @AppStorage("yearTold") private var yearTold = 0
    /// The day you waved away going over things again. They're under Plan, Today until the next one.
    @AppStorage("againHidden") private var againHidden = ""

    var body: some View {
        Group {
            if let a = store.news.first {
                line("checkmark.bubble", .lamp, a.reply?.nonEmpty ?? (a.status == .done ? "Claude's done it." : "Claude couldn't do that one."), "OK") { store.settle(a.id.uuidString) }
            } else if let c = open.first {
                line("fork.knife", .coral, open.count > 1 ? "\(c.headline), and \(open.count - 1) more" : c.headline, "Sort it") { ship.asking = .init(clash: c) }
            } else if day == nil, !eating, let e = store.toDebrief.first {
                line("flag.checkered", store.color(e.subjectId), "\(e.title) is over. How did it go?", "Say", id: "debrief") { ship.debriefing = e }
            } else if day == nil, store.again == nil, !eating, againHidden != store.schedule.key(store.now), let c = store.due.first {
                line("arrow.counterclockwise", store.color(c.subjectId), "\(Voice.beenAWhile(c, at: store.now)). Go over it again?", "Let's", id: "again", close: { withAnimation(.snappy) { againHidden = store.schedule.key(store.now) } }) { ship.goOver(c) }
            } else if day == nil, !eating, let y = Year.news(store.sea.log, now: store.now, calendar: .current), y != yearTold {
                YearNotice { withAnimation(.snappy) { yearTold = y } }
            } else if day == nil, store.again == nil, !eating, let e = store.wreckToMention {
                line("flashlight.on.fill", .lamp, "Lamps are on in the wreck of \(e.title).", "Look", id: "wreck") { ship.explore(e) }
            }
        }
        .animation(.snappy, value: store.news.count + open.count)
        .animation(.snappy, value: store.due.first?.id)
        .animation(.snappy, value: store.toDebrief.first?.id)
        .animation(.snappy, value: store.wreckToMention?.id)
    }

    private var eating: Bool { if case .meal = store.focus { true } else { false } }

    private var open: [Clash] {
        if let day { return store.openClashes(on: day) }
        return store.openClashes(on: store.now) + store.openClashes(on: store.now.addingTimeInterval(86_400))
    }

    private func line(_ symbol: String, _ color: Color, _ text: String, _ button: String, id: String = "notice", close: (() -> Void)? = nil, _ act: @escaping () -> Void) -> some View {
        NoticeLine(symbol: symbol, color: color, text: text, button: button, id: id, close: close, act: act)
    }
}

struct NoticeLine: View {
    var symbol: String
    var color: Color
    var text: String
    var button: String
    var id: String
    /// Puts it away. Without one there's no X.
    var close: (() -> Void)?
    var act: () -> Void

    var body: some View {
        Button { Feel.tick(); act() } label: {
            HStack(spacing: 11) {
                Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(color)
                Text(text).font(.subheadline).foregroundStyle(Color.foam).lineLimit(close == nil ? 3 : 4).multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if close != nil { Color.clear.frame(width: 22, height: 1) }
                Text(button).font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp)
            }
            .padding(.horizontal, 16).padding(.vertical, 11).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityIdentifier(id)
        .overlay(alignment: .trailing) {
            if let close {
                HStack(spacing: 0) {
                    Button { Feel.tick(); close() } label: {
                        Image(systemName: "xmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityLabel("Not now").accessibilityIdentifier("\(id)-close")
                    // As wide as the word underneath, so the X stands just before it.
                    Text(button).font(.subheadline.weight(.semibold)).hidden()
                }
                .padding(.trailing, 16)
            }
        }
        .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 20))
        .transition(.scale(scale: 0.95).combined(with: .opacity))
    }
}
