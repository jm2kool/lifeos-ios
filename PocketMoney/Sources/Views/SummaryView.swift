import SwiftUI

/// The cycle so far: totals, a day-by-day strip and a short read from Apple Intelligence when it's on.
struct SummaryView: View {
    @Environment(Store.self) private var store
    @State private var writing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let s = store.summary {
                    HStack(spacing: 12) {
                        stat("Spent", s.spentPaise ?? 0)
                        stat("Came in", (s.receivedPaise ?? 0) + s.toppedUp)
                        stat("Set aside", s.aside)
                    }
                    days
                    if Brain.available {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("HOW IT'S GOING").haloLabel()
                            if let t = store.aiSummary { Text(t).font(Theme.serif(17)).foregroundStyle(Theme.ink) }
                            else if writing { ProgressView() }
                            else { Button("Write a summary") { Task { await write() } }.buttonStyle(.glass) }
                        }
                        .haloCard()
                    }
                    biggest
                }
            }
            .padding(20)
        }
        .haloScreen(tight: store.summary?.tight ?? false)
        .navigationTitle("This cycle")
        .task { if Brain.available, store.aiSummary == nil { await write() } }
    }

    private func write() async {
        writing = true; defer { writing = false }
        store.aiSummary = await Brain.summary(context: store.brainContext)
    }

    private func stat(_ label: String, _ v: Int64) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased()).haloLabel()
            Text(Money.text(v)).font(Theme.serif(22)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
        }
        .haloCard(padding: 14, radius: 18)
    }

    /// One bar per day of the cycle so far, against the daily limit.
    private var days: some View {
        let cal = Day.calendar
        let start = cal.startOfDay(for: store.cycleBegan)
        let n = max(Day.days(from: start, to: .now) + 1, 1)
        let perDay: [Int64] = (0..<n).map { i in
            let d = cal.date(byAdding: .day, value: i, to: start) ?? start
            return store.cyclePayments.filter { !$0.isCredit && cal.isDate($0.paidAt, inSameDayAs: d) }.reduce(0) { $0 + $1.amountPaise }
        }
        let limit = max(store.summary?.safe ?? 0, 1)
        let top = max(perDay.max() ?? 0, limit)
        return VStack(alignment: .leading, spacing: 10) {
            Text("EACH DAY").haloLabel()
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(Array(perDay.enumerated()), id: \.offset) { _, v in
                    Capsule().fill(v > limit ? Theme.warm : Theme.gold.opacity(0.8))
                        .frame(height: max(3, 90 * CGFloat(v) / CGFloat(top)))
                        .frame(maxWidth: 14)
                }
            }
            .frame(height: 90, alignment: .bottom)
            .overlay(alignment: .bottom) {
                Rectangle().fill(Theme.soft.opacity(0.5)).frame(height: 1).offset(y: -90 * CGFloat(limit) / CGFloat(top))
            }
            Text("The line is today's daily limit. Orange days went over it.").font(.caption).foregroundStyle(Theme.faint)
        }
        .haloCard()
    }

    @ViewBuilder private var biggest: some View {
        let top = store.cyclePayments.filter { !$0.isCredit }.sorted { $0.amountPaise > $1.amountPaise }.prefix(5)
        if !top.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("BIGGEST PAYMENTS").haloLabel()
                ForEach(Array(top)) { PaymentRow(p: $0) }
            }
            .haloCard()
        }
    }
}
