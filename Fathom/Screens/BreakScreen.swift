import SwiftUI

/// Your break, spent in front of the aquarium. You come in and settle down, a different way every time, and the fish do the rest.
/// Tap the floor and you get up and walk about.
struct BreakScreen: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(Captain.self) private var captain
    @State private var noting: NoteSheet?
    @State private var reading = false
    @State private var told: String?

    var body: some View {
        if let d = captain.dive, let end = d.restEndsAt {
            ZStack {
                CabinScreen(rests: d.id, reading: $reading, telling: $told)
                VStack(spacing: 4) {
                    Text("\(d.breakMinutes(at: captain.now)) min break").label()
                    Text(Words.clock(end.timeIntervalSince(captain.now))).font(.dial(50)).foregroundStyle(Color.foam).contentTransition(.numericText(countsDown: true))
                        .animation(.smooth(duration: 0.35), value: Int(end.timeIntervalSince(captain.now)))
                    Text(told ?? advice(end)).font(.story(17)).foregroundStyle(Color.foam).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity).contentTransition(.opacity)
                    if let b = Now.after(.open, blocks: store.blocks, now: store.now, calendar: .current) {
                        Text("Then \(store.title(b)) at \(Words.time(b.startAt))").font(.footnote).foregroundStyle(Color.haze).lineLimit(1)
                    }
                    HowHard().padding(.top, 8)
                    NotePills(open: $noting).padding(.top, 8)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 30).padding(.top, 14)
                .shadow(color: .black.opacity(0.7), radius: 8)
                .background(alignment: .top) {
                    LinearGradient(colors: [.black.opacity(0.62), .black.opacity(0.3), .clear], startPoint: .top, endPoint: .bottom).frame(height: 300).ignoresSafeArea().allowsHitTesting(false)
                }
                .opacity(reading ? 0 : 1).allowsHitTesting(!reading).accessibilityHidden(reading)
            }
            .task(id: told) {
                guard told != nil else { return }
                try? await Task.sleep(for: .seconds(6))
                guard !Task.isCancelled else { return }
                withAnimation(.smooth) { told = nil }
            }
            .sheet(item: $noting) { NoteSheetView(sheet: $0) }
        }
    }

    private func advice(_ end: Date) -> String {
        if let m = store.schedule.meals(on: store.now).first(where: { $0.span.start < end.addingTimeInterval(300) && $0.span.end > store.now }) { return "\(m.name) is at \(Words.time(m.span.start)). Go and eat, properly." }
        let lines = ["Stand up. Find a window. Look at something far away.", "Water. The drinking kind.", "Stretch. You've been folded up in a very small sub.", "Leave the phone here. It'll keep."]
        return lines[abs(store.sea.log.count) % lines.count]
    }
}
