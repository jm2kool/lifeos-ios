import Foundation

/// Letters as shapes: 100 is the size of the type, and they stand on y = 0. From open fonts (Alfa Slab One, Abril Fatface,
/// Playfair Display and Rozha One, all under the SIL Open Font License).
enum Letterform {
    private static let paths: [String: String] = [
        "A": "M75.4 -16.4H79.4V0H40.2V-16.4H46.2L44.6 -24.4H31L29.4 -16.4H35.4V0H1.2V-16.4H5.2L22.1 -77.8H58.5ZM33.2 -35H42.4L38.3 -54.9H37.3Z",
        "Q": "M8.1 -11.8Q1.4 -21.5 1.4 -38.9Q1.4 -59.2 11.4 -69.2Q21.5 -79.2 39.6 -79.2Q57.6 -79.2 67.7 -70.3Q77.8 -61.5 77.8 -43.9Q77.8 -36.3 75.4 -29.7Q72.9 -23 66.9 -17.4L67.4 -16.4H79.4V7.8Q58.2 7.8 45.5 6.5Q32.7 5.2 23.5 0.9Q14.3 -3.3 8.1 -11.8ZM46.4 -23.8V-54Q46.4 -61.4 39.6 -61.4Q32.8 -61.4 32.8 -54V-23.8Q32.8 -16.4 39.6 -16.4Q46.4 -16.4 46.4 -23.8Z",
        "R": "M2 -16.4H7V-61.4H2V-77.8H47.9Q60.8 -77.8 67.6 -72.5Q74.4 -67.2 74.4 -55.3Q74.4 -48.6 71.7 -43.7Q69 -38.8 64 -36.9L64.1 -35.9Q73.7 -34.4 73.7 -24.1V-16.4H78.4V0H46.7V-23.5Q46.7 -27.4 45.6 -29.4Q44.4 -31.4 42 -32.1Q39.5 -32.8 35 -32.8V-16.4H41.6V0H2ZM40.4 -45Q43.3 -45 44.8 -46.5Q46.2 -48.1 46.2 -51.4V-55Q46.2 -58.3 44.8 -59.9Q43.3 -61.4 40.4 -61.4H35V-45Z",
        "e": "M1.4 -27.8Q1.4 -42.1 9.4 -49.5Q17.4 -57 31.6 -57Q45.7 -57 52 -49.7Q58.2 -42.3 58.2 -31.4V-24.2H25.8V-23.6Q25.8 -19.9 28 -18.2Q30.2 -16.4 35.3 -16.4Q41.4 -16.4 46.9 -17.3Q52.4 -18.2 56.5 -19.6V-3.6Q53 -1.7 46.2 -0.2Q39.5 1.4 31.6 1.4Q17.4 1.4 9.4 -6Q1.4 -13.5 1.4 -27.8ZM37.4 -35.2V-36.4Q37.4 -39.8 36 -41.3Q34.5 -42.8 31.6 -42.8Q28.7 -42.8 27.2 -41.2Q25.8 -39.7 25.8 -36.4V-35.2Z",
        "?": "M15.3 -26.5Q15.3 -31 17 -34.4Q18.6 -37.7 20.9 -39.8Q23.2 -41.9 26.8 -44.4Q30.4 -46.9 32.1 -48.7Q33.8 -50.5 33.8 -53Q33.8 -57 27.8 -57Q23.1 -57 17.3 -55.2Q11.5 -53.4 6.7 -51.1L1.4 -71.5Q8 -74.6 16.7 -76.9Q25.4 -79.2 34 -79.2Q42.5 -79.2 48.9 -76.7Q55.2 -74.1 58.6 -69.4Q62 -64.7 62 -58.5Q62 -53.1 60.2 -49.4Q58.5 -45.7 56 -43.4Q53.5 -41 49.4 -38.2Q46 -35.8 44 -34Q41.9 -32.2 40.6 -29.6Q39.2 -27 39.2 -23.4V-21.9H15.3ZM15.3 0V-16.4H39.1V0Z",
        "!": "M6.6 -21.9 2 -72.8V-77.8H31.9V-72.8L27.2 -21.9ZM5.6 0V-16.4H28.2V0Z",
        "a": "M60.1 -16.4V0H33.7V-6.8Q31.5 -3.6 27.6 -1.1Q23.6 1.4 17.9 1.4Q10.4 1.4 6.1 -2.6Q1.8 -6.6 1.8 -13.9Q1.8 -32.8 33.9 -33.3Q33.6 -36.7 31.3 -38Q29 -39.2 23.5 -39.2Q19 -39.2 13.9 -38.2Q8.7 -37.3 4.4 -35.7V-54.1Q9.7 -55.4 15.9 -56.2Q22.1 -57 28 -57Q42.9 -57 49.3 -51.6Q55.7 -46.2 55.7 -34.9V-16.4ZM33.7 -23.4Q29.2 -23.4 26.8 -22.2Q24.3 -21 24.3 -18.2Q24.3 -16.5 25.4 -15.4Q26.4 -14.4 28.3 -14.4Q30.9 -14.4 32.3 -16.6Q33.7 -18.8 33.7 -22.8Z",
        "g": "M41.1 -52.8 43.9 -54.5Q44.5 -57.6 41.5 -57.6Q37.2 -57.6 37.2 -51Q37.2 -48.4 37.9 -45Q45.5 -39.9 45.5 -32Q45.5 -24 40 -19.6Q34.5 -15.2 25.1 -15.2Q21.2 -15.2 17 -16Q12.6 -13.2 12.6 -11.8Q12.6 -10.4 19 -10.4H29.2Q51.9 -10.4 51.9 5.9Q51.9 14.7 45.1 19.9Q38.2 25 23.7 25Q-1 25 -1 14.3Q-1 8.5 6.7 6.3L12.7 9Q11.9 11.9 11.9 14.5Q11.9 23.1 24.7 23.1Q32.5 23.1 36.7 20.2Q40.9 17.3 40.9 13Q40.9 8.7 38.4 7.3Q35.8 5.8 28.2 5.8H18.5Q10.4 5.8 6.9 3.1Q3.4 0.4 3.4 -3.5Q3.4 -7.5 5.9 -10.2Q8.4 -12.8 14.8 -16.7Q3.2 -20 3.2 -31.9Q3.2 -39.4 8.6 -44Q14 -48.6 24.8 -48.6Q31.3 -48.6 35.9 -46.1Q35.3 -48.8 35.3 -51Q35.3 -56.6 38.3 -59.1Q41.3 -61.6 45 -61.6Q48.7 -61.6 51 -59.7Q53.2 -57.7 53.2 -54.3Q53.2 -50.9 51.4 -49.2Q49.6 -47.6 47 -47.6Q44.5 -47.6 42.9 -49Q41.2 -50.3 41.1 -52.8ZM19.9 -34.1V-28.7Q19.9 -22 21.1 -19.6Q22.2 -17.2 24.6 -17.2Q26.9 -17.2 28 -19.6Q29 -21.9 29 -29.2V-34.1Q29 -41.9 28 -44.4Q27 -46.8 24.6 -46.8Q22.3 -46.8 21.1 -44.2Q19.9 -41.7 19.9 -34.1Z",
        "&": "M51.5 22.6Q56.4 22.6 59.1 17.9Q61.7 13.2 61.7 6.3Q61.7 -0.6 56.4 -7.7Q48.8 1 35.5 1Q22.2 1 14.4 -3.5Q6.5 -8 6.5 -17.7Q6.5 -24.4 10.1 -28.5Q13.7 -32.6 22.2 -34.5Q13.4 -42.5 13.4 -52Q13.4 -61.4 20.1 -66.2Q26.7 -71.1 36.6 -71.1Q46.5 -71.1 51.5 -67.5Q56.4 -63.9 56.4 -57.8Q56.4 -47.2 40.3 -41.6Q42.3 -40.3 47.6 -37Q58.7 -29.8 63.3 -25.4Q64.8 -32.5 65 -40H57.1V-42H74.5V-40H67.5Q67.3 -30.6 65.6 -23.1Q69.9 -18.3 72.1 -13.9Q74.3 -9.5 74.3 -2.8Q74.3 8 66.7 16.5Q59.1 25 49.4 25Q42.9 25 39.3 22.3Q35.7 19.6 35.7 15.4Q35.7 11.2 38.1 8.9Q40.4 6.5 44 6.5Q52 6.5 52 13.7Q52 15.2 51.4 17.3H47.9Q46.1 22.6 51.5 22.6ZM37.9 -1.6Q48.5 -1.6 54.7 -9.8Q50.1 -14.6 41.8 -20.2Q27.5 -29.6 23.6 -33Q22.1 -29.8 22.1 -20Q22.1 -10.2 26 -5.9Q29.9 -1.6 37.9 -1.6ZM38.5 -42.8Q42.7 -45 43.8 -48.1Q44.8 -51.2 44.8 -57.2Q44.8 -69 36.1 -69Q32.3 -69 29.6 -66.7Q26.9 -64.3 26.9 -59.2Q26.9 -54.1 29.3 -50.8Q31.7 -47.5 38.5 -42.8Z",
        "“": "M36.5 -75.5 37.4 -74.1Q28.1 -68 28.1 -61.9Q28.1 -58.8 30.8 -58.3L35 -62.2Q37 -61.5 38.7 -59.7Q40.3 -57.8 40.3 -54.9Q40.3 -52 38 -50Q35.7 -47.9 32 -47.9Q28.2 -47.9 25.8 -50.5Q23.3 -53 23.3 -57.5Q23.3 -67.3 36.5 -75.5ZM17.7 -75.5 18.6 -74.1Q9.3 -68 9.3 -61.9Q9.3 -58.8 12 -58.3L16.2 -62.2Q18.2 -61.5 19.9 -59.7Q21.5 -57.8 21.5 -54.9Q21.5 -52 19.2 -50Q16.9 -47.9 13.2 -47.9Q9.4 -47.9 7 -50.5Q4.5 -53 4.5 -57.5Q4.5 -67.3 17.7 -75.5Z",
        ",": "M8.6 15.6 7.4 14.1Q13.6 8.8 15.5 5.9Q17.4 2.9 17.4 -0.6Q17.4 -4.2 14.3 -4.6L9.5 -0.3Q7.2 -1.1 5.3 -3.2Q3.5 -5.2 3.5 -8.5Q3.5 -11.7 5.9 -14Q8.2 -16.3 12.4 -16.3Q16.5 -16.3 19.1 -13.1Q21.7 -9.9 21.7 -4.6Q21.7 0.7 18.6 5.6Q15.5 10.5 8.6 15.6Z",
        // Mathematics
        "π": "M57.1 -51.8Q57.1 -51.8 57.1 -50.1Q57.1 -48.3 57.1 -45.7Q57.1 -43.1 57.1 -40.5Q57.1 -37.9 57.1 -36.1Q57.1 -34.4 57.1 -34.4H21.3Q17.3 -34.4 14.2 -33.8Q11.2 -33.1 8.9 -31.2Q6.5 -29.4 4.6 -25.7L2.9 -26.1Q4.6 -34.1 7.5 -39.9Q10.4 -45.6 15.4 -48.7Q20.3 -51.8 28.3 -51.8ZM27.9 -37Q27.3 -27.9 26.1 -21.5Q24.9 -15.1 23.5 -10.9Q22.1 -6.7 20.5 -4.2Q19.2 -2.1 16.7 -0.3Q14.1 1.4 9.7 1.4Q6.7 1.4 4.8 -0.2Q2.8 -1.8 2.8 -4.5Q2.8 -8.6 5.4 -10.7Q7.9 -12.8 12.4 -14.7Q16 -16.3 18.4 -17.6Q20.8 -19 22.3 -21.1Q23.8 -23.2 24.7 -27Q25.6 -30.7 26.3 -37ZM39.7 -43.9 36.6 -25.8Q36.2 -21.7 37.6 -20Q39 -18.3 41.5 -18.3Q45.5 -18.3 48.2 -20.4Q51 -22.4 52.9 -27.4L54.8 -27Q54.4 -24.5 53.7 -20.9Q52.9 -17.3 51.7 -13.4Q50.5 -9.5 48.8 -6.2Q47.1 -2.8 44.9 -0.7Q42.7 1.4 39.8 1.4Q36.7 1.4 34.9 -0.6Q33 -2.6 32.7 -7.5Q32.3 -12.3 33.8 -21L37.8 -43.9Z",
        "∞": "M66.1 -50.6Q73.5 -50.6 77.2 -46.7Q80.8 -42.7 80.8 -35.6Q80.8 -27.3 76.8 -24Q72.7 -20.7 65.4 -20.7Q60.5 -20.7 54.6 -23.6Q48.7 -26.5 42.2 -30.6L44.4 -31.6Q49.9 -28.1 55.4 -25.4Q60.9 -22.7 65.4 -22.7Q71 -22.7 73.8 -24.6Q76.5 -26.4 76.5 -29.3Q76.5 -31.6 74.7 -33Q72.8 -34.5 69.7 -34.5Q65.1 -34.5 60 -33Q54.8 -31.6 49.5 -29.5Q44.2 -27.4 39 -25.3Q33.7 -23.2 28.8 -21.8Q23.8 -20.3 19.4 -20.3Q12 -20.3 8.3 -24.6Q4.7 -29 4.7 -35.3Q4.7 -43.6 8.8 -46.9Q12.8 -50.2 20.1 -50.2Q25.1 -50.2 31 -47.3Q36.8 -44.4 43.3 -40.3L41.1 -39.3Q35.6 -42.8 30.1 -45.5Q24.6 -48.2 20.1 -48.2Q14.6 -48.2 11.8 -46.4Q9 -44.5 9 -41.6Q9 -39.3 10.9 -37.9Q12.7 -36.4 15.8 -36.4Q20.4 -36.4 25.6 -37.9Q30.7 -39.3 36 -41.4Q41.3 -43.5 46.6 -45.6Q51.8 -47.7 56.8 -49.2Q61.7 -50.6 66.1 -50.6Z",
        "√": "M75 -84.4 75.1 -81.9Q73 -81.9 70.7 -81.9Q68.3 -81.9 66.3 -81.8Q64.3 -81.7 63.1 -81.5Q61.3 -81.2 60.2 -80.3Q59.2 -79.5 58.3 -76.7L35 0Q32.4 -0.3 29.7 -0.3Q27 -0.3 24.4 0L10.4 -33.2Q9.3 -36 8.1 -37.4Q6.9 -38.8 5.1 -39.5Q3.2 -40.1 0 -40.3V-42.4Q2.9 -42.1 6 -42Q9.1 -41.8 12.8 -41.8Q16.3 -41.8 20.4 -42Q24.4 -42.2 27.8 -42.4V-40.3Q25.7 -40.3 27.2 -36.5L36.8 -12.7L56.7 -78.4Q57.3 -80.5 57.2 -81.4Q57.1 -82.3 55.8 -82.3V-84.4Q56.9 -84.3 58.5 -84.3Q60.1 -84.3 62.2 -84.3Q64.2 -84.3 66.7 -84.4Q69.1 -84.4 71.8 -84.4Z",
        // Hindi
        "अ": "M72.9 -56V-54H62.9V0H48.9V-21.7H41.5V-21.3Q41.5 -13.1 35.2 -8.9Q28.9 -4.7 18.6 -4.7Q0.9 -4.7 0.9 -18.9Q0.9 -22.8 3.1 -25.3Q5.3 -27.8 8.7 -27.8Q12.1 -27.8 14.1 -25.9Q16 -24 16 -21.3Q16 -18.6 14.5 -17Q13 -15.4 11.2 -15Q6.5 -13.7 6.5 -11.6Q6.5 -9.5 9.1 -8.3Q11.6 -7.1 14.7 -7.1Q27 -7.1 27 -21.3Q27 -27.4 24.1 -30.7Q21.2 -34 14 -34H12.5V-36H14Q24.5 -36 24.5 -46.3Q24.5 -54 17.2 -54Q13.6 -54 10.7 -51.7L9.9 -53.1Q15.3 -57.2 23.1 -57.2Q30.8 -57.2 34.5 -54.3Q38.1 -51.4 38.1 -47.1Q38.1 -38.2 26.3 -35.7V-35.3Q32.6 -34.9 36.6 -31.9Q40.6 -29 41.3 -23.7H48.9V-54H43.2V-56Z",
        "क": "M26.6 -12.4Q32.6 -12.6 33.7 -20.3V-54H-2V-56H83.3V-54H47.7V-38.7Q51.1 -46 60.7 -46Q68.6 -46 73.2 -40.4Q77.8 -34.7 77.8 -26.3Q77.8 -17.9 73.4 -12.7Q69 -7.5 61.8 -7.5Q54.5 -7.5 51.3 -10.4L51.8 -11.9Q52.6 -11.5 54.2 -11.5Q59 -11.6 61.2 -15.9Q63.3 -20.2 63.3 -26.4Q63.3 -32.6 61.1 -36.5Q58.8 -40.5 55.4 -40.4Q48.8 -40.4 47.7 -32.6V0H33.7V-14.4Q30.3 -6.9 20.6 -6.9Q12.4 -6.9 8 -12.4Q3.5 -17.9 3.5 -26.3Q3.5 -34.7 8.2 -40.1Q12.9 -45.4 21 -45.4Q26.8 -45.4 30 -42.5L29.5 -41Q28.7 -41.4 27.3 -41.4Q22.6 -41.3 20.3 -37.3Q18 -33.3 18 -26.8Q18 -20.2 20.3 -16.3Q22.6 -12.4 26.6 -12.4Z",
        "ह": "M41.9 -54V-39.8Q35.3 -42 28.6 -42Q18.4 -42 18.4 -36.4Q18.4 -30.6 27.5 -30.6H27.6Q46 -30.6 46 -20.5Q46 -16.3 43.3 -13.7Q40.6 -11.1 35 -11.1Q29.4 -11.1 24.8 -14.5L25.4 -15.7Q26.6 -15.2 28.6 -15.2Q30.5 -15.2 32.2 -16.9Q33.8 -18.7 33.8 -21.8Q33.8 -24.8 32 -26.5Q30.1 -28.2 26.5 -28.2Q22.9 -28.2 20.3 -24.9Q17.7 -21.6 17.7 -15.5Q17.7 -9.3 21.5 -6Q25.3 -2.6 32.3 -2.6Q35.9 -2.6 39 -3.5Q42.1 -4.5 43.3 -5.3L44.3 -3.5Q39.4 0.3 27.8 0.3Q16.2 0.3 9.9 -3.9Q3.7 -8.1 3.7 -15.7Q3.7 -24.9 14.3 -28.6Q10.3 -29.3 7.6 -31.3Q4.9 -33.3 4.9 -36.5Q4.9 -44.5 19.3 -44.5L27.9 -44.1V-54H-2V-56H52.6V-54Z",
    ]
    private static let traced: [String: (Outline, Double)] = paths.mapValues { path in
        let o = trace(path)
        var most = 0.0
        for s in o.steps { switch s { case .move(let p), .line(let p), .curve(_, _, let p): most = max(most, p.x); case .close: break } }
        return (o, most)
    }

    /// The letter, with its middle over 0.
    static func shape(_ c: String) -> Outline { let (o, w) = traced[c] ?? (Outline(), 0); return o.placed(Pt(-w / 2, 0)) }

    private static func trace(_ path: String) -> Outline {
        var steps: [Outline.Step] = [], at = Pt.zero, kind: Character = "M", nums: [Double] = [], word = ""
        func number() { if let v = Double(word) { nums.append(v) }; word = "" }
        func run() {
            number()
            var i = 0
            func more(_ n: Int) -> Bool { i + n <= nums.count }
            switch kind {
            case "Z": steps.append(.close)
            case "H": while more(1) { at.x = nums[i]; i += 1; steps.append(.line(at)) }
            case "V": while more(1) { at.y = nums[i]; i += 1; steps.append(.line(at)) }
            case "Q":
                while more(4) {
                    let c = Pt(nums[i], nums[i + 1]), e = Pt(nums[i + 2], nums[i + 3])
                    steps.append(.curve(at + (c - at) * (2 / 3), e + (c - e) * (2 / 3), e)); at = e; i += 4
                }
            default:
                while more(2) { at = Pt(nums[i], nums[i + 1]); steps.append(kind == "M" && i == 0 ? .move(at) : .line(at)); i += 2 }
            }
            nums = []
        }
        for ch in path {
            if ch.isLetter { if ch != "M" || !steps.isEmpty { run() }; kind = ch } else if ch == " " { number() } else if ch == "-" { number(); word = "-" } else { word.append(ch) }
        }
        run()
        return Outline(steps)
    }

    /// Cut out of something thick. `side` is which way the thickness goes.
    static func solid(_ b: Brush, _ s: SeaStage, _ c: String, at p: Pt, size: Double, color: RGBA, side: Double, mirror: Bool = false, angle: Double = 0, deep: Double = 13) {
        let q = b.at(p, scale: size / 100, angle: angle, flip: mirror), o = shape(c)
        let way = Pt(side * (mirror ? -1 : 1), -0.42)
        q.fill(CabinRooms.all((1...12).map { o.placed(way * (deep * Double($0) / 12)) }), .linear([Stop(s.wet(color.darker(0.45)), 0), Stop(s.wet(color.darker(0.82)), 1)], from: Pt(0, -90), to: Pt(0, 20)))
        q.fill(o, .linear([Stop(s.wet(color.lighter(0.42)), 0), Stop(s.wet(color), 0.45), Stop(s.wet(color.darker(0.45)), 1)], from: Pt(-way.x * 30, -85), to: Pt(way.x * 20, 15)))
        q.stroke(o, .linear([Stop(RGBA.white.alpha(0.6), 0), Stop(RGBA.white.alpha(0.08), 0.7), Stop(RGBA.white.alpha(0), 1)], from: Pt(0, -85), to: Pt(0, 10)), 1.1)
    }
}

/// Chatter Sea: everything anyone has said, settled on the bottom or still bubbling up.
extension SeaArt {
    private static let cream = RGBA("#FFF0D6"), wood = RGBA("#A8693F"), sun = RGBA("#FFC94D"), mint = RGBA("#4FD6C2")

    static func words(_ b: Brush, _ p: Place) {
        let s = SeaStage(b, p), W = s.width
        s.pass(every: 390, far: 0.85, from: 250, up: 240, down: 170) { distant($0, s, $1) }
        s.pass(every: 520, far: 0.6, from: 300, up: 90, down: 90) { b, i in
            let right = i % 2 == 0
            shoal(b.at(Pt((right ? W - 78 : 78) + 26 * sin(s.t * 0.16 + Double(i)), 0), flip: right), s, i)
        }
        for right in [false, true] {
            s.edge(right: right, every: 640, far: 0.16, from: right ? 540 : 330, up: 330, down: 190) { b, i in
                switch (right, i % 2 == 0) {
                case (false, true): typewriter(b, s)
                case (false, false):
                    typeCase(b, s, ["e", "a", "R", "?", "g", "Q"], false)
                    block(b, s, "e", -20, 0, 46, false); block(b, s, "R", 30, 0, 46, false, mint); block(b, s, "a", 80, 0, 38, false, sun)
                    Letterform.solid(b, s, "A", at: Pt(34, -58), size: 232, color: s.ink, side: -1, angle: -0.06)
                    reeds(b, s, false)
                case (true, true):
                    typeCase(b, s, ["Q", "a", "&", "e", "A", "?"], true)
                    Letterform.solid(b, s, "?", at: Pt(94, 0), size: 128, color: sun, side: -1, mirror: true, angle: 0.12)
                    Letterform.solid(b, s, "&", at: Pt(28, -46), size: 226, color: s.ink.mix(RGBA("#8E5BFF"), 0.2), side: -1, mirror: true, angle: 0.05)
                case (true, false):
                    typeCase(b, s, ["g", "R", "!", "A", "e", "Q"], true)
                    block(b, s, "Q", -20, 0, 52, true, mint); block(b, s, "!", 36, 0, 42, true)
                    Letterform.solid(b, s, "g", at: Pt(38, -106), size: 236, color: s.ink, side: -1, mirror: true, angle: -0.05)
                    reeds(b, s, true)
                }
            }
        }
        // What's being said, on its way up.
        s.pass(every: 270, far: 0.42, from: 200 - s.t * 7, up: 60, down: 60) { b, i in
            let k = any(i, 1), right = i % 2 == 0, sway = 9 * sin(s.t * 0.5 + Double(i) * 2)
            speech(b.at(Pt((right ? W - 50 - 34 * k : 48 + 34 * k) + sway, 0), scale: 0.72 + 0.42 * any(i, 2), angle: 0.06 * sin(s.t * 0.6 + Double(i))), s, i, right)
        }
        s.pass(every: 640, far: 0.35, from: 590, up: 50, down: 90) { b, i in
            let right = i % 2 != 0
            quoteJelly(b.at(Pt(right ? W - 60 : 64, 7 * sin(s.t * 0.7)), scale: 1), s)
        }
    }

    /// Letters the size of hills, and somebody's joined-up writing running across behind them.
    private static func distant(_ b: Brush, _ s: SeaStage, _ i: Int) {
        let all = ["A", "R", "e", "Q", "a", "&", "g"], W = s.width
        func pick(_ n: Int) -> String { all[((i * 3 + n) % 7 + 7) % 7] }
        var big: [Outline] = []
        for (n, x, y, z, a) in [(0, 0.1, 40.0, 235.0, -0.08), (1, 0.93, 80, 250, 0.09), (2, 0.36, 110, 135, 0.05), (4, 0.66, 95, 120, -0.06)] { big.append(Letterform.shape(pick(n)).placed(Pt(W * x, y), z / 100, angle: a)) }
        b.fill(CabinRooms.all(big), s.ghost(0.21, -170, 310))
        b.stroke(CabinRooms.all(big), s.ghost(0.2, -170, 250), 1.2)
        var loop: [Pt] = []
        for n in 0...70 { let a = Double(n) * 0.72 + s.t * 0.12, x = Double(n) * W / 66 - 12; loop.append(Pt(x - 15 * sin(a) - 7 * cos(a), -196 + 11 * cos(a) * (1 + 0.6 * sin(Double(n) * 0.23)) + 10 * sin(Double(n) * 0.09))) }
        b.stroke(.smooth(loop), s.ink.lighter(0.45).alpha(0.16), 1.6)
    }

    /// Commas swim together. The full stops are their eyes.
    private static func shoal(_ b: Brush, _ s: SeaStage, _ i: Int) {
        var fish: [Outline] = [], eyes: [Outline] = []
        let comma = Letterform.shape(",")
        for n in 0..<15 {
            let k = i * 17 + n, f = Double(n), row = Double(n % 5)
            let at = Pt(-58 + row * 25 + 14 * any(k, 1), -40 + Double(n / 5) * 30 + 13 * any(k, 2) + 5 * sin(s.t * 1.1 + f)), z = 0.85 + 0.4 * any(k, 3)
            let turn = 1.4 + 0.14 * sin(s.t * 2.1 + f * 1.3)
            fish.append(comma.placed(at, z, angle: turn)); eyes.append(.circle(at + Pt.polar(turn - .pi / 2, 9 * z), 1.7))
        }
        b.fill(CabinRooms.all(fish), .linear([Stop(s.wet(cream), 0), Stop(s.wet(s.ink.lighter(0.25)), 1)], from: Pt(0, -55), to: Pt(0, 50)))
        b.fill(CabinRooms.all(eyes), s.dark)
    }

    private static func speech(_ b: Brush, _ s: SeaStage, _ i: Int, _ right: Bool) {
        let tint = [s.ink.lighter(0.3), mint, sun, cream][((i % 4) + 4) % 4], w = 38.0, h = 25.0, m = right ? 1.0 : -1.0
        let shape = Outline([.move(Pt(-w + 18, -h)), .line(Pt(w - 18, -h)), .curve(Pt(w - 4, -h), Pt(w, -h + 8), Pt(w, -4)), .line(Pt(w, 4)), .curve(Pt(w, h - 6), Pt(w - 6, h), Pt(w - 18, h)),
                             .line(Pt(m * 16 + 8, h)), .curve(Pt(m * 18, h + 6), Pt(m * 24, h + 14), Pt(m * 31, h + 17)), .curve(Pt(m * 16, h + 18), Pt(m * 6, h + 10), Pt(m * 16 - 12, h)),
                             .line(Pt(-w + 18, h)), .curve(Pt(-w + 6, h), Pt(-w, h - 6), Pt(-w, 4)), .line(Pt(-w, -4)), .curve(Pt(-w, -h + 8), Pt(-w + 4, -h), Pt(-w + 18, -h)), .close])
        b.light(.zero, 66, tint.alpha(0.24 * s.glow))
        b.fill(shape, .radial([Stop(s.lit(tint).alpha(0.16), 0), Stop(s.lit(tint).alpha(0.3), 0.6), Stop(s.lit(tint).alpha(0.68), 1)], center: Pt(-6, 4), radius: 46))
        b.stroke(shape, s.lit(tint.lighter(0.4)).alpha(0.85), 1.8)
        b.stroke(.smooth([Pt(-w + 6, -4), Pt(-w + 9, -14), Pt(-w + 20, -h + 6), Pt(-6, -h + 5)]), RGBA.white.alpha(0.75 * s.glow), 2.6)
        let inside: Outline
        switch ((i % 5) + 5) % 5 {
        case 0, 3: inside = CabinRooms.all((0..<3).map { .circle(Pt(Double($0) * 17 - 17, -3.5 * max(0, sin(s.t * 2.2 - Double($0) * 0.8))), 4.6) })
        case 1: inside = Letterform.shape("!").placed(Pt(0, 15), 0.4)
        case 2: inside = Letterform.shape("?").placed(Pt(0, 15), 0.4)
        default: inside = CabinRooms.all([(-9.0, 46.0), (0, 38), (9, 24)].map { .box(-23, $0.0 - 2, $0.1, 4, 2) })
        }
        b.fill(inside, s.lit(cream))
    }

    /// Two quotation marks, holding nothing yet.
    private static func quoteJelly(_ b: Brush, _ s: SeaStage) {
        var arms: [Outline] = []
        for n in 0..<6 { let x = -19 + Double(n) * 7.6; arms.append(.smooth((0...5).map { (m: Int) -> Pt in let f = Double(m); return Pt(x + (1 + f) * 1.3 * sin(s.t * 1.2 - f * 0.9 + Double(n)), f * (11 + Double(n % 2) * 3)) })) }
        b.stroke(CabinRooms.all(arms), .linear([Stop(s.lit(sun).alpha(0.8), 0), Stop(sun.alpha(0), 1)], from: .zero, to: Pt(0, 68)), 1.7)
        b.light(Pt(0, -8), 62, sun.alpha(0.3 * s.glow))
        let o = Letterform.shape("“").placed(Pt(0, 78), 1.3 + 0.05 * sin(s.t * 1.2))
        b.fill(o, .linear([Stop(s.lit(sun.lighter(0.55)), 0), Stop(s.lit(sun.darker(0.12)), 1)], from: Pt(0, -28), to: Pt(0, 6)))
        b.stroke(o, s.lit(cream).alpha(0.8), 1)
    }

    // MARK: At the edges

    /// A printer's drawer, a letter in every hole.
    private static func typeCase(_ b: Brush, _ s: SeaStage, _ letters: [String], _ mirror: Bool) {
        let w = wood.mix(s.ink, 0.15)
        b.fill(.smooth([Pt(-20, 90), Pt(88, 90), Pt(66, 122), Pt(26, 150), Pt(-20, 184)], closed: true), .linear([Stop(s.wet(w.darker(0.6)), 0), Stop(s.dark.alpha(0.15), 1)], from: Pt(0, 88), to: Pt(0, 184)))
        b.fill(.box(-20, 8, 126, 88, 5), s.side(w, -20, 128))
        var holes: [Outline] = [], glyphs: [Outline] = []
        for (n, c) in letters.enumerated() {
            let x = -12 + Double(n % 3) * 38, y = 20 + Double(n / 3) * 37
            holes.append(.box(x, y, 33, 31, 3)); glyphs.append(Letterform.shape(c).placed(Pt(x + 16.5, y + 25), 0.27, flip: mirror))
        }
        b.fill(CabinRooms.all(holes), .linear([Stop(s.wet(RGBA("#1C0F18")), 0), Stop(s.wet(RGBA("#5A2C22")), 1)], from: Pt(0, 20), to: Pt(0, 90)))
        b.light(Pt(44, 54), 62, sun.alpha(0.3 * s.glow))
        b.fill(CabinRooms.all(glyphs), s.lit(sun.lighter(0.25)))
        b.fill(.box(-20, 0, 134, 13, 4), s.side(w.lighter(0.14), -20, 134))
        b.stroke(CabinRooms.lines([(Pt(-14, 2), Pt(110, 2))]), s.wet(cream).alpha(0.7), 1.3)
    }

    /// A block of wooden type.
    private static func block(_ b: Brush, _ s: SeaStage, _ c: String, _ x: Double, _ y: Double, _ z: Double, _ mirror: Bool, _ paint: RGBA = RGBA("#FFF0D6")) {
        let w = wood.lighter(0.1).mix(s.ink, 0.1), d = 8.0
        b.fill(.polygon([Pt(x, y - z), Pt(x - d, y - z - d), Pt(x + z - d, y - z - d), Pt(x + z, y - z)]), s.wet(w.lighter(0.45)))
        b.fill(.box(x, y - z, z, z, 3), .linear([Stop(s.wet(w.darker(0.35)), 0), Stop(s.wet(w.lighter(0.12)), 1)], from: Pt(x, y), to: Pt(x + z, y - z)))
        let o = Letterform.shape(c).placed(Pt(x + z / 2, y - z * 0.17), z * 0.0086, flip: mirror)
        b.fill(CabinRooms.all([o.placed(Pt(-2, 2)), o.placed(Pt(-1, 1))]), s.wet(w.darker(0.7)))
        b.fill(o, s.wet(paint))
    }

    /// Punctuation, growing wild.
    private static func reeds(_ b: Brush, _ s: SeaStage, _ mirror: Bool) {
        var stems: [Outline] = [], heads: [Outline] = []
        for (n, x, h) in [(0, 98.0, 78.0), (1, 109, 48), (2, 84, 52)] {
            let sway = 5 * sin(s.t * 0.6 + Double(n)), top = Pt(x + sway + 4, -h)
            stems.append(.smooth([Pt(x - 2, 0), Pt(x + 3, -h * 0.5), top]))
            heads.append(Letterform.shape(["?", "!", "“"][n]).placed(top + Pt(0, n == 2 ? 16 : 1), n == 2 ? 0.36 : 0.32, angle: 0.02 * sway, flip: mirror))
        }
        b.stroke(CabinRooms.all(stems), s.drop(mint.darker(0.2), -70, 70), 3)
        b.light(Pt(102, -84), 40, mint.alpha(0.35 * s.glow))
        b.fill(CabinRooms.all(heads), s.lit(mint.lighter(0.35)))
    }

    /// Still halfway through a sentence.
    private static func typewriter(_ b: Brush, _ s: SeaStage) {
        typeCase(b, s, ["a", "e", "g", "R", "!", "&"], false)
        let c = s.ink.darker(0.08), steel = RGBA("#C9D3E2")
        // The paper, and what it has typed so far
        b.fill(Outline([.move(Pt(-14, -150)), .line(Pt(-10, -262)), .curve(Pt(20, -272), Pt(50, -258), Pt(80, -274)), .line(Pt(80, -150)), .close]), .linear([Stop(s.wet(cream.darker(0.35)), 0), Stop(s.wet(cream), 0.8)], from: Pt(-14, 0), to: Pt(80, 0)))
        var typed: [Outline] = []
        for r in 0..<6 {
            let y = -250 + Double(r) * 14, long = r == 5 ? 10 + (s.t * 9).truncatingRemainder(dividingBy: 56) : 48 + 18 * any(r, 4)
            var x = -2.0, n = 0
            while x < long { let w = 5 + 11 * any(r * 9 + n, 2); typed.append(.box(x, y, max(2.6, min(w, long - x)), 4, 1.2)); x += w + 4; n += 1 }
        }
        b.fill(CabinRooms.all(typed), s.wet(c.darker(0.6)))
        b.fill(.box(-20, -172, 128, 24, 10), .linear([Stop(s.wet(RGBA("#6A6F86")), 0), Stop(s.wet(RGBA("#24263A")), 0.5), Stop(s.wet(RGBA("#0D0E18")), 1)], from: Pt(0, -172), to: Pt(0, -148)))
        b.fill(CabinRooms.all([.box(106, -174, 13, 28, 4), .box(98, -166, 10, 12, 2)]), s.drop(steel, -174, 28))
        b.stroke(.smooth([Pt(112, -174), Pt(108, -190), Pt(122, -204)]), s.wet(steel), 4)
        let body = Outline.smooth([Pt(-24, -148), Pt(78, -150), Pt(98, -140), Pt(104, -108), Pt(106, -84), Pt(117, -30), Pt(120, -8), Pt(108, 0), Pt(-24, 0)], closed: true)
        b.fill(body, s.side(c, -24, 144))
        b.fill(body, .linear([Stop(RGBA.white.alpha(0.28), 0), Stop(RGBA.white.alpha(0), 0.28), Stop(RGBA.black.alpha(0.35), 1)], from: Pt(0, -150), to: Pt(0, 0)))
        // Where the hammers live
        b.fill(.smooth([Pt(-22, -138), Pt(64, -138), Pt(78, -126), Pt(66, -104), Pt(30, -94), Pt(-22, -92)], closed: true), s.wet(RGBA("#0C0A18")))
        var arms: [(Pt, Pt)] = []
        for n in 0..<11 { let a = -.pi * (0.06 + 0.088 * Double(n)); arms.append((Pt(24, -96) + .polar(a, 14), Pt(24, -100) + Pt(cos(a) * 48, sin(a) * 34))) }
        b.stroke(CabinRooms.lines(arms), s.wet(steel), 2)
        let now = Int(s.t * 2.2), hit = max(0, sin(s.t * 2.2 * .pi))
        b.stroke(CabinRooms.lines([(Pt(24, -98), Pt(24 + 14 * (any(now, 3) - 0.5), -98 - 50 * hit))]), s.wet(steel.lighter(0.4)), 3)
        b.fill(.box(-4, -88, 62, 11, 3), s.side(sun, -4, 62))
        // Keys
        var rims: [Outline] = [], caps: [Outline] = [], marks: [Outline] = []
        let marked = ["Q", "e", "R", "a", "g", "A", "?", "!", "&"]
        for r in 0..<3 { for n in 0..<7 {
            let x = -18 + Double(n) * 19 + Double(r) * 4, y = -62 + Double(r) * 18, press = (r * 7 + n) == Int(any(now, 6) * 21) ? 3 * hit : 0
            rims.append(.ellipse(Pt(x, y + 3), 8.6, 7.6)); caps.append(.ellipse(Pt(x, y + press), 7.4, 6.4)); marks.append(Letterform.shape(marked[(r * 5 + n * 2) % 9]).placed(Pt(x, y + 3.4 + press), 0.088))
        } }
        b.fill(CabinRooms.all(rims), s.wet(steel.darker(0.55)))
        b.light(Pt(42, -40), 80, sun.alpha(0.3 * s.glow))
        b.fill(CabinRooms.all(caps), .linear([Stop(s.lit(cream), 0), Stop(s.lit(sun.lighter(0.1)), 1)], from: Pt(0, -68), to: Pt(0, -20)))
        b.fill(CabinRooms.all(marks), s.wet(RGBA("#3A1C2C")))
        b.fill(.box(-6, -11, 88, 8, 4), s.drop(cream, -11, 8))
    }
}
