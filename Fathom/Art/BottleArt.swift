import Foundation

/// A message in a bottle, and the bubble a parked thought floats off in.
enum BottleArt {
    /// Where the words go: the paper, in the bottle's own units.
    static let paper = (center: Pt(-0.56, 0), half: Pt(1.62, 0.62))

    /// Lying on its side around (0, 0), 6 across and 2 high, neck to the right. `cork` goes from 0, out and hovering, to 1.
    static func draw(_ b: Brush, cork: Double = 1, _ t: Double = 0) {
        b.light(Pt(-0.4, 0), 3.6, RGBA("#7FD6FF", 0.2))
        b.light(Pt(-0.5, 0), 2.3, RGBA.lamp.alpha(0.3 + 0.05 * sin(t * 1.3)))
        sparks(b, t)
        // The far side of the glass, green at the edges where it's thickest.
        b.fill(body, .linear([Stop(RGBA("#9BE8D8", 0.34), 0), Stop(RGBA("#2C7F86", 0.2), 0.3), Stop(RGBA("#0E3C4A", 0.34), 0.75), Stop(RGBA("#7FE0CF", 0.32), 1)], from: Pt(0, -1), to: Pt(0, 1)))
        b.stroke(.smooth([Pt(-2.4, -0.7), Pt(-2.2, -0.3), Pt(-2.14, 0), Pt(-2.2, 0.3), Pt(-2.4, 0.7)]), RGBA("#C9FFF2", 0.35), 0.05)
        scroll(b)
        stopper(b, max(0, min(1, cork)), t)
        glass(b, t)
        twine(b)
    }

    private static let body = Outline([
        .move(Pt(-2.3, -0.98)), .line(Pt(0.95, -0.98)), .curve(Pt(1.62, -0.98), Pt(1.5, -0.38), Pt(2.08, -0.36)), .line(Pt(2.62, -0.34)),
        .line(Pt(2.62, 0.34)), .line(Pt(2.08, 0.36)), .curve(Pt(1.5, 0.38), Pt(1.62, 0.98), Pt(0.95, 0.98)), .line(Pt(-2.3, 0.98)),
        .curve(Pt(-2.56, 0.98), Pt(-2.66, 0.86), Pt(-2.66, 0.62)), .line(Pt(-2.66, -0.62)), .curve(Pt(-2.66, -0.86), Pt(-2.56, -0.98), Pt(-2.3, -0.98)), .close,
    ])

    /// A sheet that was rolled up once and still remembers it.
    private static func scroll(_ b: Brush) {
        let c = paper.center, h = paper.half, l = c.x - h.x, r = c.x + h.x
        let sheet = Outline([.move(Pt(l, -h.y - 0.03)), .curve(Pt(l + 1, -h.y + 0.05), Pt(r - 1, -h.y - 0.07), Pt(r, -h.y)),
                             .line(Pt(r, h.y)), .curve(Pt(r - 1, h.y - 0.06), Pt(l + 1, h.y + 0.07), Pt(l, h.y + 0.03)), .close])
        b.fill(.ellipse(Pt(c.x, 0.76), h.x * 0.96, 0.12), RGBA("#02131C", 0.4))
        b.fill(sheet, .linear([Stop(RGBA("#D9B77C"), 0), Stop(RGBA("#FFF0CD"), 0.12), Stop(RGBA("#FFF6DF"), 0.5), Stop(RGBA("#F6E0B4"), 0.88), Stop(RGBA("#C79F63"), 1)], from: Pt(l, 0), to: Pt(r, 0)))
        // The curls at both ends.
        for (x, s) in [(l, -1.0), (r, 1.0)] {
            b.fill(.box(x - 0.11, -h.y - 0.06, 0.22, h.y * 2 + 0.12, 0.09), .linear([Stop(RGBA("#B88D52"), 0), Stop(RGBA("#FFF1D0"), 0.5 - 0.15 * s), Stop(RGBA("#A9793F"), 1)], from: Pt(x - 0.11, 0), to: Pt(x + 0.11, 0)))
            for y in [-h.y - 0.05, h.y + 0.05] {
                b.fill(.ellipse(Pt(x, y), 0.105, 0.045), RGBA("#C99E62"))
                b.stroke(.ellipse(Pt(x, y), 0.055, 0.022), RGBA("#7D5426", 0.8), 0.018)
            }
        }
    }

    private static func stopper(_ b: Brush, _ k: Double, _ t: Double) {
        // Out, it hangs in the water by the neck. In, half of it shows.
        let out = 1 - k
        let c = b.at(Pt(2.66 + out * 0.62, -out * (0.42 + 0.05 * sin(t * 1.7))), angle: -out * 0.55)
        let bark = [Stop(RGBA("#F0C58C"), 0), Stop(RGBA("#D29A5C"), 0.45), Stop(RGBA("#7F4F28"), 1)]
        c.fill(.polygon([Pt(-0.3, -0.23), Pt(0.3, -0.3), Pt(0.3, 0.3), Pt(-0.3, 0.23)]), .linear(bark, from: Pt(0, -0.3), to: Pt(0, 0.3)))
        c.fill(.ellipse(Pt(0.3, 0), 0.075, 0.3), .linear([Stop(RGBA("#FFDDAA"), 0), Stop(RGBA("#BC8347"), 1)], from: Pt(0, -0.3), to: Pt(0, 0.3)))
        for p in [Pt(-0.12, -0.08), Pt(0.08, 0.1), Pt(0.12, -0.14), Pt(-0.04, 0.16)] { c.fill(.ellipse(p, 0.035, 0.022), RGBA("#6E4220", 0.7)) }
    }

    /// The near side: rims, long highlights, and the lip.
    private static func glass(_ b: Brush, _ t: Double) {
        b.fill(body, .linear([Stop(RGBA("#D9FFF6", 0.2), 0), Stop(RGBA("#D9FFF6", 0.02), 0.28), Stop(RGBA("#0B4A57", 0.03), 0.7), Stop(RGBA("#0B4A57", 0.3), 1)], from: Pt(0, -1), to: Pt(0, 1)))
        b.stroke(body, .linear([Stop(RGBA("#E6FFF8", 0.95), 0), Stop(RGBA("#7FD9CC", 0.5), 0.5), Stop(RGBA("#BFF7EA", 0.75), 1)], from: Pt(0, -1), to: Pt(0, 1)), 0.05)
        b.fill(.ribbon([Pt(-2.3, -0.76), Pt(-1.2, -0.81), Pt(0, -0.81), Pt(0.9, -0.76), Pt(1.3, -0.54)]) { 0.02 + 0.1 * sin(.pi * $0) }, RGBA.white.alpha(0.75), glow: true)
        b.fill(.ribbon([Pt(-2.0, 0.84), Pt(-0.6, 0.87), Pt(0.7, 0.83)]) { 0.055 * sin(.pi * $0) }, RGBA("#C9FFF2", 0.6), glow: true)
        b.fill(.ribbon([Pt(-2.5, -0.6), Pt(-2.53, -0.2), Pt(-2.5, 0.1)]) { 0.07 * sin(.pi * $0) }, RGBA.white.alpha(0.5), glow: true)
        b.fill(.ribbon([Pt(1.62, -0.34), Pt(1.9, -0.23), Pt(2.4, -0.21)]) { 0.06 * sin(.pi * $0) }, RGBA.white.alpha(0.7), glow: true)
        // A slow glint, going along it now and then.
        let g = (t * 0.16).truncatingRemainder(dividingBy: 1) * 7 - 3.4
        if g > -2.4, g < 0.7 { b.fill(.polygon([Pt(g, -0.94), Pt(g + 0.3, -0.94), Pt(g + 0.02, 0.94), Pt(g - 0.28, 0.94)]), RGBA.white.alpha(0.1 * sin(.pi * (g + 2.4) / 3.1)), glow: true) }
        b.fill(.box(2.44, -0.43, 0.2, 0.86, 0.09), .linear([Stop(RGBA("#EAFFF9", 0.9), 0), Stop(RGBA("#57B5AC", 0.75), 0.4), Stop(RGBA("#1C5E66", 0.8), 1)], from: Pt(0, -0.43), to: Pt(0, 0.43)))
    }

    private static func twine(_ b: Brush) {
        for i in 0..<3 {
            let x = 1.98 + Double(i) * 0.1
            b.stroke(.smooth([Pt(x, -0.4), Pt(x + 0.05, 0), Pt(x, 0.4)]), RGBA("#7D5A33"), 0.1)
            b.stroke(.smooth([Pt(x - 0.01, -0.38), Pt(x + 0.04, -0.1)]), RGBA("#E8C590"), 0.045)
        }
        b.stroke(.smooth([Pt(2.08, 0.38), Pt(1.9, 0.62), Pt(1.98, 0.86)]), RGBA("#C9A06A"), 0.055)
        b.stroke(.smooth([Pt(2.1, 0.38), Pt(2.26, 0.58), Pt(2.2, 0.76)]), RGBA("#A9824E"), 0.055)
    }

    /// Small lights that came along for the ride.
    private static func sparks(_ b: Brush, _ t: Double) {
        for i in 0..<9 {
            let f = Double(i), up = (t * 0.09 + f * 0.37).truncatingRemainder(dividingBy: 1)
            let p = Pt(-2.6 + (f * 1.7).truncatingRemainder(dividingBy: 5.4) + 0.14 * sin(t + f * 2), 1.5 - up * 3), k = sin(.pi * up)
            b.light(p, 0.2, RGBA("#7CF5E0", 0.5 * k))
            b.fill(.circle(p, 0.028), RGBA("#E5FFFA", 0.9 * k), glow: true)
        }
    }

    // MARK: The bubble

    /// Around (0, 0), as big as whatever is in it. It wobbles, being a bubble.
    static func bubble(_ b: Brush, half: Pt, _ t: Double) {
        let r = min(half.x, half.y), n = 28
        let edge = (0..<n).map { i -> Pt in
            let a = Double(i) / Double(n) * 2 * .pi, c = cos(a), s = sin(a)
            // Between an ellipse and a box, so a long line gets a long bubble.
            let q = pow(pow(abs(c), 2.7) + pow(abs(s), 2.7), -1 / 2.7), w = 1 + 0.018 * sin(a * 3 + t * 2.1) + 0.014 * sin(a * 2 - t * 1.6)
            return Pt(c * q * half.x * w, s * q * half.y * w)
        }
        let skin = Outline.smooth(edge, closed: true)
        b.fill(skin, .linear([Stop(RGBA("#BFE9FF", 0.26), 0), Stop(RGBA("#123C58", 0.3), 0.45), Stop(RGBA("#7FB8E8", 0.22), 1)], from: Pt(0, -half.y), to: Pt(0, half.y)))
        b.stroke(skin, RGBA("#8FD2F5", 0.16), r * 0.24, glow: true)
        b.stroke(skin, .linear([Stop(RGBA("#F2FBFF", 0.95), 0), Stop(RGBA("#8FC9F0", 0.6), 0.45), Stop(RGBA("#D9B8FF", 0.6), 0.75), Stop(RGBA("#B8FFF0", 0.85), 1)], from: Pt(-half.x * 0.6, -half.y), to: Pt(half.x * 0.6, half.y)), 1.6)
        // Light caught on the shoulder, and its reflection underneath.
        func along(_ from: Double, _ to: Double, _ inset: Double) -> [Pt] {
            (0...6).map { j in
                let a = from + (to - from) * Double(j) / 6, c = cos(a), s = sin(a), q = pow(pow(abs(c), 2.7) + pow(abs(s), 2.7), -1 / 2.7)
                return Pt(c * q * (half.x - r * inset), s * q * (half.y - r * inset))
            }
        }
        b.fill(.ribbon(along(.pi * 1.05, .pi * 1.36, 0.24)) { r * 0.13 * sin(.pi * $0) }, RGBA.white.alpha(0.85), glow: true)
        b.fill(.ribbon(along(.pi * 0.08, .pi * 0.3, 0.2)) { r * 0.07 * sin(.pi * $0) }, RGBA("#D6C2FF", 0.7), glow: true)
        // A few small ones hurrying after it.
        for i in 0..<5 {
            let f = Double(i), p = Pt(sin(f * 2.3 + t * 1.3) * r * 0.55 + (f - 2) * r * 0.24, half.y + r * (0.3 + f * 0.26)), q = r * (0.15 - f * 0.02)
            b.fill(.circle(p, q), RGBA("#BFE9FF", 0.14), glow: true)
            b.stroke(.circle(p, q), RGBA("#D3EEFB", 0.7), 1)
            b.fill(.circle(p + Pt(-q * 0.35, -q * 0.35), q * 0.24), RGBA.white.alpha(0.85))
        }
    }
}
