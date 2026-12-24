import Foundation

extension CabinUpper {
    // MARK: Pinch's shop

    private static let stock = ["tophat", "duck", "airtank", "lighthouse", "beanie", "shades", "partyhat", "turtleshell"]

    static func shop(_ b: Brush, _ t: Double) {
        // Striped paper, so faint you'd only notice if you were queueing.
        b.fill(R.all(stride(from: 786.0, to: 1240, by: 40).map { R.box($0, 118, 18, 382, 0) }), RGBA("#FFD9A0", 0.055))
        // The shelves, with somebody's whole life savings on them.
        let x = 884.0, w = 252.0, top = 262.0, c = R.wood
        b.fill(R.box(x - 4, top + 4, w + 14, 300, 8), RGBA.black.alpha(0.28))
        b.fill(R.box(x, top, w, 300, 6), R.down(c, top, 300, light: 0.1, dark: 0.45))
        for r in 0..<2 {
            let y = top + 24 + Double(r) * 86
            b.fill(R.box(x + 10, y, w - 20, 74, 4), .linear([Stop(RGBA("#5B3520"), 0), Stop(RGBA("#2A1510"), 1)], from: Pt(0, y), to: Pt(0, y + 74)))
            for i in 0..<4 {
                let p = Pt(x + 41 + Double(i) * 57, y + 40)
                b.light(p + Pt(0, -14), 44, RGBA("#FFC97A", 0.36))
                b.fill(.ellipse(p + Pt(0, 32), 20, 3), RGBA.black.alpha(0.4))
                WareArt.draw(b.at(p + Pt(0, 4), scale: 23), stock[r * 4 + i], t)
            }
            b.fill(R.box(x + 6, y + 72, w - 12, 9, 2), R.down(c.lighter(0.14), y + 72, 9, light: 0.35))
            b.fill(R.all((0..<4).map { R.box(x + 32 + Double($0) * 57, y + 74, 18, 9, 1.5) }), RGBA("#FBEBCB"))
        }
        b.fill(R.box(x + 10, top + 196, w - 20, 98, 4), RGBA("#2A1510"))
        awning(b, t)
        bunting(b, t)
        // The sign, on its bracket.
        b.stroke(R.all([.smooth([Pt(784, 292), Pt(808, 286), Pt(838, 288)]), .smooth([Pt(786, 318), Pt(800, 312), Pt(808, 290)])]), RGBA("#20282D"), 4.5)
        let n = b.at(Pt(824, 288), angle: 0.06 * sin(t * 0.9))
        b.light(Pt(824, 340), 70, RGBA("#FFD27A", 0.3))
        n.stroke(R.lines([(Pt(-12, 0), Pt(-12, 24)), (Pt(12, 0), Pt(12, 24))]), R.brass, 2)
        n.fill(.circle(Pt(2, 55), 33), RGBA.black.alpha(0.3))
        n.fill(.circle(Pt(0, 52), 32), R.down(teak, 20, 64, light: 0.2))
        n.stroke(.circle(Pt(0, 52), 30), R.brass.lighter(0.1), 3)
        WareArt.sandDollar(n.at(Pt(0, 52), scale: 21), t)
        b.fill(.ellipse(Pt(1010, 712), 128, 20), RGBA("#8E3B35", 0.85))
        b.stroke(.ellipse(Pt(1010, 712), 120, 17), RGBA("#F3D59B", 0.7), 2)
    }

    private static func awning(_ b: Brush, _ t: Double) {
        let n = 10, x = 866.0, w = 28.8
        for (odd, c) in [(0, RGBA("#D2553F")), (1, RGBA("#FFF0D2"))] {
            var o: [Outline] = [], tips: [Outline] = []
            for i in stride(from: odd, to: n, by: 2) {
                let a = x + Double(i) * w, up = 892 + 23.6 * Double(i), dip = 1.6 * sin(t * 1.1 + Double(i) * 0.7)
                o.append(.polygon([Pt(up, 200), Pt(up + 23.6, 200), Pt(a + w, 256), Pt(a, 256)]))
                tips.append(Outline([.move(Pt(a, 255)), .line(Pt(a + w, 255)), .curve(Pt(a + w, 276 + dip), Pt(a, 276 + dip), Pt(a, 255)), .close]))
            }
            b.fill(R.all(o), .linear([Stop(c.darker(0.32), 0), Stop(c, 0.8), Stop(c.lighter(0.12), 1)], from: Pt(0, 200), to: Pt(0, 256)))
            b.fill(R.all(tips), .linear([Stop(c.darker(0.08), 0), Stop(c.darker(0.3), 1)], from: Pt(0, 255), to: Pt(0, 274)))
        }
        b.fill(R.box(888, 194, 244, 9, 3), R.down(R.brass, 194, 9, light: 0.3))
        b.fill(R.box(886, 276, 248, 16, 0), .linear([Stop(RGBA.black.alpha(0.4), 0), Stop(RGBA.black.alpha(0), 1)], from: Pt(0, 276), to: Pt(0, 292)))
    }

    private static func bunting(_ b: Brush, _ t: Double) {
        let ink = ["#FFB04D", "#6FC7B8", "#FBEBCB", "#E9745A"].map { RGBA($0) }
        var flags: [[Outline]] = Array(repeating: [], count: 4)
        for x0 in [802.0, 1010] {
            func at(_ q: Double) -> Pt { Pt(x0 + 208 * q, 136 + 152 * q * (1 - q)) }
            b.stroke(.smooth((0...8).map { at(Double($0) / 8) }), RGBA("#E7D3A8", 0.8), 1.6)
            for i in 0..<9 {
                let p = at((Double(i) + 0.5) / 9), a = 0.16 * sin(t * 1.6 + Double(i) + x0)
                flags[i % 4].append(.polygon([p + Pt(-8.5, 0), p + Pt(8.5, 0), p + Pt(-19 * sin(a), 19 * cos(a))]))
            }
        }
        for (i, o) in flags.enumerated() { b.fill(R.all(o), .linear([Stop(ink[i].darker(0.25), 0), Stop(ink[i], 1)], from: Pt(0, 140), to: Pt(0, 190))) }
    }

    // MARK: Dressing room

    static func dressing(_ b: Brush, _ t: Double, _ s: CabinDecks.Scene) {
        // Scallops, like scales.
        var scales: [Outline] = []
        for (n, y) in stride(from: 150.0, to: 480, by: 34).enumerated() {
            for x in stride(from: 1290.0 + Double(n % 2) * 22, to: 1750, by: 44) { scales.append(Outline([.move(Pt(x - 18, y)), .curve(Pt(x - 18, y + 24), Pt(x + 18, y + 24), Pt(x + 18, y))])) }
        }
        b.stroke(R.all(scales), RGBA("#F6D9A8", 0.13), 1.8)
        // A curtain to get changed behind.
        let red = RGBA("#A33F4B"), sway = s.calm ? 0 : 2.5 * sin(t * 0.6)
        b.fill(R.box(1290, 178, 88, 8, 4), R.down(R.brass, 178, 8, light: 0.35))
        b.fill(R.box(1290, 190, 74, 448, 0), RGBA("#0E1D22", 0.65))
        for i in 0..<4 {
            let x = 1290 + Double(i) * 16, f = sway * Double(i) / 3
            b.fill(Outline([.move(Pt(x, 186)), .line(Pt(x + 17, 186)), .curve(Pt(x + 20, 330), Pt(x + 14 + f, 480), Pt(x + 20 + f, 640)), .line(Pt(x - 1 + f, 640)), .curve(Pt(x + 3 + f, 480), Pt(x - 2, 330), Pt(x, 186)), .close]),
                   .linear([Stop(red.darker(0.5), 0), Stop(red.lighter(0.12), 0.45), Stop(red.darker(0.35), 1)], from: Pt(x - 1, 0), to: Pt(x + 20, 0)))
        }
        b.stroke(R.all((0..<5).map { .circle(Pt(1298 + Double($0) * 15, 184), 5) }), R.brass.lighter(0.2), 2)
        // Hats nobody has chosen yet.
        let y = 372.0
        b.fill(R.box(1520, y + 10, 178, 6, 1), RGBA.black.alpha(0.28))
        b.fill(R.box(1514, y, 184, 11, 3), R.down(cream, y, 11, light: 0.3, dark: 0.4))
        b.fill(R.all([1534.0, 1674].map { x in .polygon([Pt(x - 4, y + 11), Pt(x + 4, y + 11), Pt(x + 4, y + 30)]) }), cream.darker(0.4))
        hatbox(b, Pt(1552, y), 58, 40, RGBA("#E58A7A"), RGBA("#FFF0D2"))
        hatbox(b, Pt(1555, y - 47), 44, 28, RGBA("#F2D28A"), red)
        hatbox(b, Pt(1666, y), 50, 46, RGBA("#6FB0A8"), RGBA("#FFF0D2"))
        // One left out on its stand.
        let h = Pt(1610, y)
        b.stroke(R.lines([(h, h + Pt(0, -26))]), R.brass.darker(0.1), 4); b.fill(.ellipse(h + Pt(0, -1), 12, 3), R.brass)
        b.fill(.smooth([h + Pt(-16, -24), h + Pt(-14, -46), h + Pt(0, -54), h + Pt(14, -46), h + Pt(16, -24)], closed: true), .radial([Stop(RGBA("#7C93B4"), 0), Stop(RGBA("#2E4259"), 1)], center: h + Pt(-6, -46), radius: 34))
        b.fill(.ellipse(h + Pt(0, -24), 25, 5), RGBA("#26374A")); b.fill(R.box(h.x - 15, y - 33, 30, 6, 2), RGBA("#EDAA45"))
        // Bulbs round where the mirror stands, like backstage.
        let bulbs = (0..<9).map { i -> Pt in let a = .pi * (1 + Double(i) / 8); return Pt(1420 + 80 * cos(a), 510 + 142 * sin(a)) }
        for (i, p) in bulbs.enumerated() { b.light(p, 34, RGBA("#FFDDA0", 0.42 + 0.08 * sin(t * 2.1 + Double(i) * 2))) }
        b.fill(R.rivets(bulbs, 7), R.brass.darker(0.3)); b.fill(R.rivets(bulbs, 5.4), RGBA("#FFF4D6"))
        rug(b)
    }

    private static func hatbox(_ b: Brush, _ p: Pt, _ w: Double, _ h: Double, _ c: RGBA, _ stripe: RGBA) {
        b.fill(R.box(p.x - w / 2, p.y - h, w, h, 3), R.across(c.darker(0.08), p.x - w / 2, w))
        b.fill(R.all((0..<Int(w / 12)).map { R.box(p.x - w / 2 + 4 + Double($0) * 12, p.y - h + 9, 4, h - 9, 0) }), stripe.alpha(0.55))
        b.fill(R.box(p.x - w / 2 - 3, p.y - h - 2, w + 6, 11, 3), R.across(c.lighter(0.08), p.x - w / 2 - 3, w + 6))
        b.fill(R.all([.ellipse(p + Pt(-6, -h - 5), 7, 4), .ellipse(p + Pt(6, -h - 5), 7, 4)]), stripe)
        b.fill(.circle(p + Pt(0, -h - 4), 3), stripe.darker(0.25))
    }

    private static func rug(_ b: Brush) {
        let c = Pt(1500, 714), blue = RGBA("#2F5D7C")
        b.fill(.ellipse(c + Pt(0, 3), 152, 27), RGBA.black.alpha(0.3))
        b.fill(.ellipse(c, 150, 25), .linear([Stop(blue.darker(0.25), 0), Stop(blue.lighter(0.1), 1)], from: c + Pt(0, -25), to: c + Pt(0, 25)))
        b.stroke(.ellipse(c, 141, 21.5), RGBA("#F6E2B8"), 2.4)
        b.stroke(.smooth((0...28).map { i in Pt(c.x - 112 + Double(i) * 8, c.y + 5 * sin(Double(i) * .pi / 2)) }), RGBA("#8FD3E0", 0.8), 2.6)
    }
}
