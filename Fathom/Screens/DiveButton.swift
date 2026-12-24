import SwiftUI

/// The way down. A tap asks how deep, or goes, once that's chosen. A dive with no limit can't be tapped: the line has three
/// clamps on it, and you hold the button while they come open one by one. Let go early and they all snap shut.
struct DiveButton: View {
    @Environment(Ship.self) private var ship
    /// Nil until you've been asked. 0 is no limit.
    var minutes: Int?
    var about: String?
    var lit: Bool
    var tap: () -> Void
    var hold: () -> Void
    /// Held for a while, but not to the end.
    var almost: () -> Void

    private enum Stage: Equatable { case still, waking, clamp(Int), gone }

    @GestureState private var down = false
    @State private var stage = Stage.still
    @State private var fill: CGFloat = 0
    @State private var nudged = false
    @State private var pressed: Date?
    @State private var timer: Task<Void, Never>?
    /// Long enough that a tap doesn't set it off, then the time it takes to wake up, for each clamp, and in the dark at the end.
    private static let wait = 0.15, wake = 0.6, each = 0.85, dark = 0.5

    private var free: Bool { minutes == 0 }
    private var alive: Bool { stage != .still || free }

    var body: some View {
        label
            .foregroundStyle(lit && !alive ? Color(hex: "#241503") : .foam)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(alignment: .leading) {
                GeometryReader { g in
                    LinearGradient(colors: Glow.colors.map { Color(hex: $0).opacity(0.42) }, startPoint: .leading, endPoint: .trailing)
                        .frame(width: g.size.width).mask(alignment: .leading) { Rectangle().frame(width: g.size.width * fill) }
                }
            }
            .clipShape(Capsule())
            .glassEffect(.regular.tint(lit && !alive ? .lamp.opacity(0.92) : nil).interactive(), in: Capsule())
            .overlay { if alive { GlimmerRim().opacity(stage == .gone ? 0 : 1).transition(.opacity) } }
            .shadow(color: lit && !alive ? .lamp.opacity(0.35) : .clear, radius: 22, y: 4)
            .contentShape(Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($down) { _, s, _ in s = true }
                    .onChanged { g in
                        if pressed == nil { pressed = g.time }
                        // Sliding off it is changing your mind.
                        if hypot(g.translation.width, g.translation.height) >= 60 { stop() }
                    }
                    .onEnded { g in
                        let held = pressed.map { g.time.timeIntervalSince($0) } ?? 0
                        guard stage != .gone, hypot(g.translation.width, g.translation.height) < 60 else { return }
                        stop()
                        // Your finger decides, not the screen: a full hold counts even if the phone was too busy to keep up.
                        if held >= Self.wait + (free ? 0 : Self.wake) + Self.each * 3 { hold() }
                        else if free { nudge() }
                        else if held >= Self.wait + Self.wake { almost() }
                        else { Feel.tap(); tap() }
                    }
            )
            .onChange(of: down) { _, d in d ? begin() : stop() }
            .onDisappear { stop(); timer?.cancel(); ship.world.clampUp() }
            .animation(.smooth(duration: 0.35), value: minutes)
            .accessibilityElement()
            .accessibilityLabel(minutes.map { $0 == 0 ? "Dive, no limit" : "Dive, \($0) minutes" } ?? "Dive")
            .accessibilityAddTraits(.isButton)
            .accessibilityHint((minutes == nil ? "Asks how deep" : "Starts the dive") + (about.map { ", for \($0)" } ?? ""))
            // Holding a button for three seconds isn't for everyone.
            .accessibilityAction { free ? hold() : tap() }
            .accessibilityAction(named: "Dive with no limit") { hold() }
            .accessibilityIdentifier(minutes == nil ? "dive" : "go")
    }

    private var label: some View {
        HStack(spacing: 8) {
            switch stage {
            case .waking: words("No limit", 21)
            case .clamp(let n): words(["Keep holding", "Two to go", "Last one"][min(n, 2)], 18)
            case .gone: Text(" ")
            case .still:
                if free {
                    words("Hold to let go", 17).scaleEffect(nudged ? 1.09 : 1)
                } else {
                    Text("Dive").font(.system(size: 21, weight: .bold).width(.expanded))
                    if let m = minutes {
                        Text(Words.minutes(m)).font(.system(size: 15, weight: .medium)).opacity(0.7)
                            .contentTransition(.numericText(value: Double(m))).transition(.opacity)
                    }
                }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
    }

    private func words(_ s: String, _ size: CGFloat) -> some View {
        GlimmerText(text: s, font: .system(size: size, weight: .bold).width(.expanded)).id(s).transition(.opacity)
    }

    private func begin() {
        guard stage != .gone else { return }
        timer?.cancel()
        let start = ContinuousClock.now, cold = !free
        timer = Task {
            var at = Self.wait
            func until(_ s: Double) async -> Bool {
                try? await Task.sleep(until: start + .seconds(s), clock: .continuous)
                return !Task.isCancelled
            }
            guard await until(at) else { return }
            if cold {
                withAnimation(.smooth(duration: 0.25)) { stage = .waking }
                for i in 1...6 {
                    ship.world.charge = 0.5 * Double(i) / 6
                    Feel.tap(CGFloat(i) / 8)
                    guard await until(at + Self.wake * Double(i) / 6) else { return }
                }
                at += Self.wake
            }
            for n in 0..<3 {
                withAnimation(.smooth(duration: 0.2)) { stage = .clamp(n) }
                withAnimation(.easeIn(duration: Self.each)) { fill = CGFloat(n + 1) / 3 }
                ship.world.charge = 0.6 + 0.2 * Double(n)
                // It strains first, harder each time.
                for i in 1...6 {
                    Feel.tap(CGFloat(n + 1) * 0.12 + CGFloat(i) * 0.07)
                    guard await until(at + Self.each * Double(i) / 6) else { return }
                }
                at += Self.each
                Feel.clamp(n)
                ship.world.unclamp()
            }
            // The line's off. One dark, quiet moment, then down. It's past changing your mind now.
            stage = .gone
            fill = 0
            ship.world.charge = 0
            ship.world.hushed = true
            guard await until(at + Self.dark) else { return }
            hold()
            // Still here means nothing began.
            ship.world.clampUp()
            stage = .still
        }
    }

    private func stop() {
        pressed = nil
        guard stage != .gone else { return }
        timer?.cancel()
        ship.world.charge = 0
        if ship.world.open > 0 { Feel.tug() }
        ship.world.clampUp()
        guard stage != .still else { return }
        withAnimation(.snappy(duration: 0.3)) { stage = .still; fill = 0 }
    }

    /// A tap isn't enough for this one.
    private func nudge() {
        Feel.tap()
        ship.world.shake()
        withAnimation(.bouncy(duration: 0.18)) { nudged = true }
        withAnimation(.bouncy(duration: 0.4).delay(0.18)) { nudged = false }
    }
}

/// Words lit from inside by the same things that light the deep, with a glint running along them.
struct GlimmerText: View {
    var text: String
    var font: Font
    var lift = 1.5
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 40, paused: calm)) { tl in
            let t = calm ? 0 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000)
            HStack(spacing: 0) {
                ForEach(Array(text.enumerated()), id: \.offset) { i, letter in
                    let f = Double(i), glint = pow(max(0, sin(t * 2.4 - f * 0.42)), 10)
                    let ink = Glow.ink(f * 0.075 - t * 0.2)
                    Text(String(letter)).font(font)
                        .foregroundStyle(Color(ink.lighter(0.22 + 0.7 * glint)))
                        .shadow(color: Color(ink).opacity(0.45 + 0.5 * glint), radius: 5 + 7 * glint)
                        .offset(y: calm ? 0 : -lift * (sin(t * 2.4 - f * 0.42) + 2 * glint))
                }
            }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// The same light, going round the edge of a button.
struct GlimmerRim: View {
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 40, paused: calm)) { tl in
            let turn = calm ? 0 : (tl.date.timeIntervalSinceReferenceDate * 80).truncatingRemainder(dividingBy: 360)
            let light = AngularGradient(colors: (Glow.colors + [Glow.colors[0]]).map { Color(hex: $0) }, center: .center, angle: .degrees(turn))
            ZStack {
                Capsule().strokeBorder(light, lineWidth: 5).blur(radius: 7).opacity(0.85)
                Capsule().strokeBorder(light, lineWidth: 1.6)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
