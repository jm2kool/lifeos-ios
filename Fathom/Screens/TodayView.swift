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
                if !todo.isEmpty { list("To do", "\(todo.filter(store.isDone).count) of \(todo.count) done", todo) }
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
    }

    private func list(_ title: String, _ count: String?, _ items: [Todo.Item]) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.story(21, .medium)).foregroundStyle(Color.foam).accessibilityAddTraits(.isHeader)
                Spacer()
                if let count { Text(count).font(.caption.weight(.medium)).foregroundStyle(Color.haze).contentTransition(.numericText()).accessibilityIdentifier("todo-count") }
            }
            .padding(.bottom, 6)
            ForEach(items) { i in
                Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.7)
                row(i)
            }
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 4)
        .background(Color.black.opacity(0.5), in: shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 0.7))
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
    }
}
