import SwiftUI

struct TankView: View {
    var minutes: Int
    var height: CGFloat
    var moves = false
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !moves || calm)) { tl in
            Canvas { c, s in
                let t = moves && !calm ? tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000) : 1.7
                TankArt.draw(Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2), scale: s.height * 0.46), full: TankArt.fill(minutes), t)
            }
        }
        .frame(width: height * 0.7, height: height)
        .accessibilityHidden(true)
    }
}

/// Breaks waiting to be taken, on the first screen. Not there when there aren't any.
struct AirLeft: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    var body: some View {
        if store.air > 0 {
            Button { Feel.tick(); ship.showsAir = true } label: {
                HStack(spacing: 5) {
                    Text("\(Words.minutes(store.air)) of air").font(.caption.weight(.medium)).foregroundStyle(Color.lamp)
                    TankView(minutes: store.air, height: 26)
                }
                // Small to look at, easy to hit.
                .frame(height: 44).padding(.leading, 20).contentShape(Rectangle())
                .shadow(color: .black.opacity(0.5), radius: 8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Air tank. \(Words.minutes(store.air)) of break saved")
            .accessibilityIdentifier("air")
        }
    }
}

/// What's in the tank, and how much of it to come up for.
struct AirSheet: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @State private var picked: Int?

    var body: some View {
        let left = store.air, take = min(left, picked ?? Air.suggested(left))
        VStack(spacing: 8) {
            Text("Air tank").label(.lamp)
            TankView(minutes: left, height: 150, moves: true)
            Text("\(Words.minutes(left)) of air").font(.story(28, .medium)).foregroundStyle(Color.foam)
            Text("Breaks you've saved. What you don't use goes back in.").font(.subheadline).foregroundStyle(Color.haze).multilineTextAlignment(.center)
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                ForEach(Air.sizes(left), id: \.self) { m in
                    Button { Feel.tick(); withAnimation(.snappy(duration: 0.2)) { picked = m } } label: {
                        Text(m == left && left > 5 ? "All of it" : Words.minutes(m)).font(.subheadline.weight(.medium)).foregroundStyle(m == take ? Color.lamp : .foam)
                            .lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, minHeight: 44).contentShape(Capsule())
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
                    .accessibilityAddTraits(m == take ? .isSelected : []).accessibilityIdentifier("air-\(m)")
                }
            }
        }
        .padding(.horizontal, 22).padding(.top, 30).padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .safeAreaInset(edge: .bottom) { SheetButton(title: "Take a \(Words.minutes(take)) break") { ship.breathe(take) }.disabled(take == 0) }
        .presentationDetents([.fraction(0.62)]).presentationDragIndicator(.visible)
    }
}
