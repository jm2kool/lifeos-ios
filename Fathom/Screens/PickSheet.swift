import SwiftUI

/// What the dive is for, and the way to change it.
struct PickPill: View {
    var title: String
    var color: Color?
    var act: () -> Void

    var body: some View {
        Button { Feel.tick(); act() } label: {
            HStack(spacing: 7) {
                if let color { Circle().fill(color).frame(width: 7, height: 7).shadow(color: color, radius: 5) }
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.foam).lineLimit(1)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold)).foregroundStyle(Color.haze)
            }
            .padding(.horizontal, 14).frame(height: 34)
            .background(Color.black.opacity(0.3), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.7))
            .frame(height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Diving for \(title)").accessibilityHint("Choose a subject or chapter").accessibilityIdentifier("pick")
    }
}

/// Today's list first. Further down, any subject and any chapter.
struct PickSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var current: Pick
    var take: (Pick) -> Void
    @State private var subject: UUID?

    var body: some View {
        let today = store.todo.filter { !$0.done }, missed = store.leftovers
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("What are you diving for?").font(.story(24, .medium)).foregroundStyle(Color.foam).accessibilityAddTraits(.isHeader).padding(.bottom, 18)
                Text("To do").label()
                if today.isEmpty, missed.isEmpty { Text("Nothing left on today's list.").font(.subheadline).foregroundStyle(Color.haze).frame(minHeight: 48) }
                ForEach(today) { i in line(i, Words.span(i.span)) }
                ForEach(missed) { i in line(i, "Missed \(Words.day(i.block.startAt).lowercasedFirst)") }
                Text("Any subject").label().padding(.top, 26).padding(.bottom, 10)
                SubjectChips(chosen: $subject)
                VStack(alignment: .leading, spacing: 0) {
                    if let s = store.subject(subject) {
                        row(s.name, "Anything in it, in the \(store.realm(s.id)?.name ?? "sea")", store.color(s.id), Pick(subject: s.id), id: "pick-all")
                        ForEach(store.chapters(of: s.id)) { c in row(c.name, c.number.map { "Chapter \($0)" }, store.color(s.id), Pick(c, on: store.waitingList), id: "pick-\(c.name)") }
                    } else {
                        row("Open water", "Nothing in particular", .deep, .open, id: "pick-open")
                    }
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 22).padding(.top, 26).padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .presentationDetents([.large]).presentationDragIndicator(.visible)
        .onAppear { subject = current.subject ?? store.subjects.first?.id }
    }

    private func line(_ i: Todo.Item, _ when: String) -> some View {
        row(store.name(i), [store.subject(i.block.subjectId)?.name, when].compactMap { $0 }.joined(separator: " · "), store.color(i.block.subjectId), Pick(i), id: "todo-\(store.name(i))")
    }

    private func row(_ name: String, _ detail: String?, _ color: Color, _ p: Pick, id: String) -> some View {
        let on = isCurrent(p)
        return Button { Feel.latch(); take(p); dismiss() } label: {
            HStack(spacing: 12) {
                Circle().fill(color).frame(width: 9, height: 9)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.system(size: 17, weight: .medium)).foregroundStyle(Color.foam).multilineTextAlignment(.leading)
                    if let detail { Text(detail).font(.caption.weight(.medium)).foregroundStyle(Color.haze) }
                }
                Spacer(minLength: 0)
                if on { Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.lamp) }
            }
            .frame(minHeight: 52).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.7) }
        .accessibilityElement(children: .combine).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton).accessibilityIdentifier(id)
    }

    /// A block with one chapter is that chapter, however it was picked.
    private func isCurrent(_ p: Pick) -> Bool {
        func plain(_ p: Pick) -> Pick { Pick(chapter: p.chapter ?? store.block(p.block).flatMap { $0.chapters.count == 1 ? $0.chapters[0] : nil }, subject: p.subject) }
        return p.block == current.block && p.chapter == current.chapter && p.subject == current.subject || plain(p) == plain(current) && (plain(p).chapter != nil || p.block == current.block)
    }
}

private extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
