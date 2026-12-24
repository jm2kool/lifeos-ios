import Foundation

/// The sound of the sea, worked out one sample at a time: water going past, a low note under it, and once in a while
/// somebody very large and very far away. The deeper you are, the darker and quieter it gets.
///
/// `fill` runs on the audio thread. It only does sums on memory it already has: nothing in it may allocate, lock or wait.
struct Drone {
    /// What the app asks for. It lives apart from the rest, because the app writes it while the sound is reading it.
    struct Wish {
        var loud: Float = 0
        var cutoff: Float = 700
    }

    static let rate = 44_100.0

    /// How far down the zones you are, 0 at the surface to 1 at the bottom of the map.
    static func sunk(_ depth: Double) -> Double {
        let marks: [(Double, Double)] = [(0, 0), (200, 0.22), (1_000, 0.46), (4_000, 0.74), (6_000, 0.87), (10_935, 1)]
        guard let i = marks.firstIndex(where: { $0.0 > depth }) else { return 1 }
        guard i > 0 else { return 0 }
        let a = marks[i - 1], b = marks[i]
        return a.1 + (b.1 - a.1) * (depth - a.0) / (b.0 - a.0)
    }

    static func wish(depth: Double) -> Wish {
        let k = sunk(depth)
        return Wish(loud: Float(1 - 0.58 * k), cutoff: Float(780 * pow(0.24, k)))
    }

    private struct Water {
        var a: Float = 0, b: Float = 0, c: Float = 0
        mutating func next(_ white: Float, _ k: Float) -> Float {
            a += (white - a) * k
            b += (a - b) * k
            c += (b - c) * 0.004
            // What's left once the rumble no speaker can play is taken away.
            return b - c
        }
    }

    private var loud: Float = 0, cutoff: Float = 780
    private var left = Water(), right = Water(), both = Water()
    private var noise: UInt32 = 0x9E37_79B9
    private var t = 0.0
    private var low = 0.0, mid = 0.0, high = 0.0
    // Somebody singing, a long way off.
    private var until = 24.0, song = -1.0, long = 4.0, from = 220.0, bend = 0.7, voice = 0.0, again = false
    private let echo: UnsafeMutablePointer<Float>
    private static let room = 26_460
    private var spot = 0, damp: Float = 0

    init() {
        echo = .allocate(capacity: Self.room)
        echo.initialize(repeating: 0, count: Self.room)
    }

    /// Only for tests. The app keeps its one sea for good.
    func free() { echo.deallocate() }

    private mutating func white() -> Float {
        noise ^= noise << 13
        noise ^= noise >> 17
        noise ^= noise << 5
        return Float(noise) * (2 / 4_294_967_296) - 1
    }

    private mutating func any() -> Double { Double(white()) * 0.5 + 0.5 }

    /// The next bit of a song, or silence. One long falling note, sometimes with a second one after it.
    private mutating func sing() -> Float {
        let dt = 1 / Self.rate
        if song < 0 {
            until -= dt
            guard until <= 0 else { return 0 }
            song = 0
            long = 3.2 + any() * 2.6
            from = again ? from * 0.84 : 190 + any() * 110
            bend = again ? 1.22 : 0.62 + any() * 0.16
        }
        let q = song / long
        song += dt
        guard q < 1 else {
            song = -1
            again = !again && any() < 0.5
            until = again ? 1.4 + any() * 2 : 50 + any() * 80
            return 0
        }
        let shape = sin(.pi * q), ease = q * q * (3 - 2 * q)
        voice += from * (1 + (bend - 1) * ease) * (1 + 0.012 * sin(song * 26) * q) * dt
        voice -= voice.rounded(.down)
        let a = voice * 2 * .pi
        return Float((sin(a) + 0.28 * sin(a * 2) + 0.1 * sin(a * 3)) * shape * shape)
    }

    mutating func fill(_ l: UnsafeMutablePointer<Float>, _ r: UnsafeMutablePointer<Float>, _ count: Int, _ wish: Wish) {
        let dt = 1 / Self.rate
        for i in 0..<count {
            // About a second to come up or die away, and the colour changes slower still.
            loud += (wish.loud - loud) * 0.000_065
            cutoff += (wish.cutoff - cutoff) * 0.000_02
            t += dt
            if t > 100_000 { t = 0 }
            let swell = Float(0.62 + 0.24 * sin(t * 0.41) + 0.14 * sin(t * 0.67 + 1.3))
            let k = min(0.5, cutoff * Float(2 * .pi / Self.rate)) * (0.8 + 0.45 * swell)
            let shared = both.next(white(), k), a = left.next(white(), k), b = right.next(white(), k)
            // The darker it is, the less of the noise gets through, so some of it is given back.
            let lift = 0.42 * (780 / max(120, cutoff)).squareRoot() * swell

            low += 73.4 * dt; low -= low.rounded(.down)
            mid += 110.3 * dt; mid -= mid.rounded(.down)
            high += 146.6 * dt; high -= high.rounded(.down)
            let bright = min(1, cutoff / 600)
            let hum = Float(sin(low * 2 * .pi) * (0.8 + 0.2 * sin(t * 0.23)) + sin(mid * 2 * .pi) * (0.34 + 0.16 * sin(t * 0.31 + 2))) * 0.03
                + Float(sin(high * 2 * .pi) * (0.5 + 0.5 * sin(t * 0.17 + 4))) * 0.014 * bright

            let old = echo[spot]
            damp += (old - damp) * 0.09
            let far = sing()
            echo[spot] = far * 0.5 + damp * 0.62
            spot += 1
            if spot == Self.room { spot = 0 }
            let song = (far * 0.35 + old) * 0.026

            l[i] = ((shared * 0.8 + a * 0.6) * lift + hum + song) * loud
            r[i] = ((shared * 0.8 + b * 0.6) * lift + hum + song * 0.8) * loud
        }
    }
}
