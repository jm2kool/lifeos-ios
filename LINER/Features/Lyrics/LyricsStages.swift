import SwiftUI

/// Lyric video: one huge line at a time over the cover, each word landing as it's sung (the sung word glows in
/// the cover's accent), the next line waiting small underneath. The words stay inside the screen, and you can pick
/// them up and throw them: they bounce off the sides and knock into each other (`LyricWorld`), then go back.
struct LyricVideoStage: View {
    let lyrics: Lyrics
    let colours: AlbumColours
    var face: AlbumFace?
    let clock: @MainActor () -> Double
    @State private var world = LyricWorld()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            let t = clock()
            let i = lyrics.activeIndex(at: t + 0.1)
            let next = lyrics.lines[((i ?? -1) + 1)...].first { !$0.isBackground }
            let echo = lyrics.lines.first { $0.isBackground && t >= $0.time - 0.1 && t < $0.end + 0.4 }
            VStack(alignment: .leading, spacing: 14) {
                Spacer()
                if let i {
                    let line = lyrics.lines[i]
                    Group {
                        if line.words.isEmpty {
                            Text("♪").font(.serif(64, weight: .bold))
                        } else {
                            PhysicsLyricLine(line: line,
                                             style: KaraokeStyle(font: face?.font(size(line), weight: .bold) ?? .serif(size(line), weight: .bold), size: size(line),
                                                                 lit: colours.accent.mix(with: .white, by: 0.35), dim: .white, fill: false,
                                                                 textCase: face?.textCase),
                                             world: world, clock: clock)
                        }
                    }
                    .id(line.id)
                    .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .top).combined(with: .opacity)))
                }
                if let echo {
                    Text(AdlibSplit.unbracketed(echo.text)).font(.serif(22, weight: .semibold).italic()).foregroundStyle(.white.opacity(0.75))
                        .transition(.opacity)
                }
                Text(next?.text ?? " ").font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.5)).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 26).padding(.bottom, 150)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .coordinateSpace(.named(LyricWorld.space))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .local).insetBy(dx: 8, dy: 8) } action: { world.bounds = $0 }
            .animation(.spring(response: 0.5, dampingFraction: 0.86), value: i)
            .animation(.easeInOut(duration: 0.3), value: echo?.id)
        }
    }

    /// Short lines are set bigger.
    private func size(_ line: Lyrics.Line) -> CGFloat {
        switch line.text.count { case ..<14: 58; case ..<26: 48; case ..<40: 40; default: 34 }
    }
}

/// Behind the cover: the line in big lowercase letters resting on the head of the person on the cover (Vision
/// lifts them out, as for Living Covers), so only the bottom of the words tucks behind them, filling with colour
/// as it's sung.
struct BehindCoverStage: View {
    let lyrics: Lyrics
    let colours: AlbumColours
    var face: AlbumFace?
    let cutout: UIImage?
    let subjectTop: CGFloat?
    let focus: CGPoint
    let clock: @MainActor () -> Double

    var body: some View {
        ZStack {
            if let cutout {
                SubjectLyric(lyrics: lyrics, lit: colours.isDark ? colours.primary.mix(with: .white, by: 0.3) : colours.primary,
                             face: face, imageSize: cutout.size, focus: focus, subjectTop: subjectTop ?? 0.3, clock: clock)
                DroppedCover(image: cutout, focus: focus, top: subjectTop ?? 0.3).ignoresSafeArea().allowsHitTesting(false)
            }
        }
    }
}

#Preview {
    let lyrics = WordTiming.apply(Lyrics(lines: [Lyrics.Line(id: 0, time: 0, text: "Neon saints in the passing light"),
                                                 Lyrics.Line(id: 1, time: 4, text: "Hold this note and don't let go")]), duration: 8)
    let start = Date.now
    return ZStack {
        Color.purple.ignoresSafeArea()
        LyricVideoStage(lyrics: lyrics, colours: .black) { Date.now.timeIntervalSince(start).truncatingRemainder(dividingBy: 8) }
    }
}
