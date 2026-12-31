import SwiftUI

/// The sub settles, the world answers, and there's one question at a time: is it finished, then what about your break?
struct LandingScreen: View {
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var shown = 0
    @State private var step = 0
    @State private var chest = false
    @State private var marking: Session?
    @State private var noting: NoteSheet?

    var body: some View {
        if let l = captain.landing {
            let asks = captain.dive?.asksIfDone == true, answered = captain.dive?.answer != nil
            let dollars = l.dollars, drifted = store.sea.log.first { $0.session.id == l.session.id }?.washedUp
            VStack(spacing: 0) {
                Text(Voice.arrived(l)).font(.story(29, .medium)).foregroundStyle(Color.foam).multilineTextAlignment(.center)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(shown, format: .number).font(.dial(46)).foregroundStyle(Color.lamp).contentTransition(.numericText(value: Double(shown)))
                    Text("m").font(.dial(18)).foregroundStyle(Color.haze)
                }
                .padding(.top, 8)
                HStack(spacing: 12) {
                    Text("+\(Rules.metres(seconds: l.seconds)) m for \(Words.minutes(max(1, l.seconds / 60)))")
                    if l.plunge > 0 { Text("+\(l.plunge) m plunge").foregroundStyle(Color.lamp) } else if l.onTheBell { Text("+\(l.bell) m on the bell").foregroundStyle(Color.lamp) }
                    if l.fall > 0 { Text("+\(l.fall) m free fall").foregroundStyle(Color(hex: Glow.colors[0])) }
                    if dollars > 0 {
                        HStack(spacing: 4) { SandDollar(size: 15); Text("+\(dollars)") }.foregroundStyle(Color.foam)
                            .accessibilityElement(children: .ignore).accessibilityLabel("\(dollars) sand dollar\(dollars == 1 ? "" : "s")").accessibilityIdentifier("earned-dollars")
                    }
                }
                .font(.footnote.weight(.medium)).foregroundStyle(Color.haze).lineLimit(1).minimumScaleFactor(0.75).opacity(step > 0 ? 1 : 0)
                if l.back > 0 || l.drag > 0 || l.fine > 0 {
                    VStack(spacing: 3) {
                        if l.back > 0 { Text("Back on time\(store.streak > 1 ? ", \(store.streak) in a row" : "") · +\(l.back) m · +\(Air.backMinutes) min").foregroundStyle(Color.lamp).accessibilityIdentifier("on-time") }
                        if l.drag > 0 { Text("−\(l.drag) m, sinking slowly while you owed air").foregroundStyle(Color.coral).accessibilityIdentifier("drag") }
                        if l.fine > 0 { Text("−\(l.fine) m, for moving it past the limit").foregroundStyle(Color.coral).accessibilityIdentifier("fine") }
                    }
                    .font(.footnote.weight(.medium)).lineLimit(1).minimumScaleFactor(0.75).padding(.top, 5).opacity(step > 0 ? 1 : 0)
                }
                if !l.earlier.isEmpty {
                    Text("Done on the way: \(l.earlier.map(\.title).joined(separator: ", "))").font(.footnote.weight(.medium)).foregroundStyle(Color.haze).multilineTextAlignment(.center).lineLimit(2)
                        .padding(.top, 5).opacity(step > 0 ? 1 : 0).accessibilityIdentifier("on-the-way")
                }
                GearDid(haul: l.gear, grew: l.grew).padding(.top, 7).opacity(step > 0 ? 1 : 0)
                Spacer()
                // Seen, once you've answered. Then it's about the break.
                if !answered { VStack(spacing: 7) {
                    if let light = l.light {
                        Text("\(light.kind), yours to keep").label(.lamp)
                        GlimmerText(text: light.name, font: .story(30, .medium)).padding(.bottom, l.met == nil ? 0 : 8).accessibilityIdentifier("brought-light")
                    }
                    if let s = l.met {
                        Text(l.firstTime ? "First sighting" : "Seen again").label(l.firstTime ? .lamp : .haze)
                        Text(s.name).font(.story(27, .medium)).foregroundStyle(Color(hex: s.color))
                        Text(s.fact).font(.story(16)).foregroundStyle(Color.haze).multilineTextAlignment(.center)
                    } else if l.stray == nil, l.light == nil, drifted == nil {
                        Text("Stay down fifteen minutes and something usually turns up.").font(.story(16)).foregroundStyle(Color.deep).multilineTextAlignment(.center)
                    }
                    if let id = l.stray { Text("\(Strays.name(for: id)) has let go. It's just pleased to see you now.").font(.footnote).foregroundStyle(Color.haze).multilineTextAlignment(.center).padding(.top, 6) }
                    if let drifted { DriftedIn(ware: drifted).padding(.top, 10) }
                }
                .opacity(step > 1 ? 1 : 0).offset(y: step > 1 || calm ? 0 : 14) }
                if asks {
                    Text(l.session.title).label(.deep).padding(.top, 20).opacity(step > 1 ? 1 : 0)
                } else {
                    BreakOffer(minutes: Rules.breakMinutes(seconds: l.seconds) + (l.gear?.air ?? 0)).padding(.top, 20).opacity(step > 0 ? 1 : 0)
                    HowHard().padding(.top, 14)
                    if l.session.testId != nil, let s = store.book.sessions.first(where: { $0.id == l.session.id }) {
                        Button { Feel.tick(); marking = s } label: {
                            Text(Mark.words(s.score, s.outOf) ?? "Add the score").font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp).padding(.horizontal, 18).frame(height: 44).contentShape(Capsule())
                        }
                        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).opacity(step > 0 ? 1 : 0).accessibilityIdentifier("add-score")
                    }
                    NotePills(after: l.session, open: $noting).padding(.top, 12).opacity(step > 0 ? 1 : 0)
                }
            }
            .animation(.smooth(duration: 0.5), value: asks)
            .padding(.horizontal, 30).padding(.top, 14).padding(.bottom, 20)
            .shadow(color: .black.opacity(0.7), radius: 10)
            .task {
                shown = l.from
                try? await Task.sleep(for: .milliseconds(350))
                withAnimation(.smooth(duration: 1.3)) { shown = l.to; step = 1 }
                try? await Task.sleep(for: .milliseconds(900))
                withAnimation(.smooth(duration: 0.8)) { step = 2 }
                // Whoever turned up goes first, then whatever came up with you.
                try? await Task.sleep(for: .milliseconds(1600))
                // Two sheets can't be up at once, and yours was first.
                while !l.prizes.isEmpty, noting != nil || marking != nil, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(600)) }
                if !l.prizes.isEmpty, !Task.isCancelled { chest = true }
            }
            .accessibilityElement(children: .contain)
            .sheet(item: $marking) { ScoreSheet(paper: $0) }
            .sheet(item: $noting) { NoteSheetView(sheet: $0) }
            .sheet(isPresented: $chest) { PrizeSheet(prizes: l.prizes) }
        }
    }
}

/// What your gear did, on a line of its own, and anything that got better at it.
private struct GearDid: View {
    var haul: Gear.Haul?
    var grew: [Ware]

    var body: some View {
        VStack(spacing: 4) {
            if !did.isEmpty { Text(did.joined(separator: " · ")).foregroundStyle(Color.lamp).accessibilityIdentifier("gear-did") }
            if let w = grew.first { Text(grew.count == 1 ? "\(w.name) went up a level" : "\(grew.count) pieces of gear went up a level").foregroundStyle(Color.foam) }
        }
        .font(.footnote.weight(.medium)).multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.8)
        // Whoever came by can be right behind it.
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(did.isEmpty && grew.isEmpty ? Color.clear : Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var did: [String] {
        guard let h = haul else { return [] }
        func by(_ p: [Gear.Perk], _ what: String) -> String {
            let n = h.names(p)
            return n.count == 1 ? "\(what) from \(n[0])" : "\(what) from your gear"
        }
        return [h.m > 0 ? by([.sink, .deep], "+\(h.m) m") : nil,
                h.dollars > 0 ? by([.coins], "+\(h.dollars) sand dollar\(h.dollars == 1 ? "" : "s")") : nil,
                h.air > 0 ? by([.air], "+\(h.air) min") : nil].compactMap { $0 }
            // Each stays in one piece, and lines only break between them.
            .map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }
    }
}

/// Something to wear came in on this dive.
private struct DriftedIn: View {
    @Environment(Store.self) private var store
    var ware: Ware

    var body: some View {
        let on = store.look.has(ware.key)
        HStack(spacing: 12) {
            WareIcon(ware: ware, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(ware.isRare ? "Rare find" : "Something drifted in").label(.lamp)
                Text(ware.name).font(.story(17, .medium)).foregroundStyle(Color.foam)
                if let p = ware.perk() { Text(p).font(.footnote).foregroundStyle(Color.haze) }
            }
            .lineLimit(1).minimumScaleFactor(0.7).accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button { Feel.latch(); withAnimation(.snappy) { store.wear(ware.key) } } label: {
                Text(on ? "It's on" : "Put it on").font(.subheadline.weight(.semibold)).foregroundStyle(on ? Color.haze : .lamp).lineLimit(1).fixedSize().padding(.horizontal, 14).frame(height: 44).contentShape(Capsule())
            }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).disabled(on).accessibilityIdentifier("put-on")
        }
        .accessibilityElement(children: .contain).accessibilityIdentifier("drifted")
    }
}

/// A break doesn't have to be now. There might be a test in the way.
private struct BreakOffer: View {
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    var minutes: Int

    var body: some View {
        let most = captain.longest
        VStack(spacing: 12) {
            VStack(spacing: 5) {
                Text("\(minutes) min break earned").font(.story(22, .medium)).foregroundStyle(Color.foam)
                Text(about(most)).font(.subheadline).foregroundStyle(Color.haze).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("offer")
            if most > 0 { BreakLength(minutes: captain.length, most: most) { captain.wanted = $0 } }
        }
    }

    private func about(_ most: Int) -> String {
        let air = store.air
        if most == 0 { return air + minutes < 0 ? "It goes towards the \(Words.minutes(-air)) you owe. \(Words.minutes(-air - minutes)) to go." : "It pays back the last of what you owe." }
        if air < 0 { return "\(Words.minutes(-air)) of it pays back what you owe." }
        return air > 0 ? "You can add to it from your tank. What you don't take is saved." : "What you don't take now is saved."
    }
}

/// The block's done, so how hard were its chapters?
struct HowHard: View {
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain

    var body: some View {
        let list = chapters
        // One you'd rated before has just been asked about.
        if list.count == 1, list[0].felt != nil {
            if let n = store.left(list[0]), n > 0 {
                Label("\(list[0].name) again \(Words.again(n))", systemImage: "arrow.counterclockwise").font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp).frame(minHeight: 44)
            }
        } else if !list.isEmpty {
            VStack(spacing: 4) {
                Text("How hard?").label()
                ScrollView { VStack(spacing: 0) { ForEach(list) { RateRow(chapter: $0) } } }
                    .scrollBounceBehavior(.basedOnSize).frame(maxHeight: CGFloat(min(list.count, 4)) * 46).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var chapters: [Chapter] {
        guard let l = captain.landing else { return [] }
        // With the ones finished on the way.
        var seen = Set<UUID>()
        return (l.earlier.flatMap(finished) + finished(l.session)).filter { seen.insert($0.id).inserted }
    }

    private func finished(_ s: Session) -> [Chapter] {
        guard let b = store.block(s.blockId) else { return [store.chapter(s.chapterId)].compactMap { $0 } }
        return b.status == .done ? store.chapters(in: b) : []
    }
}
