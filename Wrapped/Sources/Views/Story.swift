import SwiftUI

enum Page: String, CaseIterable {
    case intro, steps, spiral, quiz, months, clock, sleep, heart, workouts, climb, energy, sound, records, finale

    var room: Room {
        switch self {
        case .intro: .dawn
        case .steps: .grass
        case .spiral: .ink
        case .quiz: .candy
        case .months: .sea
        case .clock: .dusk
        case .sleep: .night
        case .heart: .blood
        case .workouts: .citrus
        case .climb: .sky
        case .energy: .volt
        case .sound: .club
        case .records: .candy
        case .finale: .paper
        }
    }
    /// Seconds before it moves on. The quiz and the end wait.
    var seconds: Double? {
        switch self {
        case .quiz, .finale: nil
        case .spiral, .workouts, .records: 13
        default: 9
        }
    }

    static func pages(for r: Recap) -> [Page] {
        allCases.filter { p in
            switch p {
            case .intro, .finale: true
            case .steps: r.totalSteps != nil
            case .spiral: r.dailySteps != nil
            case .quiz: (r.monthlySteps ?? []).filter { $0 > 0 }.count >= 4
            case .months: r.monthlySteps != nil
            case .clock: r.hourlySteps != nil
            case .sleep: r.sleep?.averageHours != nil
            case .heart: r.heart?.average != nil || r.heart?.resting != nil
            case .workouts: r.workouts != nil
            case .climb: (r.flights ?? 0) >= 25
            case .energy: r.activeKcal != nil
            case .sound: (r.headphoneHours ?? 0) >= 5
            case .records: Records.rows(r).count >= 3
            }
        }
    }
}

@MainActor @Observable final class Player {
    let pages: [Page]
    var index = 0
    var progress = 0.0
    var paused = false
    /// The app is on screen. Kept here because a running task only ever sees the view's first copy of scenePhase.
    var awake = true
    /// The page being left, and where the new one opens from
    var before: Page?
    var origin = UnitPoint.bottomTrailing
    var opened = 1.0

    init(_ pages: [Page]) {
        self.pages = pages
        if let p = Shot.page.flatMap(Page.init), let i = pages.firstIndex(of: p) { index = i }
    }
    var page: Page { pages[index] }

    func go(_ by: Int, from: UnitPoint = .trailing) {
        let to = index + by
        guard pages.indices.contains(to) else { progress = 0; return }
        before = page
        origin = from
        opened = 0
        progress = 0
        withAnimation(.spring(duration: 0.55, bounce: 0.12)) { index = to }
        withAnimation(.timingCurve(0.3, 0, 0.1, 1, duration: 0.75)) { opened = 1 }
    }
}

struct StoryView: View {
    let recap: Recap
    let close: () -> Void
    @State private var player: Player
    @State private var down: Date?
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var phase

    init(recap: Recap, close: @escaping () -> Void) {
        self.recap = recap
        self.close = close
        _player = State(initialValue: Player(Page.pages(for: recap)))
    }

    var body: some View {
        GeometryReader { g in
            ZStack {
                if let b = player.before { Backdrop(room: b.room) }
                Backdrop(room: player.page.room)
                    .id(player.page)
                    .transition(.identity)
                    .clipShape(Iris(open: player.opened, from: player.origin))
                    .ignoresSafeArea()
                touch(g.size)
                PageView(page: player.page, recap: recap, player: player, close: close)
                    .id(player.page)
                    .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.4).delay(0.2)),
                                            removal: .opacity.combined(with: .scale(scale: 1.12)).animation(.easeIn(duration: 0.2))))
                    .foregroundStyle(player.page.room.ink)
                    .padding(.top, 54)
                VStack(spacing: 0) { top; Spacer() }
            }
        }
        .background(.black)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: player.index)
        .onChange(of: phase, initial: true) { _, p in player.awake = p != .background }
        .task(id: player.index) { await run() }
        .accessibilityAction(named: "Next") { player.go(1) }
        .accessibilityAction(named: "Back") { player.go(-1, from: .leading) }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private var top: some View {
        VStack(spacing: 10) {
            Bars(player: player)
            HStack {
                Text(recap.source == Demo.name ? "MADE-UP NUMBERS" : "2026 WRAPPED").font(.wide(11))
                Spacer()
                Button(action: close) { Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).frame(width: 36, height: 36) }
                    .glassEffect(.clear.interactive(), in: .circle)
                    .frame(width: 44, height: 44).contentShape(.rect)
                    .accessibilityLabel("Close")
            }
        }
        .foregroundStyle(player.page.room.ink)
        .padding(.horizontal, 16).padding(.top, 8)
    }

    /// Tap the right side to go on, the left to go back, hold to stop the clock, pull down to leave
    private func touch(_ size: CGSize) -> some View {
        Color.clear.contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in if down == nil { down = .now; player.paused = true } }
                .onEnded { v in
                    let held = down.map { Date.now.timeIntervalSince($0) } ?? 0
                    down = nil
                    player.paused = false
                    let at = UnitPoint(x: v.location.x / size.width, y: v.location.y / size.height)
                    if v.translation.height > 110, abs(v.translation.width) < 90 { close() }
                    else if v.translation.width < -50 { player.go(1, from: at) }
                    else if v.translation.width > 50 { player.go(-1, from: at) }
                    else if held < 0.3 { v.location.x < size.width * 0.3 ? player.go(-1, from: at) : player.go(1, from: at) }
                })
            .accessibilityHidden(true)
    }

    private func run() async {
        guard let total = player.page.seconds, !still, !voiceOver, !Shot.on else { return }
        let tick = 1.0 / 30
        while !Task.isCancelled, player.progress < 1 {
            try? await Task.sleep(for: .seconds(tick))
            if !player.paused, player.awake { player.progress += tick / total }
        }
        if !Task.isCancelled { player.go(1, from: .bottomTrailing) }
    }
}

private struct Bars: View {
    let player: Player
    var body: some View {
        HStack(spacing: 4) {
            ForEach(player.pages.indices, id: \.self) { i in
                GeometryReader { g in
                    let full = i < player.index || (i == player.index && player.page.seconds == nil)
                    ZStack(alignment: .leading) {
                        Capsule().fill(player.page.room.ink.opacity(0.28))
                        Capsule().fill(player.page.room.ink)
                            .frame(width: g.size.width * (full ? 1 : i == player.index ? min(1, player.progress) : 0))
                    }
                }
            }
        }
        .frame(height: 3.5)
        .accessibilityElement()
        .accessibilityLabel("Page \(player.index + 1) of \(player.pages.count)")
    }
}

/// A circle that opens from where you tapped until it covers the screen
private struct Iris: Shape {
    var open: Double
    let from: UnitPoint
    var animatableData: Double { get { open } set { open = newValue } }
    func path(in r: CGRect) -> Path {
        if open >= 1 { return Path(r) }
        let c = CGPoint(x: r.minX + from.x * r.width, y: r.minY + from.y * r.height)
        let far = hypot(max(c.x - r.minX, r.maxX - c.x), max(c.y - r.minY, r.maxY - c.y))
        return Path(ellipseIn: CGRect(x: c.x, y: c.y, width: 0, height: 0).insetBy(dx: -far * open, dy: -far * open))
    }
}
