import SwiftUI

/// One line of the lyric video, drawn in its scene (see `KineticPlan`) at a moment in the song. Everything is
/// worked out from the time, so it plays, pauses and scrubs smoothly: words land as they're sung (the sung word
/// in the cover's colour), the line keeps drifting while it's up, and it blurs away as the next one arrives.
/// The line is measured and kept inside `bounds`, so it never runs off the edge; with a `world` you can throw it.
struct KineticLine: View {
    let line: Lyrics.Line
    let plan: KineticPlan
    let time: Double
    let box: CGSize
    let lit: Color
    var face: AlbumFace?
    /// When the line starts leaving, if it is.
    var exit: Double?
    /// Where the words may go, in the stage's coordinates; the whole box when empty.
    var bounds: CGRect = .zero
    /// When set, you can pick the line (or, scattered, each word) up and throw it about.
    var world: LyricWorld?
    /// The line's index, which keys its bodies in `world`.
    var key = 0
    @State private var measured = CGSize.zero

    var body: some View {
        let gone = exit.map { min(1, max(0, (time - $0) / 0.9)) } ?? 0
        Group {
            if plan.scene == .scatter { scatter } else { placed }
        }
        .shadow(color: .black.opacity(0.35), radius: 14)
        .offset(y: -gone * 40)
        .scaleEffect(1 - gone * 0.12)
        .blur(radius: gone * 12)
        .opacity(1 - gone)
        .accessibilityHidden(true)
    }

    private var area: CGRect { bounds.isEmpty ? CGRect(origin: .zero, size: box) : bounds }
    private var drifted: CGSize {
        let age = max(0, time - line.time)
        return CGSize(width: plan.drift.dx * age * box.width, height: plan.drift.dy * age * box.height)
    }

    /// How far into a word's entrance we are, 0 … 1 (it starts a moment before it's sung).
    private func shown(_ w: Lyrics.Word) -> Double { min(1, max(0, (time - (w.start - 0.08)) / 0.28)) }
    private func singing(_ w: Lyrics.Word) -> Bool { time >= w.start && time < max(w.end, w.start + 0.15) }
    private func font(_ size: CGFloat, _ fallback: Font) -> Font { face?.font(size, weight: .bold) ?? fallback }

    // MARK: Keeping it on screen

    /// The scene at its spot, pulled back inside the screen by however much it would stick out, plus wherever
    /// you threw it.
    private var placed: some View {
        let (target, angle) = aim
        let size = turned(measured, by: angle)
        let centre = fit(CGPoint(x: target.x + drifted.width, y: target.y + drifted.height), size)
        let k = key * 1000 + 999
        if let world, measured != .zero {
            world.setHome(k, CGRect(x: centre.x - size.width / 2, y: centre.y - size.height / 2, width: size.width, height: size.height))
        }
        let moved = world?.offset(k) ?? .zero
        return content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { measured = $0 }
            .throwable(world, k)
            .rotationEffect(.degrees(angle))
            .position(x: centre.x + moved.width, y: centre.y + moved.height)
    }

    /// Where each scene wants the middle of the line, and how far it's turned.
    private var aim: (CGPoint, Double) {
        switch plan.scene {
        case .drift:
            return (CGPoint(x: plan.anchor.x * box.width, y: plan.anchor.y * box.height), plan.tilt)
        case .stack:
            return (CGPoint(x: box.width / 2, y: min(max(plan.anchor.y, 0.32), 0.62) * box.height), plan.tilt * 0.5)
        case .vertical:
            return (CGPoint(x: (plan.leading ? 0.14 : 0.86) * box.width, y: box.height * 0.5 - (time - line.time) * 14),
                    plan.leading ? -90 : 90)
        case .punch:
            return (CGPoint(x: plan.anchor.x * box.width * 0.4 + box.width * 0.3, y: plan.anchor.y * box.height), 0)
        case .typewriter, .scatter:
            return (CGPoint(x: plan.anchor.x * box.width * 0.5 + box.width * 0.25, y: plan.anchor.y * box.height), 0)
        }
    }

    /// The space a box takes once it's turned.
    private func turned(_ s: CGSize, by degrees: Double) -> CGSize {
        let a = degrees * .pi / 180, c = CGFloat(abs(cos(a))), n = CGFloat(abs(sin(a)))
        return CGSize(width: s.width * c + s.height * n, height: s.width * n + s.height * c)
    }

    /// The nearest middle that keeps something this big inside the screen (centred if it can't fit).
    private func fit(_ p: CGPoint, _ size: CGSize) -> CGPoint {
        func axis(_ v: CGFloat, _ half: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
            hi - lo <= half * 2 ? (lo + hi) / 2 : min(max(v, lo + half), hi - half)
        }
        return CGPoint(x: axis(p.x, size.width / 2, area.minX, area.maxX), y: axis(p.y, size.height / 2, area.minY, area.maxY))
    }

    // MARK: Scenes

    @ViewBuilder private var content: some View {
        switch plan.scene {
        case .drift: drift
        case .stack: stack
        case .vertical: vertical
        case .punch: punch
        default: typewriter
        }
    }

    private func word(_ w: Lyrics.Word, _ font: Font, rise: CGFloat, adlib: Bool = false) -> some View {
        let a = shown(w)
        return Text(adlib ? AdlibSplit.unbracketed(w.text) : w.text).font(font)
            .foregroundStyle(singing(w) ? lit : .white)
            .lineLimit(1).minimumScaleFactor(0.4)
            .opacity(adlib ? a * 0.8 : a).blur(radius: (1 - a) * 8).offset(y: (1 - a) * rise)
    }

    /// The line's words in rows, with any background vocals in (brackets) smaller on a row of their own under it.
    private func flow(_ f: Font, size: CGFloat, align: TextAlignment, lineSpacing: CGFloat) -> some View {
        let parts = AdlibSplit(line)
        let small = Font.system(size: size * 0.55, weight: .semibold)
        return VStack(alignment: align.horizontal, spacing: size * 0.12) {
            WordFlow(alignment: align, spacing: size * 0.28, lineSpacing: lineSpacing) {
                ForEach(Array(parts.lead.enumerated()), id: \.offset) { _, w in
                    word(w, f, rise: size * 0.5).layoutValue(key: WordGap.self, value: w.space)
                }
            }
            if !parts.adlibs.isEmpty {
                WordFlow(alignment: align, spacing: size * 0.18, lineSpacing: 0) {
                    ForEach(Array(parts.adlibs.enumerated()), id: \.offset) { _, w in
                        word(w, small, rise: size * 0.3, adlib: true).layoutValue(key: WordGap.self, value: w.space)
                    }
                }
            }
        }
    }

    private var drift: some View {
        let f = line.isBackground ? Font.serif(plan.size, weight: .regular).italic() : font(plan.size, .serif(plan.size, weight: .semibold))
        let align: TextAlignment = plan.leading ? .leading : .trailing
        return flow(f, size: plan.size, align: align, lineSpacing: plan.size * 0.06)
            .frame(width: min(box.width * 0.78, area.width), alignment: plan.leading ? .leading : .trailing)
            .opacity(line.isBackground ? 0.7 : 1)
    }

    private var stack: some View {
        let longest = CGFloat(line.words.map(\.text.count).max() ?? 4)
        let s = min(108, box.width * 0.84 / max(longest * 0.5, 1))
        return VStack(alignment: plan.leading ? .leading : .trailing, spacing: -s * 0.16) {
            ForEach(Array(line.words.enumerated()), id: \.offset) { _, w in
                let a = shown(w)
                Text(w.text).font(font(s, .system(size: s, weight: .black).width(.condensed)))
                    .foregroundStyle(singing(w) ? lit : .white)
                    .lineLimit(1).minimumScaleFactor(0.4)
                    .opacity(a).offset(x: (1 - a) * (plan.leading ? -60 : 60))
            }
        }
        .frame(width: min(box.width * 0.88, area.width), alignment: plan.leading ? .leading : .trailing)
    }

    private var scatter: some View {
        let longest = line.words.indices.max { line.words[$0].text.count < line.words[$1].text.count }
        return ZStack {
            ForEach(Array(line.words.enumerated()), id: \.offset) { k, w in
                var rng = Seeded(plan.seed &* 97 &+ k)
                let s: CGFloat = k == longest ? plan.size * 1.6 : plan.size * CGFloat(rng.range(0.75, 1.1))
                let half = Double(CGFloat(w.text.count) * s * 0.28 / box.width)
                let x = min(max(rng.range(0.2, 0.8), half + 0.05), 0.95 - half)
                let y = 0.2 + 0.56 * (Double(k) + 0.5) / Double(line.words.count) + rng.range(-0.03, 0.03)
                let a = shown(w)
                let wobble = sin(time * rng.range(0.5, 1.1) + Double(k)) * 6
                let tilt = rng.range(-8, 8)
                // Roughly how big the word is, to keep it on screen and to throw it.
                let size = CGSize(width: min(CGFloat(w.text.count) * s * 0.6, area.width), height: s * 1.2)
                let centre = fit(CGPoint(x: CGFloat(x) * box.width + drifted.width,
                                         y: CGFloat(y) * box.height + CGFloat(wobble) + drifted.height), size)
                let bodyKey = key * 1000 + k
                let _ = world?.setHome(bodyKey, CGRect(x: centre.x - size.width / 2, y: centre.y - size.height / 2,
                                                       width: size.width, height: size.height))
                let moved = world?.offset(bodyKey) ?? .zero
                Text(w.text).font(font(s, k % 2 == 0 ? Font.system(size: s, weight: .heavy) : Font.serif(s, weight: .semibold).italic()))
                    .foregroundStyle(singing(w) ? lit : .white)
                    .lineLimit(1).minimumScaleFactor(0.4)
                    .frame(maxWidth: area.width)
                    .scaleEffect(1 + (1 - a) * 0.5).opacity(a)
                    .throwable(world, bodyKey)
                    .rotationEffect(.degrees(tilt))
                    .position(x: centre.x + moved.width, y: centre.y + moved.height)
            }
        }
        .frame(width: box.width, height: box.height)
    }

    private var vertical: some View {
        let f = font(plan.size, .system(size: plan.size, weight: .heavy))
        return flow(f, size: plan.size, align: .leading, lineSpacing: 0)
            .frame(width: min(box.height * 0.64, area.height), alignment: .leading)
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
        .frame(width: min(box.width * 0.9, area.width))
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
        .frame(width: max(40, min(box.width * 0.72, area.width - 36)), alignment: .leading)
        .padding(18)
        .overlay { CornerBrackets().stroke(lit.opacity(0.7), lineWidth: 1.5) }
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
