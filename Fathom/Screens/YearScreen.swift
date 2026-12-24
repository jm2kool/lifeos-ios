import SwiftUI

extension Store {
    /// The year there is to tell, if there have been a few dives.
    var tellsYear: Bool { Year.pick(sea.log, now: now, calendar: .current).any }

    func year(at date: Date) -> Year {
        let which = Year.pick(sea.log, now: date, calendar: .current).number
        return Year(which, log: sea.log, blocks: blocks, subjects: subjects, title: { self.title($0) }, now: date, calendar: .current)
    }
}

extension Year {
    var heading: String { number == nil ? "Your time in the deep" : "Your year in the deep" }
    var span: String { number.map { soFar ? "\(String($0)), so far" : String($0) } ?? "Everything so far" }

    /// What a page says: a label, something big, and a line or two under it. `count` is the number that counts up.
    struct Telling { var label: String, big: String, count: Int?, unit = "", lines: [String] }

    func words(_ p: Page) -> Telling {
        switch p {
        case .hours:
            let few = seconds < 7_200
            return Telling(label: "\(heading) · \(span)", big: "", count: few ? max(1, seconds / 60) : seconds / 3_600, unit: few ? "minutes" : "hours",
                         lines: ["\(dives == 1 ? "One dive" : "\(dives.formatted()) dives"), all of it focused.", Year.films(seconds)])
        case .reached:
            let before = reached - sunk
            var lines = ["That's \(Year.compared(reached))."]
            if before > 0, number != nil { lines.append("\(sunk.formatted()) m of it \(soFar ? "this year" : "in \(String(number ?? 0))").") }
            return Telling(label: before > 0 ? "It adds up to" : "All together", big: "", count: reached, unit: "m",
                         lines: lines)
        case .deepest:
            guard let d = deepest else { return Telling(label: "", big: "", count: nil, lines: []) }
            var lines = ["\(d.title), \(d.startedAt.formatted(.dateTime.day().month(.wide))). \(Words.minutes(d.minutes)) down."]
            if let l = longest, l.id != d.id, l.minutes > d.minutes { lines.append("The longest was \(Words.minutes(l.minutes)), on \(l.title).") }
            return Telling(label: "Deepest dive", big: "", count: d.metres, unit: "m", lines: lines)
        case .stray:
            guard let s = stray else { return Telling(label: "", big: "", count: nil, lines: []) }
            let times = s.pushes <= 1 ? "Put off once" : s.pushes == 2 ? "Put off twice" : "Put off \(s.pushes) times"
            return Telling(label: "Most stubborn stray", big: s.name, count: nil, lines: ["\(times), for \(s.title).", s.tamed ? "Then you did it anyway. It's been insufferable since." : "Still at large, and very pleased to be mentioned."])
        case .subject:
            guard let f = favourite else { return Telling(label: "", big: "", count: nil, lines: []) }
            let part = Int((f.share * 100).rounded()), whole = (number == nil ? "everything" : "the year") + (soFar ? " so far" : "")
            let share = part >= 100 ? "all of it" : "\(max(1, part))% of \(whole)"
            return Telling(label: "Favourite subject", big: f.name, count: nil, lines: ["\(Words.minutes(f.seconds / 60)), which is \(share).", "At least, that's what the hours say."])
        case .animals:
            guard let s = star else { return Telling(label: "", big: "", count: nil, lines: []) }
            return Telling(label: met.count == 1 ? "Somebody turned up" : "\(met.count) kinds of animal turned up", big: s.name, count: nil, lines: [met.count == 1 ? s.fact : "Nobody you met lives deeper. \(s.fact)"])
        case .when:
            guard let w = when else { return Telling(label: "", big: "", count: nil, lines: []) }
            let part = w.part.map { ["Mornings", "Afternoons", "Evenings", "Late nights"][Rhythm.Part.allCases.firstIndex(of: $0) ?? 0] }
            let split = "\(w.dives) of \(dives) dives began then."
            if w.monthly {
                let suited: [String] = part.map { ["\($0) suited you. \(split)"] } ?? []
                return Telling(label: "Your best month", big: w.bars[w.best].name, count: nil, lines: suited + [fact])
            }
            return Telling(label: "Your time of day", big: part ?? "", count: nil, lines: [split, fact])
        case .poster:
            return Telling(label: heading, big: span, count: nil, lines: summary.map { "\($0.0): \($0.1)." })
        }
    }

    /// The poster's few facts.
    var summary: [(String, String)] {
        var out: [(String, String)] = [("Focused", Words.minutes(seconds / 60)), (dives == 1 ? "Dive" : "Dives", dives.formatted()), ("Depth reached", "\(reached.formatted()) m")]
        if let d = deepest { out.append(("Deepest dive", "\(d.metres.formatted()) m")) }
        if let f = favourite { out.append(("Favourite", f.name)) }
        if let s = stray { out.append(("Most stubborn", s.name)) }
        return out
    }
}

/// Which page it's on and how far through. Kept apart so that only the bars redraw as it runs.
@MainActor @Observable
final class Reel {
    var page = 0
    var done = 0.0
    var held = false
}

/// The year, a page at a time, each one deeper than the last. It turns its own pages; tap either side to turn them yourself,
/// and hold to stop it.
struct YearScreen: View {
    @Environment(Store.self) private var store
    @State private var scene: YearScene?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let scene { YearStory(scene: scene) }
        }
        // Worked out once: it's a story, and it shouldn't change halfway.
        .onAppear { if scene == nil { scene = YearScene(store.year(at: Date())) } }
    }
}

private struct YearStory: View {
    let scene: YearScene
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.accessibilityVoiceOverEnabled) private var spoken
    @Environment(\.scenePhase) private var phase
    @State private var reel = Reel()
    @State private var pressed: Date?
    @State private var picture: UIImage?
    @GestureState private var touching = false
    private static let long = 7.0

    private var page: Year.Page { scene.pages[reel.page] }
    /// Nobody is hurried who asked for less motion or is listening.
    private var turns: Bool { !calm && !spoken && page != .poster && phase == .active }

    var body: some View {
        ZStack(alignment: .top) {
            water
            touch
            story
            if page == .poster { ending.transition(.opacity) }
            top
        }
        .animation(.easeInOut(duration: calm ? 0.5 : 0.35), value: reel.page)
        .sensoryFeedback(.selection, trigger: reel.page)
        .task(id: "\(reel.page) \(turns)") { await run() }
        .task { picture = poster() }
        .statusBarHidden()
    }

    // MARK: Turning pages

    private func run() async {
        guard turns else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(33))
            guard !Task.isCancelled else { return }
            if !reel.held { reel.done += 0.033 / Self.long }
            if reel.done >= 1 { return turn(1) }
        }
    }

    private func turn(_ by: Int) {
        let to = reel.page + by
        guard scene.pages.indices.contains(to) else { if by < 0 { reel.done = 0 }; return }
        reel.done = 0
        reel.page = to
        scene.show(to)
        if spoken { UIAccessibility.post(notification: .screenChanged, argument: nil) }
    }

    private var touch: some View {
        GeometryReader { g in
            Color.clear.contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .updating($touching) { _, s, _ in s = true }
                        .onChanged { _ in if pressed == nil { pressed = Date(); reel.held = true } }
                        .onEnded { d in
                            let quick = pressed.map { Date().timeIntervalSince($0) < 0.3 } ?? false
                            if d.translation.height > 110 { dismiss() }
                            else if quick, hypot(d.translation.width, d.translation.height) < 14 { turn(d.location.x < g.size.width * 0.32 ? -1 : 1) }
                            letGo()
                        }
                )
        }
        .ignoresSafeArea()
        .onChange(of: touching) { _, on in if !on { letGo() } }
        .accessibilityHidden(true)
    }

    private func letGo() {
        pressed = nil
        reel.held = false
    }

    // MARK: What you see

    private var water: some View {
        TimelineView(.animation(minimumInterval: calm ? 1 / 30 : 1 / 60, paused: phase != .active)) { tl in
            Canvas(opaque: true) { c, size in
                scene.size = Pt(size.width, size.height)
                scene.calm = calm
                scene.advance(to: tl.date.timeIntervalSinceReferenceDate)
                scene.draw(Brush(CanvasPen(c)))
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var top: some View {
        HStack(spacing: 12) {
            YearBars(reel: reel, count: scene.pages.count)
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.foam).frame(width: 44, height: 44).contentShape(Circle())
            }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
            .accessibilityLabel("Close").accessibilityIdentifier("year-close")
        }
        .padding(.horizontal, 18).padding(.top, 6)
    }

    @ViewBuilder private var story: some View {
        let p = page
        ZStack(alignment: .top) {
            if p != .poster {
                YearWords(words: scene.year.words(p), calm: calm).id(p).transition(.opacity)
                if p == .when, let w = scene.year.when { hangers(w).transition(.opacity) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel(spokenWords)
        .accessibilityAction(named: "Next page") { turn(1) }
        .accessibilityAction(named: "Previous page") { turn(-1) }
        .accessibilityIdentifier("year-\(p.rawValue)")
    }

    private var spokenWords: String {
        let w = scene.year.words(page)
        let big = w.count.map { "\($0.formatted()) \(w.unit == "m" ? "metres" : w.unit)" } ?? w.big
        return ([w.label, big] + w.lines).filter { !$0.isEmpty }.joined(separator: ". ")
    }

    /// The names above the strings.
    private func hangers(_ w: Year.When) -> some View {
        GeometryReader { g in
            ForEach(Array(w.bars.enumerated()), id: \.offset) { i, bar in
                Text(w.monthly ? String(bar.name.prefix(1)) : Voice.part(Rhythm.Part(rawValue: bar.name) ?? .night)).font(.caption2.weight(.semibold))
                    .foregroundStyle(i == w.best ? Color.lamp : .haze)
                    .position(x: g.size.width * (0.08 + 0.84 * (CGFloat(i) + 0.5) / CGFloat(w.bars.count)), y: g.size.height * CGFloat(YearScene.hangs) - 11)
            }
        }
        .ignoresSafeArea()
    }

    // MARK: The last page

    private var ending: some View {
        VStack(spacing: 18) {
            Group {
                if let picture {
                    Image(uiImage: picture).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 26))
                        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.white.opacity(0.18), lineWidth: 0.8))
                        .shadow(color: Color(hex: "#3BA7D6").opacity(0.35), radius: 34)
                } else { Color.clear }
            }
            .frame(maxHeight: .infinity)
            .allowsHitTesting(false).accessibilityHidden(true)
            HStack(spacing: 12) {
                Button { turn(-reel.page) } label: {
                    Image(systemName: "arrow.counterclockwise").font(.system(size: 18, weight: .medium)).foregroundStyle(Color.foam).frame(width: 56, height: 56).contentShape(Circle())
                }
                .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle()).accessibilityLabel("From the top")
                if let picture { share(Image(uiImage: picture)) }
            }
        }
        .padding(.horizontal, 26).padding(.top, 66).padding(.bottom, 14)
    }

    private func share(_ image: Image) -> some View {
        ShareLink(item: image, preview: SharePreview(scene.year.heading, image: image)) {
            Label("Share the picture", systemImage: "square.and.arrow.up").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color(hex: "#241503"))
                .frame(maxWidth: .infinity, minHeight: 56).contentShape(Capsule())
        }
        .buttonStyle(.plain).lampGlass().accessibilityIdentifier("year-share")
    }

    private func poster() -> UIImage? {
        let r = ImageRenderer(content: YearPoster(year: scene.year).environment(\.colorScheme, .dark))
        r.scale = 3
        r.isOpaque = true
        return r.uiImage
    }
}

/// How far through it is, a bar for each page.
private struct YearBars: View {
    var reel: Reel
    var count: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { i in
                let full: Double = i < reel.page || (i == count - 1 && reel.page == i) ? 1.0 : i == reel.page ? min(1, reel.done) : 0
                Capsule().fill(Color.white.opacity(i == reel.page ? 0.34 : 0.22))
                    .overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(Color.foam).frame(width: g.size.width * CGFloat(full)) } }
                    .frame(height: 3)
            }
        }
        .accessibilityElement().accessibilityLabel("Page \(reel.page + 1) of \(count)")
    }
}

private struct YearWords: View {
    var words: Year.Telling
    var calm: Bool
    @State private var shown = 0
    @State private var here = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(words.label).label(.foam.opacity(0.8)).fixedSize(horizontal: false, vertical: true)
            if words.count != nil {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(shown, format: .number).font(.dial(72, .thin)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.5)
                    Text(words.unit).font(.dial(20)).foregroundStyle(Color.haze)
                }
            } else {
                Text(words.big).font(.story(48, .medium)).foregroundStyle(Color.foam).lineLimit(2).minimumScaleFactor(0.6)
            }
            ForEach(Array(words.lines.enumerated()), id: \.offset) { i, line in
                Text(line).font(.story(i == 0 ? 20 : 18)).foregroundStyle(i == 0 ? Color.foam : .foam.opacity(0.75)).lineLimit(4).minimumScaleFactor(0.8)
                    .opacity(here ? 1 : 0).offset(y: here || calm ? 0 : 10)
                    .animation(.easeOut(duration: 0.6).delay(calm ? 0 : 0.7 + Double(i) * 0.6), value: here)
            }
        }
        .shadow(color: .black.opacity(0.45), radius: 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 28).padding(.top, 78)
        .task {
            here = true
            guard let to = words.count else { return }
            guard !calm else { shown = to; return }
            for i in 1...45 {
                try? await Task.sleep(for: .milliseconds(33))
                if Task.isCancelled { return }
                shown = Int((Double(to) * (1 - pow(1 - Double(i) / 45, 3))).rounded())
            }
        }
    }
}

/// The picture that gets shared. No names on it but the stray's.
private struct YearPoster: View {
    var year: Year

    var body: some View {
        ZStack(alignment: .top) {
            Canvas(opaque: true) { c, size in YearScene.poster(Brush(CanvasPen(c)), Pt(size.width, size.height), year) }
            VStack(spacing: 3) {
                Text(year.heading).font(.system(size: 25, weight: .medium, design: .serif))
                Text(year.span).font(.system(size: 13, weight: .semibold)).tracking(1).opacity(0.85)
            }
            .foregroundStyle(Color.white).shadow(color: .black.opacity(0.35), radius: 6).padding(.top, 26)
            VStack(spacing: 16) {
                ForEach(0..<((facts.count + 1) / 2), id: \.self) { row in
                    HStack(alignment: .top, spacing: 14) {
                        fact(facts[row * 2])
                        if row * 2 + 1 < facts.count { fact(facts[row * 2 + 1]) } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.horizontal, 30).padding(.bottom, 50)
            Text("Fathom").font(.system(size: 12, weight: .medium, design: .serif)).foregroundStyle(Color.haze.opacity(0.8))
                .frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 20)
        }
        .frame(width: 360, height: 640)
    }

    private var facts: [(String, String)] { year.summary }

    private func fact(_ f: (String, String)) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(f.0).font(.system(size: 11, weight: .medium)).foregroundStyle(Color.haze)
            Text(f.1).font(.system(size: 21, weight: .medium, design: .serif)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: Ways in

/// In the logbook, once there's something to tell.
struct YearRow: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store

    var body: some View {
        if store.tellsYear {
            let which = Year.pick(store.sea.log, now: store.now, calendar: .current).number, soFar = Year.running(which, now: store.now, calendar: .current)
            Button { Feel.tick(); ship.showsYear = true } label: {
                HStack(spacing: 8) {
                    Text(which == nil ? "Your time in the deep" : "Your year in the deep\(soFar ? ", so far" : "")").font(.story(18)).foregroundStyle(Color.foam)
                    Spacer()
                    Image(systemName: "play.fill").font(.system(size: 12)).foregroundStyle(Color.lamp)
                }
                .padding(.horizontal, 18).frame(maxWidth: .infinity, minHeight: 50).contentShape(Rectangle())
            }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 20))
            .padding(.horizontal, 22).padding(.bottom, 24)
            .accessibilityIdentifier("year")
        }
    }
}

/// Once, around New Year. Opened or waved away, it doesn't come back.
struct YearNotice: View {
    @Environment(Ship.self) private var ship
    var done: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            NoticeLine(symbol: "sparkles", color: .lamp, text: "Your year in the deep is ready.", button: "Watch", id: "year-notice") { done(); ship.showsYear = true }
            Button { Feel.tick(); done() } label: {
                Image(systemName: "xmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
            }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle()).accessibilityLabel("No thanks")
        }
    }
}
