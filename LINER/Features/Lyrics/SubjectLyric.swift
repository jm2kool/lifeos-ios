import SwiftUI

/// The line being sung in big lowercase letters, sitting just on the subject's head so only the bottom of the
/// letters tucks behind them (the cut-out is drawn on top by whoever uses this). Laid out over the whole screen,
/// matching how `FocusedFillImage` places the cover, so it finds the head wherever the cover puts it.
struct SubjectLyric: View {
    let lyrics: Lyrics
    let lit: Color
    var face: AlbumFace?
    /// The cover's size, for working out where it lands on screen.
    let imageSize: CGSize
    let focus: CGPoint
    /// How far down the cover the subject starts (0 top, 1 bottom).
    let subjectTop: CGFloat
    /// Room kept clear at the top for the buttons, and how far down the screen the words may reach.
    var minTop: CGFloat = 120
    var maxBottom: CGFloat = 0.55
    /// Bigger or smaller than the full-screen lyrics' letters.
    var scale: CGFloat = 1
    let clock: @MainActor () -> Double
    var open: (() -> Void)?

    var body: some View {
        GeometryReader { geo in
            let box = geo.size
            let head = SubjectLayout.head(imageSize: imageSize, focus: focus, top: subjectTop, box: box, minTop: minTop)
            TimelineView(.periodic(from: .now, by: 0.1)) { _ in
                let i = lyrics.activeIndex(at: clock() + 0.1)
                ZStack(alignment: .top) {
                    if let i, !lyrics.lines[i].words.isEmpty {
                        let line = lyrics.lines[i]
                        let s = size(line, width: box.width - 32)
                        // Letters rest on the head: only about a third of their height goes behind it.
                        let bottom = min(max(head + s * 0.34, minTop + s * 1.05 * lines(line, size: s, width: box.width - 32)),
                                         box.height * maxBottom)
                        KaraokeLine(line: line, phase: .active,
                                    style: KaraokeStyle(font: face?.font(s, weight: .black) ?? .system(size: s, weight: .black).width(.compressed),
                                                        size: s, lit: lit, dim: lit.opacity(0.24), alignment: .center, glow: false,
                                                        textCase: .lowercase),
                                    clock: clock)
                            .padding(.horizontal, 16)
                            .frame(width: box.width, height: bottom, alignment: .bottom)
                            .contentShape(Rectangle())
                            .onTapGesture { open?() }
                            .allowsHitTesting(open != nil)
                            .id(line.id)
                            .transition(.asymmetric(insertion: .scale(scale: 1.1, anchor: .bottom).combined(with: .opacity), removal: .opacity))
                    }
                }
                .frame(width: box.width, height: box.height, alignment: .top)
                .animation(.spring(response: 0.45, dampingFraction: 0.82), value: i)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(open == nil)
        .accessibilityLabel("Lyrics")
        .accessibilityHint("Double-tap to open the lyrics")
    }

    /// Short lines are set bigger, and long ones shrink until they fit on two lines.
    private func size(_ line: Lyrics.Line, width: CGFloat) -> CGFloat {
        var s: CGFloat = switch line.text.count { case ..<12: 104; case ..<22: 86; case ..<36: 68; default: 54 }
        s *= scale
        while lines(line, size: s, width: width) > 2, s > 34 { s -= 4 }
        return s
    }

    /// A rough count of the lines the words wrap onto (compressed lowercase is about a third of an em wide).
    private func lines(_ line: Lyrics.Line, size: CGFloat, width: CGFloat) -> CGFloat {
        max(1, ceil(CGFloat(line.text.count) * size * 0.36 / max(width, 1)))
    }
}

/// Where the subject sits once the cover is dropped a little to make room for the words above their head.
enum SubjectLayout {
    /// The most the cover is zoomed from its top edge to push the subject down.
    static let maxZoom: CGFloat = 1.25

    /// Where the top of the subject lands on screen, placing the cover just as `FocusedFillImage` does, before any zoom.
    static func rawHead(imageSize: CGSize, focus: CGPoint, top: CGFloat, box: CGSize) -> CGFloat {
        let s = max(box.width / max(imageSize.width, 1), box.height / max(imageSize.height, 1))
        let h = imageSize.height * s
        let y = min(0, max(box.height - h, box.height * 0.42 - focus.y * h))
        return y + top * h
    }

    /// How much to zoom the cover (and its cut-out) from the top so the head sits low enough for a line or two
    /// above it. 1 when there's room already.
    static func zoom(imageSize: CGSize, focus: CGPoint, top: CGFloat, box: CGSize, minTop: CGFloat = 120) -> CGFloat {
        let head = rawHead(imageSize: imageSize, focus: focus, top: top, box: box)
        let wanted = minTop + box.height * 0.17
        guard head > 1 else { return maxZoom }
        return min(maxZoom, max(1, wanted / head))
    }

    /// Where the head is once the cover has been zoomed.
    static func head(imageSize: CGSize, focus: CGPoint, top: CGFloat, box: CGSize, minTop: CGFloat = 120) -> CGFloat {
        rawHead(imageSize: imageSize, focus: focus, top: top, box: box) * zoom(imageSize: imageSize, focus: focus, top: top, box: box, minTop: minTop)
    }
}

/// The cover (or its cut-out) dropped for lyrics behind the subject: zoomed from its top edge by `SubjectLayout`.
struct DroppedCover: View {
    let image: UIImage
    let focus: CGPoint
    let top: CGFloat

    var body: some View {
        GeometryReader { geo in
            FocusedFillImage(image: image, focus: focus)
                .scaleEffect(SubjectLayout.zoom(imageSize: image.size, focus: focus, top: top, box: geo.size), anchor: .top)
        }
        .clipped()
    }
}

#Preview {
    let lyrics = WordTiming.apply(Lyrics(lines: [Lyrics.Line(id: 0, time: 0, text: "Neon saints in the passing light")]), duration: 6)
    let start = Date.now
    return ZStack {
        LinearGradient(colors: [.orange, .purple], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        SubjectLyric(lyrics: lyrics, lit: .white, imageSize: CGSize(width: 1000, height: 1000), focus: CGPoint(x: 0.5, y: 0.4),
                     subjectTop: 0.3) { Date.now.timeIntervalSince(start).truncatingRemainder(dividingBy: 6) }
    }
}
