import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
    /// Receipt paper: every amount and every bar that isn't an app.
    static let paper = Color(hex: 0xF2EEE3)
    static let ink = Color(hex: 0x17150F)
    static let card = Color(hex: 0x0E0E0E)
    static let hairline = Color.white.opacity(0.1)

    /// An app keeps its colour everywhere. This order is checked for colour blindness on black; 0 is the grey for the rest.
    static func slot(_ n: Int) -> Color {
        let hues: [UInt32] = [0x338CED, 0xE76624, 0x00A888, 0xD28E05, 0xE24D8B, 0x0AAC23, 0x9887EF, 0xEB6263]
        return (1...hues.count).contains(n) ? Color(hex: hues[n - 1]) : Color(hex: 0x7A7A7A)
    }
}

/// A titled block with a thin outline, so the background stays fully black.
struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title { Text(title).font(.headline).accessibilityAddTraits(.isHeader) }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.card, in: .rect(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.hairline) }
    }
}

/// A thin bar for "how much of the biggest one".
struct Meter: View {
    let share: Double
    var color: Color = .paper

    var body: some View {
        GeometryReader { g in
            Capsule().fill(color).frame(width: max(4, g.size.width * min(1, share)))
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}
