import SwiftUI

/// How hard was it? Slide the water up: the harder, the deeper. The time to the next one is already running, at the
/// answer from last time or medium, so this only ever makes it more right.
struct DepthScreen: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var calm
    let rating: Ship.Rating
    @State private var tide = Tide()
    @State private var effort = Effort.medium
    @State private var grip: Double?
    @State private var notch = 0

    private var first: Bool { rating.before.doneAt == nil }
    private var next: Chapter { rating.before.goneOver(effort, at: rating.at) }

    var body: some View {
        ZStack {
            water.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(first ? "\(rating.before.name) is done" : "\(rating.before.name), again").label().lineLimit(1)
                    Text(first ? "How hard was it?" : "How hard was it this time?").font(.story(31, .medium)).foregroundStyle(Color.foam).fixedSize(horizontal: false, vertical: true)
                    Text(Voice.name(effort)).font(.dial(42)).foregroundStyle(Color.lamp).contentTransition(.numericText()).padding(.top, 14)
                    Text("Again \(Words.again(next.gap)), for \(Words.minutes(next.minutes)).").font(.subheadline).foregroundStyle(Color.haze).contentTransition(.numericText())
                        .accessibilityIdentifier("again-when")
                }
                .padding(.horizontal, 26).padding(.top, 18).allowsHitTesting(false)
                Spacer()
                SheetButton(title: "Done") { save() }
                Button {
                    store.put(rating.before)
                    Feel.tick()
                    dismiss()
                } label: {
                    Text(first ? "Not done after all" : "Didn't get to it").font(.subheadline.weight(.medium)).foregroundStyle(Color.haze).padding(.horizontal, 20).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).frame(maxWidth: .infinity).accessibilityIdentifier("takeback")
            }
        }
        .background(Color.black)
        .onAppear {
            effort = rating.before.effort ?? .medium
            tide.level = stop(effort)
        }
    }

    private var water: some View {
        TimelineView(.animation(minimumInterval: calm ? 1 / 30 : 1 / 60)) { tl in
            Canvas(opaque: true) { c, size in
                tide.size = Pt(size.width, size.height)
                tide.calm = calm
                tide.advance(to: tl.date.timeIntervalSinceReferenceDate)
                tide.draw(Brush(CanvasPen(c)))
            }
        }
        .overlay {
            GeometryReader { g in
                ForEach(Effort.allCases, id: \.self) { e in
                    Text(Voice.name(e)).font(.caption.weight(.medium)).foregroundStyle(e == effort ? Color.lamp : .foam.opacity(0.6))
                        .frame(width: 80, alignment: .trailing).position(x: g.size.width - 84, y: Tide.y(stop(e), in: g.size.height) - 11)
                }
            }
        }
        .contentShape(Rectangle())
        .gesture(slide)
        .accessibilityElement()
        .accessibilityLabel("How hard it was")
        .accessibilityValue(Voice.name(effort))
        .accessibilityAdjustableAction { way in
            let i = index(effort) + (way == .increment ? 1 : -1)
            guard Effort.allCases.indices.contains(i) else { return }
            choose(Effort.allCases[i])
            tide.level = stop(effort)
        }
        .accessibilityIdentifier("depth")
    }

    /// The water follows your finger, and settles at the nearest answer when you let go. A tap brings it to you.
    private var slide: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { g in
                if grip == nil {
                    let off = tide.y(tide.level) - g.startLocation.y
                    grip = abs(off) < 70 ? off : 0
                    tide.held = true
                    Feel.tap(0.5)
                }
                tide.level = tide.level(at: g.location.y + (grip ?? 0))
                let mark = Int((tide.level * 12).rounded())
                if mark != notch { notch = mark; Feel.tick() }
                choose(nearest(tide.level))
            }
            .onEnded { _ in
                grip = nil
                tide.held = false
                tide.level = stop(effort)
            }
    }

    private func index(_ e: Effort) -> Int { Effort.allCases.firstIndex(of: e) ?? 1 }
    private func stop(_ e: Effort) -> Double { Tide.stops[index(e)] }
    private func nearest(_ level: Double) -> Effort { Effort.allCases.min { abs(stop($0) - level) < abs(stop($1) - level) } ?? .medium }

    private func choose(_ e: Effort) {
        guard e != effort else { return }
        withAnimation(.snappy(duration: 0.3)) { effort = e }
        Feel.tug()
    }

    private func save() {
        store.put(next)
        Feel.arrive()
        dismiss()
    }
}

/// Fills up as the day to go over it again comes round.
struct Filling: View {
    var full: Double
    var color: Color

    var body: some View {
        Circle().stroke(Color.white.opacity(0.2), lineWidth: 1)
            .background(alignment: .bottom) { Rectangle().fill(color.opacity(0.7)).frame(height: 20 * max(0.12, min(1, full))) }
            .clipShape(Circle())
            .frame(width: 20, height: 20)
            .accessibilityHidden(true)
    }
}
