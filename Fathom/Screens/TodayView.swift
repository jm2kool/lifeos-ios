import SwiftUI

/// What's on for today as a to-do list, one chapter to a line, and the one place to say each is done.
struct TodayView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    var open: (Block) -> Void
    /// Set by the X on the first screen.
    @AppStorage("againHidden") private var againHidden = ""

    var body: some View {
        let todo = store.todo, missed = store.leftovers, maybe = againHidden == store.schedule.key(store.now) ? store.due : []
        ScrollView {
            if todo.isEmpty {
                VStack(spacing: 8) {
                    Text("Nothing on today.").font(.story(24)).foregroundStyle(Color.foam)
                    Text("Add a block with the plus, or ask Claude for one.").font(.subheadline).foregroundStyle(Color.haze)
                }
                .multilineTextAlignment(.center).padding(.horizontal, 40).padding(.top, missed.isEmpty && maybe.isEmpty ? 120 : 40).padding(.bottom, 20)
            }
            let left = LightDay.left(store.blocks(on: store.now), now: store.now, calendar: .current).count
            if left >= LightDay.from {
                NoticeLine(symbol: "wind", color: .haze, text: "\(left) still to go. Keep the two that matter most and move the rest?", button: "Light day", id: "light-day") { withAnimation(.snappy) { ship.lightDay() } }
                    .padding(.horizontal, 18).padding(.vertical, 6)
            }
            VStack(spacing: 14) {
                if !todo.isEmpty { list("To do", "\(todo.filter(store.isDone).count) of \(todo.count) done", todo, moves: true) }
                if !missed.isEmpty {
                    list("Not done", nil, missed)
                    let ask = missed.filter { !store.isAsked($0) }
                    if ask.isEmpty {
                        Label("Claude is finding new times for these.", systemImage: "hourglass").font(.footnote).foregroundStyle(Color.haze)
                    } else {
                        NoticeLine(symbol: "calendar.badge.clock", color: .lamp, text: "\(ask.count == 1 ? "This one needs" : "These need") a new time.", button: "Replan", id: "replan") { withAnimation(.snappy) { ship.replan(ask) } }
                    }
                }
                if !maybe.isEmpty { again(maybe) }
            }
            .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .holdsSwipes()
    }

    /// What's due again with no time of its own. A line plans that one with Claude, and the button all of them.
    @ViewBuilder private func again(_ due: [Chapter]) -> some View {
        let asked = Set(store.waiting.filter { $0.wish == .planRevision }.flatMap(\.itemIds)), left = due.filter { !asked.contains($0.id) }
        card("Possibly revise today", nil) {
            ForEach(due) { c in
                let sent = asked.contains(c.id)
                Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.7)
                Button { Feel.tick(); ship.asking = .init(revise: [c]) } label: {
                    HStack(spacing: 11) {
                        Circle().fill(store.color(c.subjectId)).frame(width: 7, height: 7)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(c.name).font(.system(size: 17, weight: .medium)).foregroundStyle(Color.foam).multilineTextAlignment(.leading)
                            Text([store.subject(c.subjectId)?.name, sent ? "Claude is finding a time" : "\(c.minutes) min"].compactMap { $0 }.joined(separator: " · ")).font(.caption.weight(.medium)).foregroundStyle(Color.haze)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: sent ? "hourglass" : "calendar.badge.plus").font(.system(size: 16, weight: .medium)).foregroundStyle(sent ? Color.haze : .lamp)
                    }
                    .padding(.vertical, 8).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).disabled(sent).accessibilityHint(sent ? "" : "Plans it with Claude").accessibilityIdentifier("maybe-\(c.name)")
            }
        }
        if !left.isEmpty {
            NoticeLine(symbol: "calendar.badge.clock", color: .lamp, text: "Tell Claude when you'd like to go over \(left.count == 1 ? "it" : "them").", button: "Plan", id: "plan-maybe") { ship.asking = .init(revise: left) }
        }
    }

    @ViewBuilder private func list(_ title: String, _ count: String?, _ items: [Todo.Item], moves: Bool = false) -> some View {
        let card = self.card(title, count) { if moves { movable(items) } else { rows(items) } }
        if moves { reorder(card) } else { card }
    }

    private func card(_ title: String, _ count: String?, @ViewBuilder _ content: () -> some View) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.story(21, .medium)).foregroundStyle(Color.foam).accessibilityAddTraits(.isHeader)
                Spacer()
                if let count { Text(count).font(.caption.weight(.medium)).foregroundStyle(Color.haze).contentTransition(.numericText()).accessibilityIdentifier("todo-count") }
            }
            .padding(.bottom, 6)
            content()
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 4)
        .background(Color.black.opacity(0.5), in: shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 0.7))
    }

    private func rows(_ items: [Todo.Item]) -> some DynamicViewContent {
        ForEach(items) { i in
            VStack(spacing: 0) {
                Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.7)
                // The line that lifts off the list is a copy outside of everything, so it brings along what its buttons look for. Without that the app closes.
                row(i).environment(ship).environment(store).swipes("\(i.id)\(i.done)", right: [i.done ? .notDone { flip(i) } : .done { flip(i) }], left: [.delete { store.fresh(i).map(ship.remove) }, .change { store.fresh(i).map { open($0.block) } }])
            }
        }
    }

    /// Hold a line and drag it, and the times change to match. The system's own, from iOS 27.
    @ViewBuilder private func movable(_ items: [Todo.Item]) -> some View {
        #if compiler(>=6.4)
        if #available(iOS 27, *) { rows(items).reorderable() } else { rows(items) }
        #else
        rows(items)
        #endif
    }

    /// Around the whole card, because a finger on its way to the top goes past the first line, and outside of this a drop doesn't count.
    @ViewBuilder private func reorder(_ card: some View) -> some View {
        #if compiler(>=6.4)
        if #available(iOS 27, *) {
            card.reorderContainer(for: Todo.Item.self) { d in
                guard let id = d.sources.first else { return }
                if case .before(let next) = d.destination.position { ship.rearrange(id, before: next) } else { ship.rearrange(id, before: nil) }
            }
        } else {
            card
        }
        #else
        card
        #endif
    }

    private func flip(_ i: Todo.Item) {
        guard let i = store.fresh(i) else { return }
        i.done ? ship.untick(i) : ship.tick(i)
    }

    private func row(_ i: Todo.Item) -> some View {
        let name = store.name(i), color = store.color(i.block.subjectId), today = Calendar.current.isDate(i.block.startAt, inSameDayAs: store.now)
        let when = (today ? "" : Words.day(i.block.startAt) + " ") + Words.span(i.span)
        let done = store.isDone(i), unknown = i.done && !done
        return HStack(alignment: .top, spacing: 8) {
            Button { i.done ? ship.untick(i) : ship.tick(i) } label: {
                Image(systemName: unknown ? "questionmark.circle.fill" : i.done ? "checkmark.circle.fill" : "circle").font(.system(size: 24)).foregroundStyle(unknown ? Color(Effort.unknown) : i.done ? color : .haze)
                    .frame(width: 40, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(unknown ? "Not known yet, \(name)" : "\(i.done ? "Completed" : "Complete") \(name)").accessibilityHint(i.done ? "Opens it again" : "")
            .accessibilityIdentifier("complete-\(name)")
            VStack(alignment: .leading, spacing: 0) {
                Button { Feel.tick(); open(i.block) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(name).font(.system(size: 17, weight: .medium)).foregroundStyle(done ? Color.haze : .foam).strikethrough(done, color: .haze).multilineTextAlignment(.leading)
                        HStack(spacing: 7) {
                            Circle().fill(color).frame(width: 7, height: 7)
                            Text([when, store.subject(i.block.subjectId)?.name].compactMap { $0 }.joined(separator: " · ")).font(.caption.weight(.medium)).foregroundStyle(Color.haze)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityHint("Change it")
                if let left = store.allowance(i.block) {
                    Text(left).font(.caption).foregroundStyle(store.left(i.block)?.moves == 0 ? Color.coral : .haze).padding(.bottom, 2).accessibilityIdentifier("allowance")
                }
                if let c = store.chapter(i.chapter) {
                    EffortKeys(chapter: c).padding(.leading, -4)
                } else {
                    Button { Feel.tick(); open(i.block) } label: {
                        Label("Say which chapters", systemImage: "text.badge.plus").font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp).frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 6)
        .background { Backing() }
    }
}

/// Behind a line in the air, so it can be read over the others. The copy that's being dragged has lost everything the app hands down, and that's how it's told apart.
private struct Backing: View {
    @Environment(Captain.self) private var captain: Captain?

    var body: some View {
        if captain == nil { RoundedRectangle(cornerRadius: 14).fill(Color(hex: "#0D2230")).padding(.horizontal, -8) }
    }
}
