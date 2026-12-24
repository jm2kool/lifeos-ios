import SwiftUI

/// The last test is over. Up into the sunrise, with everyone you met on the way down.
struct PartyScreen: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var calm
    let exam: Exam

    @State private var scene: PartyScene?
    @State private var up = false
    @State private var words = false
    @State private var staying = false
    @State private var tapped = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let scene {
                PartyView(scene: scene)
                    .onTapGesture(coordinateSpace: .local) { fire(Pt($0.x, $0.y)) }
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
            layer
        }
        .animation(.smooth(duration: 0.9), value: words)
        .animation(.smooth(duration: 0.6), value: staying)
        .animation(.smooth(duration: 0.6), value: tapped)
        .statusBarHidden()
        .onAppear(perform: begin)
        .task { await rise() }
    }

    private var layer: some View {
        VStack(spacing: 0) {
            if words, !staying {
                VStack(spacing: 10) {
                    Text("That was the last one.").font(.story(34, .medium)).foregroundStyle(Color.white)
                    Text(totals).font(.subheadline).foregroundStyle(Color.white.opacity(0.88))
                }
                .multilineTextAlignment(.center)
                .shadow(color: Color(hex: "#1B1440").opacity(0.7), radius: 12)
                .padding(.top, 34)
                .allowsHitTesting(false)
                .transition(.opacity)
                .accessibilityElement(children: .combine).accessibilityIdentifier("last-one")
            }
            Spacer(minLength: 0)
            if words, !staying {
                VStack(spacing: 12) {
                    Button { Feel.tap(); staying = true } label: {
                        Text("Stay a while").font(.system(size: 18, weight: .bold)).foregroundStyle(Color(hex: "#241503")).frame(maxWidth: .infinity, minHeight: 54).contentShape(Capsule())
                    }
                    .buttonStyle(.plain).lampGlass().accessibilityIdentifier("stay")
                    done
                }
                .transition(.opacity)
            } else if staying {
                VStack(spacing: 14) {
                    if !tapped { Text("Tap the sky.").font(.story(17)).italic().foregroundStyle(Color.white.opacity(0.85)).allowsHitTesting(false).transition(.opacity) }
                    done
                }
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 26).padding(.bottom, 14)
    }

    private var done: some View {
        Button { dismiss() } label: {
            Text("Done").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam).padding(.horizontal, 34).frame(minHeight: 48).contentShape(Capsule())
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
        .accessibilityIdentifier("party-done")
        .accessibilityAction(named: "Let off a firework") { scene?.fire(); Feel.tap() }
    }

    private var totals: String {
        let sat = store.exams.filter { $0.isFinished(at: store.now) }.count
        let minutes = store.book.sessions.filter { $0.deletedAt == nil }.reduce(0) { $0 + $1.focusedSeconds } / 60
        let tests = "\(sat) test\(sat == 1 ? "" : "s") sat"
        guard minutes > 0 else { return "\(tests). Look who came." }
        return "\(tests), and \(minutes < 120 ? Words.minutes(minutes) : "\(minutes / 60) hours") under the sea."
    }

    // MARK: What happens

    private func begin() {
        guard scene == nil else { return }
        let pets = store.sea.pets.map { StrayLook(id: $0.id, stage: $0.stage, color: store.colorHex($0.subjectId)) }
        scene = PartyScene(pets: pets, met: store.sea.met, depth: store.sea.reached, calm: calm)
    }

    /// Feels the way up, and lets the morning arrive before saying anything.
    private func rise() async {
        while scene?.surfaced != true {
            try? await Task.sleep(for: .milliseconds(100))
            if Task.isCancelled { return }
        }
        if !calm { Feel.dive() }
        up = true
        try? await Task.sleep(for: .seconds(calm ? 2.2 : 2.6))
        if !Task.isCancelled { words = true }
    }

    private func fire(_ p: Pt) {
        guard up, let scene, scene.fire(at: p) else { return }
        tapped = true
        Feel.tap(0.35)
        Task {
            try? await Task.sleep(for: .seconds(calm ? 0.2 : Firework.climb))
            Feel.tap(0.7)
        }
    }
}

private struct PartyView: View {
    let scene: PartyScene
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: calm ? 1 / 30 : 1 / 60)) { tl in
            Canvas(opaque: true) { c, size in
                scene.size = Pt(size.width, size.height)
                scene.advance(to: tl.date.timeIntervalSinceReferenceDate)
                scene.draw(Brush(CanvasPen(c)))
                if !scene.surfaced { gauge(c, size) }
            }
        }
        .contentShape(Rectangle())
    }

    /// The metres, running out.
    private func gauge(_ c: GraphicsContext, _ size: CGSize) {
        let text = c.resolve(Text("\(scene.metres.formatted()) m").font(.dial(34)).foregroundStyle(Color.foam))
        c.draw(text, at: CGPoint(x: size.width / 2, y: size.height * 0.2), anchor: .center)
    }
}
