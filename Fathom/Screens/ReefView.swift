import SwiftUI

extension Store {
    func reefs(_ subjects: [Subject], only: Effort? = nil) -> [Reef.Patch] {
        subjects.map { Reef.patch($0, chapters(of: $0.id), tests: book.exams, only: only, at: now, .current) }
    }
}

/// Which corals have already lit up for you, so each time you go over a chapter it happens once. Only this phone needs to
/// know, and only while it's still news.
private enum Bloomed {
    private static let key = "reefBloomed"
    static func at(_ id: UUID) -> Date? { (UserDefaults.standard.dictionary(forKey: key)?[id.uuidString] as? Double).map(Date.init(timeIntervalSinceReferenceDate:)) }
    static func note(_ c: Reef.Coral) {
        guard let last = c.last else { return }
        let old = Date().addingTimeInterval(-Reef.newsFor).timeIntervalSinceReferenceDate
        var all = (UserDefaults.standard.dictionary(forKey: key) as? [String: Double] ?? [:]).filter { $0.value > old }
        all[c.id.uuidString] = last.timeIntervalSinceReferenceDate
        UserDefaults.standard.set(all, forKey: key)
    }
}

/// Going to look around the reefs, and what you decided to do there.
struct ReefVisit {
    enum Next { case open(Chapter), goOver(Chapter) }
    var on = false
    var subject: UUID?
    var coral: UUID?
    var next: Next?
}

extension View {
    /// Opens the reefs full screen. What you chose there happens once they're out of the way.
    func visitsReef(_ visit: Binding<ReefVisit>, open: @escaping (Chapter) -> Void) -> some View { modifier(ReefVisits(visit: visit, open: open)) }
}

private struct ReefVisits: ViewModifier {
    @Environment(Ship.self) private var ship
    @Binding var visit: ReefVisit
    var open: (Chapter) -> Void

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $visit.on, onDismiss: after) { ReefView(visit: $visit) }
    }

    private func after() {
        let next = visit.next
        visit = ReefVisit()
        switch next {
        case .open(let c): open(c)
        case .goOver(let c): ship.goOver(c)
        case nil: break
        }
    }
}

/// The sea floor itself: drawn at 30 a second while it's only swaying, and at 60 while you're moving along it.
private struct ReefWater: View {
    let scene: ReefScene
    var moving: Bool
    var paused: Bool
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: moving ? 1 / 60 : 1 / 30, paused: paused)) { tl in
            Canvas { c, _ in
                scene.calm = calm
                scene.advance(to: tl.date.timeIntervalSinceReferenceDate)
                scene.draw(Brush(CanvasPen(c)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The reef of the subject you're looking at, or all of them side by side, across the top of its chapters. It scrolls away
/// with them, and a tap goes and looks around.
struct ReefBand: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var phase
    var subjects: [Subject]
    var only: Effort?
    @Binding var visit: ReefVisit
    @State private var scene = ReefScene(whole: false)
    @State private var visible = true
    @State private var moving = false

    var body: some View {
        let patches = store.reefs(subjects, only: only)
        GeometryReader { g in
            let wide = lay(patches, g.size)
            ZStack {
                ReefWater(scene: scene, moving: moving, paused: !visible || visit.on || phase != .active)
                    // It has no edges: the sand just runs out.
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.86), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                ScrollView(.horizontal, showsIndicators: false) {
                    Color.clear.frame(width: wide, height: g.size.height).contentShape(Rectangle())
                        .onTapGesture(coordinateSpace: .local) { p in look(scene.coral(at: Pt(p.x, p.y)), at: p.x) }
                }
                .scrollDisabled(wide <= g.size.width + 1)
                .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.x }, action: { _, x in scene.pan = Double(x) })
                .onScrollPhaseChange { _, new in moving = new != .idle }
                if patches.allSatisfy({ $0.corals.isEmpty }) {
                    Text("Bare rock so far. Add a chapter and something grows.").font(.story(16)).foregroundStyle(Color.haze).multilineTextAlignment(.center)
                        .padding(.horizontal, 40).padding(.bottom, 30).allowsHitTesting(false)
                }
            }
        }
        .frame(height: 164)
        .onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(subjects.count == 1 ? "\(subjects[0].name) reef" : "The reefs")
        .accessibilityValue(mood(patches))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { look(nil, at: 0) }
        .accessibilityIdentifier("reef")
    }

    private func lay(_ patches: [Reef.Patch], _ size: CGSize) -> CGFloat {
        scene.seen = Bloomed.at
        scene.bloomed = Bloomed.note
        scene.show(patches, size: Pt(size.width, size.height))
        return CGFloat(scene.width)
    }

    private func look(_ coral: UUID?, at x: CGFloat) {
        Feel.tick()
        visit = ReefVisit(on: true, subject: scene.subject(at: Double(x)), coral: coral)
    }
}

/// How a reef is doing, in a few words. Dim is only ever dim.
private func mood(_ patches: [Reef.Patch]) -> String {
    let grown = patches.flatMap(\.corals).filter { $0.state != .bud }
    if patches.allSatisfy({ $0.corals.isEmpty }) { return "Bare rock, good light." }
    if grown.isEmpty { return "All in bud. They open as you get to know them." }
    let glow = grown.reduce(0) { $0 + $1.glow } / Double(grown.count)
    switch glow {
    case 0.8...: return "All lit up."
    case 0.55...: return "Glowing nicely."
    case 0.38...: return "A soft light, here and there."
    default: return "Lamps low. All of it still growing."
    }
}

/// Every reef on one long seabed. Pan along it, and tap a coral to see which chapter it is.
struct ReefView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Binding var visit: ReefVisit
    @State private var scene = ReefScene(whole: true)
    @State private var place = ScrollPosition(edge: .leading)
    @State private var here: UUID?
    @State private var picked: UUID?
    @State private var moving = false

    var body: some View {
        let patches = store.reefs(store.subjects)
        ZStack {
            Color(hex: "#030F1B").ignoresSafeArea()
            GeometryReader { g in seabed(patches, g.size) }.ignoresSafeArea()
            VStack(spacing: 0) {
                top(patches.first { $0.id == here })
                Spacer()
                if let c = store.chapter(picked), c.deletedAt == nil { card(c).id(c.id).transition(.move(edge: .bottom).combined(with: .opacity)) }
            }
            .padding(.horizontal, 16).padding(.bottom, 10)
        }
        .preferredColorScheme(.dark)
    }

    // MARK: The seabed

    private func seabed(_ patches: [Reef.Patch], _ size: CGSize) -> some View {
        let wide = lay(patches, size)
        return ZStack {
            ReefWater(scene: scene, moving: moving, paused: phase != .active)
            ScrollView(.horizontal, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    Color.clear.contentShape(Rectangle())
                        .onTapGesture(coordinateSpace: .local) { p in pick(scene.coral(at: Pt(p.x, p.y))) }
                        .accessibilityChildren { voices(patches) }
                    names(patches).allowsHitTesting(false).accessibilityHidden(true)
                }
                .frame(width: wide, height: size.height)
            }
            .scrollPosition($place)
            .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.x }, action: { _, x in moved(to: x) })
            .onScrollPhaseChange { _, new in moving = new != .idle }
        }
        .onAppear { arrive(size) }
    }

    /// The same corals as a list of buttons, for VoiceOver.
    private func voices(_ patches: [Reef.Patch]) -> some View {
        ForEach(patches) { p in
            ForEach(p.corals) { c in
                Button("\(c.name), \(p.name)") { pick(c.id) }.accessibilityIdentifier("coral-\(c.name)")
            }
        }
    }

    /// Only where there are few enough for them to fit.
    private func names(_ patches: [Reef.Patch]) -> some View {
        ForEach(patches.filter { $0.corals.count <= 5 }) { p in
            ForEach(p.corals) { c in
                if let at = scene.place(of: c.id) {
                    Text(c.name).font(.story(14)).foregroundStyle(c.id == picked ? Color.lamp : .foam.opacity(0.8)).multilineTextAlignment(.center).lineLimit(2)
                        .minimumScaleFactor(0.8).shadow(color: .black.opacity(0.6), radius: 4)
                        .frame(width: CGFloat(scene.roomForNames), height: 40, alignment: .top)
                        .position(x: CGFloat(at.x), y: CGFloat(at.y) + 32)
                }
            }
        }
    }

    private func lay(_ patches: [Reef.Patch], _ size: CGSize) -> CGFloat {
        scene.seen = Bloomed.at
        scene.bloomed = Bloomed.note
        scene.picked = picked
        scene.show(patches, size: Pt(size.width, size.height))
        return CGFloat(scene.width)
    }

    /// Begins where you tapped, or at the subject you were looking at.
    private func arrive(_ size: CGSize) {
        guard here == nil else { return }
        let half = Double(size.width) / 2
        let middle = scene.place(of: visit.coral)?.x ?? scene.reef(visit.subject).map { $0.x + min($0.width / 2, half) } ?? half
        here = visit.subject ?? store.subjects.first?.id
        picked = visit.coral
        go(to: middle, half)
    }

    private func go(to x: Double, _ half: Double) { place.scrollTo(x: CGFloat(max(0, min(scene.width - half * 2, x - half)))) }

    private func moved(to x: CGFloat) {
        scene.pan = Double(x)
        let now = scene.subject(at: Double(x) + scene.size.x / 2)
        if now != here, now != nil { withAnimation(.smooth(duration: 0.3)) { here = now } }
    }

    private func pick(_ id: UUID?) {
        guard id != picked else { return }
        if id != nil { Feel.tick() }
        withAnimation(.snappy) { picked = id }
        guard let at = scene.place(of: id) else { return }
        let half = scene.size.x / 2
        // One near the edge comes in to where you can see it.
        if abs(at.x - scene.pan - half) > half * 0.6 { withAnimation(.smooth(duration: 0.5)) { go(to: at.x, half) } }
    }

    // MARK: On the glass

    private func top(_ p: Reef.Patch?) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(p?.name ?? "The reef").font(.story(36, .medium)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.6)
                if let p { Text(mood([p])).font(.story(16)).foregroundStyle(Color.foam.opacity(0.75)).fixedSize(horizontal: false, vertical: true) }
            }
            .shadow(color: .black.opacity(0.35), radius: 8)
            .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
            .id(p?.id).transition(.opacity)
            Spacer(minLength: 12)
            Button { Feel.tick(); dismiss() } label: { Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.foam).frame(width: 44, height: 44).contentShape(Circle()) }
                .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                .accessibilityLabel("Close").accessibilityIdentifier("reef-close")
        }
        .padding(.leading, 6).padding(.top, 8)
    }

    private func card(_ c: Chapter) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(c.name).font(.story(25, .medium)).foregroundStyle(Color.foam).lineLimit(3).minimumScaleFactor(0.8).accessibilityIdentifier("reef-name")
                Text(when(c)).font(.subheadline).foregroundStyle(Color.haze).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 10) {
                if c.felt == nil { EffortKeys(chapter: c); Spacer(minLength: 0) } else {
                    key("Go over it now", "arrow.down", lit: true) { leave(.goOver(c)) }.accessibilityIdentifier("reef-go-over")
                }
                key("Open", nil, lit: false) { leave(.open(c)) }.accessibilityIdentifier("reef-open")
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 30))
    }

    private func key(_ words: String, _ symbol: String?, lit: Bool, _ tap: @escaping () -> Void) -> some View {
        Button { Feel.tick(); tap() } label: {
            HStack(spacing: 7) {
                if let symbol { Image(systemName: symbol) }
                Text(words)
            }
            .font(.subheadline.weight(.semibold)).foregroundStyle(lit ? Color(hex: "#241503") : .foam).lineLimit(1).minimumScaleFactor(0.8)
            .padding(.horizontal, 20).frame(minHeight: 46).contentShape(Capsule())
        }
        .buttonStyle(.plain).lampGlass(lit)
    }

    private func leave(_ next: ReefVisit.Next) {
        visit.next = next
        dismiss()
    }

    private func when(_ c: Chapter) -> String {
        guard c.felt != nil else { return "Still a bud. Say how hard it is and it opens." }
        if c.isUnknown { return "You don't know this one yet, so it's still a bud." }
        let n = c.daysSince(at: store.now, .current)
        let ago = n < 1 ? "Gone over today." : n == 1 ? "Gone over yesterday." : "Gone over \(n) days ago."
        guard let left = store.left(c) else { return "\(ago) \(Voice.resting(c, store.exams, at: store.now))." }
        return "\(ago) \(left > 0 ? "Again \(Words.again(left))." : "A good one to go back to.")"
    }
}
