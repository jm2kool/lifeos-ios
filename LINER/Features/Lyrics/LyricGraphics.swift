import SwiftUI

/// The pictures that go with the line being sung (`LyricCue`): its emoji floating up, raining down, bursting out of
/// the words, twinkling, gliding across, beating or turning, from when the line starts until just after it ends.
/// Drawn in one Canvas behind the words, so it costs little. Still when Reduce Motion is on.
struct LyricGraphicsLayer: View {
    let lyrics: Lyrics
    let cues: [Int: LyricCue]
    let clock: @MainActor () -> Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: cues.isEmpty)) { _ in
            let t = clock()
            let i = lyrics.activeIndex(at: t + 0.1)
            Canvas { ctx, size in
                // The line before keeps fading out for a moment while the next one comes in.
                for k in [i.map { $0 - 1 }, i].compactMap({ $0 }) where lyrics.lines.indices.contains(k) {
                    let line = lyrics.lines[k]
                    guard let cue = cues[line.id] else { continue }
                    draw(cue, line: line, time: t, in: &ctx, size: size)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .ignoresSafeArea()
    }

    private func draw(_ cue: LyricCue, line: Lyrics.Line, time t: Double, in ctx: inout GraphicsContext, size: CGSize) {
        let end = max(line.end, line.time + 1.5)
        let age = t - line.time
        guard age > -0.05, t < end + 0.9 else { return }
        // In over a third of a second, out over most of a second once the line is over.
        let fade = min(1, max(0, age / 0.35)) * min(1, max(0, (end + 0.9 - t) / 0.9))
        let span = end - line.time + 0.9
        let seed = Double(line.id) * 7.13
        let still = reduceMotion

        switch cue.effect {
        case .pulse:
            let beat = still ? 1 : 1 + 0.12 * sin(age * 2 * .pi * 1.6)
            put(cue.emoji, size: 120 * beat, at: CGPoint(x: size.width * 0.72, y: size.height * 0.24), opacity: 0.9 * fade, in: &ctx)
        case .spin:
            var c = ctx
            c.translateBy(x: size.width * 0.75, y: size.height * 0.25)
            if !still { c.rotate(by: .degrees(age * 90)) }
            put(cue.emoji, size: 96, at: .zero, opacity: 0.9 * fade, in: &c)
        default:
            let count = cue.effect == .burst ? 14 : 10
            for n in 0..<count {
                let r = { (salt: Double) in 0.5 + 0.5 * sin(seed + Double(n) * 12.9898 + salt) }   // steady per-emoji randomness
                let s = 30 + 34 * r(4.1)
                let p: CGPoint
                var o = fade
                switch cue.effect {
                case .rise:
                    let start = r(1) * span * 0.6
                    let u = still ? 0.5 : (age - start) / 3.2
                    guard u > 0, u < 1 else { continue }
                    p = CGPoint(x: size.width * r(2) + 18 * sin(age * 1.7 + Double(n)), y: size.height * (1.02 - u * 0.95))
                    o *= min(1, u * 5) * min(1, (1 - u) * 3)
                case .rain:
                    let start = r(1) * span * 0.6
                    let u = still ? 0.5 : (age - start) / 2.4
                    guard u > 0, u < 1 else { continue }
                    p = CGPoint(x: size.width * r(2), y: size.height * (-0.05 + u * 1.1))
                    o *= min(1, (1 - u) * 4)
                case .burst:
                    let u = still ? 0.6 : min(1, age / 1.1)
                    let angle = r(3) * 2 * .pi
                    let reach = (0.18 + 0.32 * r(2)) * size.width * (1 - pow(1 - u, 3))
                    p = CGPoint(x: size.width * 0.5 + cos(angle) * reach, y: size.height * 0.42 + sin(angle) * reach)
                    o *= 1 - 0.6 * u
                case .twinkle:
                    let phase = still ? 1 : 0.5 + 0.5 * sin(age * 3 + r(5) * 6)
                    p = CGPoint(x: size.width * (0.08 + 0.84 * r(2)), y: size.height * (0.1 + 0.55 * r(3)))
                    o *= phase
                default:   // drift
                    let u = still ? 0.5 : (age + r(1) * 3) / 5
                    let lane = size.height * (0.12 + 0.5 * r(3))
                    let x = (r(6) > 0.5 ? u : 1 - u).truncatingRemainder(dividingBy: 1)
                    p = CGPoint(x: size.width * (-0.1 + 1.2 * x), y: lane + 10 * sin(age * 2 + Double(n)))
                }
                put(cue.emoji, size: s, at: p, opacity: o * 0.9, in: &ctx)
            }
        }
    }

    private func put(_ emoji: String, size: CGFloat, at p: CGPoint, opacity: Double, in ctx: inout GraphicsContext) {
        guard opacity > 0.01 else { return }
        var c = ctx
        c.opacity = opacity
        c.draw(Text(emoji).font(.system(size: size)), at: p)
    }
}

#Preview {
    let lyrics = WordTiming.apply(Lyrics(lines: [Lyrics.Line(id: 0, time: 0, text: "We were burning like a fire"),
                                                 Lyrics.Line(id: 1, time: 4, text: "Diamonds in the rain")]), duration: 8)
    let start = Date.now
    return ZStack {
        Color.indigo.ignoresSafeArea()
        LyricGraphicsLayer(lyrics: lyrics, cues: [0: LyricCue(emoji: "🔥", effect: .rise), 1: LyricCue(emoji: "💎", effect: .rain)]) {
            Date.now.timeIntervalSince(start).truncatingRemainder(dividingBy: 8)
        }
    }
}
