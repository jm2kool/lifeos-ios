import SwiftUI

/// What's on for today, with exactly which chapters, and the one place to say it's done.
struct TodayView: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    var open: (Block) -> Void

    var body: some View {
        let blocks = store.blocks(on: store.now)
        ScrollView {
            if blocks.isEmpty {
                VStack(spacing: 8) {
                    Text("Nothing on today.").font(.story(24)).foregroundStyle(Color.foam)
                    Text("Add a block with the plus, or ask Claude for one.").font(.subheadline).foregroundStyle(Color.haze)
                }
                .multilineTextAlignment(.center).padding(.horizontal, 40).padding(.top, 120)
            }
            let left = LightDay.left(blocks, now: store.now, calendar: .current).count
            if left >= LightDay.from {
                NoticeLine(symbol: "wind", color: .haze, text: "\(left) still to go. Keep the two that matter most and move the rest?", button: "Light day", id: "light-day") { withAnimation(.snappy) { ship.lightDay() } }
                    .padding(.horizontal, 18).padding(.vertical, 6)
            }
            LazyVStack(spacing: 12) {
                ForEach(blocks) { b in card(b) }
            }
            .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
    }

    private func card(_ b: Block) -> some View {
        let done = b.status == .done, color = store.color(b.subjectId), chapters = store.chapters(in: b), shape = RoundedRectangle(cornerRadius: 22)
        return VStack(alignment: .leading, spacing: 10) {
            Button { Feel.tick(); open(b) } label: {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        Circle().fill(color).frame(width: 7, height: 7)
                        Text([Words.span(b.span), store.subject(b.subjectId)?.name].compactMap { $0 }.joined(separator: " · ")).font(.caption.weight(.medium)).foregroundStyle(Color.haze)
                    }
                    Text(store.title(b)).font(.story(21, .medium)).foregroundStyle(done ? Color.haze : .foam).multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityHint("Change it")
            if chapters.isEmpty {
                Button { Feel.tick(); open(b) } label: {
                    Label("Say which chapters", systemImage: "text.badge.plus").font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                VStack(spacing: 2) { ForEach(chapters) { RateRow(chapter: $0) } }
            }
            Button { done ? ship.reopen(b) : ship.complete(b) } label: {
                Label(done ? "Completed" : "Complete", systemImage: done ? "checkmark.circle.fill" : "circle")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(done ? color : .foam)
                    .frame(maxWidth: .infinity, minHeight: 46).key(!done, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .accessibilityHint(done ? "Opens it again" : "").accessibilityIdentifier("complete-\(store.title(b))")
        }
        .padding(16)
        .background(LinearGradient(colors: [color.opacity(done ? 0.05 : 0.16), color.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing), in: shape)
        .background(Color.black.opacity(0.5), in: shape)
        .overlay(shape.strokeBorder(color.opacity(done ? 0.12 : 0.3), lineWidth: 0.7))
    }
}
