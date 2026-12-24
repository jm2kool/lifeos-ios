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
            let dollars = Purse.earned(l.to) - Purse.earned(l.from), drifted = store.sea.log.first { $0.session.id == l.session.id }?.washedUp
            VStack(spacing: 0) {
                Text(Voice.arrived(l)).font(.story(29, .medium)).foregroundStyle(Color.foam).multilineTextAlignment(.center)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(shown, format: .number).font(.dial(46)).foregroundStyle(Color.lamp).contentTransition(.numericText(value: Double(shown)))
                    Text("m").font(.dial(18)).foregroundStyle(Color.haze)
                }
                .padding(.top, 8)
                HStack(spacing: 12) {
                    Text("+\(Rules.metres(seconds: l.session.focusedSeconds)) m for \(Words.minutes(max(1, l.session.minutes)))")
                    if l.plunge > 0 { Text("+\(l.plunge) m plunge").foregroundStyle(Color.lamp) } else if l.onTheBell { Text("+\(l.session.bonusM - l.fall) m on the bell").foregroundStyle(Color.lamp) }
                    if l.fall > 0 { Text("+\(l.fall) m free fall").foregroundStyle(Color(hex: Glow.colors[0])) }
                    if dollars > 0 {
                        HStack(spacing: 4) { SandDollar(size: 15); Text("+\(dollars)") }.foregroundStyle(Color.foam)
                            .accessibilityElement(children: .ignore).accessibilityLabel("\(dollars) sand dollar\(dollars == 1 ? "" : "s")").accessibilityIdentifier("earned-dollars")
                    }
                }
                .font(.footnote.weight(.medium)).foregroundStyle(Color.haze).lineLimit(1).minimumScaleFactor(0.75).opacity(step > 0 ? 1 : 0)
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
                    BreakOffer(minutes: Rules.breakMinutes(seconds: l.session.focusedSeconds)).padding(.top, 26).opacity(step > 0 ? 1 : 0)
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

/// Something to wear came in on this dive.
private struct DriftedIn: View {
    @Environment(Store.self) private var store
    var ware: Ware

    var body: some View {
        let on = store.look.has(ware.key)
        HStack(spacing: 12) {
            WareIcon(ware: ware, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text("Something drifted in").label(.lamp)
                Text(ware.name).font(.story(17, .medium)).foregroundStyle(Color.foam)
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
    var minutes: Int

    var body: some View {
        VStack(spacing: 5) {
            Text("\(minutes) min break earned").font(.story(22, .medium)).foregroundStyle(Color.foam)
            Text("Have it now, or save it for later. If you keep going, it's saved.").font(.subheadline).foregroundStyle(Color.haze).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("offer")
    }
}

/// The block's done, so how hard were its chapters?
private struct HowHard: View {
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
        guard let s = captain.landing?.session else { return [] }
        guard let b = store.block(s.blockId) else { return [store.chapter(s.chapterId)].compactMap { $0 } }
        return b.status == .done ? store.chapters(in: b) : []
    }
}

/// Ten minutes of nothing.
struct BreakScreen: View {
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    @State private var noting: NoteSheet?

    var body: some View {
        if let d = captain.dive, let end = d.restEndsAt {
            VStack(spacing: 6) {
                Text("\(d.breakMinutes(at: captain.now)) min break").label()
                Text(Words.clock(end.timeIntervalSince(captain.now))).font(.dial(54)).foregroundStyle(Color.foam).contentTransition(.numericText(countsDown: true))
                    .animation(.smooth(duration: 0.35), value: Int(end.timeIntervalSince(captain.now)))
                Spacer()
                Text(advice(end)).font(.story(21)).foregroundStyle(Color.foam).multilineTextAlignment(.center)
                if let b = Now.after(.open, blocks: store.blocks, now: store.now, calendar: .current) {
                    Text("Then \(store.title(b)) at \(Words.time(b.startAt))").font(.subheadline).foregroundStyle(Color.haze).padding(.top, 4)
                }
                HowHard().padding(.top, 16)
                NotePills(open: $noting).padding(.top, 14)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 30).padding(.top, 18).padding(.bottom, 24)
            .shadow(color: .black.opacity(0.6), radius: 8)
            .sheet(item: $noting) { NoteSheetView(sheet: $0) }
        }
    }

    private func advice(_ end: Date) -> String {
        if let m = store.schedule.meals(on: store.now).first(where: { $0.span.start < end.addingTimeInterval(300) && $0.span.end > store.now }) { return "\(m.name) is at \(Words.time(m.span.start)). Go and eat, properly." }
        let lines = ["Stand up. Find a window. Look at something far away.", "Water. The drinking kind.", "Stretch. You've been folded up in a very small sub.", "Leave the phone here. It'll keep."]
        return lines[abs(store.sea.log.count) % lines.count]
    }
}
