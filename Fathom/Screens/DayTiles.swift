import SwiftUI

/// Two weeks of days. Drop a block on one to move it there.
struct DayStrip: View {
    @Environment(Store.self) private var store
    @Binding var day: Date
    @Binding var chips: [Date: CGRect]
    var over: Date?

    private var days: [Date] {
        let today = Calendar.current.startOfDay(for: store.now)
        return (-3..<18).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }
    }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(days, id: \.self) { d in chip(d).id(d) }
                }
                .padding(.horizontal, 14)
            }
            .onAppear { reader.scrollTo(day, anchor: .center) }
            .onChange(of: day) { withAnimation(.smooth) { reader.scrollTo(day, anchor: .center) } }
        }
        .sensoryFeedback(.selection, trigger: day)
    }

    private func chip(_ d: Date) -> some View {
        let on = Calendar.current.isDate(d, inSameDayAs: day), today = Calendar.current.isDate(d, inSameDayAs: store.now)
        let blocks = store.blocks(on: d)
        let test = store.exams.contains { Calendar.current.isDate($0.heldAt, inSameDayAs: d) }
        return Button { withAnimation(.snappy) { day = d } } label: {
            VStack(spacing: 4) {
                Text(d.formatted(.dateTime.weekday(.narrow))).font(.system(size: 11, weight: .medium)).foregroundStyle(today ? Color.lamp : .deep)
                Text(d.formatted(.dateTime.day())).font(.system(size: 18, weight: on ? .semibold : .regular)).monospacedDigit().foregroundStyle(on ? Color.foam : .haze)
                HStack(spacing: 2.5) {
                    if test { Image(systemName: "flag.fill").font(.system(size: 7)).foregroundStyle(Color.lamp) }
                    ForEach(blocks.prefix(test ? 3 : 4)) { b in Circle().fill(store.color(b.subjectId).opacity(b.status == .done ? 0.35 : 1)).frame(width: 4.5, height: 4.5) }
                }
                .frame(height: 7)
            }
            .frame(width: 43, height: 62)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background { if on { Color.clear.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18)) } }
        .overlay { if over != nil { RoundedRectangle(cornerRadius: 18).strokeBorder(Color.white.opacity(0.12), style: .init(lineWidth: 1, dash: [3, 3])) } }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("days")) } action: { chips[d] = $0 }
        .accessibilityLabel("\(Words.day(d)), \(blocks.count) blocks\(test ? ", a test" : "")")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// A block on the timeline. If it's been put off, its stray sits on it.
struct BlockTile: View {
    @Environment(Store.self) private var store
    var block: Block
    var tall: CGFloat
    /// While being dragged later: the push count it would get.
    var growing: Int?
    var at: Date?

    var body: some View {
        let c = store.color(block.subjectId)
        let stage = min(3, growing ?? Strays.stage(of: block, at: store.now))
        let done = block.status == .done
        HStack(alignment: tall < 50 ? .center : .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 2).fill(c).frame(width: 3.5).padding(.vertical, 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(store.title(block)).font(.system(size: 16, weight: .semibold)).foregroundStyle(done ? Color.haze : .foam).strikethrough(done, color: .haze).lineLimit(1)
                if tall >= 44 {
                    Text(detail).font(.caption).foregroundStyle(growing == nil ? Color.haze : .lamp).lineLimit(1).contentTransition(.numericText())
                }
            }
            Spacer(minLength: 0)
            if done {
                Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(c)
            } else if stage > 0 {
                CreatureView(kind: .stray(StrayLook(id: block.id, stage: stage, color: store.colorHex(block.subjectId)), joy: 0), size: min(54, max(36, tall)), moves: growing != nil)
                    .padding(.vertical, -6).transition(.scale.combined(with: .opacity)).id(stage)
            }
        }
        .padding(.horizontal, 11).padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: 16).fill(LinearGradient(colors: [c.opacity(done ? 0.07 : 0.26), c.opacity(done ? 0.03 : 0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 16))
        }
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(c.opacity(done ? 0.12 : 0.38), lineWidth: 0.7))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .animation(.bouncy, value: stage)
    }

    private var detail: String {
        let start = at ?? block.startAt
        let time = "\(Words.time(start)) – \(Words.time(start.addingTimeInterval(block.duration)))"
        if let g = growing { return "\(time) · \(Words.ordinal(g)) push" }
        var bits = [time]
        if let s = store.subject(block.subjectId), s.name != store.title(block) { bits.append(s.name) }
        if block.pushCount > 0 { bits.append(Words.pushes(block.pushCount)) } else if Strays.slipped(block, at: store.now) { bits.append("slipped by") }
        return bits.joined(separator: " · ")
    }
}
