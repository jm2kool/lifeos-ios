import SwiftUI

extension RewardSize {
    var name: String {
        switch self {
        case .nice: "Nice"
        case .great: "Great"
        case .intense: "Intense"
        case .superIntense: "Super intense"
        }
    }

    /// What fits in one this size.
    var hint: String {
        switch self {
        case .nice: "Half an hour off, or something small"
        case .great: "An hour off, or something to eat"
        case .intense: "A whole evening, or a proper treat"
        case .superIntense: "A full day off"
        }
    }

    var rhythm: String { "Every \(Rewards.hours(self)) hours" }
}

struct ChestView: View, Animatable {
    var size: RewardSize
    var open = 0.0
    var width: CGFloat
    var moves = false
    /// Two things inside, and something odd about the lock.
    var mystery = false
    @Environment(\.accessibilityReduceMotion) private var calm

    var animatableData: Double {
        get { open }
        set { open = newValue }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !moves || calm)) { tl in
            Canvas { c, s in
                let t = moves && !calm ? tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000) : 1.7
                let sway = moves && !calm ? sin(t * 1.9) * 0.035 * (1 - open) : 0
                let b = Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height * (0.42 + 0.16 * open)), scale: s.width * 0.3, angle: sway)
                ChestArt.draw(b, size, open: open, t)
                if mystery { ChestArt.mystery(b, open: open, t) }
            }
        }
        .frame(width: width, height: width)
        .accessibilityHidden(true)
    }
}

/// How long until the next one, or that some are waiting. Opens the rest.
struct NextReward: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    /// Just words under the depth, instead of a button of its own.
    var quiet = false

    var body: some View {
        let next = Rewards.next(after: store.focused), n = store.unspent.count
        let when = Words.minutes(next.minutes), some = "\(n) reward\(n == 1 ? "" : "s") to use"
        Button { Feel.tick(); ship.showsRewards = true } label: {
            if quiet {
                HStack(spacing: 4) {
                    ChestView(size: next.size, width: 24).padding(.leading, -4)
                    Text(n == 0 ? "\(when) to a reward" : some).font(.caption.weight(.medium)).foregroundStyle(n == 0 ? Color.haze : .lamp)
                }
                // Small to look at, easy to hit.
                .frame(height: 44, alignment: .top).padding(.trailing, 20).contentShape(Rectangle())
                .shadow(color: .black.opacity(0.5), radius: 8)
            } else {
                HStack(spacing: 6) {
                    ChestView(size: next.size, width: 34)
                    Text(n == 0 ? "Next reward in \(when)" : "\(some), next in \(when)")
                        .font(.subheadline.weight(.medium)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.8)
                }
                .padding(.leading, 8).padding(.trailing, 16).frame(height: 44).glassEffect(.regular.interactive(), in: Capsule()).contentShape(Capsule())
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(n == 0 ? "Rewards. Next one in \(when)" : "Rewards. \(some), next one in \(when)")
        .accessibilityIdentifier("rewards")
    }
}

/// What's next, what's yours to use, and the list they're drawn from.
struct RewardsScreen: View {
    @Environment(Store.self) private var store
    @State private var editing: Editing?

    private struct Editing: Identifiable {
        let id = UUID()
        var reward: Reward
        var isNew: Bool
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                ahead
                if !store.unspent.isEmpty { waiting }
                ForEach(RewardSize.allCases, id: \.self) { section($0) }
                Text("When they turn up is fixed, so it stays fair. Which one you get is luck, and what's on the list is up to you.").font(.footnote).foregroundStyle(Color.haze)
            }
            .padding(.horizontal, 22).padding(.top, 30).padding(.bottom, 40)
        }
        .overlay(alignment: .top) { ToastView() }
        .animation(.snappy, value: store.rewards)
        .animation(.snappy, value: store.unspent)
        .sheet(item: $editing) { RewardSheet(reward: $0.reward, isNew: $0.isNew) }
    }

    private var ahead: some View {
        let next = Rewards.next(after: store.focused)
        return HStack(spacing: 16) {
            ChestView(size: next.size, width: 112, moves: true)
            VStack(alignment: .leading, spacing: 8) {
                Text("Next, a \(next.size.name.lowercased()) one").label(.lamp)
                Text(Words.minutes(next.minutes)).font(.dial(30)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.7)
                Capsule().fill(.white.opacity(0.14)).frame(height: 5)
                    .overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(Color.lamp).frame(width: max(5, g.size.width * next.progress)) } }
                Text("of focus to go").font(.footnote).foregroundStyle(Color.haze)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var waiting: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Yours to use").label()
            ForEach(store.unspent) { p in
                if p.other == nil { ready(p) } else { undecided(p) }
            }
        }
    }

    private func ready(_ p: Prize) -> some View {
        HStack(spacing: 12) {
            ChestView(size: p.size, open: 1, width: 46)
            VStack(alignment: .leading, spacing: 2) {
                Text(p.title).font(.story(18)).foregroundStyle(Color.foam)
                Text("\(p.size.name), \(Words.day(p.wonAt).lowercased())").font(.caption).foregroundStyle(Color.haze)
            }
            Spacer(minLength: 8)
            Button { Feel.arrive(); store.use(p) } label: {
                Text("Use it").font(.subheadline.weight(.semibold)).foregroundStyle(Color(hex: "#241503")).padding(.horizontal, 16).frame(height: 44).contentShape(Capsule())
            }
            .buttonStyle(.plain).lampGlass().accessibilityLabel("Use \(p.title)")
        }
    }

    /// A mystery chest you walked away from. It doesn't mind.
    private func undecided(_ p: Prize) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                ChestView(size: p.size, open: 1, width: 46, mystery: true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("One of these two").font(.story(18)).foregroundStyle(Color.foam)
                    Text("\(p.size.name) mystery chest, \(Words.day(p.wonAt).lowercased())").font(.caption).foregroundStyle(Color.haze)
                }
            }
            .accessibilityElement(children: .combine)
            PrizeChoices(prize: p) { title in store.pick(p, title) }.padding(.leading, 58)
        }
    }

    private func section(_ size: RewardSize) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                ChestView(size: size, width: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(size.name).font(.story(22, .medium)).foregroundStyle(Color.foam)
                    Text("\(size.rhythm), next in \(Words.minutes(Rewards.next(after: store.focused, size).minutes))").font(.caption).foregroundStyle(Color.haze)
                }
                .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Button { Feel.tick(); editing = Editing(reward: Reward(size: size), isNew: true) } label: {
                    Image(systemName: "plus").font(.system(size: 17, weight: .medium)).foregroundStyle(Color.lamp).frame(width: 44, height: 44).contentShape(Circle())
                }
                .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                .accessibilityLabel("Add to \(size.name)").accessibilityIdentifier("add-\(size.rawValue)")
            }
            ForEach(store.rewards.filter { $0.size == size }) { r in
                Button { Feel.tick(); editing = Editing(reward: r, isNew: false) } label: {
                    HStack {
                        Text(r.title).foregroundStyle(Color.foam).multilineTextAlignment(.leading)
                        Spacer(minLength: 8)
                        Image(systemName: "pencil").font(.footnote).foregroundStyle(Color.deep)
                    }
                    .padding(.leading, 56).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityHint("Change or delete it")
            }
        }
    }
}

/// One reward: what it is, and how big. How long each size takes is shown, not offered.
struct RewardSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var reward: Reward
    var isNew: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                TextField("What would you like?", text: $reward.title, axis: .vertical).font(.story(28, .medium)).foregroundStyle(Color.foam).lineLimit(1...3)
                    .accessibilityIdentifier("reward-title")
                VStack(alignment: .leading, spacing: 4) {
                    Text("How big is it?").label().padding(.bottom, 4)
                    ForEach(RewardSize.allCases, id: \.self, content: row)
                }
                if !isNew { Button("Delete", role: .destructive) { store.drop(reward); dismiss() }.font(.subheadline.weight(.medium)).frame(minHeight: 44) }
            }
            .padding(.horizontal, 22).padding(.top, 34).padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            SheetButton(title: isNew ? "Add it" : "Save") { store.keep(reward); Feel.tug(); dismiss() }
                .disabled(reward.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .presentationDetents([.large]).presentationDragIndicator(.visible)
    }

    private func row(_ s: RewardSize) -> some View {
        let on = reward.size == s
        return Button { withAnimation(.snappy(duration: 0.2)) { reward.size = s }; Feel.tick() } label: {
            HStack(spacing: 12) {
                ChestView(size: s, open: on ? 1 : 0, width: 54)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.name).font(.story(19, .medium)).foregroundStyle(on ? Color.lamp : .foam)
                    Text(s.hint).font(.footnote).foregroundStyle(Color.haze).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 8)
                Text(s.rhythm).font(.caption).foregroundStyle(Color.haze)
            }
            .frame(minHeight: 60).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("size-\(s.rawValue)")
    }
}

/// The two things in a mystery chest. Tapping one makes it yours.
struct PrizeChoices: View {
    var prize: Prize
    var big = false
    var pick: (String) -> Void

    var body: some View {
        VStack(spacing: big ? 10 : 8) {
            choice(prize.title, 0)
            if let other = prize.other { choice(other, 1) }
        }
    }

    private func choice(_ title: String, _ n: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: big ? 24 : 18, style: .continuous)
        return Button { Feel.arrive(); pick(title) } label: {
            Text(title).font(.story(big ? 21 : 17, .medium)).foregroundStyle(Color.foam).multilineTextAlignment(big ? .center : .leading).lineLimit(2).minimumScaleFactor(0.75)
                .padding(.horizontal, 18).frame(maxWidth: .infinity, minHeight: big ? 66 : 48, alignment: big ? .center : .leading).contentShape(shape)
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: shape)
        .accessibilityLabel("Pick \(title)").accessibilityIdentifier("choice-\(n)")
    }
}

/// A chest that came up with you. Tap it to see what's inside.
struct PrizeSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var prizes: [Prize]
    @State private var at = 0
    @State private var open = false

    /// The one you're looking at, as it is now: picking one of two changes it.
    private var prize: Prize {
        let p = prizes[min(at, prizes.count - 1)]
        return store.book.prizes.first { $0.id == p.id } ?? p
    }
    /// One that came up as a mystery keeps its odd light after you've picked.
    private var mystery: Bool { prizes[min(at, prizes.count - 1)].other != nil }

    var body: some View {
        let p = prize
        VStack(spacing: 8) {
            Text(over(p)).label(.lamp)
            ChestView(size: p.size, open: open ? 1 : 0, width: 200, moves: true, mystery: mystery)
                // The button lies over the chest, not around it. One that's redrawn while you press it can lose the press, and
                // this one opens as soon as your finger lands.
                .overlay {
                    Button(action: reveal) { Color.clear.contentShape(Rectangle()) }
                        .buttonStyle(.plain).simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in reveal() })
                        .disabled(open).accessibilityLabel(mystery ? "Open the mystery chest" : "Open the chest").accessibilityIdentifier("chest")
                }
            Text(title(p)).font(.story(28, .medium)).foregroundStyle(Color.foam).multilineTextAlignment(.center).minimumScaleFactor(0.7)
            Text(under(p)).font(.story(16)).italic().foregroundStyle(Color.haze)
            Spacer(minLength: 0)
        }
        .id(at)
        .transition(.opacity)
        .padding(.horizontal, 28).padding(.top, 30)
        .frame(maxWidth: .infinity)
        .safeAreaInset(edge: .bottom) {
            Group {
                if p.other == nil { yours(p) } else { choosing(p) }
            }
            .opacity(open ? 1 : 0).disabled(!open).accessibilityHidden(!open)
        }
        .presentationDetents([.fraction(prizes.contains { $0.other != nil } ? 0.72 : 0.62)]).presentationDragIndicator(.visible)
    }

    private func over(_ p: Prize) -> String {
        if open { return "\(p.size.name) reward" }
        return mystery ? "A mystery chest" : "\(Words.minutes(p.mark * Rewards.step / 60)) of focus"
    }

    private func title(_ p: Prize) -> String {
        guard open else { return "Something came up with you." }
        return p.other == nil ? p.title : "Two things. Pick one."
    }

    private func under(_ p: Prize) -> String {
        guard open else { return mystery ? "It hums a little. Tap it." : "Tap the chest." }
        return p.other == nil ? "You earned this one." : "The other goes back to the sea."
    }

    private func yours(_ p: Prize) -> some View {
        VStack(spacing: 2) {
            SheetButton(title: "Use it now") { store.use(p); next() }
            quiet("Save it for later")
        }
    }

    private func choosing(_ p: Prize) -> some View {
        VStack(spacing: 2) {
            PrizeChoices(prize: p, big: true) { title in withAnimation(.smooth) { store.pick(p, title) } }.padding(.horizontal, 22)
            quiet("Decide later")
        }
    }

    private func quiet(_ words: String) -> some View {
        Button { Feel.tick(); next() } label: {
            Text(words).font(.subheadline.weight(.medium)).foregroundStyle(Color.haze).padding(.horizontal, 20).frame(minHeight: 44).contentShape(Rectangle())
        }
    }

    private func reveal() {
        guard !open else { return }
        Feel.plunge(1)
        withAnimation(.spring(duration: 0.9, bounce: 0.3)) { open = true }
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            Feel.arrive()
        }
    }

    private func next() {
        guard at + 1 < prizes.count else { return dismiss() }
        open = false
        withAnimation(.smooth) { at += 1 }
    }
}
