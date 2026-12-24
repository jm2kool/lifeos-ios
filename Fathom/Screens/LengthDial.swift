import SwiftUI

/// How long to go down for. Slide the line, or let go of the limit and stay as long as it flows.
struct LengthDial: View {
    @Environment(Store.self) private var store
    @AppStorage("lastLength") private var last = 45
    @State private var at: Int?
    private static let stops = Array(stride(from: 5, through: 180, by: 5))
    private static let gap: CGFloat = 15

    private var wanted: Int { store.settings.dialled }
    private var free: Bool { wanted == 0 }
    /// Where the line should sit when nobody's touching it.
    private var home: Int { Self.nearest(free ? last : wanted) }
    private static func nearest(_ m: Int) -> Int { stops.min { abs($0 - m) < abs($1 - m) } ?? 45 }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 12) {
                Button {
                    Feel.tug()
                    choose(free ? last : 0)
                } label: {
                    Text("No limit").font(.subheadline.weight(.semibold)).foregroundStyle(free ? Color.lamp : .foam)
                        .padding(.horizontal, 15).frame(height: 44).contentShape(Capsule())
                }
                .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule())
                .accessibilityAddTraits(free ? .isSelected : [])
                .accessibilityHint("Counts up until you come up")
                line.opacity(free ? 0.4 : 1)
            }
            Text(caption).font(.footnote).foregroundStyle(Color.haze).contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.8)
        }
        .animation(.snappy(duration: 0.25), value: wanted)
    }

    private var line: some View {
        GeometryReader { g in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(Self.stops, id: \.self) { m in mark(m).frame(width: Self.gap, height: 44) }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, max(0, (g.size.width - Self.gap) / 2), for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $at, anchor: .center)
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.22), .init(color: .black, location: 0.78), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
            .overlay(alignment: .top) {
                Capsule().fill(Color.lamp).frame(width: 3, height: 24).shadow(color: .lamp, radius: 6).allowsHitTesting(false)
            }
        }
        .frame(height: 44)
        .onAppear { at = home }
        .onChange(of: home) { _, m in if at != m { withAnimation(.snappy) { at = m } } }
        .onChange(of: at) { old, m in
            guard let m, old != nil, m != home else { return }
            Feel.tick()
            choose(m)
        }
        .accessibilityElement()
        .accessibilityLabel("Dive length")
        .accessibilityValue(free ? "No limit" : "\(home) minutes")
        .accessibilityAdjustableAction { way in
            guard let i = Self.stops.firstIndex(of: home) else { return }
            choose(Self.stops[max(0, min(Self.stops.count - 1, i + (way == .increment ? 1 : -1)))])
        }
        .accessibilityIdentifier("length")
    }

    private func mark(_ m: Int) -> some View {
        let big = m % 15 == 0
        return VStack(spacing: 5) {
            Capsule().fill(Color.foam.opacity(big ? 0.75 : 0.3)).frame(width: 1.5, height: big ? 20 : 12)
            if big { Text("\(m)").font(.system(size: 11, weight: .medium)).monospacedDigit().foregroundStyle(Color.haze).fixedSize() }
            Spacer(minLength: 0)
        }
        .padding(.top, 2)
    }

    private func choose(_ m: Int) {
        if m > 0 { last = m }
        store.update { $0.diveMinutes = m }
    }

    private var caption: String {
        if free { return "Stay as long as you like. The longer the dive, the longer the break." }
        let m = store.diveMinutes
        if m < wanted, let meal = store.schedule.nextMeal(after: store.now) { return "\(m) min, so you're up for \(meal.name.lowercased()) at \(Words.time(meal.span.start))." }
        return "\(Rules.metres(seconds: m * 60)) m deeper, then a \(Rules.breakMinutes(seconds: m * 60)) min break."
    }
}
