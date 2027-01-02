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

/// Breaks waiting to be taken, on the first screen. Not there when there aren't any. In coral when you owe some.
struct AirLeft: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    var body: some View {
        let air = store.air
        if air != 0 {
            Button { Feel.tick(); ship.showsAir = true } label: {
                HStack(spacing: 5) {
                    Text(air < 0 ? "−\(Words.minutes(-air))" : Words.minutes(air)).font(.caption.weight(.medium)).foregroundStyle(air < 0 ? Color.coral : .lamp)
                    TankView(minutes: air, height: 26)
                }
                // Small to look at, easy to hit.
                .frame(height: 44).padding(.leading, 20).contentShape(Rectangle())
                .shadow(color: .black.opacity(0.5), radius: 8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(air < 0 ? "Air tank. \(Words.minutes(-air)) of break owed" : "Air tank. \(Words.minutes(air)) of break saved")
            .accessibilityIdentifier("air")
        }
    }
}

/// Exactly how long a break to have, a minute at a time, and when you'd be back. Holding a button keeps going.
struct BreakLength: View {
    var minutes: Int
    var most: Int
    var set: (Int) -> Void

    var body: some View {
        HStack(spacing: 18) {
            step("minus", "A minute less", "break-less", minutes > 1) { set(minutes - 1) }
            // The time it says is the time it'll be, so it keeps up with the clock.
            TimelineView(.periodic(from: .now, by: 1)) { t in
                VStack(spacing: 2) {
                    Text(Words.minutes(minutes)).font(.dial(30, .regular)).foregroundStyle(Color.foam).contentTransition(.numericText(value: Double(minutes)))
                    Text("Back at \(Words.time(Air.ends(minutes, from: t.date)))").font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp)
                }
                .lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(minWidth: 130)
            .accessibilityElement(children: .combine).accessibilityIdentifier("break-length")
            step("plus", "A minute more", "break-more", minutes < most) { set(minutes + 1) }
        }
        .animation(.snappy(duration: 0.2), value: minutes)
    }

    private func step(_ symbol: String, _ name: String, _ id: String, _ on: Bool, _ act: @escaping () -> Void) -> some View {
        Button { Feel.tick(); act() } label: {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam).frame(width: 50, height: 50).contentShape(Circle())
        }
        .buttonStyle(.plain).buttonRepeatBehavior(.enabled).glassEffect(.regular.interactive(), in: Circle())
        .disabled(!on).opacity(on ? 1 : 0.35)
        .accessibilityLabel(name).accessibilityIdentifier(id)
    }
}

/// What's in the tank, and how much of it to come up for.
struct AirSheet: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @State private var picked: Int?

    var body: some View {
        let air = store.air, left = max(0, air), take = min(left, picked ?? Air.suggested(left)), streak = store.streak
        VStack(spacing: 8) {
            Text("Air tank").label(.lamp)
            TankView(minutes: left, height: 130, moves: true)
            Text(air < 0 ? "\(Words.minutes(-air)) owed" : "\(Words.minutes(left)) of air").font(.story(28, .medium)).foregroundStyle(air < 0 ? Color.coral : .foam)
            Text(air < 0 ? "It leaked while you stayed up after a break. The next breaks you earn pay it back first, and dives sink \(Air.heavier)% slower until they have." : "Breaks you've saved. What you don't use goes back in.")
                .font(.subheadline).foregroundStyle(Color.haze).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if streak > 0 { Text("Back on time \(streak == 1 ? "last time" : "\(streak) times in a row")").font(.footnote.weight(.medium)).foregroundStyle(Color.lamp).accessibilityIdentifier("streak") }
            Spacer(minLength: 0)
            if left > 0 {
                BreakLength(minutes: take, most: left) { picked = $0 }.padding(.bottom, 10)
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
        }
        .padding(.horizontal, 22).padding(.top, 30).padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .safeAreaInset(edge: .bottom) { if left > 0 { SheetButton(title: "Take a \(Words.minutes(take)) break") { ship.breathe(take) } } }
        .presentationDetents([.fraction(left > 0 ? 0.74 : 0.5)]).presentationDragIndicator(.visible)
    }
}

/// The break's over, or saved, and you're still up: when air starts to leak, or how much has gone, and a way to say something came up.
struct StillUp: View {
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    @State private var asking = false

    var body: some View {
        if let l = captain.lull, let text = words(l) {
            let left = store.excusesLeft, lost = store.lost(l) > 0, asks = l.asks(at: store.now, store.today)
            VStack(spacing: 8) {
                Label(text, systemImage: lost ? "bubbles.and.sparkles.fill" : "timer").font(.subheadline.weight(.medium)).foregroundStyle(lost ? Color.coral : .foam)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("still-up")
                if asks {
                    HStack(spacing: 10) {
                        pill("I'm here", "still-here") { captain.stillHere() }
                        if store.air > 0 { pill("Taking a break", "taking-break") { captain.takeBreak() } }
                    }
                }
                if l.saved == true, l.here == nil, !asks {
                    // Just saved: nothing to explain yet.
                } else if left > 0 {
                    Button { Feel.tick(); asking = true } label: {
                        Text("Something came up").font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp).padding(.horizontal, 16).frame(height: 44).contentShape(Capsule())
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).accessibilityIdentifier("excuse")
                } else {
                    Text("You've used today's \(Air.excuses) reasons.").font(.footnote).foregroundStyle(Color.haze)
                }
            }
            .frame(maxWidth: .infinity).shadow(color: .black.opacity(0.5), radius: 8)
            .confirmationDialog("What came up?", isPresented: $asking, titleVisibility: .visible) {
                ForEach(Breath.Reason.allCases, id: \.self) { r in Button(name(r)) { withAnimation(.snappy) { captain.excuse(r) } } }
            } message: { Text("It stops the leak and gives back what went. \(left) left today.") }
        }
    }

    private func pill(_ name: String, _ id: String, _ act: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { act() } } label: {
            Text(name).font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp).padding(.horizontal, 16).frame(height: 44).contentShape(Capsule())
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).accessibilityIdentifier(id)
    }

    private func words(_ l: Lull) -> String? {
        let day = store.today, lost = store.lost(l), free = l.isFree(at: store.now, day)
        let lead = l.asks(at: store.now, day) ? "Are you still here?" : l.saved == true ? "Break saved." : "Break's over."
        if l.here != nil, !free, let at = l.leaks(day), at > store.now { return "Down by \(Words.time(at)), or air leaks." }
        if l.saved == true, lost > 0, !free { return "\(lead) \(Words.minutes(lost)) of air gone. Dive to stop the leak." }
        if lost > 0 { return free ? "\(Words.minutes(lost)) of air leaked. It's stopped for now." : "\(Words.minutes(lost)) of air gone since your break. Dive to stop the leak." }
        guard !free else { return nil }
        if store.air <= Air.floor { return "\(lead) Your next dive starts paying back what you owe." }
        guard let at = l.leaks(day), at > store.now else { return "\(lead) Air's starting to leak." }
        if l.saved == true { return "\(lead) Down by \(Words.time(at)), or air leaks." }
        return "Break's over. Down by \(Words.time(at)) and you're on time."
    }

    private func name(_ r: Breath.Reason) -> String { switch r { case .family: "Family"; case .food: "Food"; case .unwell: "Not well"; case .other: "Something else" } }
}
