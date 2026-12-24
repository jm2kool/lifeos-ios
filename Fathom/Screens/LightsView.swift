import SwiftUI

/// One light, turning slowly.
struct LightView: View {
    var light: Light
    var size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        let art = LightArt(light.id), seconds = Double(light.seconds)
        TimelineView(.animation(minimumInterval: 1 / 30, paused: calm)) { tl in
            Canvas { c, s in
                let t: Double = calm ? 1.7 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                art.draw(Brush(CanvasPen(c)).at(Pt(s.width / 2, s.height / 2), scale: Double(size) * 0.36), seconds: seconds, t)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Every light that came home from a dive with no limit, in the logbook. Nothing to see until there's one.
struct Lights: View {
    @Environment(Store.self) private var store
    @State private var card: Light?

    var body: some View {
        let all = Light.all(store.book.sessions)
        if !all.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Lights you brought home").label().accessibilityAddTraits(.isHeader).padding(.horizontal, 22)
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 2) {
                        ForEach(all) { l in
                            Button { Feel.tick(); card = l } label: { cell(l) }.buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                }
                .scrollIndicators(.hidden)
                .frame(height: 138)
            }
            .padding(.bottom, 24)
            .sheet(item: $card) { LightCard(light: $0) }
        }
    }

    private func cell(_ l: Light) -> some View {
        VStack(spacing: 0) {
            LightView(light: l, size: 92)
            Text(l.name).font(.story(14)).foregroundStyle(Color.foam).lineLimit(1).minimumScaleFactor(0.7)
            Text(l.kind).font(.caption2).foregroundStyle(Color.haze)
        }
        .frame(width: 104, height: 134).contentShape(Rectangle())
        .accessibilityElement(children: .combine).accessibilityIdentifier("light")
    }
}

private struct LightCard: View {
    @Environment(Store.self) private var store
    var light: Light

    var body: some View {
        VStack(spacing: 6) {
            LightView(light: light, size: 260)
            Text(light.kind).label(.lamp)
            Text(light.name).font(.story(31, .medium)).foregroundStyle(Color.foam)
            HStack(spacing: 7) {
                if light.subjectId != nil { Circle().fill(store.color(light.subjectId)).frame(width: 7, height: 7) }
                Text("\(light.title), \(Words.day(light.at).lowercased())").lineLimit(2)
            }
            .font(.subheadline).foregroundStyle(Color.haze)
            Text("It followed you for \(Words.minutes(light.seconds / 60)) with nothing holding you. There isn't another one like it.")
                .font(.story(17)).italic().foregroundStyle(Color.haze).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.top, 10)
        }
        .padding(.horizontal, 30).padding(.vertical, 26)
        .frame(maxWidth: .infinity)
        .presentationDetents([.height(500)]).presentationDragIndicator(.visible)
        .accessibilityElement(children: .combine)
    }
}
