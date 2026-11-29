import SwiftUI

/// Search every payment, or ask a question out loud.
struct AskView: View {
    @Environment(Store.self) private var store
    @State private var query = ""
    @State private var answers: [(q: String, a: String)] = []
    @State private var thinking = false
    @State private var dictation = Dictation()
    @State private var open: Payment?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        Button {
                            if dictation.listening { dictation.finish() } else { Task { await dictation.start() } }
                        } label: {
                            Image(systemName: dictation.listening ? "stop.fill" : "mic.fill")
                                .font(.title3).foregroundStyle(dictation.listening ? Theme.warm : Theme.gold)
                                .frame(width: 48, height: 48)
                                .glassEffect(.regular.interactive(), in: .circle)
                        }
                        .buttonStyle(.plain)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(dictation.listening ? (dictation.text.isEmpty ? "Listening…" : dictation.text) : "Ask about your money")
                                .font(Theme.serif(18)).foregroundStyle(Theme.ink).lineLimit(3)
                            Text(dictation.problem ?? "“How much on food this month?” · “Who do I owe?”")
                                .font(.caption).foregroundStyle(Theme.faint)
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                    if thinking { ProgressView().listRowBackground(Color.clear) }
                    ForEach(Array(answers.enumerated().reversed()), id: \.offset) { _, qa in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(qa.q).font(.footnote).foregroundStyle(Theme.faint)
                            Text(qa.a).font(Theme.serif(17)).foregroundStyle(Theme.ink)
                        }
                        .listRowBackground(Color.white.opacity(0.05))
                    }
                }
                if !query.isEmpty, looksLikeQuestion {
                    Section {
                        Button { Task { await ask(query) } } label: { Label("Ask “\(query)”", systemImage: "sparkles") }
                            .listRowBackground(Color.white.opacity(0.05))
                    }
                }
                Section {
                    ForEach(results) { p in PaymentRow(p: p).contentShape(.rect).onTapGesture { open = p } }
                        .listRowBackground(Color.white.opacity(0.05))
                } header: { Text(query.isEmpty ? "RECENT" : "\(results.count) FOUND").haloLabel() }
            }
            .listStyle(.insetGrouped)
            .haloScreen()
            .navigationTitle("Ask")
            .searchable(text: $query, prompt: "Payee, amount, note or category")
            .onSubmit(of: .search) { if looksLikeQuestion { Task { await ask(query) } } }
            .sheet(item: $open) { PaymentSheet(payment: $0) }
            .onAppear { dictation.onFinish = { said in Task { await ask(said) } } }
            .onDisappear { dictation.stop() }
        }
    }

    private var looksLikeQuestion: Bool {
        let t = query.lowercased()
        return t.contains("?") || ["how", "what", "who", "when", "did", "can", "am i", "do i", "which"].contains { t.hasPrefix($0) }
    }

    private var results: [Payment] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return Array(store.payments.prefix(60)) }
        let amount = Money.paise(from: q)
        return store.payments.filter { p in
            if let amount, p.amountPaise == amount { return true }
            let hay = [p.payeeName, p.payeeUpi, p.note, store.category(p.categoryId)?.name, p.upiTxnId].compactMap { $0 }.joined(separator: " ").lowercased()
            return hay.contains(q)
        }
    }

    private func ask(_ q: String) async {
        thinking = true; defer { thinking = false }
        let a = await Brain.answer(q, context: store.brainContext) ?? store.plainAnswer(q)
        withAnimation(.smooth) { answers.append((q, a)) }
        if query == q { query = "" }
    }
}
