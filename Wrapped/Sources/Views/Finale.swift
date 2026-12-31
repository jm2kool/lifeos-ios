import SwiftUI

struct FinalePage: View {
    let recap: Recap
    let player: Player
    let close: () -> Void
    @State private var image: Image?

    var body: some View {
        VStack(spacing: 16) {
            GeometryReader { g in
                let s = min(g.size.width / Poster.size.width, g.size.height / Poster.size.height)
                Poster(recap: recap)
                    .clipShape(.rect(cornerRadius: 34))
                    .scaleEffect(s)
                    .frame(width: g.size.width, height: g.size.height)
                    .shadow(color: .black.opacity(0.25), radius: 24, y: 12)
            }
            .allowsHitTesting(false)
            .rise(0)
            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    if let image {
                        ShareLink(item: image, preview: SharePreview("My 2026", image: image)) {
                            Label("Share", systemImage: "square.and.arrow.up").font(.wide(16)).frame(maxWidth: .infinity).frame(height: 54)
                        }
                        .buttonStyle(.plain).foregroundStyle(.white)
                        .glassEffect(.regular.tint(Color(0xFF2E63)).interactive(), in: .capsule)
                    }
                    Button { player.go(-player.index, from: .bottom) } label: {
                        Image(systemName: "arrow.counterclockwise").font(.system(size: 18, weight: .bold)).frame(width: 54, height: 54)
                    }
                    .buttonStyle(.plain).glassEffect(.regular.tint(.white.opacity(0.85)).interactive(), in: .circle).accessibilityLabel("Watch again")
                    Button(action: close) {
                        Image(systemName: "checkmark").font(.system(size: 18, weight: .bold)).frame(width: 54, height: 54)
                    }
                    .buttonStyle(.plain).glassEffect(.regular.tint(.white.opacity(0.85)).interactive(), in: .circle).accessibilityLabel("Done")
                }
            }
            .rise(2)
        }
        .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 12)
        .task {
            let r = ImageRenderer(content: Poster(recap: recap))
            r.scale = 3
            r.isOpaque = true
            if let u = r.uiImage { image = Image(uiImage: u) }
        }
    }
}

/// The picture to share, 1080 by 1920. Real glass can't be drawn into an image, so these bubbles are painted.
struct Poster: View {
    static let size = CGSize(width: 360, height: 640)
    let recap: Recap

    var body: some View {
        ZStack(alignment: .topLeading) {
            MeshGradient(width: 3, height: 3, points: [[0, 0], [0.6, 0], [1, 0], [0, 0.4], [0.4, 0.55], [1, 0.45], [0, 1], [0.5, 1], [1, 1]], colors: Room.dawn.mesh)
            Text("26").font(.poster(430)).foregroundStyle(.white.opacity(0.14)).fixedSize().offset(x: 20, y: -80)
            ForEach(0..<6, id: \.self) { i in
                let b: (Double, Double, Double) = [(300, 96, 120), (232, 40, 38), (328, 250, 54), (30, 596, 84), (338, 604, 96), (196, 128, 20)][i]
                PaintedBubble().frame(width: b.2, height: b.2).position(x: b.0, y: b.1)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text("MY 2026\nWRAPPED").font(.wide(22, .black))
                Spacer()
                if let s = recap.totalSteps {
                    Text(Fmt.n(s)).font(.poster(104)).lineLimit(1).minimumScaleFactor(0.4).padding(.vertical, -8)
                    Text("steps" + (recap.distanceKm.map { ", \(Fmt.n($0)) km on foot" } ?? "")).font(.wide(15))
                }
                Spacer().frame(height: 22)
                let f = facts
                LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], alignment: .leading, spacing: 14) {
                    ForEach(f.indices, id: \.self) { i in
                        VStack(alignment: .leading, spacing: -2) {
                            Text(f[i].0).font(.system(size: 13, weight: .bold)).opacity(0.85)
                            Text(f[i].1).font(.poster(34)).lineLimit(1).minimumScaleFactor(0.5)
                        }
                    }
                }
                if recap.source == Demo.name { Text("MADE-UP NUMBERS").font(.wide(10)).padding(.top, 14) }
            }
            .foregroundStyle(.white)
            .padding(28)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
        .accessibilityElement(children: .combine)
    }

    private var facts: [(String, String)] {
        var f: [(String, String)] = []
        if let h = recap.hourlySteps { f.append(("I'm a", Facts.mover(h).title)) }
        if let m = recap.monthlySteps, let i = m.firstIndex(of: m.max() ?? 0) { f.append(("Top month", Fmt.month(i))) }
        if let w = recap.workouts?.first { f.append(("Top workout", w.name)) }
        if let s = recap.sleep?.averageHours { f.append(("Sleep a night", Fmt.hours(s))) }
        if let r = recap.heart?.resting { f.append(("Resting heart", "\(Fmt.n(r)) bpm")) }
        if let c = recap.flights { f.append(("Floors climbed", Fmt.n(c))) }
        return Array(f.prefix(6))
    }
}

private struct PaintedBubble: View {
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [.white.opacity(0.02), .white.opacity(0.06), .white.opacity(0.32)], center: .center, startRadius: 0, endRadius: 62))
            Circle().fill(LinearGradient(colors: [.white.opacity(0.28), .clear, Color(0xFFD27A).opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Shine()
        }
    }
}
