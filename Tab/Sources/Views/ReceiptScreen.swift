import SwiftUI

/// The tab as a till receipt, to keep or send to someone.
struct ReceiptScreen: View {
    @Environment(Store.self) private var store
    @Environment(\.displayScale) private var scale
    @State private var picture: Image?

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Picker("Period", selection: $store.span) {
                        ForEach(Span.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    paper
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
            .background(Color.black)
            .navigationTitle("Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let picture {
                    ShareLink(item: picture, preview: SharePreview("My Claude tab", image: picture))
                }
            }
            .task(id: "\(store.span.rawValue)\(store.rupees)\(store.total(store.span))\(store.plan.planPrice)\(store.rate)") { render() }
        }
    }

    private var paper: Receipt {
        Receipt(span: store.span.rawValue, date: Date(),
                lines: store.byProject(store.span).map { ($0.name, store.money($0.usd)) },
                total: store.money(store.total(store.span)),
                paid: store.paid(store.span).map { store.money($0) },
                saved: store.paid(store.span).flatMap { p in
                    let gain = store.total(store.span) - p
                    return gain > 0 ? store.money(gain) : nil
                },
                estimated: store.estimated(store.span) > 0 ? store.money(store.estimated(store.span)) : nil,
                chats: Set(store.usage(store.span).map(\.chatId)).count)
    }

    private func render() {
        let r = ImageRenderer(content: paper.frame(width: 340).padding(28).background(Color.black))
        r.scale = scale
        picture = r.uiImage.map(Image.init(uiImage:))
    }
}

struct Receipt: View {
    let span: String
    let date: Date
    let lines: [(String, String)]
    let total: String
    let paid: String?
    let saved: String?
    let estimated: String?
    let chats: Int

    var body: some View {
        VStack(spacing: 12) {
            Text("CLAUDE").font(.system(size: 30, weight: .heavy, design: .monospaced))
            Text("\(span)\n\(date.formatted(date: .abbreviated, time: .shortened))").multilineTextAlignment(.center)
            dash
            if lines.isEmpty { Text("Nothing on the tab") }
            ForEach(lines, id: \.0) { line($0.0, $0.1) }
            dash
            line("TOTAL", total).font(.system(.title3, design: .monospaced, weight: .bold))
            if let estimated { line("of it estimated", "≈" + estimated) }
            if let paid { line("You paid", paid) }
            if let saved {
                line("YOU SAVED", saved).fontWeight(.bold)
                    .padding(.vertical, 8).padding(.horizontal, 10)
                    .foregroundStyle(Color.paper)
                    .background(Color.ink)
                    .padding(.horizontal, -10)
            }
            dash
            Text(chats == 1 ? "1 chat served" : "\(chats) chats served")
            Text("Thank you, come again")
        }
        .font(.system(.subheadline, design: .monospaced))
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 24).padding(.top, 30).padding(.bottom, 38)
        .frame(maxWidth: .infinity)
        .background(Color.paper, in: TornPaper())
    }

    private var dash: some View {
        Line().stroke(Color.ink.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5])).frame(height: 2).padding(.vertical, 4)
            .accessibilityHidden(true)
    }

    private func line(_ name: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(name).lineLimit(1)
            Spacer(minLength: 10)
            Text(value).lineLimit(1).layoutPriority(1)
        }
        .accessibilityElement(children: .combine)
    }
}

struct Line: Shape {
    func path(in r: CGRect) -> Path {
        Path { $0.move(to: CGPoint(x: r.minX, y: r.midY)); $0.addLine(to: CGPoint(x: r.maxX, y: r.midY)) }
    }
}

/// Paper with the till's zigzag cut along the top and bottom.
struct TornPaper: Shape {
    func path(in r: CGRect) -> Path {
        let n = max(1, Int(r.width / 14)), w = r.width / CGFloat(n), d: CGFloat = 7
        return Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY + d))
            for i in 0..<n {
                p.addLine(to: CGPoint(x: r.minX + (CGFloat(i) + 0.5) * w, y: r.minY))
                p.addLine(to: CGPoint(x: r.minX + CGFloat(i + 1) * w, y: r.minY + d))
            }
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - d))
            for i in (0..<n).reversed() {
                p.addLine(to: CGPoint(x: r.minX + (CGFloat(i) + 0.5) * w, y: r.maxY))
                p.addLine(to: CGPoint(x: r.minX + CGFloat(i) * w, y: r.maxY - d))
            }
            p.closeSubpath()
        }
    }
}
