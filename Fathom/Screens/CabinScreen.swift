import SwiftUI

/// Inside the sub. Tap the floor and you walk there, hold and you follow the finger, and most things answer when they're touched.
struct CabinScreen: View {
    /// The dive whose break this is, spent in the aquarium. There's no way out but the end of it.
    var rests: UUID?
    /// Somebody's card is up, so whatever is written over the room steps aside.
    var reading: Binding<Bool> = .constant(false)
    /// How you've settled down, said up under the clock instead of on top of you.
    var telling: Binding<String?> = .constant(nil)
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var calm
    @AppStorage("greetedAboard") private var greeted = false
    @AppStorage("greetedDecks") private var greetedDecks = false
    @State private var deck = CabinDecks.home
    @State private var note: Line?
    @State private var card: AnimalCard?
    @State private var start: Pt?
    @State private var finger = Pt.zero
    @State private var leading = false
    @State private var hold: Task<Void, Never>?
    @GestureState private var touching = false

    /// A line at the bottom about something you touched.
    struct Line: Identifiable, Equatable {
        let id = UUID()
        var key: String?
        var name: String
        var line: String
        var small: String?
        var long = 5.0
    }

    private var resting: Bool { rests != nil }
    private var here: Bool { resting || ship.within }

    var body: some View {
        ZStack {
            room
                .gesture(walking)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Inside the sub")
                .accessibilityChildren { contents }
            VStack {
                if !resting { HStack {
                    Button { ship.goAshore() } label: {
                        Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.foam).frame(width: 44, height: 44).contentShape(Circle())
                    }
                    .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("Back outside").accessibilityIdentifier("ashore")
                    Spacer()
                } }
                Spacer()
                if let n = note, card == nil { NoteView(note: n).transition(.move(edge: .bottom).combined(with: .opacity)).id(n.id) }
            }
            .padding(.horizontal, 18).padding(.top, 4).padding(.bottom, 10)
            .opacity(here ? 1 : 0)
            .animation(.smooth(duration: 0.3), value: ship.within)
            if let c = card {
                Color.black.opacity(0.45).ignoresSafeArea().contentShape(Rectangle()).onTapGesture { close() }.transition(.opacity).accessibilityHidden(true)
                CreatureCard(card: c, close: close) { breathe(c) }.padding(.horizontal, 20).transition(.scale(scale: 0.92).combined(with: .opacity))
            }
        }
        .accessibilityAction(.escape) { if card != nil { close() } else if !resting { ship.goAshore() } }
        .task(id: note?.id) {
            guard let n = note else { return }
            try? await Task.sleep(for: .seconds(n.long))
            guard !Task.isCancelled else { return }
            withAnimation(.smooth) { if note?.id == n.id { note = nil } }
        }
        .onChange(of: touching) { _, on in if !on { letGo() } }
        .onChange(of: store.finds) { ship.stock() }
        .onChange(of: store.sea) { ship.stock() }
        .onChange(of: store.book.purchases) { ship.stock() }
        .onChange(of: ship.within) { _, on in if on { greet() } }
        .onChange(of: card == nil) { _, none in withAnimation(.smooth(duration: 0.3)) { reading.wrappedValue = !none } }
        .onChange(of: rests) { settle() }
        .onAppear(perform: listen)
        .onDisappear {
            letGo()
            ship.cabin.found = nil; ship.cabin.empty = nil; ship.cabin.stepped = nil
            ship.cabin.used = nil; ship.cabin.climbed = nil; ship.cabin.settled = nil
        }
    }

    private var room: some View {
        TimelineView(.animation(minimumInterval: calm ? 1 / 30 : 1 / 60, paused: phase == .background || ship.calming != nil || ship.showsShop || ship.showsWardrobe)) { tl in
            let now = tl.date.timeIntervalSinceReferenceDate
            let way = resting ? Hatch.Moment(p: 1, calm: calm) : ship.hatch.at(now)
            Canvas(opaque: true) { c, size in
                let cabin = ship.cabin
                cabin.size = Pt(size.width, size.height)
                cabin.calm = calm
                cabin.inside = way.inside
                cabin.advance(to: now)
                guard way.cabin > 0 else { return }
                cabin.draw(Brush(CanvasPen(c)))
            }
            .opacity(way.cabin)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
    }

    // MARK: Touching

    private var walking: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($touching) { _, s, _ in s = true }
            .onChanged { g in
                guard here else { return }
                finger = Pt(g.location.x, g.location.y)
                if start == nil {
                    start = finger
                    hold = Task {
                        try? await Task.sleep(for: .milliseconds(260))
                        if !Task.isCancelled { lead() }
                    }
                }
                if leading { ship.cabin.steer(finger) } else if let s = start, (finger - s).length > 14 { lead() }
            }
            .onEnded { _ in
                if let s = start, !leading { touch(s) }
                letGo()
            }
    }

    private func lead() {
        guard start != nil else { return }
        leading = true
        ship.cabin.steer(finger)
    }

    private func letGo() {
        hold?.cancel()
        hold = nil
        if leading { ship.cabin.steer(nil) }
        leading = false
        start = nil
    }

    private func touch(_ p: Pt) {
        switch ship.cabin.tap(p) {
        case .guest(let id): meet(id)
        case .furniture(let key): about(key)
        case .trinket(let id): remember(id)
        case .spot, .floor, .gadget, .ladder: withAnimation(.smooth) { note = nil }
        }
    }

    private func say(_ n: Line) { withAnimation(.smooth(duration: 0.35)) { note = n } }

    private func about(_ key: String) {
        guard let t = Thing.named(key) else { return }
        if key == "cat" { Feel.purr() } else { Feel.tap(0.6) }
        say(Line(key: key == "lights" || key == "rug" ? nil : key, name: t.name, line: t.line))
    }

    /// Something on a shelf, and where it came from.
    private func remember(_ id: String) {
        if let l = Light.all(store.book.sessions).first(where: { $0.id.uuidString == id }) {
            Feel.tap(0.6)
            let day = Words.day(l.at), long = Words.minutes(l.seconds / 60)
            return say(Line(name: l.name, line: "It followed you for \(long) with nothing holding you.", small: "\(l.kind) · \(day)"))
        }
        guard let f = Thing.found(store.finds).first(where: { $0.find.id.uuidString == id }) else { return }
        Feel.tap(0.6)
        let day = Words.day(f.find.at)
        let test = store.book.exams.first { $0.id == f.find.testId }?.title
        say(Line(key: f.thing.key, name: f.thing.name, line: f.thing.line, small: f.find.kind == .keepsake ? "From \(test ?? "an old test") · \(day)" : "Found aboard · \(day)"))
    }

    private func meet(_ id: String) {
        guard let c = AnimalCard(id, store) else { return }
        Feel.tap(0.8)
        withAnimation(.spring(duration: 0.4, bounce: 0.2)) { card = c; note = nil }
    }

    private func close() { withAnimation(.smooth(duration: 0.25)) { card = nil } }

    private func breathe(_ c: AnimalCard) {
        close()
        ship.calm(with: c.kind, name: c.name)
    }

    // MARK: What the cabin says back

    private func listen() {
        // The cabin moves on while it's being drawn, so anything it says waits its turn.
        ship.cabin.found = { key in
            Task { @MainActor in
                guard let t = Thing.named(key) else { return }
                Feel.arrive()
                ship.store.found(.treasure, key)
                say(Line(key: key, name: t.name, line: t.line, small: "It's on the shelf now", long: 6.5))
            }
        }
        ship.cabin.empty = { s in
            Task { @MainActor in
                Feel.tap(0.4)
                say(Line(name: s.name, line: s.nothing, long: 3.5))
            }
        }
        ship.cabin.stepped = { Task { @MainActor in Feel.step() } }
        ship.cabin.used = { g, times in Task { @MainActor in use(g, times) } }
        ship.cabin.climbed = { d in Task { @MainActor in deck = d; Feel.latch() } }
        ship.cabin.settled = { l in Task { @MainActor in settled(l) } }
        settle()
    }

    private func settle() {
        if let id = rests { ship.settleDown(for: id) }
        deck = ship.cabin.deck
    }

    private func settled(_ l: Lounge) {
        guard resting else { return say(Line(name: "Comfortable", line: l.line, long: 4)) }
        withAnimation(.smooth) { note = nil; telling.wrappedValue = l.line }
    }

    /// You've got there and had a go on it.
    private func use(_ g: Gadget, _ times: Int) {
        switch g.move {
        case .hop, .ride, .dance: Feel.tug()
        default: Feel.tap(0.8)
        }
        switch g.opens {
        case .shop: Task { try? await Task.sleep(for: .milliseconds(550)); ship.showsShop = true }
        case .wardrobe: Task { try? await Task.sleep(for: .milliseconds(450)); ship.showsWardrobe = true }
        case nil: say(Line(name: g.name, line: g.says[(times - 1) % g.says.count], long: 4.5))
        }
    }

    private func greet() {
        guard !greeted else {
            if !greetedDecks { greetedDecks = true; say(Line(name: "The sub's grown", line: "There are ladders now. Up is the garden, a shop and a dressing room. Down is the aquarium.", long: 9)) }
            return
        }
        greeted = true
        greetedDecks = true
        let nobody = store.sea.pets.isEmpty && store.sea.met.isEmpty
        say(Line(name: "Welcome aboard", line: nobody ? "Tap the floor to walk, or hold and lead the way. The moon jelly heard the kettle. Others will come once you've met them."
            : "Tap the floor to walk and a ladder to climb. Things turn up in odd corners, so have a look in them.", long: 9))
    }

    // MARK: For VoiceOver, which can't tap on a picture

    private var contents: some View {
        VStack {
            ForEach(cards) { c in Button(c.name) { ship.cabin.poke(c.id); meet(c.id) } }
            ForEach([0, 1, 2].filter { CabinDecks.ladder(from: deck, to: $0) != nil }, id: \.self) { d in Button(d < deck ? "Up the ladder" : "Down the ladder") { ship.cabin.climb(to: d) } }
            ForEach(Gadget.on(deck, store.boughtRooms)) { g in Button(g.name) { ship.cabin.use(g.key) } }
            if deck == CabinDecks.home { treasures }
        }
    }

    @ViewBuilder private var treasures: some View {
        Group {
            ForEach(Thing.furniture(at: store.sea.reached)) { t in Button(t.name) { about(t.key) } }
            ForEach(Thing.found(store.finds), id: \.find.id) { f in Button(f.thing.name) { remember(f.find.id.uuidString) } }
            ForEach(ship.cabin.jars.map(\.light)) { l in Button("\(l.name), a light in a jar") { remember(l.id.uuidString) } }
            ForEach(spots, id: \.id) { s in Button("\(s.name). Look inside") { ship.cabin.look(in: s.id) } }
        }
    }

    private var cards: [AnimalCard] { ship.cabin.floaters.filter { $0.deck == deck }.compactMap { AnimalCard($0.guest.id, store) } }
    private var spots: [CabinSpot] { CabinSpot.all.filter { s in s.needs.flatMap(Thing.named).map { $0.from <= store.sea.reached } ?? true } }
}

/// The way in, for VoiceOver and for the first time: it sits on the sub and goes wherever the sub goes.
struct HatchDoor: View {
    @Environment(Ship.self) private var ship
    @AppStorage("beenAboard") private var been = false

    var body: some View {
        if ship.canBoard {
            TimelineView(.animation(minimumInterval: been ? 1 : 1 / 30)) { tl in place(tl.date) }
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .transition(.opacity)
        }
    }

    private func place(_ now: Date) -> some View {
        let sub = ship.world.sub, wide = ship.world.size.x, r = min(56, wide * 0.142)
        return ZStack {
            Color.clear.frame(width: r * 2, height: r * 2)
                .accessibilityElement()
                .accessibilityLabel("Go aboard").accessibilityHint("Opens the sub, so you can walk about in it")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { ship.goAboard() }
                .accessibilityIdentifier("aboard")
                .position(x: sub.x, y: sub.y)
            if !been {
                Text("Tap the sub to go inside").font(.footnote).foregroundStyle(Color.foam.opacity(0.8)).shadow(color: .black, radius: 5)
                    .fixedSize().position(x: min(wide - 90, max(90, sub.x)), y: sub.y + r * 1.25 + 17)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// One of the things aboard, drawn small.
private struct ThingView: View {
    var key: String
    var size: CGFloat

    var body: some View {
        Canvas { c, s in ThingArt.draw(Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2), scale: s.height * 0.4), key, 1.7) }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

private struct NoteView: View {
    var note: CabinScreen.Line

    var body: some View {
        HStack(spacing: 14) {
            if let k = note.key { ThingView(key: k, size: 48) }
            VStack(alignment: .leading, spacing: 3) {
                if let s = note.small { Text(s).label(.lamp) }
                Text(note.name).font(.story(20, .medium)).foregroundStyle(Color.foam)
                Text(note.line).font(.subheadline).foregroundStyle(Color.foam.opacity(0.78)).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 26))
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("cabin-note")
    }
}

// MARK: Who's who

/// Everything on somebody's title card.
struct AnimalCard: Identifiable {
    var id: String
    var kind: CreatureView.Kind
    var name: String
    var when: String
    var about: String
    var size: String?
    var home: String?
    var color: Color

    @MainActor init?(_ id: String, _ store: Store) {
        self.id = id
        if let p = store.sea.pets.first(where: { $0.id.uuidString == id }) {
            let hex = store.colorHex(p.subjectId)
            kind = .stray(StrayLook(id: p.id, stage: 3, color: hex), joy: 1)
            name = p.name
            color = Color(hex: hex)
            when = "Yours since \(Words.day(p.since))"
            let subject = store.subject(p.subjectId)?.name
            let what = p.title.isEmpty ? subject ?? "something you kept putting off" : p.title
            let of = subject.map { $0 == what ? "" : " (\($0))" } ?? ""
            let ago = p.since.formatted(.relative(presentation: .named))
            about = "Used to be \(what)\(of), \(p.stage == 1 ? "put off once" : p.stage == 2 ? "put off twice" : "put off again and again"). You did it in the end, \(ago), and \(p.name) let go of the line. Then it found the hat, and never left."
        } else if let s = Species.every.first(where: { $0.name == id }) {
            let facts = SpeciesFacts.of(s)
            kind = .species(s)
            name = s.name
            color = Color(hex: s.color)
            about = facts.about
            size = facts.size
            home = facts.home
            if let e = store.sea.log.first(where: { $0.firstSighting && $0.sighting?.name == s.name }) {
                when = "Met \(Words.day(e.session.endedAt)), \(s.sea == nil ? e.to : e.seaTo) m down\(s.sea.map { " in the \($0.name)" } ?? "")"
            } else {
                when = "Just visiting"
            }
        } else {
            return nil
        }
    }
}

private struct CreatureCard: View {
    var card: AnimalCard
    var close: () -> Void
    var breathe: () -> Void

    var body: some View {
        ViewThatFits(in: .vertical) {
            inner(168)
            inner(104)
            ScrollView { inner(104) }.scrollBounceBehavior(.basedOnSize)
        }
        .background(RoundedRectangle(cornerRadius: 34).fill(Color(hex: "#081826").opacity(0.72)))
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 34))
        .overlay(alignment: .topTrailing) {
            Button(action: close) {
                Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
            }
            .buttonStyle(.plain).padding(8)
            .accessibilityLabel("Close").accessibilityIdentifier("close-card")
        }
        .frame(maxWidth: 420)
        .padding(.vertical, 8)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private func inner(_ size: CGFloat) -> some View {
        VStack(spacing: 12) {
            CreatureView(kind: card.kind, size: size)
                .background { halo(size * 0.62) }
                .padding(.top, 14)
            VStack(spacing: 5) {
                Text(card.when).label()
                Text(card.name).font(.story(30, .medium)).foregroundStyle(Color.foam).multilineTextAlignment(.center)
            }
            Text(card.about).font(.subheadline).foregroundStyle(Color.foam.opacity(0.85)).multilineTextAlignment(.leading).lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
            if let s = card.size, let h = card.home {
                HStack(alignment: .top, spacing: 14) { bit("Size", s); bit("Lives", h) }
            }
            Button(action: breathe) {
                Text("Breathe with it").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(hex: "#241503")).frame(maxWidth: .infinity, minHeight: 54).contentShape(Capsule())
            }
            .buttonStyle(.plain).lampGlass()
            .padding(.top, 4)
            .accessibilityHint("A minute of slow breathing").accessibilityIdentifier("breathe")
        }
        .padding(20)
    }

    private func halo(_ r: CGFloat) -> some View {
        Circle().fill(RadialGradient(colors: [card.color.opacity(0.28), card.color.opacity(0)], center: .center, startRadius: 0, endRadius: r)).frame(width: r * 2, height: r * 2)
    }

    private func bit(_ name: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(name).label(.deep)
            Text(text).font(.footnote).foregroundStyle(Color.foam).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
