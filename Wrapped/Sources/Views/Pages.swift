import SwiftUI

struct PageView: View {
    let page: Page
    let recap: Recap
    let player: Player
    let close: () -> Void

    var body: some View {
        switch page {
        case .intro: IntroPage(recap: recap)
        case .steps: StepsPage(recap: recap)
        case .spiral: SpiralPage(days: recap.dailySteps ?? [], year: recap.year, player: player)
        case .quiz: QuizPage(months: recap.monthlySteps ?? [], player: player)
        case .months: MonthsPage(months: recap.monthlySteps ?? [])
        case .clock: ClockPage(hours: recap.hourlySteps ?? [])
        case .sleep: SleepPage(sleep: recap.sleep ?? .init())
        case .heart: HeartPage(heart: recap.heart ?? .init(), days: recap.daysCovered)
        case .workouts: WorkoutsPage(workouts: recap.workouts ?? [])
        case .climb: ClimbPage(flights: recap.flights ?? 0)
        case .energy: EnergyPage(kcal: recap.activeKcal ?? 0)
        case .sound: SoundPage(hours: recap.headphoneHours ?? 0)
        case .records: RecordsPage(recap: recap)
        case .finale: FinalePage(recap: recap, player: player, close: close)
        }
    }
}

/// Words sit to the left and let taps through to the page
struct Words<C: View>: View {
    var spacing: CGFloat = 6
    @ViewBuilder let content: C
    var body: some View {
        VStack(alignment: .leading, spacing: spacing) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .allowsHitTesting(false)
    }
}

// MARK: Opening

struct IntroPage: View {
    let recap: Recap
    var body: some View {
        ZStack {
            GeometryReader { g in
                VStack(spacing: -g.size.height * 0.1) {
                    Text("20").rise(0)
                    Text("26").rise(1)
                }
                .font(.poster(g.size.height * 0.43))
                .foregroundStyle(Color(0x2A0430))
                .fixedSize()
                .frame(width: g.size.width, height: g.size.height * 0.76)
            }
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore).accessibilityLabel("2026")
            BubbleField(bubbles: [
                Bubble(id: 0, radius: 92, home: .init(x: 0.74, y: 0.2)), Bubble(id: 1, radius: 58, home: .init(x: 0.2, y: 0.42)),
                Bubble(id: 2, radius: 74, home: .init(x: 0.68, y: 0.55)), Bubble(id: 3, radius: 34, home: .init(x: 0.42, y: 0.12)),
                Bubble(id: 4, radius: 26, home: .init(x: 0.9, y: 0.44)), Bubble(id: 5, radius: 40, home: .init(x: 0.17, y: 0.66)),
                Bubble(id: 6, radius: 18, home: .init(x: 0.5, y: 0.36)),
            ], merge: 26) { _ in Color.clear }
            VStack {
                Spacer()
                Words {
                    Text("Your body had a year.").font(.wide(30)).rise(3)
                    Text(sub).font(.headline).opacity(0.85).rise(4)
                }
            }
            .padding(.bottom, 24)
        }
    }
    private var sub: String {
        if let d = recap.daysCovered, d < 330 { return "This is what \(d) recorded days of it look like. Throw a bubble, then tap on." }
        return "Here's what it got up to. Throw a bubble, then tap on."
    }
}

// MARK: Steps

struct StepsPage: View {
    let recap: Recap
    @State private var along = 0.0
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Words(spacing: 0) {
                Text("You took").font(.wide(24)).rise(0)
                CountUp(to: recap.totalSteps ?? 0).font(.poster(150)).padding(.top, -10).padding(.bottom, 4).rise(1)
                Text("steps.").font(.wide(24)).rise(2)
            }
            .padding(.top, 24)
            if let km = recap.distanceKm {
                let t = Facts.trip(km)
                GeometryReader { g in
                    ZStack {
                        Trail().stroke(.primary.opacity(0.22), style: .init(lineWidth: 26, lineCap: .round))
                        Trail().trim(to: along).stroke(.primary, style: .init(lineWidth: 26, lineCap: .round))
                        Trail().trim(to: along).stroke(Color(0xDCFF52), style: .init(lineWidth: 3, lineCap: .round, dash: [2, 14]))
                        Image(systemName: "figure.walk").font(.system(size: 40, weight: .bold))
                            .frame(width: 104, height: 104)
                            .glassEffect(.clear, in: .circle).overlay { Shine() }
                            .modifier(Ride(t: along, box: g.size))
                    }
                    .foregroundStyle(Color(0x07250F))
                }
                .allowsHitTesting(false)
                .padding(.vertical, 30)
                Words {
                    Text("\(Fmt.n(km)) km on foot.").font(.wide(26))
                    Text(km >= t.km
                         ? "That's \(t.from) to \(t.to)" + (km / t.km >= 1.1 ? ", \(Fmt.one(km / t.km)) times over." : ".")
                         : "That's \(Fmt.n(km / t.km * 100))% of the way from \(t.from) to \(t.to).").font(.headline)
                }
                .rise(5)
            } else { Spacer() }
        }
        .padding(.bottom, 24)
        .onAppear { withAnimation(Shot.on ? nil : .easeInOut(duration: 3.2).delay(0.7)) { along = 1 } }
    }
}

struct Trail: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX - 30, y: r.minY + r.height * 0.1))
        p.addCurve(to: CGPoint(x: r.width * 0.55, y: r.height * 0.5), control1: CGPoint(x: r.width * 1.15, y: -r.height * 0.1),
                   control2: CGPoint(x: r.width * 1.05, y: r.height * 0.5))
        p.addCurve(to: CGPoint(x: r.width * 0.76, y: r.height * 0.86), control1: CGPoint(x: -r.width * 0.1, y: r.height * 0.5),
                   control2: CGPoint(x: r.width * 0.05, y: r.height * 1.02))
        return p
    }
}
/// Carries the walker along the trail
private struct Ride: ViewModifier, Animatable {
    var t: Double
    let box: CGSize
    nonisolated var animatableData: Double { get { t } set { t = newValue } }
    func body(content: Content) -> some View {
        let p = Trail().path(in: CGRect(origin: .zero, size: box)).trimmedPath(from: 0, to: max(0.001, t)).currentPoint ?? .zero
        content.position(p)
    }
}

// MARK: Every day

/// All the year's days in a sunflower spiral, 1 January in the middle. Put a finger on it to read a day.
struct SpiralPage: View {
    let days: [Double]
    let year: Int
    let player: Player
    @State private var grown = 0.0
    @State private var picked: Int?
    @State private var finger = CGPoint.zero

    static let hues: [Color] = [0x6A8BFF, 0x5CC8FF, 0x45F0D0, 0x6BF58A, 0xC6FF4A, 0xFFE93D, 0xFFB52E, 0xFF7A33, 0xFF4B5C, 0xFF4FA8, 0xE05CFF, 0x9C6BFF].map { Color($0) }

    var body: some View {
        // read here, because a Canvas doesn't redraw for state that only it looks at
        let top = max(1, days.max() ?? 1), best = days.firstIndex(of: top) ?? 0, grown = grown, picked = picked
        VStack(spacing: 0) {
            Words {
                Text("Every day, one dot.").font(.wide(28)).rise(0)
                Text("It starts in the middle on 1 January. The bigger the dot, the further you went.").font(.subheadline).opacity(0.75).rise(1)
            }
            .padding(.top, 20)
            GeometryReader { g in
                ZStack {
                    Canvas { c, size in
                        for i in days.indices {
                            let into = min(1, max(0, grown * 1.25 - Double(i) / Double(days.count)) * 6)
                            guard into > 0 else { continue }
                            let p = spot(i, size), r = radius(days[i] / top, size) * into
                            let hue = Self.hues[Clock.month(ofDay: i, year: year)]
                            c.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                                   with: .color(hue.opacity(picked == nil || picked == i ? 1 : 0.35)))
                            if i == best {
                                let q = r + 5
                                c.stroke(Path(ellipseIn: CGRect(x: p.x - q, y: p.y - q, width: q * 2, height: q * 2)), with: .color(.white), lineWidth: 2)
                            }
                        }
                    }
                    if let i = picked {
                        VStack(spacing: 2) {
                            Text(Fmt.day(i, year: year)).font(.system(size: 13, weight: .semibold))
                            Text(Fmt.n(days[i])).font(.poster(34)).monospacedDigit()
                        }
                        .foregroundStyle(.white)
                        .frame(width: 128, height: 128)
                        .glassEffect(.regular, in: .circle).overlay { Shine() }
                        .position(x: min(g.size.width - 66, max(66, finger.x)), y: max(66, finger.y - 100))
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                    }
                }
                .contentShape(.circle)
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        player.paused = true
                        finger = v.location
                        let near = days.indices.min { far(spot($0, g.size), v.location) < far(spot($1, g.size), v.location) }
                        if near != picked { withAnimation(.snappy(duration: 0.2)) { self.picked = near } }
                    }
                    .onEnded { _ in player.paused = false; withAnimation(.smooth(duration: 0.3)) { self.picked = nil } })
            }
            .sensoryFeedback(.selection, trigger: picked)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Biggest day \(Fmt.day(best, year: year)), \(Fmt.n(top)) steps")
            HStack(spacing: 14) {
                Circle().strokeBorder(.white, lineWidth: 2).frame(width: 22, height: 22)
                    .overlay { Circle().fill(Self.hues[Clock.month(ofDay: best, year: year)]).padding(5) }
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(Fmt.n(top)) steps").font(.wide(20))
                    Text("on \(Fmt.date(Clock.iso(day: best, year: year))), your biggest day").font(.subheadline).opacity(0.8)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24).padding(.bottom, 24)
            .allowsHitTesting(false).rise(6)
        }
        .onAppear { grow() }
    }

    private func grow() {
        if Shot.on { grown = 1; return }
        Task {
            let t0 = Date.now
            while grown < 1 {
                try? await Task.sleep(for: .milliseconds(16))
                if Task.isCancelled { return }
                let t = min(1, Date.now.timeIntervalSince(t0) / 2.6)
                grown = 1 - pow(1 - t, 2)
            }
        }
    }
    private func spot(_ i: Int, _ s: CGSize) -> CGPoint {
        let a = Double(i) * 2.399963, r = sqrt((Double(i) + 0.5) / Double(max(1, days.count))) * (min(s.width, s.height) / 2 - 18)
        return CGPoint(x: s.width / 2 + cos(a) * r, y: s.height / 2 + sin(a) * r)
    }
    private func radius(_ part: Double, _ s: CGSize) -> Double { min(s.width, s.height) * (0.006 + 0.022 * sqrt(max(0, part))) }
    private func far(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
}

// MARK: Guess

struct QuizPage: View {
    let months: [Double]
    let player: Player
    @State private var choices: [Int] = []
    @State private var pick: Int?

    var body: some View {
        let best = months.firstIndex(of: months.max() ?? 0) ?? 0
        VStack(spacing: 0) {
            Words {
                Text("Quick one.").font(.wide(17)).rise(0)
                Text(pick == nil ? "Which month did you move the most?" : pick == best ? "You know yourself well." : "Not quite. It was \(Fmt.month(best)).")
                    .font(.wide(33)).contentTransition(.opacity).rise(1)
            }
            .padding(.top, 20)
            GeometryReader { g in
                let d = min(g.size.width * 0.46, g.size.height * 0.4)
                let spots = [UnitPoint(x: 0.28, y: 0.27), .init(x: 0.73, y: 0.35), .init(x: 0.26, y: 0.7), .init(x: 0.71, y: 0.79)]
                GlassEffectContainer(spacing: 14) {
                    ZStack {
                        ForEach(Array(choices.enumerated()), id: \.element) { i, m in
                            let right = pick != nil && m == best, wrong = pick == m && m != best
                            Button { choose(m) } label: {
                                Text(Fmt.month(m)).font(.wide(18)).lineLimit(1).minimumScaleFactor(0.5).padding(12)
                                    .frame(width: d, height: d).contentShape(.circle)
                            }
                            .buttonStyle(.plain)
                            .glassEffect((right ? Glass.clear.tint(Color(0xC9FF3B).opacity(0.85)) : .clear).interactive(), in: .circle)
                            .overlay { Shine() }
                            .scaleEffect(right ? 1.22 : pick != nil ? (wrong ? 0.8 : 0.66) : 1)
                            .opacity(pick != nil && !right && !wrong ? 0.55 : 1)
                            .position(x: g.size.width * spots[i].x, y: g.size.height * spots[i].y)
                            .rise(Double(i) + 2)
                        }
                    }
                }
            }
            .disabled(pick != nil)
        }
        .sensoryFeedback(trigger: pick) { _, p in p == nil ? nil : p == best ? .success : .error }
        .onAppear {
            guard choices.isEmpty else { return }
            let others = months.indices.filter { $0 != best && months[$0] > 0 }
            choices = ([best] + (Shot.on ? Array(others.prefix(3)) : Array(others.shuffled().prefix(3)))).sorted()
        }
    }
    private func choose(_ m: Int) {
        withAnimation(.spring(duration: 0.6, bounce: 0.4)) { pick = m }
        let here = player.index
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            if player.index == here { player.go(1, from: .center) }
        }
    }
}

// MARK: Months

/// Twelve glass tubes, filled to how far you went. The liquid stays level when the phone tips.
struct MonthsPage: View {
    let months: [Double]
    @State private var fill = 0.0
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let top = max(1, months.max() ?? 1), best = months.firstIndex(of: months.max() ?? 0) ?? 0
        VStack(spacing: 0) {
            Words {
                Text("\(Fmt.month(best)) was your month.").font(.wide(33)).rise(0)
                Text("\(Fmt.n(months[best])) steps poured in.").font(.headline).opacity(0.9).rise(1)
            }
            .padding(.top, 20)
            HStack(spacing: 6) {
                ForEach(months.indices, id: \.self) { i in
                    VStack(spacing: 8) {
                        Tube(level: months[i] / top * 0.92, fill: fill, seed: Double(i), hot: i == best, still: still)
                        Text(Fmt.monthLetter(i)).font(.system(size: 13, weight: .heavy)).opacity(i == best ? 1 : 0.7)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Fmt.month(i)), \(Fmt.n(months[i])) steps")
                }
            }
            .padding(.horizontal, 18).padding(.top, 30).padding(.bottom, 24)
            .allowsHitTesting(false)
        }
        .onAppear {
            Tilt.shared.start()
            if Shot.on { fill = 1 } else { withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 2.2).delay(0.3)) { fill = 1 } }
        }
        .onDisappear { Tilt.shared.stop() }
    }
}

private struct Tube: View, Animatable {
    let level: Double
    var fill: Double
    let seed: Double
    let hot: Bool
    let still: Bool
    nonisolated var animatableData: Double { get { fill } set { fill = newValue } }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { c in
            let t = c.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
            Canvas { g, s in
                let y = s.height * (1 - level * min(1, max(0, fill * 1.6 - seed * 0.05)))
                g.fill(Wave.path(s, y: y, t: t * 2 + seed, high: 3, lean: Tilt.shared.down.dx * 12),
                       with: .linearGradient(Gradient(colors: hot ? [Color(0xFFF36B), Color(0xFF8A1F)] : [.white, Color(0x9FE8FF).opacity(0.75)]),
                                             startPoint: CGPoint(x: 0, y: y), endPoint: CGPoint(x: 0, y: s.height)))
                for k in 0..<4 {
                    let f = (t * 0.16 + seed * 0.37 + Double(k) * 0.25).truncatingRemainder(dividingBy: 1)
                    let by = s.height - f * (s.height - y), r = 1.5 + Double(k % 3)
                    g.fill(Path(ellipseIn: CGRect(x: s.width * (0.25 + 0.17 * Double(k)), y: by, width: r * 2, height: r * 2)),
                           with: .color((hot ? Color.white : Color(0x1E6BFF)).opacity(0.5 * (1 - f))))
                }
            }
        }
        .clipShape(.capsule)
        .overlay { Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1) }
        .glassEffect(.clear, in: .capsule)
    }
}

enum Wave {
    static func path(_ s: CGSize, y: Double, t: Double, high: Double, lean: Double = 0, length: Double = 0) -> Path {
        var p = Path()
        let l = length > 0 ? length : max(30, s.width * 1.2)
        p.move(to: CGPoint(x: 0, y: s.height))
        for x in stride(from: 0, through: s.width + 3, by: 3) {
            p.addLine(to: CGPoint(x: x, y: y + sin(x / l * 2 * .pi + t) * high - (x / s.width - 0.5) * lean))
        }
        p.addLine(to: CGPoint(x: s.width, y: s.height))
        p.closeSubpath()
        return p
    }
}

// MARK: Time of day

struct ClockPage: View {
    let hours: [Double]
    @State private var out = 0.0
    var body: some View {
        let m = Facts.mover(hours), top = max(1, hours.max() ?? 1)
        VStack(spacing: 0) {
            Words {
                Text("You're a").font(.wide(20)).rise(0)
                Text(m.title).font(.poster(92)).lineLimit(1).minimumScaleFactor(0.5).padding(.vertical, -10).rise(1)
                Text(m.line).font(.headline).rise(2)
            }
            .padding(.top, 20)
            GeometryReader { g in
                let d = min(g.size.width - 36, g.size.height - 10), hub = d * 0.18
                ZStack {
                    ForEach(0..<24, id: \.self) { h in
                        let on = (0..<4).contains((h - m.from + 24) % 24)
                        let long = (d / 2 - hub - 22) * (0.08 + 0.92 * hours[h] / top) * out
                        Capsule().fill(on ? Color(0xFFF3B0) : .white.opacity(0.42))
                            .frame(width: d * 0.043, height: max(d * 0.043, long))
                            .offset(y: -(hub + 12 + max(d * 0.043, long) / 2))
                            .rotationEffect(.degrees(Double(h) * 15 + 7.5))
                    }
                    ForEach([0, 6, 12, 18], id: \.self) { h in
                        Text(Fmt.hour(h)).font(.system(size: 12, weight: .heavy))
                            .offset(x: sin(Double(h) * .pi / 12) * (d / 2 - 6), y: -cos(Double(h) * .pi / 12) * (d / 2 - 6)).opacity(0.85)
                    }
                    Image(systemName: m.symbol).font(.system(size: hub * 0.8, weight: .bold)).symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color(0xFFF3B0))
                        .frame(width: hub * 2, height: hub * 2)
                        .glassEffect(.clear, in: .circle).overlay { Shine() }
                }
                .frame(width: g.size.width, height: g.size.height)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            Words {
                Text("\(Fmt.n(m.share * 100))% of your steps").font(.wide(24))
                Text("came between \(Fmt.hour(m.from)) and \(Fmt.hour(m.from + 4)).").font(.headline).opacity(0.9)
            }
            .rise(5).padding(.bottom, 24)
        }
        .onAppear { if Shot.on { out = 1 } else { withAnimation(.spring(duration: 1.4, bounce: 0.3).delay(0.5)) { out = 1 } } }
    }
}

// MARK: Sleep

struct SleepPage: View {
    let sleep: Recap.Sleep
    @State private var arc = 0.0
    var body: some View {
        ZStack {
            Stars()
            VStack(spacing: 0) {
                Words {
                    Text(sleep.inBedOnly == true ? "Lights out." : "Then you slept.").font(.wide(33)).rise(0)
                    if let t = sleep.totalHours {
                        Text("\(Fmt.n(t)) hours \(sleep.inBedOnly == true ? "in bed" : "asleep"). That's \(Fmt.n(t / 24)) whole days\(sleep.nights.map { " over \(Fmt.n(Double($0))) nights" } ?? "").")
                            .font(.headline).opacity(0.9).rise(1)
                    }
                }
                .padding(.top, 20)
                GeometryReader { g in
                    let d = min(g.size.width - 60, g.size.height - 30)
                    ZStack {
                        if let b = sleep.bedtime, let w = sleep.wake {
                            let from = b / 1440, span = ((w - b + 1440).truncatingRemainder(dividingBy: 1440)) / 1440
                            Circle().stroke(.white.opacity(0.14), lineWidth: 14)
                            Circle().trim(from: 0, to: span * arc)
                                .stroke(AngularGradient(colors: [Color(0x8E7BFF), Color(0xFFB0E8)], center: .center, startAngle: .zero, endAngle: .degrees(360 * span)),
                                        style: .init(lineWidth: 14, lineCap: .round))
                                .rotationEffect(.degrees(from * 360 - 90))
                        }
                        Moon().frame(width: d * 0.5, height: d * 0.5).offset(x: d * 0.19, y: -d * 0.23)
                        VStack(spacing: 0) {
                            Text(Fmt.hours(sleep.averageHours ?? 0)).font(.poster(d * 0.26)).lineLimit(1).minimumScaleFactor(0.5)
                            Text("a night").font(.wide(15))
                        }
                        .padding(.horizontal, 18)
                        .offset(y: d * 0.09)
                        .frame(width: d * 0.78, height: d * 0.78)
                        .glassEffect(.clear.tint(Color(0x1B1160).opacity(0.5)), in: .circle).overlay { Shine() }
                    }
                    .frame(width: d, height: d)
                    .frame(width: g.size.width, height: g.size.height)
                }
                .allowsHitTesting(false)
                Words(spacing: 10) {
                    if let b = sleep.bedtime, let w = sleep.wake {
                        Text("Usually \(sleep.inBedOnly == true ? "in bed" : "asleep") by \(Fmt.time(b)), up at \(Fmt.time(w)).").font(.wide(18)).rise(4)
                    }
                    if let l = sleep.longest {
                        Text("Longest night: \(Fmt.hours(l.value)), ending \(Fmt.date(l.date)).").font(.headline).opacity(0.85).rise(5)
                    }
                }
                .padding(.bottom, 24)
            }
        }
        .onAppear { if Shot.on { arc = 1 } else { withAnimation(.easeInOut(duration: 1.8).delay(0.6)) { arc = 1 } } }
    }
}

private struct Moon: View {
    var body: some View {
        Canvas { c, s in
            let r = CGRect(origin: .zero, size: s)
            c.fill(Path(ellipseIn: r), with: .radialGradient(Gradient(colors: [Color(0xFFF6DC), Color(0xFFD9A8), Color(0xE08FC4)]),
                                                              center: CGPoint(x: s.width * 0.36, y: s.height * 0.3), startRadius: 0, endRadius: s.width * 0.75))
            for (x, y, d) in [(0.3, 0.32, 0.17), (0.62, 0.22, 0.1), (0.68, 0.56, 0.22), (0.36, 0.7, 0.13), (0.2, 0.54, 0.07), (0.52, 0.44, 0.06)] {
                c.fill(Path(ellipseIn: CGRect(x: s.width * (x - d / 2), y: s.height * (y - d / 2), width: s.width * d, height: s.height * d)),
                       with: .color(Color(0xB0608F).opacity(0.28)))
            }
        }
        .shadow(color: Color(0xFFC9A0).opacity(0.5), radius: 50)
    }
}

private struct Stars: View {
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: still)) { c in
            let t = c.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
            Canvas { g, s in
                for i in 0..<110 {
                    let k = Double(i)
                    let x = (k * 0.61803).truncatingRemainder(dividingBy: 1) * s.width, y = (k * 0.75487 + 0.1).truncatingRemainder(dividingBy: 1) * s.height
                    let r = 0.6 + (k * 0.37).truncatingRemainder(dividingBy: 1) * 1.5
                    g.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.35 + 0.35 * sin(t * 1.3 + k))))
                }
            }
        }
        .ignoresSafeArea().allowsHitTesting(false)
    }
}

// MARK: Heart

struct HeartPage: View {
    let heart: Recap.Heart
    let days: Int?
    @State private var beat = 0
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let pace = heart.resting ?? heart.average ?? 60
        VStack(spacing: 0) {
            Words(spacing: 2) {
                if let a = heart.average, let d = days, d >= 300 {
                    Text("Your heart beat about").font(.wide(20)).rise(0)
                    CountUp(to: Facts.beats(a, days: d) / 1_000_000) { "\(Fmt.one($0)) million" }.font(.poster(96)).padding(.vertical, -6).rise(1)
                    Text("times.").font(.wide(20)).rise(2)
                } else {
                    Text("Your heart kept time.").font(.wide(33)).rise(0)
                }
            }
            .padding(.top, 20)
            GeometryReader { g in
                let d = min(g.size.width * 0.74, g.size.height * 0.8)
                TimelineView(.animation(paused: still)) { c in
                    let turn = c.date.timeIntervalSinceReferenceDate * pace / 60
                    let f = still || Shot.on ? 0.3 : turn.truncatingRemainder(dividingBy: 1)
                    // two quick squeezes, then rest
                    let push = exp(-pow((f - 0.08) / 0.06, 2)) + 0.55 * exp(-pow((f - 0.3) / 0.07, 2))
                    ZStack {
                        ForEach(0..<4, id: \.self) { k in
                            let q = (Double(k) + f) / 4
                            HeartShape().stroke(.white.opacity(0.5 * (1 - q)), lineWidth: 3).frame(width: d, height: d).scaleEffect(0.95 + q * 1.1)
                        }
                        HeartShape().fill(RadialGradient(colors: [Color(0xFF8FA3), Color(0xFF1F4B)], center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: d * 0.6))
                            .frame(width: d * 0.66, height: d * 0.66).blur(radius: 6).scaleEffect(1 + push * 0.12)
                        VStack(spacing: -4) {
                            Text(Fmt.n(pace)).font(.poster(d * 0.34))
                            Text(heart.resting == nil ? "average" : "resting").font(.wide(14))
                        }
                        .offset(y: -d * 0.03)
                        .frame(width: d, height: d)
                        .glassEffect(.clear, in: HeartShape())
                        .overlay { HeartShape().stroke(LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.1), Color(0xFFB0E8).opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2) }
                        .scaleEffect(1 + push * 0.06)
                    }
                    .frame(width: g.size.width, height: g.size.height)
                    .onChange(of: Int(turn)) { beat += 1 }
                }
            }
            .allowsHitTesting(false)
            Words {
                if let p = heart.peak {
                    Text("Top speed: \(Fmt.n(p)) bpm").font(.wide(22))
                    if let d = heart.peakDate { Text("on \(Fmt.date(d)).").font(.headline).opacity(0.85) }
                } else if let a = heart.average {
                    Text("\(Fmt.n(a)) bpm on average").font(.wide(22))
                }
            }
            .rise(5).padding(.bottom, 24)
        }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.55), trigger: beat)
    }
}

struct HeartShape: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var h = Path()
        h.move(to: p(0.5, 0.95))
        h.addCurve(to: p(0.02, 0.34), control1: p(0.3, 0.8), control2: p(0.02, 0.6))
        h.addCurve(to: p(0.27, 0.07), control1: p(0.02, 0.18), control2: p(0.13, 0.07))
        h.addCurve(to: p(0.5, 0.22), control1: p(0.37, 0.07), control2: p(0.45, 0.12))
        h.addCurve(to: p(0.73, 0.07), control1: p(0.55, 0.12), control2: p(0.63, 0.07))
        h.addCurve(to: p(0.98, 0.34), control1: p(0.87, 0.07), control2: p(0.98, 0.18))
        h.addCurve(to: p(0.5, 0.95), control1: p(0.98, 0.6), control2: p(0.7, 0.8))
        h.closeSubpath()
        return h
    }
}

// MARK: Workouts

struct WorkoutsPage: View {
    let workouts: [Recap.Workout]
    var body: some View {
        let count = workouts.reduce(0) { $0 + $1.count }, top = workouts[0]
        VStack(spacing: 0) {
            Words {
                Text("You showed up").font(.wide(20)).rise(0)
                CountUp(to: Double(count)) { "\(Fmt.n($0))×" }.font(.poster(130)).padding(.vertical, -10).rise(1)
                Text("\(top.name) led the way, with \(Fmt.hours(top.minutes / 60)) in total. Tip your phone.").font(.headline).rise(2)
            }
            .padding(.top, 20)
            GeometryReader { g in
                let shown = Array(workouts.prefix(7))
                let r = Self.radii(shown.map(\.minutes), in: g.size)
                BubbleField(bubbles: shown.indices.map { Bubble(id: $0, radius: r[$0], tint: Self.tints[$0]) }, piles: true, merge: 8) { i in
                    VStack(spacing: 1) {
                        Image(systemName: WorkoutNames.symbol(shown[i].name)).font(.system(size: r[i] * 0.5, weight: .bold))
                        Text(shown[i].name).font(.system(size: max(10, r[i] * 0.21), weight: .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                        if r[i] > 50 { Text("\(shown[i].count) times").font(.system(size: max(10, r[i] * 0.17), weight: .semibold)).opacity(0.8) }
                    }
                    .padding(r[i] * 0.16)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(shown[i].name), \(shown[i].count) times, \(Fmt.hours(shown[i].minutes / 60))")
                }
            }
            .padding(.horizontal, 8)
        }
    }
    private static let tints: [Color] = [Color(0xFF3D6E).opacity(0.55), Color(0x7A3CFF).opacity(0.45), Color(0x00B8A9).opacity(0.45), Color(0x2E7BFF).opacity(0.4),
                                         Color(0xFF5E1A).opacity(0.45), Color(0xE23CC0).opacity(0.4), Color(0x36B24A).opacity(0.4)]
    /// By area, sized so the pile fills a little over half the space
    static func radii(_ m: [Double], in s: CGSize) -> [CGFloat] {
        let total = max(1, m.reduce(0, +)), room = s.width * s.height * 0.52
        return m.map { min(s.width * 0.29, max(36, sqrt(room * $0 / total / .pi))) }
    }
}

// MARK: Climbing

struct ClimbPage: View {
    let flights: Double
    @State private var up = 0.0
    var body: some View {
        let metres = flights * Facts.floor, h = Facts.height(metres)
        ZStack {
            GeometryReader { g in
                let n = 16, step = CGSize(width: g.size.width / CGFloat(n - 2), height: g.size.height * 0.5 / CGFloat(n))
                let x = 66 + (g.size.width - 140) * up
                Stairs(n: n, step: step).fill(LinearGradient(colors: [Color(0x1B4BD8), Color(0x6A2FC9)], startPoint: .top, endPoint: .bottom))
                    .mask(alignment: .leading) { Rectangle().frame(width: g.size.width * min(1, up * 1.15 + 0.05)) }
                    .ignoresSafeArea()
                Image(systemName: "figure.stairs").font(.system(size: 44, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 118, height: 118)
                    .glassEffect(.clear.tint(Color(0x2E5BFF).opacity(0.55)), in: .circle).overlay { Shine() }
                    .position(x: x, y: g.size.height - x / step.width * step.height - 66)
            }
            .allowsHitTesting(false)
            VStack {
                Words {
                    Text("You climbed").font(.wide(20)).rise(0)
                    CountUp(to: flights).font(.poster(140)).padding(.top, -10).padding(.bottom, 4).rise(1)
                    Text("floors.").font(.wide(20)).rise(2)
                    Text("Stacked up, that's about \(Fmt.n(metres)) m, or \(h.name)\(h.times >= 1.1 ? " \(Fmt.one(h.times)) times" : "").").font(.headline).padding(.top, 6).rise(3)
                }
                .padding(.top, 20)
                Spacer()
            }
        }
        .onAppear { if Shot.on { up = 1 } else { withAnimation(.easeInOut(duration: 3).delay(0.5)) { up = 1 } } }
    }
}

private struct Stairs: Shape {
    let n: Int
    let step: CGSize
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r.height + 80))
        for i in 0..<n {
            let y = r.height - CGFloat(i) * step.height
            p.addLine(to: CGPoint(x: CGFloat(i) * step.width, y: y))
            p.addLine(to: CGPoint(x: CGFloat(i + 1) * step.width, y: y))
        }
        p.addLine(to: CGPoint(x: CGFloat(n) * step.width, y: r.height + 80))
        p.closeSubpath()
        return p
    }
}

// MARK: Energy

/// The whole screen fills up, and sloshes when the phone moves
struct EnergyPage: View {
    let kcal: Double
    @State private var fill = 0.0
    var body: some View {
        ZStack {
            Tank(fill: fill).ignoresSafeArea().allowsHitTesting(false)
            BubbleField(bubbles: [
                Bubble(id: 0, radius: 62, home: .init(x: 0.78, y: 0.62)), Bubble(id: 1, radius: 36, home: .init(x: 0.24, y: 0.66)),
                Bubble(id: 2, radius: 22, home: .init(x: 0.5, y: 0.56)), Bubble(id: 3, radius: 46, home: .init(x: 0.46, y: 0.82)),
                Bubble(id: 4, radius: 16, home: .init(x: 0.12, y: 0.82)),
            ]) { _ in Color.clear }
            VStack {
                Words {
                    Text("You put out").font(.wide(20)).rise(0)
                    CountUp(to: Facts.kWh(kcal)) { "\(Fmt.n($0)) kWh" }.font(.poster(120)).padding(.vertical, -8).rise(1)
                    Text("just by moving. That would charge an iPhone from empty about \(Fmt.n((Facts.phoneCharges(kcal) / 100).rounded() * 100)) times.").font(.headline).rise(2)
                }
                .padding(.top, 20)
                Spacer()
            }
        }
        .onAppear { if Shot.on { fill = 1 } else { withAnimation(.timingCurve(0.3, 0.6, 0.2, 1, duration: 3)) { fill = 1 } } }
    }
}

private struct Tank: View, Animatable {
    var fill: Double
    nonisolated var animatableData: Double { get { fill } set { fill = newValue } }
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        TimelineView(.animation(paused: still)) { c in
            let t = c.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
            let lean = Tilt.shared.down.dx * 220
            Canvas { g, s in
                let y = s.height * (1 - 0.56 * fill)
                let layers: [(Double, Double, [Color])] = [
                    (-20, 0.9, [Color(0x0E8F5A).opacity(0.7), Color(0x04130E)]),
                    (0, 1.4, [Color(0x3DFF9A), Color(0x00B36B), Color(0x00402B)]),
                ]
                for (off, speed, colors) in layers {
                    g.fill(Wave.path(s, y: y + off, t: t * speed + off, high: 13, lean: lean, length: s.width * 0.9),
                           with: .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: 0, y: y - 20), endPoint: CGPoint(x: 0, y: s.height)))
                }
                for k in 0..<40 {
                    let d = Double(k), f = (t * (0.05 + 0.02 * (d * 0.3).truncatingRemainder(dividingBy: 1)) + d * 0.618).truncatingRemainder(dividingBy: 1)
                    let r = 1.5 + (d * 0.41).truncatingRemainder(dividingBy: 1) * 5
                    let x = (d * 0.7548).truncatingRemainder(dividingBy: 1) * s.width + sin(t + d) * 6
                    g.fill(Path(ellipseIn: CGRect(x: x, y: s.height - f * (s.height - y - 24), width: r * 2, height: r * 2)), with: .color(.white.opacity(0.4 * (1 - f))))
                }
            }
        }
    }
}

// MARK: Headphones

struct SoundPage: View {
    let hours: Double
    @State private var on = 0.0
    var body: some View {
        VStack(spacing: 0) {
            Words {
                Text("Headphones in for").font(.wide(20)).rise(0)
                CountUp(to: hours) { "\(Fmt.n($0)) hours" }.font(.poster(120)).padding(.vertical, -8).rise(1)
                Text(hours >= 48 ? "Played back to back, that's \(Fmt.one(hours / 24)) days without a break." : "The rest of the world could wait.").font(.headline).rise(2)
            }
            .padding(.top, 20)
            GeometryReader { g in
                let d = min(g.size.width - 24, g.size.height - 24)
                ZStack {
                    SoundRing(on: on, d: d)
                    Image(systemName: "headphones").font(.system(size: d * 0.22, weight: .bold))
                        .frame(width: d * 0.48, height: d * 0.48)
                        .glassEffect(.clear, in: .circle).overlay { Shine() }
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
            .padding(.bottom, 16)
        }
        .onAppear { if Shot.on { on = 1 } else { withAnimation(.spring(duration: 1.6, bounce: 0.3).delay(0.4)) { on = 1 } } }
    }
}

private struct SoundRing: View, Animatable {
    var on: Double
    let d: CGFloat
    nonisolated var animatableData: Double { get { on } set { on = newValue } }
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        TimelineView(.animation(paused: still)) { c in
            let t = still || Shot.on ? 3 : c.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
            Canvas { x, s in
                let n = 96, mid = CGPoint(x: s.width / 2, y: s.height / 2), inner = d * 0.27
                for i in 0..<n {
                    let a = Double(i) / Double(n) * 2 * .pi
                    // three slow waves added up look enough like music
                    let v = abs(sin(a * 3 + t * 2.1) * 0.5 + sin(a * 7 - t * 3.3) * 0.3 + sin(a * 13 + t * 5.2) * 0.2)
                    let long = d * (0.02 + 0.2 * v * on)
                    var p = Path()
                    p.move(to: CGPoint(x: mid.x + cos(a) * inner, y: mid.y + sin(a) * inner))
                    p.addLine(to: CGPoint(x: mid.x + cos(a) * (inner + long), y: mid.y + sin(a) * (inner + long)))
                    x.stroke(p, with: .color(Color(hue: 0.86 + 0.13 * sin(a), saturation: 0.35, brightness: 1)), style: .init(lineWidth: d * 0.011, lineCap: .round))
                }
            }
        }
    }
}

// MARK: Records

enum Records {
    struct Row: Identifiable { let id: String; let value: String; let note: String; let symbol: String }
    static func rows(_ r: Recap) -> [Row] {
        var out: [Row] = []
        if let b = r.bestDay { out.append(.init(id: "Biggest day", value: Fmt.n(b.value), note: "steps, \(Fmt.date(b.date))", symbol: "trophy.fill")) }
        if let s = r.longestStreak { out.append(.init(id: "Longest streak", value: "\(s.days) days", note: "of \(Fmt.n(s.goal)) steps or more", symbol: "flame.fill")) }
        if let d = r.dailySteps {
            let n = d.filter { $0 >= 10_000 }.count
            if n > 0 { out.append(.init(id: "10,000 club", value: "\(n) days", note: "at ten thousand or over", symbol: "star.fill")) }
        }
        if let e = r.exerciseMinutes { out.append(.init(id: "Exercise", value: Fmt.hours((e / 60).rounded()), note: "of brisk movement", symbol: "bolt.fill")) }
        if let l = r.sleep?.longest { out.append(.init(id: "Longest night", value: Fmt.hours(l.value), note: Fmt.date(l.date), symbol: "moon.zzz.fill")) }
        if let p = r.heart?.peak { out.append(.init(id: "Peak heart rate", value: "\(Fmt.n(p)) bpm", note: r.heart?.peakDate.map(Fmt.date) ?? "", symbol: "heart.fill")) }
        return Array(out.prefix(5))
    }
}

struct RecordsPage: View {
    let recap: Recap
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Words { Text("For the record books.").font(.wide(33)).rise(0) }.padding(.top, 20)
            Spacer(minLength: 16)
            VStack(spacing: 10) {
                ForEach(Array(Records.rows(recap).enumerated()), id: \.element.id) { i, r in
                    HStack(spacing: 14) {
                        Image(systemName: r.symbol).font(.system(size: 20, weight: .bold)).frame(width: 52, height: 52)
                            .glassEffect(.clear, in: .circle).overlay { Shine() }
                        VStack(alignment: .leading, spacing: 0) {
                            Text(r.id).font(.system(size: 14, weight: .bold)).opacity(0.75)
                            Text(r.value).font(.poster(44)).lineLimit(1).minimumScaleFactor(0.5).padding(.vertical, -3)
                            Text(r.note).font(.system(size: 14, weight: .semibold))
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 5)
                    .rise(Double(i) + 1)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 20)
            .allowsHitTesting(false)
            Spacer(minLength: 24)
        }
    }
}
