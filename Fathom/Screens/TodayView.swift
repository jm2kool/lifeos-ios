import SwiftUI

/// What's on for today as a to-do list, one chapter to a line, and the one place to say each is done.
struct TodayView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    var open: (Block) -> Void

    var body: some View {
        let todo = store.todo, missed = store.leftovers
        ScrollView {
            if todo.isEmpty {
                VStack(spacing: 8) {
                    Text("Nothing on today.").font(.story(24)).foregroundStyle(Color.foam)
                    Text("Add a block with the plus, or ask Claude for one.").font(.subheadline).foregroundStyle(Color.haze)
                }
                .multilineTextAlignment(.center).padding(.horizontal, 40).padding(.top, missed.isEmpty ? 120 : 40).padding(.bottom, 20)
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
            }
            .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .holdsSwipes()
    }

    @ViewBuilder private func list(_ title: String, _ count: String?, _ items: [Todo.Item], moves: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22)
        let card = VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.story(21, .medium)).foregroundStyle(Color.foam).accessibilityAddTraits(.isHeader)
                Spacer()
                if let count { Text(count).font(.caption.weight(.medium)).foregroundStyle(Color.haze).contentTransition(.numericText()).accessibilityIdentifier("todo-count") }
            }
            .padding(.bottom, 6)
            if moves { movable(items) } else { rows(items) }
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 4)
        .background(Color.black.opacity(0.5), in: shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 0.7))
        .environment(\.onCard, true)
        if moves { reorder(card) } else { card }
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

extension EnvironmentValues {
    /// Whether it's drawn on its card. The copy of a line that's being dragged isn't, and doesn't hear about this.
    @Entry fileprivate var onCard = false
}

/// Behind a line in the air, so it can be read over the others.
private struct Backing: View {
    @Environment(\.onCard) private var onCard

    var body: some View {
        if !onCard { RoundedRectangle(cornerRadius: 14).fill(Color(hex: "#0D2230")).padding(.horizontal, -8) }
    }
}
