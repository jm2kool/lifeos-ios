import Foundation

/// Everything in `Thing.all`, drawn by its key. One light from up on the left, and your lamp's warmth from below.
enum ThingArt {
    /// Around (0, 0), about radius 1, standing on y = 1. Things that hang (lights, map, flag, clock, hammock, bell) fill the same space.
    /// `glow` is how brightly the ones with a light of their own burn. The same `t` always draws the same picture.
    static func draw(_ b: Brush, _ key: String, _ t: Double, glow: Double = 1) {
        switch key {
        case "mug": mug(b, t)
        case "plant": plant(b, t)
        case "lights": lights(b, t, glow)
        case "radio": radio(b, t, glow)
        case "cat": cat(b, t)
        case "rug": rug(b)
        case "gramophone": gramophone(b, t)
        case "telescope": telescope(b)
        case "hammock": hammock(b, t)
        case "globe": globe(b, t)
        case "lava": lava(b, t, glow)
        case "piano": piano(b, t, glow)
        case "helmet": helmet(b, t, glow)
        case "compass": compass(b, t)
        case "shell": shell(b)
        case "coin": coin(b, t)
        case "pearl": pearl(b, t, glow)
        case "shipbottle": shipbottle(b, t)
        case "map": map(b, t)
        case "spyglass": spyglass(b, t)
        case "tooth": tooth(b)
        case "idol": idol(b)
        case "ruby": ruby(b, t, glow)
        case "clock": clock(b)
        case "crown": crown(b, t, glow)
        case "star": star(b, t, glow)
        case "bell": bell(b, t)
        case "wheel": wheel(b)
        case "lantern": lantern(b, t, glow)
        case "teacup": teacup(b)
        case "sextant": sextant(b)
        case "musicbox": musicbox(b, t)
        case "anchor": anchor(b)
        case "hat": hat(b)
        case "key": key_(b)
        case "flag": flag(b, t)
        case "figurehead": figurehead(b)
        case "quill": quill(b, t)
        default: break
        }
    }

    // MARK: What it's all made of

    static let brass = RGBA("#E2A94F"), gold = RGBA("#FFCF66"), steel = RGBA("#6F829A"), wood = RGBA("#96603C"), cream = RGBA("#FBEBCB"), ink = RGBA("#141019")

    /// Light at one end, dark at the other: metal, wood, china.
    static func sheen(_ c: RGBA, _ from: Pt, _ to: Pt) -> Paint {
        .linear([Stop(c.lighter(0.42), 0), Stop(c, 0.34), Stop(c.darker(0.34), 0.74), Stop(c.darker(0.58), 1)], from: from, to: to)
    }

    /// A tube lying across, lit along its upper side.
    static func tube(_ c: RGBA, _ top: Double, _ bottom: Double) -> Paint {
        .linear([Stop(c.darker(0.15), 0), Stop(c.lighter(0.5), 0.24), Stop(c, 0.5), Stop(c.darker(0.6), 1)], from: Pt(0, top), to: Pt(0, bottom))
    }

    /// Something round, lit from up on the left.
    static func ball(_ c: RGBA, _ at: Pt, _ r: Double) -> Paint {
        .radial([Stop(c.lighter(0.55), 0), Stop(c.lighter(0.08), 0.32), Stop(c.darker(0.36), 0.72), Stop(c.darker(0.66), 1)], center: at + Pt(-0.36 * r, -0.42 * r), radius: r * 1.55)
    }

    static func shadow(_ b: Brush, _ w: Double) { pool(b, w, RGBA.black.alpha(0.3)) }

    /// Shade or light lying on the floor, soft all round.
    static func pool(_ b: Brush, _ w: Double, _ c: RGBA, glow: Bool = false) {
        for k in [1, 0.7, 0.42] { b.fill(.ellipse(Pt(0, 0.99), w * k, 0.09 * k), .fade(c, center: Pt(0, 0.99), radius: w * k), glow: glow) }
    }

    static func line(_ p: Pt...) -> Outline { Outline([.move(p[0])] + p.dropFirst().map { .line($0) }) }

    /// A four-pointed glint.
    static func glint(_ b: Brush, _ p: Pt, _ r: Double, _ k: Double = 1, _ c: RGBA = RGBA("#FFF6DC")) {
        guard k > 0.02 else { return }
        let n = r * 0.13
        b.light(p, r * 0.9, c.alpha(0.5 * k))
        b.fill(.polygon([p + Pt(0, -r), p + Pt(n, -n), p + Pt(r, 0), p + Pt(n, n), p + Pt(0, r), p + Pt(-n, n), p + Pt(-r, 0), p + Pt(-n, -n)]), c.alpha(k), glow: true)
    }

    /// Comes and goes once every `every` seconds: 0, up to 1 for a moment, and back.
    static func wink(_ t: Double, _ every: Double, _ off: Double = 0, _ long: Double = 0.16) -> Double {
        let q = (t / every + off).truncatingRemainder(dividingBy: 1)
        return q < long ? sin(q / long * .pi) : 0
    }
}
