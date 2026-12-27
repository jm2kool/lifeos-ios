import SwiftUI

extension Color {
    /// How hard something is: green, amber, red, and violet for what you don't know. Grey until you've said.
    init(_ e: Effort?) {
        switch e {
        case .easy: self.init(hex: "#5BE3A1")
        case .medium: self.init(hex: "#FFC45C")
        case .hard: self.init(hex: "#FF6F6B")
        case .unknown: self.init(hex: "#B78CFF")
        case nil: self = .deep
        }
    }
}

/// E, M, H and ? next to a chapter: one tap says how hard it is, or that you don't know it. Tap the lit one again to take it back.
struct EffortKeys: View {
    @Environment(Ship.self) private var ship
    var chapter: Chapter

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Effort.allCases, id: \.self) { e in
                let on = chapter.felt == e
                Button { ship.rate(chapter, on ? nil : e) } label: {
                    Text(Voice.letter(e)).font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(on ? Color.black.opacity(0.8) : Color(e))
                        .frame(width: 32, height: 32)
                        .background(Color(e).opacity(on ? 1 : 0.13), in: Circle())
                        .overlay(Circle().strokeBorder(Color(e).opacity(on ? 0 : 0.35), lineWidth: 0.8))
                        .frame(width: 37, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(Voice.name(e)), \(chapter.name)").accessibilityAddTraits(on ? .isSelected : [])
                .accessibilityIdentifier("rate-\(e.rawValue)-\(chapter.name)")
            }
        }
    }
}

/// A chapter's name with its colour, and the keys to change it.
struct RateRow: View {
    var chapter: Chapter

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2).fill(Color(chapter.felt)).frame(width: 4, height: 24)
            Text(chapter.name).font(.system(size: 16)).foregroundStyle(Color.foam).lineLimit(2).minimumScaleFactor(0.85)
            Spacer(minLength: 4)
            EffortKeys(chapter: chapter)
        }
        .frame(minHeight: 44)
    }
}
