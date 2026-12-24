import SwiftUI

/// A minute of breathing with somebody. They swell and shrink inside a flower of light, and you go along with it.
struct BreatheScreen: View {
    var calm: Ship.Calm
    @Environment(Captain.self) private var captain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var began = Date()
    @State private var step = CabinBreath.Step.still

    private var who: Cabin.Who {
        switch calm.creature {
        case .stray(let l, _): .pet(l)
        case .species(let s): .animal(s)
        }
    }

    var body: some View {
        let ink = CabinBreath.ink(who)
        ZStack {
            LinearGradient(colors: [Color(ink.darker(0.8)), Color(hex: "#02070D"), .black], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("Stop").accessibilityIdentifier("breathe-close")
                    Spacer()
                }
                flower
                words.frame(height: 128, alignment: .top)
                buttons.opacity(step == .done ? 1 : 0).allowsHitTesting(step == .done).accessibilityHidden(step != .done)
            }
            .padding(.horizontal, 18).padding(.top, 4).padding(.bottom, 14)
        }
        .preferredColorScheme(.dark)
        .animation(.smooth(duration: 0.7), value: step)
        .task(id: began) { await guide() }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = captain.dive?.phase == .down }
    }

    private var flower: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: phase == .background)) { tl in
            Canvas { c, size in
                let open = CabinBreath.at(tl.date.timeIntervalSince(began)).open
                let t = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                let b = Brush(CanvasPen(c)).at(Pt(size.width / 2, size.height / 2), scale: min(size.width, size.height) * 0.48)
                CabinBreath.draw(b, who, open: open, still ? 2.2 : t, swell: !still)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
    }

    private var words: some View {
        VStack(spacing: 8) {
            Text(line).font(.story(step == .still ? 24 : 32, .medium)).foregroundStyle(Color.foam)
            if step == .done { Text("\(calm.name) is in no hurry either.").font(.subheadline).foregroundStyle(Color.haze) }
        }
        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        .id(step)
        .transition(.opacity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("breathe-words")
    }

    private var line: String {
        switch step {
        case .still: "Be still, and bring your attention to your breath."
        case .breatheIn: "Breathe in"
        case .breatheOut: "Breathe out"
        case .done: "Well done. That's all it takes."
        }
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button { Feel.tick(); step = .still; began = Date() } label: {
                Text("Again").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam).frame(maxWidth: .infinity, minHeight: 56).contentShape(Capsule())
            }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
            .accessibilityIdentifier("breathe-again")
            Button { Feel.tap(); dismiss() } label: {
                Text("Done").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(hex: "#241503")).frame(maxWidth: .infinity, minHeight: 56).contentShape(Capsule())
            }
            .buttonStyle(.plain).lampGlass()
            .accessibilityIdentifier("breathe-done")
        }
    }

    /// Says when, and lets you feel it, so you can close your eyes.
    private func guide() async {
        step = .still
        await until(CabinBreath.still)
        for n in 0..<CabinBreath.breaths {
            guard !Task.isCancelled else { return }
            let from = CabinBreath.still + CabinBreath.each * Double(n)
            step = .breatheIn
            if phase == .active { Feel.breatheIn(CabinBreath.up) }
            announce()
            await until(from + CabinBreath.up)
            guard !Task.isCancelled else { return }
            step = .breatheOut
            announce()
            await until(from + CabinBreath.each)
        }
        guard !Task.isCancelled else { return }
        step = .done
        Feel.tug()
        announce()
    }

    private func until(_ t: Double) async { try? await Task.sleep(for: .seconds(max(0, began.addingTimeInterval(t).timeIntervalSinceNow))) }
    private func announce() { AccessibilityNotification.Announcement(line).post() }
}
