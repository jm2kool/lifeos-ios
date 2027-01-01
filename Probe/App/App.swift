import SwiftUI

struct Item: Identifiable, Hashable { var id: String }

@main struct ProbeApp: App { var body: some Scene { WindowGroup { Root(k: Set(ProcessInfo.processInfo.environment["K"]!.split(separator: ",").map(String.init))) } } }

struct Root: View {
    var k: Set<String>
    @State private var items = ["One", "Two", "Three"].map(Item.init)
    @State private var beat = 0
    var body: some View {
        if k.contains("nav") { NavigationStack { page } } else { page }
    }
    var page: some View {
        ZStack {
            if k.contains("sea") { TimelineView(.animation) { t in Color.blue.opacity(0.2 + 0.1 * sin(t.date.timeIntervalSinceReferenceDate)) }.ignoresSafeArea() }
            VStack {
                Text(items.map(\.id).joined(separator: " ")).accessibilityIdentifier("order")
                if k.contains("beat") { Text("\(beat)").task { while !Task.isCancelled { try? await Task.sleep(for: .milliseconds(200)); beat += 1 } } }
                scroll
            }
        }
    }
    @ViewBuilder var scroll: some View {
        let s = ScrollView { stack.padding() }
        if k.contains("hold") { s.swipeActionsContainer() } else { s }
    }
    var stack: some View {
        VStack(spacing: 0) {
            ForEach(items) { i in cell(i) }.reorderable()
        }
        .reorderContainer(for: Item.self) { d in
            guard let id = d.sources.first, let at = items.firstIndex(where: { $0.id == id }) else { return }
            let it = items.remove(at: at)
            if case .before(let n) = d.destination.position, let j = items.firstIndex(where: { $0.id == n }) { items.insert(it, at: j) } else { items.append(it) }
        }
    }
    @ViewBuilder func cell(_ i: Item) -> some View {
        let r = VStack(spacing: 0) { Divider(); row(i) }
        if k.contains("swipe") {
            if k.contains("id") { r.swipeActions(edge: .leading) { Button("Done") {} }.swipeActions(edge: .trailing) { Button("Delete") {} }.id(i.id + "x\(k.contains("beat") ? "" : "")") }
            else { r.swipeActions(edge: .leading) { Button("Done") {} }.swipeActions(edge: .trailing) { Button("Delete") {} } }
        } else { r }
    }
    @ViewBuilder func row(_ i: Item) -> some View {
        let t = Text(i.id).font(.title).frame(maxWidth: .infinity, minHeight: 90).contentShape(Rectangle())
        if k.contains("button") { Button { } label: { t }.buttonStyle(.plain) } else { t }
    }
}
