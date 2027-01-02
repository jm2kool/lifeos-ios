import SwiftUI

/// Down there. Very little to look at, on purpose.
struct DiveScreen: View {
    @Environment(Ship.self) private var ship
    @Environment(Captain.self) private var captain
    @State private var note: String?
    /// What there is to say, one at a time.
    @State private var lines: [String] = []
    @State private var bottle: Note?
    @State private var parked: Note?
    @State private var picking = false
    @State private var extending = false
    /// Where this sea began. When it changes you're in another one, and nothing was passed on the way.
    @State private var from: Int?
    @AppStorage("parkHint") private var hinted = false
    @Environment(Store.self) private var store

    var body: some View {
        if let d = captain.dive {
            let focused = d.focused(at: captain.now), clock = d.free ? focused : d.remaining(at: captain.now)
            ZStack {
                SeaTouch(canPlay: false).ignoresSafeArea()
                VStack(spacing: 6) {
                    if d.testId == nil { PickPill(title: d.title, color: d.subjectId == nil ? nil : store.color(d.subjectId)) { picking = true } } else { Text(d.title).font(.story(20)).foregroundStyle(Color.haze).lineLimit(1).frame(height: 44) }
                    Group {
                    Text(Words.clock(clock, up: d.free)).font(.dial(62)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.6)
                        .contentTransition(.numericText(countsDown: !d.free)).animation(.smooth(duration: 0.35), value: Int(clock))
                        .accessibilityLabel(d.free ? "\(Int(clock / 60)) minutes so far" : "\(Int(clock / 60) + 1) minutes left")
                    HStack(spacing: 6) {
                        Text("\(d.depth(at: captain.now)) m").font(.dial(17, .regular)).foregroundStyle(Color.lamp).contentTransition(.numericText())
                        Text("·").foregroundStyle(Color.deep)
                        Text(Zone.at(d.depth(at: captain.now)).name).label()
                    }
                    }
                    .allowsHitTesting(false)
                    Spacer()
                    Text(ship.writing ? " " : line(d) ?? " ").font(.story(18)).foregroundStyle(Color.haze).multilineTextAlignment(.center)
                        .id(line(d)).transition(.opacity).padding(.horizontal, 32).padding(.bottom, 18).allowsHitTesting(false)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24).padding(.top, 6)
                .shadow(color: .black.opacity(0.6), radius: 8)
                afloat
                if d.canExtend, !ship.writing { longer }
                parking
            }
            .animation(.smooth(duration: 0.8), value: line(d))
            .onChange(of: focused >= Double(Rules.shakesThemOff)) { _, off in
                guard off else { return }
                ship.updateSea()
                Feel.tug()
                say(d.strayPushes > 0 ? "Everyone's let go of the line." : "Settling in nicely.")
            }
            .onChange(of: Alerts.wanted && Alerts.every > 0 ? Int(focused / 60) / Alerts.every : 0) { was, n in
                let m = n * Alerts.every
                guard n > was, d.marked(m) else { return }
                Feel.tug()
                say("\(Words.minutes(m)) down. \(Voice.mark(d, m))")
            }
            .onChange(of: d.free ? Light.grade(Int(focused)) : 0) { was, now in
                guard now > was, let word = Light.word(now) else { return }
                Feel.bloom()
                ship.world.unleash()
                ship.updateSea()
                say(word)
            }
            .onChange(of: d.depth(at: captain.now)) { was, now in pass(was, now) }
            .onAppear {
                from = d.fromDepth
                if let away = captain.welcomeBack { back(away) }
                bottle = store.bottle(for: d.subjectId)
            }
            .task { await hint() }
            .sheet(isPresented: $picking) {
                PickSheet(current: Pick(block: d.blockId, chapter: d.chapterId, subject: d.subjectId), done: ship.onNow == nil ? nil : { ship.doneAndOn() }) { captain.aim(at: $0) }
            }
            .sheet(isPresented: $extending) { LongerSheet() }
            .onChange(of: captain.welcomeBack) { _, away in if let away { back(away) } }
        }
    }

    /// Things floating about: a note from last time, or a thought on its way.
    private var afloat: some View {
        GeometryReader { g in
            let W = g.size.width, H = g.size.height
            if let b = bottle, !ship.writing {
                FloatingBottle(note: b, width: min(320, W * 0.84), from: H * 0.36) {
                    Feel.tick()
                    withAnimation(.smooth(duration: 0.9)) { bottle = nil }
                    store.opened(b)
                }
                .id(b.id).transition(.opacity).position(x: W / 2, y: H * 0.7)
            }
            if let p = parked {
                ThoughtBubble(text: p.text, rise: H * 0.24) { if parked?.id == p.id { parked = nil } }
                    .id(p.id).position(x: W / 2, y: H * 0.62)
            }
        }
        .ignoresSafeArea()
    }

    /// Not finished yet: a bit more time, without stopping. Holding it asks how much.
    private var longer: some View {
        VStack(spacing: -1) {
            Text("+\(Rules.extra / 60)").font(.system(size: 15, weight: .semibold))
            Text("min").font(.system(size: 9, weight: .medium))
        }
        .foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
        .glassEffect(.regular.interactive(), in: Circle()).opacity(0.8)
        .onTapGesture { add() }
        .onLongPressGesture(minimumDuration: 0.4) { Feel.tick(); extending = true }
        .accessibilityElement().accessibilityAddTraits(.isButton)
        .accessibilityLabel("Add \(Rules.extra / 60) minutes").accessibilityIdentifier("extend")
        .accessibilityAction { add() }
        .accessibilityAction(named: "Choose how much") { extending = true }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .padding(.leading, 16).padding(.bottom, 14)
        .transition(.opacity)
    }

    private func add() {
        captain.extend()
        say("\(Words.minutes(Rules.extra / 60)) more. Hold it to choose, or for no limit.")
    }

    /// The small button for a thought, or the line it opens.
    @ViewBuilder private var parking: some View {
        if ship.writing {
            VStack {
                Spacer()
                ParkField { parked = ship.park() }
            }
            .transition(.opacity)
        } else {
            Button { ship.write() } label: {
                Image(systemName: "text.bubble").font(.system(size: 16, weight: .medium)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
            }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Circle()).opacity(0.8)
            .accessibilityLabel("Park a thought").accessibilityHint("It waits for you until you land").accessibilityIdentifier("park")
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.trailing, 16).padding(.bottom, 14)
            .transition(.opacity)
        }
    }

    /// Said once, on the first dive there's a quiet moment in.
    private func hint() async {
        guard !hinted else { return }
        try? await Task.sleep(for: .seconds(20))
        while !Task.isCancelled, bottle != nil || ship.writing || !lines.isEmpty || captain.dive?.phase != .down { try? await Task.sleep(for: .seconds(2)) }
        guard !Task.isCancelled, !hinted else { return }
        hinted = true
        say("Something on your mind? Swipe up to park it.")
    }

    private func line(_ d: Dive) -> String? {
        switch d.phase {
        case .paused: "Clock's stopped. Take your time."
        case .adrift: "Drifting. Tap play to go back down."
        default: note ?? (d.free ? Words.earned(d, Int(d.focused(at: captain.now))) : nil)
        }
    }

    private func back(_ away: TimeInterval) {
        captain.welcomeBack = nil
        say("Welcome back. \(Words.away(away).capitalizedFirst) away, nothing lost.")
    }

    /// Only what goes by while you're here, so opening the app again repeats nothing. After a long time with the phone locked,
    /// just the last one.
    private func pass(_ was: Int, _ now: Int) {
        if let base = captain.dive?.fromDepth, base != from { from = base; return }
        guard let l = Landmarks.passed(from: was, to: now).last else { return }
        Feel.tick()
        say("\(now - was < 9 ? "You just passed" : "On the way you passed") \(l.name), \(l.place).")
    }

    /// One after the other, never on top of each other.
    private func say(_ text: String) {
        lines.append(text)
        guard lines.count == 1 else { return }
        Task {
            while let next = lines.first {
                note = next
                try? await Task.sleep(for: .seconds(lines.count > 1 ? 6 : 9))
                note = nil
                try? await Task.sleep(for: .milliseconds(900))
                lines.removeFirst()
            }
        }
    }
}

/// How much longer, or no limit from here on.
private struct LongerSheet: View {
    @Environment(Ship.self) private var ship
    @Environment(Captain.self) private var captain
    @Environment(\.dismiss) private var dismiss
    @State private var minutes = Double(Rules.extra / 60)

    var body: some View {
        VStack(spacing: 16) {
            Text("Stay longer").label(.lamp)
            Text("+\(Words.minutes(Int(minutes)))").font(.dial(34, .regular)).foregroundStyle(Color.foam).contentTransition(.numericText(value: minutes))
            Slider(value: $minutes, in: 5...120, step: 5).tint(.lamp)
                .accessibilityLabel("How much longer").accessibilityValue(Words.minutes(Int(minutes))).accessibilityIdentifier("longer")
            Button {
                captain.letGo()
                ship.world.unleash()
                ship.updateSea()
                dismiss()
            } label: {
                Label("No limit", systemImage: "infinity").font(.subheadline.weight(.semibold)).foregroundStyle(Color.foam).padding(.horizontal, 20).frame(height: 44).contentShape(Capsule())
            }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).accessibilityIdentifier("let-go")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 26).padding(.top, 30)
        .safeAreaInset(edge: .bottom) { SheetButton(title: "Add \(Words.minutes(Int(minutes)))") { captain.extend(by: Int(minutes) * 60); dismiss() } }
        .presentationDetents([.height(340)]).presentationDragIndicator(.visible)
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
