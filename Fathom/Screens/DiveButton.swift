import SwiftUI

/// The way down. A tap asks how deep, or goes, once that's chosen. Holding it goes straight down with no limit.
struct DiveButton: View {
    @Environment(Ship.self) private var ship
    /// Nil until you've been asked. 0 is no limit.
    var minutes: Int?
    var about: String?
    var lit: Bool
    var tap: () -> Void
    var hold: () -> Void

    @GestureState private var down = false
    @State private var charging = false
    @State private var fired = false
    @State private var pressed: Date?
    @State private var timer: Task<Void, Never>?
    /// Long enough that a tap doesn't set it off, then the time it takes to fill.
    private static let wait = 0.15, long = 0.6

    private var alive: Bool { charging || minutes == 0 }

    var body: some View {
        label
            .foregroundStyle(lit && !alive ? Color(hex: "#241503") : .foam)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(alignment: .leading) {
                GeometryReader { g in
                    LinearGradient(colors: Glow.colors.map { Color(hex: $0).opacity(0.42) }, startPoint: .leading, endPoint: .trailing)
                        .frame(width: g.size.width).mask(alignment: .leading) { Rectangle().frame(width: charging ? g.size.width : 0) }
                }
            }
            .clipShape(Capsule())
            .glassEffect(.regular.tint(lit && !alive ? .lamp.opacity(0.92) : nil).interactive(), in: Capsule())
            .overlay { if alive { GlimmerRim().transition(.opacity) } }
            .shadow(color: lit && !alive ? .lamp.opacity(0.35) : .clear, radius: 22, y: 4)
            .contentShape(Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($down) { _, s, _ in s = true }
                    .onChanged { g in
                        if pressed == nil { pressed = g.time }
                        // Sliding off it is changing your mind.
                        if hypot(g.translation.width, g.translation.height) >= 44 { stop() }
                    }
                    .onEnded { g in
                        let held = pressed.map { g.time.timeIntervalSince($0) } ?? 0
                        guard !fired, hypot(g.translation.width, g.translation.height) < 44 else { return }
                        stop()
                        // Your finger decides, not the screen: a full hold counts even if the phone was too busy to keep up.
                        if held >= Self.wait + Self.long { hold() } else { Feel.tap(); tap() }
                    }
            )
            .onChange(of: down) { _, d in d ? begin() : stop() }
            .onDisappear { stop() }
            .animation(.smooth(duration: 0.35), value: minutes)
            .accessibilityElement()
            .accessibilityLabel(minutes.map { $0 == 0 ? "Dive, no limit" : "Dive, \($0) minutes" } ?? "Dive")
            .accessibilityAddTraits(.isButton)
            .accessibilityHint((minutes == nil ? "Asks how deep" : "Starts the dive") + (about.map { ", for \($0)" } ?? ""))
            .accessibilityAction { tap() }
            .accessibilityAction(named: "Dive with no limit") { hold() }
            .accessibilityIdentifier(minutes == nil ? "dive" : "go")
    }

    private var label: some View {
        HStack(spacing: 8) {
            if charging {
                GlimmerText(text: "No limit", font: .system(size: 21, weight: .bold).width(.expanded)).transition(.opacity)
            } else {
                if alive { GlimmerText(text: "Dive", font: .system(size: 21, weight: .bold).width(.expanded)) } else { Text("Dive").font(.system(size: 21, weight: .bold).width(.expanded)) }
                if let m = minutes {
                    Text(m == 0 ? "no limit" : Words.minutes(m)).font(.system(size: 15, weight: .medium)).opacity(0.7)
                        .contentTransition(.numericText(value: Double(m))).transition(.opacity)
                }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
    }

    private func begin() {
        fired = false
        timer?.cancel()
        let start = ContinuousClock.now
        timer = Task {
            try? await Task.sleep(until: start + .seconds(Self.wait), clock: .continuous)
            guard !Task.isCancelled else { return }
            withAnimation(.linear(duration: Self.long)) { charging = true }
            for i in 1...8 {
                ship.world.charge = Double(i) / 8
                Feel.tap(CGFloat(i) / 8)
                try? await Task.sleep(until: start + .seconds(Self.wait + Self.long * Double(i) / 8), clock: .continuous)
                guard !Task.isCancelled else { return }
            }
            fired = true
            ship.world.charge = 0
            hold()
        }
    }

    private func stop() {
        timer?.cancel()
        pressed = nil
        ship.world.charge = 0
        if charging { withAnimation(.snappy(duration: 0.3)) { charging = false } }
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
