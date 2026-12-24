import SwiftUI

/// A test's wreck. Point the lamp, find what glints, take it home. Nothing to fail, and it's there tomorrow.
struct WreckScreen: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityVoiceOverEnabled) private var spoken
    let exam: Exam

    @State private var scene: WreckScene?
    @State private var thing: Thing?
    /// Been here before: it's lit, and this is what you took.
    @State private var before = false
    @State private var pointed = false
    @State private var stuck = false
    @State private var found = false
    @State private var leaving = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let scene { WreckView(scene: scene, title: exam.title, pointed: $pointed) { lifted() }.ignoresSafeArea() }
            words
        }
        .animation(.smooth(duration: 0.6), value: found)
        .animation(.smooth(duration: 0.6), value: leaving)
        .animation(.smooth(duration: 0.8), value: stuck)
        .statusBarHidden()
        .onAppear(perform: arrive)
        .task {
            try? await Task.sleep(for: .seconds(15))
            if !Task.isCancelled { stuck = true }
        }
    }

    // MARK: What's written

    private var words: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("The wreck of").label()
                    Text(exam.title).font(.story(25, .medium)).foregroundStyle(Color.foam).lineLimit(2).minimumScaleFactor(0.7)
                }
                .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 16)
                if !leaving {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel(before ? "Close" : "Leave it for later").accessibilityIdentifier("close-wreck")
                }
            }
            .shadow(color: .black.opacity(0.6), radius: 8)
            Spacer(minLength: 0)
            if before { taken } else if found { prize } else if !leaving { hint }
        }
        .padding(.horizontal, 22).padding(.top, 14).padding(.bottom, 18)
    }

    private var hint: some View {
        VStack(spacing: 14) {
            if !pointed {
                Text("Point the lamp with your finger. Something in there glints.").font(.story(17)).italic().foregroundStyle(Color.haze).multilineTextAlignment(.center)
                    .allowsHitTesting(false).transition(.opacity)
            }
            if stuck || spoken {
                Button { scene?.lift(); lifted() } label: {
                    Text("Find it for me").font(.subheadline.weight(.medium)).foregroundStyle(Color.foam).padding(.horizontal, 20).frame(height: 46).contentShape(Capsule())
                }
                .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
                .accessibilityIdentifier("find").transition(.opacity)
            }
        }
        .padding(.horizontal, 12).padding(.bottom, 12)
        .animation(.smooth(duration: 0.8), value: pointed)
    }

    private var prize: some View {
        VStack(spacing: 9) {
            Text("Something to keep").label(.lamp)
            Text(thing?.name ?? "").font(.story(31, .medium)).foregroundStyle(Color.foam)
            Text(thing?.line ?? "").font(.story(17)).italic().foregroundStyle(Color.haze)
            Text("For sitting it. Whatever the score.").font(.footnote).foregroundStyle(Color.haze).padding(.top, 6)
            Button(action: take) {
                Text("Take it home").font(.system(size: 18, weight: .bold)).foregroundStyle(Color(hex: "#241503")).frame(maxWidth: .infinity, minHeight: 54).contentShape(Capsule())
            }
            .buttonStyle(.plain).lampGlass().padding(.top, 18)
            .accessibilityIdentifier("keepsake")
        }
        .multilineTextAlignment(.center)
        .shadow(color: .black.opacity(0.7), radius: 10)
        .transition(.opacity)
    }

    private var taken: some View {
        HStack(spacing: 16) {
            KeepsakeView(key: thing?.key ?? "bell", size: 58)
            VStack(alignment: .leading, spacing: 4) {
                Text("You took home").label()
                Text(thing?.name ?? "").font(.story(20, .medium)).foregroundStyle(Color.foam)
                Text(thing?.line ?? "").font(.footnote).foregroundStyle(Color.haze)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 26))
        .accessibilityElement(children: .combine).accessibilityIdentifier("taken")
    }

    // MARK: What happens

    private func arrive() {
        guard scene == nil else { return }
        let t = Thing.keepsake(for: exam.id, store.finds)
        before = store.explored(exam)
        thing = t
        scene = WreckScene(test: exam.id, key: t.key, found: before)
    }

    private func lifted() {
        guard !found, !leaving else { return }
        Feel.arrive()
        Task {
            // It comes up first, and then it has a name.
            try? await Task.sleep(for: .seconds(1.3))
            found = true
        }
    }

    private func take() {
        guard let thing, !leaving else { return }
        leaving = true
        found = false
        scene?.take()
        Feel.tug()
        store.found(.keepsake, thing.key, test: exam.id)
        Task {
            try? await Task.sleep(for: .seconds(1.7))
            store.toast = .init(text: "\(thing.name) is aboard.")
            dismiss()
        }
    }
}

/// The wreck itself, moving, with the test's name on its board.
private struct WreckView: View {
    let scene: WreckScene
    let title: String
    @Binding var pointed: Bool
    var found: () -> Void
    @GestureState private var touching = false
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: calm ? 1 / 30 : 1 / 60)) { tl in
            Canvas(opaque: true) { c, size in
                scene.size = Pt(size.width, size.height)
                scene.calm = calm
                scene.advance(to: tl.date.timeIntervalSinceReferenceDate)
                scene.draw(Brush(CanvasPen(c)))
                name(c)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($touching) { _, s, _ in s = true }
                .onChanged { g in
                    let p = Pt(g.location.x, g.location.y)
                    scene.finger = p
                    if !pointed { pointed = true }
                    if scene.touch(p) { found() }
                }
                .onEnded { _ in scene.finger = nil }
        )
        .onChange(of: touching) { _, on in if !on { scene.finger = nil } }
        .accessibilityHidden(true)
    }

    private func name(_ c: GraphicsContext) {
        let p = scene.plate
        guard !title.isEmpty, p.light > 0.02 else { return }
        var g = c
        g.translateBy(x: p.at.x, y: p.at.y)
        g.rotate(by: .radians(p.angle))
        g.opacity = p.light
        let text = g.resolve(Text(title).font(.story(p.height * 0.72, .semibold)).foregroundStyle(Color(hex: "#FFF1D0")))
        let wide = text.measure(in: CGSize(width: 2_000, height: 200)).width
        let k = min(1, p.width / max(1, wide))
        g.scaleBy(x: k, y: k)
        g.draw(text, at: .zero, anchor: .center)
    }
}

/// One thing from the sub, on its own.
private struct KeepsakeView: View {
    var key: String
    var size: CGFloat

    var body: some View {
        Canvas { c, s in ThingArt.draw(Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2), scale: size * 0.42), key, 1.7) }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Next to a test that's behind you: a lamp if its wreck is waiting, or what you brought back from it.
struct WreckMark: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    let exam: Exam

    var body: some View {
        let been = store.explored(exam)
        Button { Feel.tick(); ship.explore(exam) } label: {
            Group {
                if been {
                    KeepsakeView(key: Thing.keepsake(for: exam.id, store.finds).key, size: 24)
                } else {
                    Circle().fill(Color.lamp).frame(width: 9, height: 9).shadow(color: .lamp, radius: 7).shadow(color: .lamp.opacity(0.7), radius: 3)
                }
            }
            .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(been ? "The wreck of \(exam.title), explored" : "Explore the wreck of \(exam.title)")
        .accessibilityIdentifier("wreck-\(exam.title)")
    }
}
