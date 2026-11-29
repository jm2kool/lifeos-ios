import SwiftUI

/// Lyric video: the song set as moving type all over the screen, after COTODAMA's Lyric Speaker and its see-through
/// screen. Each line gets its own scene (drifting, stacked, scattered word by word, on its side, one huge word at
/// a time, or typed out) somewhere new on the screen, and the last line blurs away as the next lands. Behind them,
/// fine graphics on the "glass" — a dot grid, rings, a sweeping rule, crosshairs — pulse with each sung word.
/// Every line stays inside the screen. When `interactive`, you can drag a line (or a scattered word) and throw it:
/// it bounces off the sides of the phone and knocks into the other lyrics, then drifts back (see `LyricWorld`).
struct LyricVideoStage: View {
    let lyrics: Lyrics
    let colours: AlbumColours
    var face: AlbumFace?
    var interactive = false
    let clock: @MainActor () -> Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var world = LyricWorld()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60)) { ctx in
            let t = clock()
            let shown = visible(at: t)
            let lead = shown.last { $0.exit == nil && !lyrics.lines[$0.index].isBackground }
            let leadPlan = lead.map { KineticPlan.make(lyrics.lines, $0.index, reduceMotion: reduceMotion) }
            GeometryReader { geo in
                // Clear of the edges, and of the status bar and home bar on the full-screen lyrics.
                let screen = CGRect(origin: .zero, size: geo.size)
                    .inset(by: interactive ? UIEdgeInsets(top: 56, left: 16, bottom: 34, right: 16) : UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14))
                let _ = interactive ? world.step(ctx.date, in: screen, lines: Set(shown.map(\.index))) : ()
                ZStack {
                    KineticGraphics(time: t, accent: lit, anchor: leadPlan?.anchor, lineStart: lead.map { lyrics.lines[$0.index].time },
                                    lastWord: lead.flatMap { lastWordStart(lyrics.lines[$0.index], before: t) }, seed: lyrics.lines.count,
                                    still: reduceMotion)
                    ForEach(shown) { s in
                        KineticLine(line: lyrics.lines[s.index], plan: KineticPlan.make(lyrics.lines, s.index, reduceMotion: reduceMotion),
                                    time: t, box: geo.size, lit: lit, face: face, exit: s.exit, bounds: screen,
                                    world: interactive ? world : nil, key: s.index)
                    }
                }
                .coordinateSpace(.named(LyricWorld.space))
            }
            .ignoresSafeArea()
        }
        .allowsHitTesting(interactive)
    }

    private var lit: Color { colours.accent.mix(with: .white, by: 0.3) }

    /// A line on screen, and when it started leaving if it has.
    private struct Shown: Identifiable {
        let index: Int
        let exit: Double?
        var id: Int { index }
    }

    /// The lines on screen now: the one being sung, the one before it while it leaves, and any background vocals.
    private func visible(at t: Double) -> [Shown] {
        guard let i = lyrics.activeIndex(at: t + 0.05) else { return [] }
        var out: [Shown] = []
        let line = lyrics.lines[i]
        let next = lyrics.lines[(i + 1)...].first { !$0.isBackground }?.time
        // The line leaves when the next arrives, or a while after it ends if there's a long gap (an instrumental).
        let end = line.end > line.time ? line.end : (line.words.last?.end ?? line.time + 4)
        let leaves = min(next ?? .infinity, end + 2.5)
        if let before = lyrics.lines[..<i].lastIndex(where: { !$0.isBackground }), t - line.time < 0.9 {
            out.append(Shown(index: before, exit: line.time))
        }
        if t < leaves + 0.9 { out.append(Shown(index: i, exit: t >= leaves ? leaves : nil)) }
        for (k, l) in lyrics.lines.enumerated() where l.isBackground && t >= l.time - 0.1 && t < l.end + 1.3 {
            out.append(Shown(index: k, exit: t >= l.end + 0.4 ? l.end + 0.4 : nil))
        }
        return out
    }

    private func lastWordStart(_ line: Lyrics.Line, before t: Double) -> Double? { line.words.last { $0.start <= t }?.start }
}

/// The graphics on the "glass" behind the words: a faint dot grid brighter round the line being sung, a ring and a
/// sweeping rule when a line arrives, a pulse with each word, and a few crosshairs twinkling. Holds still with
/// Reduce Motion.
struct KineticGraphics: View {
    let time: Double
    let accent: Color
    let anchor: CGPoint?
    let lineStart: Double?
    let lastWord: Double?
    let seed: Int
    var still = false

    var body: some View {
        Canvas { ctx, size in
            let t = still ? 0 : time
            let centre = anchor.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) } ?? CGPoint(x: size.width / 2, y: size.height / 2)
            let pulse = lastWord.map { exp(-(time - $0) * 5) } ?? 0

            // Dot grid, drifting slowly, lit up round the line.
            let gap: CGFloat = 26
            let shift = CGFloat((t * 4).truncatingRemainder(dividingBy: Double(gap)))
            var y = -gap + shift
            while y < size.height + gap {
                var x = -gap + shift * 0.5
                while x < size.width + gap {
                    let d = hypot(x - centre.x, y - centre.y)
                    let glow = max(0, 1 - d / (size.width * 0.55))
                    let r = 0.8 + glow * (1.2 + pulse * 1.4)
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                             with: .color(.white.opacity(0.06 + glow * (0.14 + pulse * 0.25))))
                    x += gap
                }
                y += gap
            }

            if let lineStart {
                let age = time - lineStart
                // A ring spreading out from the line as it arrives.
                if age >= 0, age < 1.8 {
                    let p = age / 1.8, r = CGFloat(p) * size.width * 0.75
                    ctx.stroke(Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: r * 2, height: r * 2)),
                               with: .color(accent.opacity(0.45 * (1 - p))), lineWidth: 1.5)
                }
                // A rule sweeping across under it, then fading.
                let sweep = min(1, max(0, age / 0.6))
                let ruleY = centre.y + 58
                var rule = Path()
                rule.move(to: CGPoint(x: 0, y: ruleY))
                rule.addLine(to: CGPoint(x: size.width * sweep, y: ruleY))
                ctx.stroke(rule, with: .color(accent.opacity(0.5 * max(0, 1 - max(0, age - 0.6) / 2.5))), lineWidth: 1)
            }

            // A small ring with each sung word.
            if pulse > 0.02 {
                let r = 6 + (1 - pulse) * 26
                ctx.stroke(Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: r * 2, height: r * 2)),
                           with: .color(accent.opacity(0.6 * pulse)), lineWidth: 1)
            }

            // Crosshairs, twinkling.
            var rng = Seeded(seed)
            for k in 0..<7 {
                let p = CGPoint(x: rng.range(0.06, 0.94) * size.width, y: rng.range(0.08, 0.9) * size.height)
                let a = 0.12 + 0.18 * (0.5 + 0.5 * sin(t * rng.range(0.6, 1.6) + Double(k)))
                var plus = Path()
                plus.move(to: CGPoint(x: p.x - 5, y: p.y)); plus.addLine(to: CGPoint(x: p.x + 5, y: p.y))
                plus.move(to: CGPoint(x: p.x, y: p.y - 5)); plus.addLine(to: CGPoint(x: p.x, y: p.y + 5))
                ctx.stroke(plus, with: .color(.white.opacity(a)), lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    let lyrics = WordTiming.apply(Lyrics(lines: [Lyrics.Line(id: 0, time: 0, text: "Neon saints in the passing light"),
                                                 Lyrics.Line(id: 1, time: 3, text: "Hold this note"),
                                                 Lyrics.Line(id: 2, time: 5, text: "And don't let go of me tonight, don't let go")]), duration: 9)
    let start = Date.now
    return ZStack {
        Color.black.ignoresSafeArea()
        LyricVideoStage(lyrics: lyrics, colours: .black) { Date.now.timeIntervalSince(start).truncatingRemainder(dividingBy: 9) }
    }
}
