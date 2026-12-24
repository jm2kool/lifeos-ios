import SwiftUI

// Lines to yourself: thoughts parked mid-dive, and messages in bottles.

extension Ship {
    /// Opens the line for a thought. The clock doesn't mind.
    func write() {
        guard captain.dive?.isUnderway == true, !writing else { return }
        Feel.tick()
        draft = ""
        withAnimation(.smooth(duration: 0.35)) { writing = true }
    }

    /// Sends it off to wait for the landing. With nothing typed it just closes.
    @discardableResult
    func park() -> Note? {
        guard writing else { return nil }
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        draft = ""
        withAnimation(.smooth(duration: 0.35)) { writing = false }
        guard !text.isEmpty, let d = captain.dive else { return nil }
        let n = Note(kind: .thought, text: text, subjectId: d.subjectId, sessionId: d.id)
        store.put(n)
        UserDefaults.standard.set(true, forKey: "parkHint")
        Feel.tug()
        return n
    }
}

extension Store {
    /// The bottle left after a dive, if it's still waiting to be found.
    func bottle(after dive: UUID) -> Note? { book.notes.first { $0.deletedAt == nil && $0.kind == .bottle && $0.seenAt == nil && $0.sessionId == dive } }

    /// It's been read. Older ones for the same subject have had their day too, so only the newest ever comes up.
    func opened(_ n: Note) {
        for b in book.notes where b.deletedAt == nil && b.kind == .bottle && b.seenAt == nil && b.subjectId == n.subjectId && b.at <= n.at { seen(b) }
    }

    func unseen(_ n: Note) {
        guard var n = book.notes.first(where: { $0.id == n.id }) else { return }
        n.seenAt = nil
        put(n)
    }
}

// MARK: Mid-dive

/// One line, just above the keyboard. Return sends it, empty closes it.
struct ParkField: View {
    @Environment(Ship.self) private var ship
    @FocusState private var typing: Bool
    var send: () -> Void

    var body: some View {
        @Bindable var ship = ship
        let empty = ship.draft.trimmingCharacters(in: .whitespaces).isEmpty
        HStack(spacing: 4) {
            TextField("Park a thought", text: $ship.draft).font(.story(18)).foregroundStyle(Color.foam)
                .submitLabel(.send).focused($typing).onSubmit { send() }
                .padding(.leading, 20).frame(minHeight: 54).accessibilityIdentifier("thought")
            Button(action: send) {
                Image(systemName: empty ? "xmark" : "arrow.up").font(.system(size: 16, weight: .semibold)).foregroundStyle(empty ? Color.haze : .lamp)
                    .frame(width: 50, height: 54).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel(empty ? "Never mind" : "Park it").accessibilityIdentifier("park-send")
        }
        .glassEffect(.regular, in: Capsule())
        .padding(.horizontal, 16).padding(.bottom, 10)
        .task {
            try? await Task.sleep(for: .milliseconds(80))
            typing = true
        }
    }
}

/// The thought, floating off in a bubble until it's out of mind.
struct ThoughtBubble: View {
    var text: String
    /// How far it has to go.
    var rise: CGFloat
    var gone: () -> Void
    @State private var up = false
    @State private var faint = false
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        Text(text).font(.story(17)).foregroundStyle(Color.foam).multilineTextAlignment(.center).lineLimit(2)
            .padding(.horizontal, 26).padding(.vertical, 18)
            // A short thought gets a small bubble.
            .frame(width: text.count > 26 ? 270 : nil)
            .background { BubbleSkin().padding(-BubbleSkin.room) }
            .scaleEffect(up && !calm ? 0.86 : 1)
            .offset(y: up && !calm ? -rise : 0)
            .opacity(faint ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore).accessibilityLabel("Parked: \(text)")
            .task {
                withAnimation(.easeInOut(duration: 4.2)) { up = true }
                withAnimation(.easeIn(duration: 1.6).delay(2.4)) { faint = true }
                try? await Task.sleep(for: .seconds(4.4))
                if !Task.isCancelled { gone() }
            }
    }
}

private struct BubbleSkin: View {
    /// Space around it for the light and the small ones underneath.
    static let room: CGFloat = 60
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: calm)) { tl in
            Canvas { c, s in
                let t = calm ? 1.7 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                let half = Pt(max(20, s.width / 2 - Self.room), max(16, s.height / 2 - Self.room))
                BottleArt.bubble(Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2)), half: half, t)
            }
        }
    }
}

/// The bottle, with the words on the paper inside.
struct BottleView: View {
    var text: String
    var width: CGFloat
    /// Out until this moment, then it goes in. Nil and not `sealed` is an open bottle.
    var corkedAt: Date?
    var sealed = true
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        let u = width / 6.4, paper = BottleArt.paper
        TimelineView(.animation(minimumInterval: 1 / 30, paused: calm)) { tl in
            let t: Double = calm ? 1.7 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
            let cork: Double = progress(tl.date)
            ZStack {
                Canvas { c, s in
                    BottleArt.draw(Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2), scale: Double(u)), cork: cork, t)
                }
                .frame(width: width * 1.16, height: u * 4.4)
                Text(text).font(.story(15, .medium)).foregroundStyle(Color(hex: "#4A2E14")).multilineTextAlignment(.center)
                    .lineLimit(3).minimumScaleFactor(0.6)
                    .frame(width: u * CGFloat(paper.half.x) * 2 - 22, height: u * CGFloat(paper.half.y) * 2 - 6)
                    .offset(x: u * CGFloat(paper.center.x), y: u * CGFloat(paper.center.y))
            }
            .rotationEffect(.radians(calm ? -0.04 : -0.04 + 0.035 * sin(t * 0.9)))
            .offset(y: calm ? 0 : CGFloat(4 * sin(t * 1.25)))
        }
        .frame(width: width, height: u * 2.4)
    }

    private func progress(_ now: Date) -> Double {
        if sealed { return 1 }
        guard let from = corkedAt else { return 0 }
        if calm { return 1 }
        let k = max(0, min(1, now.timeIntervalSince(from) / 0.4))
        return k * k * (3 - 2 * k)
    }
}

/// The last thing you told yourself about this subject, floating up at the start of the next dive on it.
struct FloatingBottle: View {
    var note: Note
    var width: CGFloat
    var from: CGFloat
    var read: () -> Void
    @State private var here = false
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        Button(action: read) { BottleView(text: note.text, width: width).contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .offset(y: here || calm ? 0 : from).opacity(here ? 1 : 0)
            .accessibilityLabel("A note from you: \(note.text)").accessibilityHint("Lets it go").accessibilityIdentifier("bottle")
            .task {
                withAnimation(.easeOut(duration: calm ? 0.6 : 2.4)) { here = true }
                // About twelve seconds of being looked at. A phone in a pocket hasn't read anything.
                var left = calm ? 25 : 29
                while left > 0 {
                    try? await Task.sleep(for: .milliseconds(500))
                    if Task.isCancelled { return }
                    if UIApplication.shared.applicationState == .active { left -= 1 }
                }
                read()
            }
    }
}

// MARK: Landed

/// What's waiting, and a way to leave something for next time. Small enough to be ignored.
struct NotePills: View {
    @Environment(Store.self) private var store
    /// The dive a bottle would be from.
    var after: Session?
    @Binding var open: NoteSheet?

    var body: some View {
        let n = store.thoughts.count
        let subject = store.subject(after?.subjectId).flatMap { $0.deletedAt == nil ? $0 : nil }
        if n > 0 || subject != nil {
            HStack(spacing: 10) {
                if n > 0 { pill(n == 1 ? "1 thought waiting" : "\(n) thoughts waiting", "thoughts") { open = .thoughts } }
                if let dive = after, subject != nil {
                    let left = store.bottle(after: dive.id) != nil
                    pill(left ? "In the bottle" : n > 0 ? "Leave a note" : "Leave yourself a note", "leave-note") { open = .bottle(dive) }
                }
            }
        }
    }

    private func pill(_ words: String, _ id: String, _ act: @escaping () -> Void) -> some View {
        Button { Feel.tick(); act() } label: {
            Text(words).font(.subheadline.weight(.medium)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, 16).frame(height: 44).contentShape(Capsule())
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).accessibilityIdentifier(id)
    }
}

enum NoteSheet: Identifiable {
    case thoughts, bottle(Session)
    var id: String { switch self { case .thoughts: "thoughts"; case .bottle: "bottle" } }
}

struct NoteSheetView: View {
    var sheet: NoteSheet

    var body: some View {
        switch sheet {
        case .thoughts: ThoughtsSheet()
        case .bottle(let s): BottleSheet(dive: s)
        }
    }
}

/// Everything you parked. Tick one off when it's dealt with, or leave it for the next landing.
private struct ThoughtsSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    /// As they were when this opened, so a ticked one doesn't vanish from under your finger.
    @State private var list: [Note] = []

    var body: some View {
        let waiting = Set(store.thoughts.map(\.id))
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Where you left them").label()
                Text(list.count == 1 ? "A parked thought" : "Parked thoughts").font(.story(30, .medium)).foregroundStyle(Color.foam).padding(.top, 8).padding(.bottom, 14)
                ForEach(list) { n in row(n, done: !waiting.contains(n.id)) }
                Text("Tick off what's dealt with. The rest will wait.").font(.footnote).foregroundStyle(Color.deep).padding(.top, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 22).padding(.top, 34).padding(.bottom, 30)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        .onAppear { if list.isEmpty { list = store.thoughts } }
    }

    private func row(_ n: Note, done: Bool) -> some View {
        Button { tick(n, done) } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle").foregroundStyle(done ? Color.lamp : .deep)
                Text(n.text).font(.story(19)).foregroundStyle(done ? Color.deep : .foam).strikethrough(done, color: .deep).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 10).frame(minHeight: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityAddTraits(done ? .isSelected : []).accessibilityIdentifier("tick-thought")
    }

    private func tick(_ n: Note, _ done: Bool) {
        Feel.tap()
        if done { return withAnimation(.snappy) { store.unseen(n) } }
        withAnimation(.snappy) { store.seen(n) }
        store.toast = .init(text: "\u{201C}\(n.text.prefix(60))\u{201D} is dealt with.") { [weak store] in store?.unseen(n) }
        guard store.thoughts.isEmpty else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(650))
            if store.thoughts.isEmpty { dismiss() }
        }
    }
}

/// One line for whoever dives on this next. It'll be you.
private struct BottleSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let dive: Session
    @State private var text = ""
    @State private var corked: Date?
    @FocusState private var typing: Bool

    private var line: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        let subject = store.subject(dive.subjectId)?.name ?? "this", before = store.bottle(after: dive.id)
        ScrollView {
            VStack(spacing: 14) {
                Text("For your next \(subject) dive").label().multilineTextAlignment(.center)
                BottleView(text: text, width: 270, corkedAt: corked, sealed: false).padding(.vertical, 8).accessibilityHidden(true)
                TextField("Start at question 7", text: $text).font(.story(20)).foregroundStyle(Color.foam)
                    .submitLabel(.done).focused($typing).onSubmit { cork() }
                    .padding(.horizontal, 18).frame(minHeight: 54).key(in: RoundedRectangle(cornerRadius: 18)).accessibilityIdentifier("bottle-line")
                Text("It floats up when you set off, stays a moment, then it's gone.").font(.footnote).foregroundStyle(Color.haze).multilineTextAlignment(.center)
            }
            .padding(.horizontal, 22).padding(.top, 30).padding(.bottom, 10)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { SheetButton(title: "Cork it") { cork() }.disabled(line.isEmpty && before == nil || corked != nil) }
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        // As much as fits on the paper.
        .onChange(of: text) { _, now in if now.count > 70 { text = String(now.prefix(70)) } }
        .onAppear { if let before { text = before.text } }
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            typing = true
        }
    }

    private func cork() {
        guard corked == nil else { return }
        let before = store.bottle(after: dive.id)
        guard !line.isEmpty else {
            if let before { store.delete(before) }
            return dismiss()
        }
        var n = before ?? Note(kind: .bottle, subjectId: dive.subjectId, sessionId: dive.id)
        n.text = line
        store.put(n)
        corked = Date()
        Feel.tug()
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            dismiss()
        }
    }
}
