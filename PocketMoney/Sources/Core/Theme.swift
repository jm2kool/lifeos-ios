import SwiftUI

/// Halo: black, a warm gold light behind the balance, glass cards and New York numbers.
enum Theme {
    static let gold = Color(hex: "#E8C886")
    static let warm = Color(hex: "#F0A160")
    static let ink = Color.white
    static let soft = Color.white.opacity(0.62)
    static let faint = Color.white.opacity(0.38)
    static let line = Color.white.opacity(0.10)
    static let good = Color(hex: "#A6BE93")
    static let alert = Color(hex: "#E0896E")

    static func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
    static let label = Font.system(size: 11, weight: .semibold).width(.expanded)
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r = Double((v >> 16) & 0xFF) / 255, g = Double((v >> 8) & 0xFF) / 255, b = Double(v & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
    var hexString: String {
        let u = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        u.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(max(0, min(1, r)) * 255), Int(max(0, min(1, g)) * 255), Int(max(0, min(1, b)) * 255))
    }
}

/// The soft light behind every screen. It turns warmer and redder when money is tight.
struct HaloBackground: View {
    var tight: Bool = false
    var body: some View {
        ZStack {
            Color.black
            Circle()
                .fill(tight ? Color(red: 240/255, green: 115/255, blue: 55/255).opacity(0.48) : Color(red: 226/255, green: 170/255, blue: 80/255).opacity(0.30))
                .frame(width: 420, height: 420)
                .blur(radius: 110)
                .offset(x: -40, y: -300)
            Circle()
                .fill(tight ? Color(red: 225/255, green: 60/255, blue: 70/255).opacity(0.26) : Color(red: 232/255, green: 200/255, blue: 134/255).opacity(0.12))
                .frame(width: 320, height: 320)
                .blur(radius: 120)
                .offset(x: 150, y: -120)
        }
        .ignoresSafeArea()
        .animation(.smooth(duration: 0.8), value: tight)
    }
}

extension View {
    /// A glass card in the Halo look.
    func haloCard(padding: CGFloat = 18, radius: CGFloat = 22) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: radius))
    }

    /// Small spaced capitals above a number.
    func haloLabel() -> some View {
        self.font(Theme.label).tracking(1.4).foregroundStyle(Theme.faint)
    }

    /// Black screen with the halo behind it.
    func haloScreen(tight: Bool = false) -> some View {
        self.scrollContentBackground(.hidden)
            .background { HaloBackground(tight: tight) }
    }
}

/// A big serif amount with a smaller ₹.
struct Amount: View {
    let paise: Int64
    var size: CGFloat = 84
    var color: Color = Theme.ink
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: size * 0.04) {
            Text(paise < 0 ? "−₹" : "₹").font(Theme.serif(size * 0.46)).foregroundStyle(color.opacity(0.7))
            Text(Money.number(abs(paise))).font(Theme.serif(size)).foregroundStyle(color)
                .contentTransition(.numericText(value: Double(paise)))
        }
        .lineLimit(1).minimumScaleFactor(0.5)
        .animation(.smooth, value: paise)
    }
}
