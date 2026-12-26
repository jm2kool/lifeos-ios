import SwiftUI
import Charts

struct ChatsScreen: View {
    var body: some View {
        NavigationStack {
            ChatList(project: nil)
                .navigationTitle("Chats")
                .navigationDestination(for: Chat.self) { ChatDetail(chat: $0) }
        }
    }
}

/// Every chat, or one app's, over all time.
struct ChatList: View {
    @Environment(Store.self) private var store
    let project: String?
    @AppStorage("chatsByCost") private var byCost = true
    @State private var search = ""

    var body: some View {
        let costs = store.chatCosts
        let chats = store.data.chats
            .filter { project == nil || $0.project == project }
            .filter { search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) || $0.project.localizedCaseInsensitiveContains(search) }
            .sorted { byCost ? (costs[$0.id] ?? 0) > (costs[$1.id] ?? 0) : $0.lastAt > $1.lastAt }
        let top = chats.compactMap { costs[$0.id] }.max() ?? 1
        List(chats) { chat in
            NavigationLink(value: chat) {
                VStack(alignment: .leading, spacing: 9) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(chat.title).lineLimit(2)
                        Spacer(minLength: 12)
                        Text(store.money(costs[chat.id] ?? 0, for: chat)).fontWeight(.semibold).monospacedDigit().foregroundStyle(Color.paper)
                    }
                    Meter(share: top > 0 ? (costs[chat.id] ?? 0) / top : 0, color: .slot(store.slot(chat.project)))
                    HStack(spacing: 6) {
                        Image(systemName: chat.symbol)
                        Text(chat.project).lineLimit(1)
                        if chat.isEstimate { Text("· Estimated") }
                        Spacer()
                        Text(chat.lastAt.formatted(.dateTime.day().month().year()))
                    }
                    .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }
            .listRowBackground(Color.black)
            .listRowSeparatorTint(.hairline)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.black)
        .searchable(text: $search, prompt: "Search chats")
        .refreshable { await store.refresh() }
        .overlay {
            if chats.isEmpty {
                if search.isEmpty { ContentUnavailableView("No chats yet", systemImage: "bubble.left") }
                else { ContentUnavailableView.search(text: search) }
            }
        }
        .toolbar {
            Menu("Sort", systemImage: "arrow.up.arrow.down") {
                Picker("Sort", selection: $byCost.animation(.smooth)) {
                    Label("Most expensive", systemImage: "indianrupeesign").tag(true)
                    Label("Most recent", systemImage: "clock").tag(false)
                }
            }
        }
    }
}

struct ChatDetail: View {
    @Environment(Store.self) private var store
    let chat: Chat

    var body: some View {
        let usage = store.data.usage.filter { $0.chatId == chat.id }
        let total = usage.reduce(0) { $0 + $1.costUsd }
        let entries = store.data.entries.filter { $0.chatId == chat.id }.sorted { $0.at > $1.at }
        let models = Dictionary(grouping: usage, by: \.model).map { ($0.key, $0.value.reduce(0) { $0 + $1.costUsd }) }.sorted { $0.1 > $1.1 }
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text(store.money(total, for: chat))
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.paper)
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(chat.title).font(.headline).multilineTextAlignment(.center)
                    HStack(spacing: 8) {
                        Circle().fill(Color.slot(store.slot(chat.project))).frame(width: 10, height: 10)
                        Text(chat.project)
                        Text(chat.lastAt.formatted(.dateTime.day().month().year()))
                    }
                    .font(.subheadline).foregroundStyle(.secondary)
                    if chat.isEstimate {
                        Text("Estimated from the length of the chat. Normal Claude chats don't keep a usage record.")
                            .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.top, 6)
                    }
                }
                .padding(.vertical, 18)

                if !entries.isEmpty {
                    Card(title: "What it went on") {
                        ForEach(entries) { e in
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(e.label)
                                    Text(e.at.formatted(.dateTime.day().month().hour().minute())).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 12)
                                Text(store.money(e.costUsd)).fontWeight(.semibold).monospacedDigit()
                            }
                            .font(.subheadline)
                            if e.id != entries.last?.id { Divider().overlay(Color.hairline) }
                        }
                    }
                }
                Card(title: "Which Claude") {
                    ForEach(models, id: \.0) { m in
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Text(Names.model(m.0))
                                Spacer()
                                Text(store.money(m.1)).fontWeight(.semibold).monospacedDigit()
                            }
                            .font(.subheadline)
                            Meter(share: total > 0 ? m.1 / total : 0)
                        }
                    }
                }
                Card(title: "Tokens") {
                    row("Claude wrote", usage.reduce(0) { $0 + $1.output })
                    row("New to read", usage.reduce(0) { $0 + $1.input })
                    row("Saved for later", usage.reduce(0) { $0 + $1.cacheWrite })
                    row("Read again from the save", usage.reduce(0) { $0 + $1.cacheRead })
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Color.black)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ name: String, _ n: Int) -> some View {
        HStack {
            Text(name).foregroundStyle(.secondary)
            Spacer()
            Text(Names.tokens(n)).fontWeight(.semibold).monospacedDigit()
        }
        .font(.subheadline)
    }
}
