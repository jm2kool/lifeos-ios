import SwiftUI

/// The words of the lyric video's line as things you can pick up: drag a word and it follows your finger; let go
/// and it flies off, bouncing off the sides of the phone and knocking into the other words, then settles and
/// glides back into its place in the line. Every word stays inside the screen.
@MainActor
final class LyricWorld {
    enum Phase { case home, free, returning }

    struct Body {
        var home: CGRect
        var pos: CGPoint
        var vel = CGVector.zero
        var phase = Phase.home
        var held = false
        /// Where the finger took hold, from the word's centre.
        var grip = CGSize.zero
        /// When it last moved quickly; a word left still for a moment goes home.
        var lastFast = Date.now
    }

    /// Whose words these are; a new line starts afresh.
    private(set) var lineID = -1
    private(set) var bodies: [Int: Body] = [:]
    /// The screen, in the stage's coordinates.
    var bounds = CGRect.zero
    private var lastStep: Date?
    private var lastBump = Date.distantPast

    static let space = "lyricStage"
    private let restitution: CGFloat = 0.72

    func line(_ id: Int) {
        guard id != lineID else { return }
        lineID = id
        bodies = [:]
    }

    func setHome(_ k: Int, _ rect: CGRect) {
        if var b = bodies[k] {
            b.home = rect
            if b.phase == .home { b.pos = CGPoint(x: rect.midX, y: rect.midY) }
            bodies[k] = b
        } else {
            bodies[k] = Body(home: rect, pos: CGPoint(x: rect.midX, y: rect.midY))
        }
    }

    func offset(_ k: Int) -> CGSize {
        guard let b = bodies[k] else { return .zero }
        return CGSize(width: b.pos.x - b.home.midX, height: b.pos.y - b.home.midY)
    }

    func isMoved(_ k: Int) -> Bool { bodies[k].map { $0.phase != .home } ?? false }

    // MARK: Your finger

    func drag(_ k: Int, to location: CGPoint, velocity: CGSize) {
        guard var b = bodies[k] else { return }
        if !b.held {
            b.held = true
            b.grip = CGSize(width: b.pos.x - location.x, height: b.pos.y - location.y)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        b.phase = .free
        b.pos = clamp(CGPoint(x: location.x + b.grip.width, y: location.y + b.grip.height), size: b.home.size)
        b.vel = CGVector(dx: velocity.width, dy: velocity.height)
        b.lastFast = .now
        bodies[k] = b
    }

    func release(_ k: Int, velocity: CGSize) {
        guard var b = bodies[k] else { return }
        b.held = false
        // A fling keeps most of its speed, capped so a word can't vanish in one frame.
        let cap: CGFloat = 2600
        b.vel = CGVector(dx: max(-cap, min(cap, velocity.width)), dy: max(-cap, min(cap, velocity.height)))
        b.lastFast = .now
        bodies[k] = b
    }

    // MARK: Moving on

    /// Moves everything on to `now`: friction, the walls, words hitting words, and the drift home.
    func step(_ now: Date) {
        let dt = min(1 / 30, max(0, now.timeIntervalSince(lastStep ?? now)))
        lastStep = now
        guard dt > 0, bodies.values.contains(where: { $0.phase != .home }) else { return }
        let keys = Array(bodies.keys).sorted()
        for k in keys {
            guard var b = bodies[k], !b.held, b.phase != .home else { continue }
            let target = CGPoint(x: b.home.midX, y: b.home.midY)
            if b.phase == .returning {
                // A soft spring back into the line.
                b.vel.dx += (target.x - b.pos.x) * 60 * dt
                b.vel.dy += (target.y - b.pos.y) * 60 * dt
                let damp = pow(0.0005, dt)
                b.vel.dx *= damp; b.vel.dy *= damp
            } else {
                let damp = pow(0.35, dt)   // air friction: about two-thirds of the speed gone each second
                b.vel.dx *= damp; b.vel.dy *= damp
            }
            b.pos.x += b.vel.dx * dt
            b.pos.y += b.vel.dy * dt
            let speed = hypot(b.vel.dx, b.vel.dy)
            if speed > 40 { b.lastFast = now }
            if b.phase == .free, now.timeIntervalSince(b.lastFast) > 1.6 { b.phase = .returning }
            if b.phase == .returning, hypot(target.x - b.pos.x, target.y - b.pos.y) < 1, speed < 8 {
                b.phase = .home; b.pos = target; b.vel = .zero
            }
            if b.phase == .free { bounceOffWalls(&b) }
            bodies[k] = b
        }
        collide(keys)
    }

    private func bounceOffWalls(_ b: inout Body) {
        guard bounds.width > 0 else { return }
        let w = b.home.width / 2, h = b.home.height / 2
        var hit: CGFloat = 0
        if b.pos.x - w < bounds.minX { b.pos.x = bounds.minX + w; hit = max(hit, abs(b.vel.dx)); b.vel.dx = abs(b.vel.dx) * restitution }
        if b.pos.x + w > bounds.maxX { b.pos.x = bounds.maxX - w; hit = max(hit, abs(b.vel.dx)); b.vel.dx = -abs(b.vel.dx) * restitution }
        if b.pos.y - h < bounds.minY { b.pos.y = bounds.minY + h; hit = max(hit, abs(b.vel.dy)); b.vel.dy = abs(b.vel.dy) * restitution }
        if b.pos.y + h > bounds.maxY { b.pos.y = bounds.maxY - h; hit = max(hit, abs(b.vel.dy)); b.vel.dy = -abs(b.vel.dy) * restitution }
        if hit > 120 { bump(hit) }
    }

    /// Words that overlap are pushed apart along the shorter overlap and swap speed along it (a word under your
    /// finger is the wall instead). A word at rest that's hit comes loose too.
    private func collide(_ keys: [Int]) {
        for i in keys.indices {
            for j in keys.indices where j > i {
                guard var a = bodies[keys[i]], var b = bodies[keys[j]],
                      a.phase != .returning, b.phase != .returning, a.phase != .home || b.phase != .home else { continue }
                let dx = b.pos.x - a.pos.x, dy = b.pos.y - a.pos.y
                let ox = (a.home.width + b.home.width) / 2 - abs(dx)
                let oy = (a.home.height + b.home.height) / 2 - abs(dy)
                guard ox > 0, oy > 0 else { continue }
                let alongX = ox < oy
                let push = alongX ? ox : oy
                let sign: CGFloat = (alongX ? dx : dy) >= 0 ? 1 : -1
                let (sa, sb): (CGFloat, CGFloat) = a.held ? (0, 1) : (b.held ? (1, 0) : (0.5, 0.5))
                if alongX { a.pos.x -= sign * push * sa; b.pos.x += sign * push * sb } else { a.pos.y -= sign * push * sa; b.pos.y += sign * push * sb }
                var va = alongX ? a.vel.dx : a.vel.dy, vb = alongX ? b.vel.dx : b.vel.dy
                let closing = (va - vb) * sign
                if closing > 0 {
                    if a.held { vb = va + restitution * (va - vb) }
                    else if b.held { va = vb + restitution * (vb - va) }
                    else { let mid = (va + vb) / 2; (va, vb) = (mid - restitution * (va - vb) / 2, mid + restitution * (va - vb) / 2) }
                    if alongX { a.vel.dx = va; b.vel.dx = vb } else { a.vel.dy = va; b.vel.dy = vb }
                    if closing > 120 { bump(closing) }
                }
                if a.phase == .home { a.phase = .free; a.lastFast = .now }
                if b.phase == .home { b.phase = .free; b.lastFast = .now }
                bodies[keys[i]] = a; bodies[keys[j]] = b
            }
        }
    }

    private func clamp(_ p: CGPoint, size: CGSize) -> CGPoint {
        guard bounds.width > 0 else { return p }
        let w = min(size.width / 2, bounds.width / 2), h = min(size.height / 2, bounds.height / 2)
        return CGPoint(x: min(max(p.x, bounds.minX + w), bounds.maxX - w), y: min(max(p.y, bounds.minY + h), bounds.maxY - h))
    }

    /// A tap of the Taptic Engine as a word hits something, harder for faster hits, never more than about 12 a second.
    private func bump(_ speed: CGFloat) {
        guard Date.now.timeIntervalSince(lastBump) > 0.08 else { return }
        lastBump = .now
        UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: min(1, 0.3 + speed / 2400))
    }
}

/// The lyric video's line, drawn like `KaraokeLine` (with its background vocals underneath) but with every word
/// one of `LyricWorld`'s bodies, so you can throw it around.
struct PhysicsLyricLine: View {
    let line: Lyrics.Line
    let style: KaraokeStyle
    let world: LyricWorld
    let clock: @MainActor () -> Double

    var body: some View {
        TimelineView(.animation) { ctx in
            let _ = world.step(ctx.date)
            let time = clock()
            let parts = AdlibSplit(line)
            VStack(alignment: style.alignment.horizontal, spacing: style.size * 0.1) {
                if !parts.lead.isEmpty { flow(parts.lead, base: 0, at: time, adlib: false) }
                if !parts.adlibs.isEmpty { flow(parts.adlibs, base: 1000, at: time, adlib: true) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(line.text)
        }
        .onAppear { world.line(line.id) }
        .onChange(of: line.id) { _, id in world.line(id) }
    }

    private func flow(_ list: [Lyrics.Word], base: Int, at time: Double, adlib: Bool) -> some View {
        let size = adlib ? style.size * 0.62 : style.size
        return WordFlow(alignment: style.alignment, spacing: size * 0.27, lineSpacing: size * 0.08) {
            ForEach(Array(list.enumerated()), id: \.offset) { k, word in
                let key = base + k
                KaraokeWord(text: adlib ? AdlibSplit.unbracketed(word.text) : word.text, progress: word.progress(at: time),
                            singing: time >= word.start && time < word.end, held: word.end - word.start > 0.9,
                            background: word.isBackground, style: style, adlib: adlib)
                    .offset(world.offset(key))
                    .zIndex(world.isMoved(key) ? 1 : 0)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(LyricWorld.space)) } action: { world.setHome(key, $0) }
                    .gesture(
                        DragGesture(minimumDistance: 2, coordinateSpace: .named(LyricWorld.space))
                            .onChanged { v in world.drag(key, to: v.location, velocity: v.velocity) }
                            .onEnded { v in world.release(key, velocity: v.velocity) }
                    )
                    .layoutValue(key: WordGap.self, value: word.space)
            }
        }
    }
}
