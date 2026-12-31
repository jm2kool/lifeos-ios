import SwiftUI

extension Color {
    init(_ hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

/// Each page is its own room: nine colours for the moving backdrop, and the ink that reads on them.
struct Room {
    let mesh: [Color]
    var ink = Color.white

    private init(_ hex: [UInt32], ink: Color = .white) { mesh = hex.map { Color($0) }; self.ink = ink }

    static let dawn = Room([0xFF3D2E, 0xFF5A1F, 0xFF9A1F, 0xE0114F, 0xFF2E63, 0xFF7A3D, 0x5B0FA8, 0xA3129A, 0xFF3C7A])
    static let grass = Room([0xD8FF3E, 0xB6F52B, 0xF4FF8A, 0x5BE04A, 0xC9FF3B, 0x9CF02E, 0x12B886, 0x2FD673, 0xDCFF52], ink: Color(0x07250F))
    static let ink = Room([0x0A0B1E, 0x101238, 0x0A0B1E, 0x1A0F45, 0x0B0D26, 0x0A1A44, 0x0A0B1E, 0x23104F, 0x08091A])
    static let candy = Room([0xFF8AD8, 0xFFB3E6, 0xFF6FB5, 0xB58CFF, 0xFF9BE0, 0xFFC2B0, 0x7C6BFF, 0xC79BFF, 0xFF83C8], ink: Color(0x2B0636))
    static let sea = Room([0x00C2FF, 0x1E6BFF, 0x0A3BDB, 0x00E0D0, 0x1192FF, 0x2447F0, 0x03128A, 0x0A2BC0, 0x0050FF])
    static let night = Room([0x070A2B, 0x0D1244, 0x1B1160, 0x10195E, 0x231A78, 0x3A2296, 0x3B2FA8, 0x6A3FC4, 0xB45AC8])
    static let blood = Room([0x5A0016, 0x9B0024, 0x3E0012, 0xC2002F, 0xFF1F3D, 0xA80030, 0x4A0014, 0xD80A3A, 0x6E001E])
    static let citrus = Room([0xFFD21F, 0xFFB800, 0xFFE76B, 0xFF9500, 0xFFC61A, 0xFFDD3D, 0xFF5E1A, 0xFF8A1F, 0xFFB52E], ink: Color(0x331300))
    static let sky = Room([0x2E7BFF, 0x69B2FF, 0xA9DCFF, 0x6FC0FF, 0xBFE6FF, 0xFFE3C2, 0xFFC9A3, 0xFFB08F, 0xFF9C8A], ink: Color(0x071B45))
    static let volt = Room([0x04130E, 0x062018, 0x04130E, 0x07281C, 0x04130E, 0x062A20, 0x03100C, 0x05201A, 0x04130E])
    static let club = Room([0x12001F, 0x2A0050, 0x12001F, 0x6A00C9, 0xFF0F8A, 0x3A0A9C, 0x12001F, 0xC4007A, 0x1A0030])
    static let dusk = Room([0x2B0B5E, 0x5A1290, 0x240A55, 0xB0228F, 0xFF4F5E, 0x8E1D93, 0xFF7A2E, 0xFFB03A, 0xFF5B47])
    static let paper = Room([0xF6F1FF, 0xFFE9F3, 0xFFF3DF, 0xD9E8FF, 0xFFFFFF, 0xFFE1D0, 0xC9F4E6, 0xE2DBFF, 0xFFD3E6], ink: Color(0x150F2E))
}

struct Backdrop: View {
    let room: Room
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { c in
            let t = still ? 0 : c.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
            MeshGradient(width: 3, height: 3, points: [
                [0, 0], [0.5 + w(t, 0.31, 0.18), 0], [1, 0],
                [0, 0.5 + w(t, 0.27, 0.16)], [0.5 + w(t, 0.43, 0.24), 0.5 + w(t, 0.37, 0.2)], [1, 0.5 + w(t, 0.33, 0.18)],
                [0, 1], [0.5 + w(t, 0.29, 0.2), 1], [1, 1],
            ], colors: room.mesh)
        }
        .ignoresSafeArea()
    }
    private func w(_ t: Double, _ speed: Double, _ size: Double) -> Float { Float(sin(t * speed + speed * 40) * size) }
}

extension Font {
    /// Tall and tight, for the numbers
    static func poster(_ size: CGFloat) -> Font { .system(size: size, weight: .black).width(.compressed) }
    static func wide(_ size: CGFloat, _ w: Font.Weight = .heavy) -> Font { .system(size: size, weight: w).width(.expanded) }
}

/// Counts up from zero when it appears
struct Counter: View, Animatable {
    var value: Double
    var format: (Double) -> String = Fmt.n
    nonisolated var animatableData: Double {
        get { value }
        set { value = newValue }
    }
    var body: some View { Text(format(value)).monospacedDigit() }
}

struct CountUp: View {
    let to: Double
    var format: (Double) -> String = Fmt.n
    @State private var v = 0.0
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        Counter(value: v, format: format)
            .lineLimit(1).minimumScaleFactor(0.3)
            .accessibilityLabel(format(to))
            .onAppear {
                if still || Shot.on { v = to } else { withAnimation(.timingCurve(0.12, 0.75, 0.2, 1, duration: 2.0).delay(0.25)) { v = to } }
            }
    }
}

/// Lifts a line into place, one after another
struct Rise: ViewModifier {
    let order: Double
    @State private var on = false
    @Environment(\.accessibilityReduceMotion) private var still
    func body(content: Content) -> some View {
        content
            .opacity(on ? 1 : 0)
            .offset(y: on || still ? 0 : 36)
            .blur(radius: on || still ? 0 : 10)
            .onAppear { withAnimation(.spring(duration: 0.8, bounce: 0.25).delay(0.15 + order * 0.14)) { on = true } }
    }
}
extension View {
    func rise(_ order: Double) -> some View { modifier(Rise(order: order)) }
}

/// The build takes pictures of every page. They hold still for it.
enum Shot {
    static let page = ProcessInfo.processInfo.environment["WRAPPED_PAGE"]
    static let on = page != nil
}
