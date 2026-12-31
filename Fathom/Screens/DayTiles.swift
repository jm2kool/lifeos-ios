import SwiftUI

/// Two weeks of days. Drop a block on one to move it there.
struct DayStrip: View {
    @Environment(Store.self) private var store
    @Binding var day: Date
    /// Where each day is, to drop a block on. Not observed, or the whole day would redraw for every frame of a scroll along here.
    final class Places { var at: [Date: CGRect] = [:] }
    let chips: Places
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
        let clash = !store.openClashes(on: d).isEmpty
        return Button { withAnimation(.snappy) { day = d } } label: {
            VStack(spacing: 4) {
                Text(d.formatted(.dateTime.weekday(.narrow))).font(.system(size: 11, weight: .medium)).foregroundStyle(today ? Color.lamp : .deep)
                Text(d.formatted(.dateTime.day())).font(.system(size: 18, weight: on ? .semibold : .regular)).monospacedDigit().foregroundStyle(on ? Color.foam : .haze)
                HStack(spacing: 2.5) {
                    if test { Image(systemName: "flag.fill").font(.system(size: 7)).foregroundStyle(Color.lamp) }
                    if clash { Image(systemName: "fork.knife").font(.system(size: 7, weight: .bold)).foregroundStyle(Color.coral) }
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
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("days")) } action: { chips.at[d] = $0 }
        .accessibilityLabel("\(Words.day(d)), \(blocks.count) blocks\(test ? ", a test" : "")\(clash ? ", a meal clash" : "")")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// A block on the timeline. If it's been put off, its stray sits on it.
struct BlockTile: View {
    @Environment(Store.self) private var store
    var block: Block
    var tall: CGFloat
    /// While being dragged later: the push count it would get, and what it would cost.
    var growing: Int?
    var price: String?
    var at: Date?

    var body: some View {
        let c = store.color(block.subjectId)
        let stage = min(3, growing ?? Strays.stage(of: block, at: store.now))
        let done = block.status == .done, small = tall < 38, round = min(16, tall / 3)
        HStack(alignment: tall < 50 ? .center : .top, spacing: small ? 7 : 10) {
            RoundedRectangle(cornerRadius: 2).fill(c).frame(width: 3.5).padding(.vertical, 1)
            if small {
                if tall >= 13 { OneLine(time: at ?? block.startAt, title: store.title(block), tall: tall, color: done ? .haze : .foam) }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.title(block)).font(.system(size: 16, weight: .semibold)).foregroundStyle(done ? Color.haze : .foam).strikethrough(done, color: .haze).lineLimit(tall > 84 ? 2 : 1)
                    if tall >= 44 {
                        Text(detail).font(.caption).foregroundStyle(growing == nil && price == nil ? Color.haze : .lamp).lineLimit(tall > 84 ? 2 : 1).contentTransition(.numericText())
                    }
                    if price == nil, tall >= 60, let left = store.allowance(block) {
                        Text(left).font(.caption).foregroundStyle(store.left(block)?.moves == 0 ? Color.coral : .haze).lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
                .stays(in: tall)
            }
            Spacer(minLength: 0)
            if done {
                if tall >= 13 { Image(systemName: "checkmark").font(.system(size: min(13, tall * 0.6), weight: .bold)).foregroundStyle(c) }
            } else if stage > 0, !small {
                CreatureView(kind: .stray(StrayLook(id: block.id, stage: stage, color: store.colorHex(block.subjectId)), joy: 0), size: min(54, max(36, tall)), moves: growing != nil)
                    .padding(.vertical, -6).stays(in: tall).transition(.scale.combined(with: .opacity)).id(stage)
            }
        }
        .padding(.horizontal, small ? 8 : 11).padding(.vertical, small ? min(4, tall / 6) : tall < 50 ? 4 : 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: round).fill(LinearGradient(colors: [c.opacity(done ? 0.07 : 0.26), c.opacity(done ? 0.03 : 0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: round))
        }
        .overlay(RoundedRectangle(cornerRadius: round).strokeBorder(c.opacity(done ? 0.12 : 0.38), lineWidth: 0.7))
        .contentShape(RoundedRectangle(cornerRadius: round))
        .animation(.bouncy, value: stage)
    }

    private var detail: String {
        let start = at ?? block.startAt
        let time = Words.span(Span(start: start, end: start.addingTimeInterval(block.duration)))
        if let price { return "\(time) · \(price)" }
        var bits = [time]
        if let s = store.subject(block.subjectId), s.name != store.title(block) { bits.append(s.name) }
        if let c = store.covers(block) { bits.append(c) }
        if block.pushCount > 0 { bits.append(Words.pushes(block.pushCount)) } else if Strays.slipped(block, at: store.now) { bits.append("slipped by") }
        return bits.joined(separator: " · ")
    }
}

/// Too short for two lines: when it starts, then what it is.
private struct OneLine: View {
    var time: Date
    var title: String
    var tall: CGFloat
    var color: Color

    var body: some View {
        let size = min(13, tall * 0.62)
        HStack(spacing: 6) {
            Text(Words.short(time)).font(.system(size: size, weight: .medium)).monospacedDigit().foregroundStyle(Color.haze).fixedSize()
            Text(title).font(.system(size: size, weight: .semibold)).foregroundStyle(color).lineLimit(1)
        }
    }
}

/// Something from the calendar. Grey, because it isn't up for moving.
struct EventTile: View {
    var event: CalendarEvent
    var tall: CGFloat

    var body: some View {
        let small = tall < 34, round = min(14, tall / 3)
        Group {
            if small {
                if tall >= 13 { OneLine(time: event.startAt, title: event.title, tall: tall, color: .foam.opacity(0.85)) }
            } else {
                VStack(alignment: .leading, spacing: 1) {
                    Text(event.title).font(.system(size: 14, weight: .medium)).foregroundStyle(Color.foam.opacity(0.85)).lineLimit(tall > 90 ? 3 : tall > 56 ? 2 : 1)
                    Text(Words.span(event.span)).font(.caption).monospacedDigit().foregroundStyle(Color.haze).lineLimit(1).minimumScaleFactor(0.8)
                }
                .stays(in: tall)
            }
        }
        .padding(.horizontal, small ? 9 : 12).padding(.vertical, small ? 0 : min(8, tall / 9))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: small ? .leading : .topLeading)
        .background(Color.white.opacity(0.085), in: RoundedRectangle(cornerRadius: round))
        .overlay(RoundedRectangle(cornerRadius: round).strokeBorder(Color.white.opacity(0.07), lineWidth: 0.7))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(event.title), \(Words.span(event.span))")
        .accessibilityAddTraits(.isButton)
    }
}

/// Time that's kept free to eat. When something runs into it, it says so and can be tapped.
struct MealTile: View {
    var meal: MealSpan
    var tall: CGFloat
    var clash: Bool
    var bright: Bool

    var body: some View {
        let ink = clash ? Color.coral : Color.haze.opacity(0.85), shape = RoundedRectangle(cornerRadius: min(14, tall / 3))
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 6) {
                Image(systemName: "fork.knife").font(.system(size: 11))
                Text(meal.name).font(.story(15)).lineLimit(1).minimumScaleFactor(0.8)
            }
            if tall >= 42 { Text(Words.span(meal.span)).font(.caption).monospacedDigit().lineLimit(1).minimumScaleFactor(0.75).opacity(0.85) }
            if clash, tall >= 70 { Text("Sort it out").font(.caption.weight(.semibold)).underline().padding(.top, 2) }
        }
        .stays(in: tall)
        .foregroundStyle(ink)
        .opacity(tall < 16 ? 0 : 1)
        .padding(.horizontal, 12).padding(.vertical, min(8, tall / 9))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: tall < 42 ? .leading : .topLeading)
        .background(Stripes().stroke(clash ? Color.coral.opacity(0.16) : .white.opacity(bright ? 0.14 : 0.05), lineWidth: 1).clipShape(shape))
        .overlay { if clash { shape.strokeBorder(Color.coral.opacity(0.45), lineWidth: 0.8) } }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(meal.name), \(Words.span(meal.span))\(clash ? ", something runs into it" : "")")
        .accessibilityAddTraits(clash ? .isButton : [])
    }
}

private extension View {
    /// Zoomed in, a tile can be taller than the screen. Its words slide down it to stay in sight.
    func stays(in tall: CGFloat) -> some View {
        visualEffect { words, at in
            words.offset(y: max(0, min(16 - at.frame(in: .scrollView).minY, tall - 20 - at.size.height)))
        }
    }
}

private struct Stripes: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        for x in stride(from: -r.height, to: r.width, by: 9) {
            p.move(to: CGPoint(x: x, y: r.height))
            p.addLine(to: CGPoint(x: x + r.height, y: 0))
        }
        return p
    }
}

/// An hour's line, and the finer ones once you're close enough for them.
struct HourRow: View {
    var hour: Date
    var scale: CGFloat

    var body: some View {
        let step = DayLayout.grid(Double(scale))
        ZStack(alignment: .topLeading) {
            line(hour.formatted(.dateTime.hour()), .deep, 0.09)
            ForEach(Array(stride(from: step, to: 60, by: step)), id: \.self) { m in
                line(String(format: ":%02d", m), .deep.opacity(0.65), 0.04).offset(y: scale * CGFloat(m) / 60)
            }
        }
    }

    private func line(_ text: String, _ color: Color, _ strength: Double) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(text).font(.system(size: 11, weight: .medium)).monospacedDigit().foregroundStyle(color).frame(width: 46, alignment: .trailing).offset(y: -7)
            Rectangle().fill(Color.white.opacity(strength)).frame(height: 0.5)
        }
        .frame(height: 1, alignment: .top)
    }
}
