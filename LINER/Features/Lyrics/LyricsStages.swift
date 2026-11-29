import SwiftUI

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
