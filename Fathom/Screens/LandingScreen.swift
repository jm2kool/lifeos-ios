import SwiftUI

/// The sub settles, the world answers, and there's one question.
struct LandingScreen: View {
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var shown = 0
    @State private var step = 0
    @State private var chest = false

    var body: some View {
        if let l = captain.landing {
            VStack(spacing: 0) {
                Text(Voice.arrived(l)).font(.story(29, .medium)).foregroundStyle(Color.foam).multilineTextAlignment(.center)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(shown, format: .number).font(.dial(46)).foregroundStyle(Color.lamp).contentTransition(.numericText(value: Double(shown)))
                    Text("m").font(.dial(18)).foregroundStyle(Color.haze)
                }
                .padding(.top, 8)
                HStack(spacing: 14) {
                    Text("+\(Rules.metres(seconds: l.session.focusedSeconds)) m for \(Words.minutes(max(1, l.session.minutes)))")
                    if l.session.bonusM > 0 { Text(l.plunge > 0 ? "+\(l.plunge) m plunge" : "+\(l.session.bonusM) m on the bell").foregroundStyle(Color.lamp) }
                }
                .font(.footnote.weight(.medium)).foregroundStyle(Color.haze).opacity(step > 0 ? 1 : 0)
                Text("\(Rules.breakMinutes(seconds: l.session.focusedSeconds)) min break earned").font(.footnote.weight(.medium)).foregroundStyle(Color.haze).padding(.top, 4).opacity(step > 0 ? 1 : 0)
                Spacer()
                VStack(spacing: 7) {
                    if let s = l.met {
                        Text(l.firstTime ? "First sighting" : "Seen again").label(l.firstTime ? .lamp : .haze)
                        Text(s.name).font(.story(27, .medium)).foregroundStyle(Color(hex: s.color))
                        Text(s.fact).font(.story(16)).italic().foregroundStyle(Color.haze).multilineTextAlignment(.center)
                    } else if l.stray == nil {
                        Text("Stay down fifteen minutes and something usually turns up.").font(.story(16)).italic().foregroundStyle(Color.deep).multilineTextAlignment(.center)
                    }
                    if let id = l.stray { Text("\(Strays.name(for: id)) has let go. It's just pleased to see you now.").font(.footnote).foregroundStyle(Color.haze).multilineTextAlignment(.center).padding(.top, 6) }
                }
                .opacity(step > 1 ? 1 : 0).offset(y: step > 1 || calm ? 0 : 14)
                if captain.dive?.blockId != nil || captain.dive?.chapterId != nil { Text(l.session.title).label(.deep).padding(.top, 20).opacity(step > 1 ? 1 : 0) }
            }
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
                if !l.prizes.isEmpty, !Task.isCancelled { chest = true }
            }
            .accessibilityElement(children: .combine)
            .sheet(isPresented: $chest) { PrizeSheet(prizes: l.prizes) }
        }
    }
}

/// Ten minutes of nothing.
struct BreakScreen: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain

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
                if let c = finishedChapter {
                    if c.doneAt == nil {
                        Button { Feel.tap(); ship.finished(c) } label: {
                            Label("Tick off \(c.name)", systemImage: "circle").font(.subheadline.weight(.medium)).foregroundStyle(Color.foam).padding(.horizontal, 18).frame(height: 44).contentShape(Capsule())
                        }
                        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).padding(.top, 16)
                    } else if let n = c.daysLeft(at: store.now, .current), n > 0 {
                        Label("\(c.name) again \(Words.again(n))", systemImage: "checkmark.circle.fill").font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp).frame(minHeight: 44).padding(.top, 16)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 30).padding(.top, 18).padding(.bottom, 24)
            .shadow(color: .black.opacity(0.6), radius: 8)
        }
    }

    private var finishedChapter: Chapter? {
        guard let l = captain.landing, l.session.blockId == nil || store.block(l.session.blockId)?.status == .done else { return nil }
        return store.chapter(l.session.chapterId)
    }

    private func advice(_ end: Date) -> String {
        if let m = store.schedule.meals(on: store.now).first(where: { $0.span.start < end.addingTimeInterval(300) && $0.span.end > store.now }) { return "\(m.name) is at \(Words.time(m.span.start)). Go and eat, properly." }
        let lines = ["Stand up. Find a window. Look at something far away.", "Water. The drinking kind.", "Stretch. You've been folded up in a very small sub.", "Leave the phone here. It'll keep."]
        return lines[abs(store.sea.log.count) % lines.count]
    }
}
