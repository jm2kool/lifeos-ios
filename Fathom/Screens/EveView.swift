import SwiftUI

extension Store {
    /// The night before a test, or the morning of it.
    var eve: Eve? {
        #if DEBUG
        if Demo.on, ProcessInfo.processInfo.environment["FATHOM_EVE"] != nil { return Eve.find(exams, now: Demo.evening, calendar: .current) }
        #endif
        return Eve.find(exams, now: now, calendar: .current)
    }

    func pack(for e: Eve) -> [String] { e.pack(settings.pack) { self.subject($0)?.name } }
}

/// All there is on the first screen the evening before a test: what was hard, what to pack, and when to stop.
struct EveCard: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    var eve: Eve
    var everything: () -> Void
    @State private var tall: CGFloat = 300
    @State private var editing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                heading
                switch eve.phase {
                case .evening:
                    if !chapters.isEmpty { hard }
                    bag
                    sleep
                case .late:
                    if !left.isEmpty { bag }
                case .morning:
                    if !left.isEmpty { bag }
                }
                foot
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { tall = $0 }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: tall)
        .background(Color.black.opacity(0.42), in: shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 0.7))
        .clipShape(shape)
        .sheet(isPresented: $editing) { PackSheet(items: pack, before: pack) }
        .accessibilityIdentifier("eve")
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 26) }
    private var chapters: [Chapter] { eve.chapters(store.book.chapters) }
    private var pack: [String] { store.pack(for: eve) }
    /// Not in the bag yet.
    private var left: [String] { let done = eve.packed; return pack.filter { !done.contains($0) } }

    // MARK: The top

    private var heading: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch eve.phase {
            case .evening:
                Text("Tomorrow").label()
                tests
            case .late:
                Text("It's past \(Words.time(eve.bed))").label()
                Text("That's enough. Go to sleep.").font(.story(28, .medium)).foregroundStyle(Color.foam).fixedSize(horizontal: false, vertical: true)
                Text("Sleep files away what you learned today. It does that better than another page would.").font(.subheadline).foregroundStyle(Color.foam.opacity(0.78)).fixedSize(horizontal: false, vertical: true)
                Text(line).font(.subheadline).foregroundStyle(Color.haze).padding(.top, 2)
            case .morning:
                Text(line).label()
                Text("You know this.").font(.story(31, .medium)).foregroundStyle(Color.foam)
                Text(left.isEmpty ? "The bag's packed. All that's left is to go." : "Bag, breath, go.").font(.subheadline).foregroundStyle(Color.foam.opacity(0.78))
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var tests: some View {
        ForEach(eve.tests) { t in
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Circle().fill(store.color(t.subjectId)).frame(width: 7, height: 7)
                Text(t.title).font(.story(eve.tests.count > 1 ? 22 : 28, .medium)).foregroundStyle(Color.foam).lineLimit(2).minimumScaleFactor(0.8)
                Spacer(minLength: 8)
                Text(Words.time(t.heldAt)).font(.dial(17)).foregroundStyle(Color.haze).fixedSize()
            }
        }
    }

    /// "Physics midterm, 9:00"
    private var line: String { eve.tests.map { "\($0.title), \(Words.time($0.heldAt))" }.joined(separator: " · ") }

    // MARK: What was hard

    private var hard: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(!chapters.isEmpty && chapters.allSatisfy { $0.felt == .hard } ? "The hard ones" : "Worth a look").label().padding(.bottom, 4)
            ForEach(chapters) { c in chapter(c) }
        }
    }

    private func chapter(_ c: Chapter) -> some View {
        let on = store.again == c.id, over = c.daysSince(at: store.now, .current) < 1
        return Button {
            Feel.tick()
            if on { withAnimation(.snappy) { store.again = nil } } else { ship.goOver(c) }
        } label: {
            HStack(spacing: 11) {
                RoundedRectangle(cornerRadius: 2).fill(Color(c.felt)).frame(width: 4, height: 24)
                Text(c.name).font(.system(size: 16, weight: on ? .semibold : .regular)).foregroundStyle(on ? Color.lamp : .foam).lineLimit(2).multilineTextAlignment(.leading)
                Spacer(minLength: 6)
                Text(on ? "Press Dive" : over ? "Seen today" : "\(c.minutes) min").font(.subheadline).foregroundStyle(on ? Color.lamp : .haze).fixedSize()
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(on ? "Takes it back" : "Lines it up for the Dive button")
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityIdentifier("eve-chapter-\(c.name)")
    }

    // MARK: The bag

    private var bag: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(eve.phase == .evening ? "In the bag" : "Still to pack").label()
                Spacer()
                if eve.phase == .evening {
                    Button { Feel.tick(); editing = true } label: {
                        Text("Change").font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp).frame(minWidth: 44, minHeight: 44, alignment: .trailing).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityLabel("Change what to pack").accessibilityIdentifier("eve-pack-edit")
                }
            }
            ForEach(eve.phase == .evening ? pack : left, id: \.self) { item in tick(item) }
        }
    }

    private func tick(_ item: String) -> some View {
        let on = eve.packed.contains(item)
        return Button {
            Feel.tap()
            withAnimation(.snappy) { eve.packing(item).forEach { store.put($0) } }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 20)).foregroundStyle(on ? Color.lamp : .deep).contentTransition(.symbolEffect(.replace))
                Text(item).font(.system(size: 16)).foregroundStyle(on ? Color.haze : .foam).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("pack-\(item)")
    }

    // MARK: The bottom

    private var sleep: some View {
        HStack(spacing: 11) {
            Image(systemName: "moon.fill").font(.system(size: 15)).foregroundStyle(Color.lamp)
            Text("Lights out at \(Words.time(eve.bed))").font(.story(19)).foregroundStyle(Color.foam)
        }
        .accessibilityElement(children: .combine).accessibilityIdentifier("eve-bed")
    }

    private var foot: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                Feel.tick()
                ship.calming = Ship.Calm(creature: .species(Species.all[0]), name: Species.all[0].name)
            } label: {
                Label("Breathe for a minute", systemImage: "wind").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.foam)
                    .frame(maxWidth: .infinity, minHeight: 48).contentShape(Capsule())
            }
            .buttonStyle(.plain).background(Color.white.opacity(0.1), in: Capsule())
            .accessibilityIdentifier("eve-breathe")
            Button { Feel.tick(); everything() } label: {
                Text("Show everything").font(.subheadline.weight(.medium)).foregroundStyle(Color.haze).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityIdentifier("eve-everything")
        }
    }
}

/// The way back, once you've asked to see everything.
struct EveBack: View {
    var eve: Eve
    var back: () -> Void

    var body: some View {
        Button { Feel.tick(); back() } label: {
            Label(eve.phase == .morning ? "Just today's test" : "Just tomorrow's test", systemImage: "moon").font(.subheadline.weight(.medium)).foregroundStyle(Color.foam)
                .padding(.horizontal, 16).frame(minHeight: 44).contentShape(Capsule())
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
        .accessibilityIdentifier("eve-back")
    }
}

/// What to pack, for this test and every one after it.
private struct PackSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var items: [String]
    /// Left as it was, the usual list keeps up with the test: no calculator for History.
    var before: [String]
    @State private var new = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text("What goes in the bag").font(.story(28, .medium)).foregroundStyle(Color.foam)
                Text("It's remembered for the next test too.").font(.subheadline).foregroundStyle(Color.haze).padding(.bottom, 12)
                ForEach(items, id: \.self) { item in
                    HStack {
                        Text(item).foregroundStyle(Color.foam)
                        Spacer(minLength: 8)
                        Button { Feel.tick(); withAnimation(.snappy) { items.removeAll { $0 == item } } } label: {
                            Image(systemName: "minus.circle").font(.system(size: 19)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).accessibilityLabel("Take out \(item)")
                    }
                    .frame(minHeight: 44)
                }
                HStack {
                    TextField("Something else", text: $new).foregroundStyle(Color.foam).submitLabel(.done).onSubmit { add() }.accessibilityIdentifier("pack-new")
                    Button { add() } label: {
                        Image(systemName: "plus.circle.fill").font(.system(size: 21)).foregroundStyle(Color.lamp).frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).disabled(typed.isEmpty).accessibilityLabel("Add it")
                }
                .padding(.leading, 16).padding(.vertical, 3).key(in: RoundedRectangle(cornerRadius: 18)).padding(.top, 8)
            }
            .padding(.horizontal, 22).padding(.top, 34).padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            SheetButton(title: "Done") {
                add()
                if items != before { store.update { $0.pack = items } }
                Feel.tug()
                dismiss()
            }
        }
        .presentationDetents([.large]).presentationDragIndicator(.visible)
    }

    private var typed: String { new.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func add() {
        let item = typed
        new = ""
        guard !item.isEmpty, !items.contains(item) else { return }
        withAnimation(.snappy) { items.append(item) }
    }
}
