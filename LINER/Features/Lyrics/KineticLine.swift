import SwiftUI

/// One line of the lyric video, drawn in its scene (see `KineticPlan`) at a moment in the song. Everything is
/// worked out from the time, so it plays, pauses and scrubs smoothly: words land as they're sung (the sung word
/// in the cover's colour), the line keeps drifting while it's up, and it blurs away as the next one arrives.
struct KineticLine: View {
    let line: Lyrics.Line
    let plan: KineticPlan
    let time: Double
    let box: CGSize
    let lit: Color
    var face: AlbumFace?
    /// When the line starts leaving, if it is.
    var exit: Double?

    var body: some View {
        let age = max(0, time - line.time)
        let gone = exit.map { min(1, max(0, (time - $0) / 0.9)) } ?? 0
        scene
            .shadow(color: .black.opacity(0.35), radius: 14)
            .offset(x: plan.drift.dx * age * box.width, y: plan.drift.dy * age * box.height - gone * 40)
            .scaleEffect(1 - gone * 0.12)
            .blur(radius: gone * 12)
            .opacity(1 - gone)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// How far into a word's entrance we are, 0 … 1 (it starts a moment before it's sung).
    private func shown(_ w: Lyrics.Word) -> Double { min(1, max(0, (time - (w.start - 0.08)) / 0.28)) }
    private func singing(_ w: Lyrics.Word) -> Bool { time >= w.start && time < max(w.end, w.start + 0.15) }
    private func font(_ size: CGFloat, _ fallback: Font) -> Font { face?.font(size, weight: .bold) ?? fallback }

    @ViewBuilder private var scene: some View {
        switch plan.scene {
        case .drift: drift
        case .stack: stack
        case .scatter: scatter
        case .vertical: vertical
        case .punch: punch
        case .typewriter: typewriter
        }
    }

    // MARK: Scenes

    private func word(_ w: Lyrics.Word, _ font: Font, rise: CGFloat) -> some View {
        let a = shown(w)
        return Text(w.text).font(font)
            .foregroundStyle(singing(w) ? lit : .white)
            .opacity(a).blur(radius: (1 - a) * 8).offset(y: (1 - a) * rise)
    }

    private var drift: some View {
        let f = line.isBackground ? Font.serif(plan.size, weight: .regular).italic() : font(plan.size, .serif(plan.size, weight: .semibold))
        return WordFlow(alignment: plan.leading ? .leading : .trailing, spacing: plan.size * 0.28, lineSpacing: plan.size * 0.06) {
            ForEach(Array(line.words.enumerated()), id: \.offset) { _, w in word(w, f, rise: plan.size * 0.5) }
        }
        .frame(width: box.width * 0.78, alignment: plan.leading ? .leading : .trailing)
        .opacity(line.isBackground ? 0.7 : 1)
        .rotationEffect(.degrees(plan.tilt))
        .position(x: plan.anchor.x * box.width, y: plan.anchor.y * box.height)
    }

    private var stack: some View {
        let longest = CGFloat(line.words.map(\.text.count).max() ?? 4)
        let s = min(108, box.width * 0.84 / max(longest * 0.5, 1))
        return VStack(alignment: plan.leading ? .leading : .trailing, spacing: -s * 0.16) {
            ForEach(Array(line.words.enumerated()), id: \.offset) { _, w in
                let a = shown(w)
                Text(w.text).font(font(s, .system(size: s, weight: .black).width(.condensed)))
                    .foregroundStyle(singing(w) ? lit : .white)
                    .opacity(a).offset(x: (1 - a) * (plan.leading ? -60 : 60))
            }
        }
        .frame(width: box.width * 0.88, alignment: plan.leading ? .leading : .trailing)
        .rotationEffect(.degrees(plan.tilt * 0.5))
        .position(x: box.width / 2, y: min(max(plan.anchor.y, 0.32), 0.62) * box.height)
    }

    private var scatter: some View {
        let longest = line.words.indices.max { line.words[$0].text.count < line.words[$1].text.count }
        return ZStack {
            ForEach(Array(line.words.enumerated()), id: \.offset) { k, w in
                var rng = Seeded(plan.seed &* 97 &+ k)
                let s = k == longest ? plan.size * 1.6 : plan.size * rng.range(0.75, 1.1)
                let half = CGFloat(w.text.count) * s * 0.28 / box.width
                let x = min(max(rng.range(0.2, 0.8), half + 0.05), 0.95 - half)
                let y = 0.2 + 0.56 * (Double(k) + 0.5) / Double(line.words.count) + rng.range(-0.03, 0.03)
                let a = shown(w)
                let wobble = sin(time * rng.range(0.5, 1.1) + Double(k)) * 6
                Text(w.text).font(font(s, k % 2 == 0 ? Font.system(size: s, weight: .heavy) : Font.serif(s, weight: .semibold).italic()))
                    .foregroundStyle(singing(w) ? lit : .white)
                    .scaleEffect(1 + (1 - a) * 0.5).opacity(a)
                    .rotationEffect(.degrees(rng.range(-8, 8)))
                    .position(x: x * box.width, y: y * box.height + wobble)
            }
        }
        .frame(width: box.width, height: box.height)
    }

    private var vertical: some View {
        let f = font(plan.size, .system(size: plan.size, weight: .heavy))
        let rise = (time - line.time) * 14
        return WordFlow(alignment: .leading, spacing: plan.size * 0.26, lineSpacing: 0) {
            ForEach(Array(line.words.enumerated()), id: \.offset) { _, w in word(w, f, rise: plan.size * 0.4) }
        }
        .frame(width: box.height * 0.64, alignment: .leading)
        .rotationEffect(.degrees(plan.leading ? -90 : 90))
        .position(x: (plan.leading ? 0.14 : 0.86) * box.width, y: box.height * 0.5 - rise)
    }

    private var punch: some View {
        let now = line.words.lastIndex { time >= $0.start - 0.05 } ?? 0
        let current = line.words.isEmpty ? nil : line.words[now]
        let chars = CGFloat(current?.text.count ?? 4)
        let s = min(150, box.width * 0.86 / max(chars * 0.55, 1))
        let pop = current.map { min(1, max(0, (time - $0.start + 0.05) / 0.18)) } ?? 1
        var rng = Seeded(plan.seed &* 13 &+ now)
        return VStack(spacing: 6) {
            Text(line.words.prefix(now).map(\.text).joined(separator: " "))
                .font(.system(size: 17, weight: .semibold)).foregroundStyle(.white.opacity(0.55)).lineLimit(2)
                .multilineTextAlignment(.center)
            if let current {
                Text(current.text).font(font(s, .system(size: s, weight: .black)))
                    .foregroundStyle(singing(current) ? lit : .white)
                    .scaleEffect(1.3 - 0.3 * pop).opacity(0.3 + 0.7 * pop)
                    .rotationEffect(.degrees(rng.range(-6, 6)))
                    .lineLimit(1).minimumScaleFactor(0.5)
            }
        }
        .frame(width: box.width * 0.9)
        .position(x: plan.anchor.x * box.width * 0.4 + box.width * 0.3, y: plan.anchor.y * box.height)
    }

    private var typewriter: some View {
        let typed = line.words.reduce(into: "") { text, w in
            let p = min(1, max(0, (time - w.start) / max(0.12, w.end - w.start)))
            guard p > 0 else { return }
            text += (text.isEmpty ? "" : " ") + String(w.text.prefix(max(1, Int((Double(w.text.count) * p).rounded(.up)))))
        }
        let blink = Int(time * 2.4) % 2 == 0
        return HStack(alignment: .lastTextBaseline, spacing: 2) {
            Text(typed.isEmpty ? " " : typed)
            Rectangle().fill(lit).frame(width: plan.size * 0.5, height: plan.size * 0.9).opacity(blink ? 0.9 : 0.15)
        }
        .font(face?.font(plan.size, weight: .medium) ?? .system(size: plan.size, weight: .medium, design: .monospaced))
        .foregroundStyle(.white)
        .frame(width: box.width * 0.72, alignment: .leading)
        .padding(18)
        .overlay { CornerBrackets().stroke(lit.opacity(0.7), lineWidth: 1.5) }
        .position(x: plan.anchor.x * box.width * 0.5 + box.width * 0.25, y: plan.anchor.y * box.height)
    }
}

/// Four corner marks round a box, like a viewfinder.
struct CornerBrackets: Shape {
    var length: CGFloat = 14

    func path(in r: CGRect) -> Path {
        var p = Path()
        for (corner, dx, dy) in [(CGPoint(x: r.minX, y: r.minY), 1.0, 1.0), (CGPoint(x: r.maxX, y: r.minY), -1.0, 1.0),
                                 (CGPoint(x: r.minX, y: r.maxY), 1.0, -1.0), (CGPoint(x: r.maxX, y: r.maxY), -1.0, -1.0)] {
            p.move(to: CGPoint(x: corner.x + dx * length, y: corner.y))
            p.addLine(to: corner)
            p.addLine(to: CGPoint(x: corner.x, y: corner.y + dy * length))
        }
        return p
    }
}
