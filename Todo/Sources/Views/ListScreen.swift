import SwiftUI

struct ListScreen: View {
    @Environment(Store.self) private var store
    @State private var editing: Todo?
    @State private var showDone = false
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            List {
                header
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                    .listRowSeparator(.hidden)

                if store.open.isEmpty {
                    empty
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                ForEach(store.grouped()) { group in
                    Section {
                        ForEach(group.items) { item in row(item) }
                    } header: {
                        Text(group.bucket.rawValue)
                            .foregroundStyle(group.bucket == .late ? Color.orange : Color.secondary)
                    }
                }

                if !store.finished.isEmpty {
                    Section {
                        if showDone {
                            ForEach(store.finished) { item in row(item) }
                            Button("Clear done", role: .destructive) { store.clearFinished() }
                                .font(.subheadline)
                        }
                    } header: {
                        Button {
                            withAnimation(.smooth) { showDone.toggle() }
                        } label: {
                            HStack(spacing: 4) {
                                Text("Done · \(store.finished.count)")
                                Image(systemName: "chevron.right")
                                    .font(.caption2.weight(.bold))
                                    .rotationEffect(.degrees(showDone ? 90 : 0))
                            }
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                    }
                }

                Color.clear.frame(height: 70)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listStyle(.insetGrouped)
            .refreshable { await store.refresh() }
            .navigationTitle("To-do")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") { showSettings = true }
                }
            }
            .safeAreaInset(edge: .bottom) { AddBar() }
            .sheet(item: $editing) { item in EditSheet(item: item) }
            .sheet(isPresented: $showSettings) { SettingsSheet() }
            .task {
                // picks up anything added from the chat while the app is open
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(15))
                    await store.refresh()
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            let n = store.open.count, t = store.todayCount
            Text(n == 0 ? "Nothing open" : "\(n) open" + (t > 0 ? " · \(t) for today" : ""))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Spacer()
            if store.syncing { ProgressView().controlSize(.mini) }
        }
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(.tint)
            Text("All clear").font(.title3.weight(.semibold))
            Text("Add something below, or ask Claude to add it for you.")
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private func row(_ item: Todo) -> some View {
        TodoRow(item: item) { store.toggle(item) }
            .contentShape(Rectangle())
            .onTapGesture { editing = item }
            .swipeActions(edge: .trailing) {
                Button("Delete", systemImage: "trash", role: .destructive) { store.delete(item) }
            }
            .swipeActions(edge: .leading) {
                Button(item.done ? "Not done" : "Done", systemImage: item.done ? "arrow.uturn.backward" : "checkmark") {
                    store.toggle(item)
                }
                .tint(item.done ? .gray : .green)
            }
            .contextMenu {
                Button(item.done ? "Mark not done" : "Mark done", systemImage: "checkmark.circle") { store.toggle(item) }
                Button("Edit", systemImage: "pencil") { editing = item }
                Button("Delete", systemImage: "trash", role: .destructive) { store.delete(item) }
            }
    }
}

struct TodoRow: View {
    let item: Todo
    var onToggle: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(item.done ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: item.done) { _, now in now }
            .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + 6 }

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .strikethrough(item.done)
                    .foregroundStyle(item.done ? .secondary : .primary)
                if let line = subtitle {
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(item.isLate ? Color.orange : Color.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
            if item.fromClaude && !item.done {
                Image(systemName: "sparkle")
                    .font(.caption)
                    .foregroundStyle(.tint.opacity(0.7))
                    .accessibilityLabel("Added by Claude")
            }
        }
        .padding(.vertical, 2)
    }

    private var subtitle: String? {
        var bits: [String] = []
        if let d = item.dueDate {
            let label = Days.label(d)
            // inside Today and Tomorrow the section already says the day
            let showDay = !(d == Days.today || d == Days.tomorrow) || item.done
            if let t = item.time { bits.append(showDay ? "\(label), \(Days.clock(t))" : Days.clock(t)) }
            else if showDay { bits.append(label) }
        }
        if !item.notes.isEmpty { bits.append(item.notes) }
        return bits.isEmpty ? nil : bits.joined(separator: " · ")
    }
}
