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
            let head = SubjectLayout(imageSize: imageSize, focus: focus, top: subjectTop, box: box, minTop: minTop).head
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

/// Where the subject sits once the cover is dropped to make room for the words above their head: zoomed a
/// little from its top edge, and for close-ups (a face filling the cover) slid down too, the gap above filled with
/// a blur of the cover.
struct SubjectLayout {
    let zoom: CGFloat
    /// How far the cover slides down, in points.
    let shift: CGFloat
    /// Where the top of the subject lands on screen.
    let head: CGFloat

    /// No drop at all.
    static let none = SubjectLayout(zoom: 1, shift: 0, head: 0)

    private init(zoom: CGFloat, shift: CGFloat, head: CGFloat) { self.zoom = zoom; self.shift = shift; self.head = head }

    /// The most the cover is zoomed from its top edge, and the most it slides down (a share of the screen).
    static let maxZoom: CGFloat = 1.2, maxShift: CGFloat = 0.38

    init(imageSize: CGSize, focus: CGPoint, top: CGFloat, box: CGSize, minTop: CGFloat = 120) {
        // Placed just as `FocusedFillImage` places it.
        let s = max(box.width / max(imageSize.width, 1), box.height / max(imageSize.height, 1))
        let h = imageSize.height * s
        let raw = max(0, min(0, max(box.height - h, box.height * 0.42 - focus.y * h)) + top * h)
        // Room for about two lines of words above the head.
        let wanted = minTop + box.height * 0.2
        // Zooming only helps when there's some cover above the subject; one that starts at the very top slides instead.
        let z = raw > 1 ? min(Self.maxZoom, max(1, wanted / raw)) : 1
        let down = min(box.height * Self.maxShift, max(0, wanted - raw * z))
        zoom = z
        shift = down
        head = raw * z + down
    }
}

extension View {
    /// The cover (or its cut-out) dropped as the layout says, its top edge fading into what's behind once it slides.
    func dropped(_ layout: SubjectLayout) -> some View {
        scaleEffect(layout.zoom, anchor: .top)
            .offset(y: layout.shift)
            .mask(alignment: .top) {
                if layout.shift > 0 {
                    VStack(spacing: 0) {
                        Color.clear.frame(height: layout.shift)
                        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 90)
                        Color.black
                    }
                } else {
                    Color.black
                }
            }
    }
}

/// What shows in the gap above a cover that has slid down: the cover carried on upwards in its own colours (deep at
/// the top, its accent where it meets the cover), with a faint blur of the art over it so it doesn't look flat.
struct DropFill: View {
    let image: UIImage
    let focus: CGPoint
    var colours: [Color] = []

    var body: some View {
        ZStack {
            if colours.isEmpty {
                FocusedFillImage(image: image, focus: focus).scaleEffect(1.4, anchor: .top).blur(radius: 40)
            } else {
                LinearGradient(colors: colours, startPoint: .top, endPoint: .bottom)
                FocusedFillImage(image: image, focus: focus).scaleEffect(1.4, anchor: .top).blur(radius: 50).opacity(0.3)
            }
        }
        .clipped()
    }

    /// The fill's colours from the cover's palette.
    static func colours(_ c: AlbumColours) -> [Color] {
        [c.background.mix(with: .black, by: 0.35), c.background, c.swatches.first ?? c.accent]
    }
}

/// The cover (or its cut-out) dropped for lyrics behind the subject, by `SubjectLayout`. `fill` draws the blur
/// for any gap above it (for the cover, not the cut-out).
struct DroppedCover: View {
    let image: UIImage
    let focus: CGPoint
    let top: CGFloat
    var fill = false
    /// Colours for the gap above it, from the cover's palette (a blur of the cover when there are none).
    var colours: [Color] = []

    var body: some View {
        GeometryReader { geo in
            let layout = SubjectLayout(imageSize: image.size, focus: focus, top: top, box: geo.size)
            ZStack {
                if fill, layout.shift > 0 { DropFill(image: image, focus: focus, colours: colours) }
                FocusedFillImage(image: image, focus: focus).dropped(layout)
            }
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
