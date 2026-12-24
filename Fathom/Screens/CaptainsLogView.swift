import SwiftUI

extension Store {
    var captainsLog: [CaptainsLog.Entry] { CaptainsLog.entries(book, sea, now: now, calendar: .current) }
}

/// The captain's log: a line about each of the last few days, and the rest behind "Earlier".
struct Journal: View {
    @Environment(Store.self) private var store
    @State private var showsAll = false

    var body: some View {
        let all = store.captainsLog
        let from = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: store.now)) ?? store.now
        let lately = all.filter { $0.day >= from }
        if !all.isEmpty {
            VStack(alignment: .leading, spacing: 11) {
                Text("Captain's log").label().accessibilityAddTraits(.isHeader)
                ForEach(lately) { JournalLine(entry: $0) }
                if all.count > lately.count {
                    Button { Feel.tick(); showsAll = true } label: {
                        Text("Earlier").font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp).frame(minHeight: 44).padding(.trailing, 24).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("log-earlier")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .sheet(isPresented: $showsAll) { CaptainsLogView(entries: all) }
        }
    }
}

/// One day, or a run of quiet ones, which are a little fainter.
private struct JournalLine: View {
    var entry: CaptainsLog.Entry

    var body: some View {
        Text(entry.line).font(.story(17)).italic().foregroundStyle(entry.empty > 0 ? Color.haze : .foam)
            .lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("log-line")
    }
}

/// All of it, a month at a time.
struct CaptainsLogView: View {
    var entries: [CaptainsLog.Entry]

    private struct Month: Identifiable {
        var id: Date
        var entries: [CaptainsLog.Entry]
    }

    private var months: [Month] {
        var out: [Month] = []
        for e in entries {
            let start = Calendar.current.dateInterval(of: .month, for: e.day)?.start ?? e.day
            if out.last?.id == start { out[out.count - 1].entries.append(e) } else { out.append(Month(id: start, entries: [e])) }
        }
        return out
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                Text("Captain's log").font(.story(34, .medium)).foregroundStyle(Color.foam).padding(.top, 34).accessibilityAddTraits(.isHeader)
                ForEach(months) { m in
                    Text(m.id.formatted(.dateTime.month(.wide).year())).label().padding(.top, 30).padding(.bottom, 12).accessibilityAddTraits(.isHeader)
                    ForEach(m.entries) { e in
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text(e.day.formatted(.dateTime.day())).font(.dial(13)).foregroundStyle(Color.deep).frame(width: 26, alignment: .trailing)
                            JournalLine(entry: e)
                        }
                        .padding(.vertical, 7).accessibilityElement(children: .combine)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24).padding(.bottom, 50)
        }
        .scrollIndicators(.hidden)
        .presentationDetents([.large]).presentationDragIndicator(.visible)
    }
}
