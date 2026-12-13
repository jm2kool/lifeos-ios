import SwiftUI

@Observable
@MainActor
final class Store {
    enum Phase: Equatable { case connect, signIn, ready }

    var phase: Phase = .connect
    private(set) var api: API?
    var items: [Todo] = []
    var syncing = false
    var lastSync: Date?
    var toast: String?
    var toastFailed = false
    private var writes = 0
    private var toastTask: Task<Void, Never>?

    init() {
        items = Cache.load()
        if let b = Backend.current() { connect(b, save: false) }
    }

    var email: String { api?.session?.email ?? "" }

    func connect(_ b: Backend, save: Bool = true) {
        if save { b.save() }
        let a = API(backend: b)
        api = a
        phase = a.signedIn ? .ready : .signIn
        if phase == .ready { Task { await refresh() } }
    }

    func signedIn() async {
        withAnimation(.smooth) { phase = .ready }
        await refresh()
    }

    func signOut() {
        api?.signOut()
        items = []
        Cache.save([])
        phase = .signIn
    }

    // MARK: lists

    var open: [Todo] { items.filter { !$0.done }.sorted { $0.sortKey < $1.sortKey } }
    var finished: [Todo] { items.filter(\.done).sorted { ($0.doneAt ?? $0.updatedAt) > ($1.doneAt ?? $1.updatedAt) } }

    enum Bucket: String, CaseIterable, Identifiable {
        case late = "Overdue", today = "Today", tomorrow = "Tomorrow", later = "Coming up", anytime = "Anytime"
        var id: String { rawValue }
    }

    func bucket(_ t: Todo) -> Bucket {
        guard let d = t.dueDate else { return .anytime }
        let today = Days.today
        if d < today { return .late }
        if d == today { return .today }
        if d == Days.tomorrow { return .tomorrow }
        return .later
    }

    struct Group: Identifiable {
        let bucket: Bucket
        let items: [Todo]
        var id: String { bucket.rawValue }
    }

    func grouped() -> [Group] {
        let o = open
        return Bucket.allCases.compactMap { b in
            let list = o.filter { bucket($0) == b }
            return list.isEmpty ? nil : Group(bucket: b, items: list)
        }
    }

    var todayCount: Int { open.filter { [Bucket.late, Bucket.today].contains(bucket($0)) }.count }

    // MARK: sync

    func refresh() async {
        guard let api, phase == .ready, !syncing else { return }
        syncing = true
        defer { syncing = false }
        let since = Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date()
        do {
            let rows = try await api.todos(since: since)
            // don't let a refresh undo a change that's still on its way
            guard writes == 0 else { return }
            if rows != items { withAnimation(.smooth) { items = rows } }
            Cache.save(rows)
            lastSync = Date()
        } catch {
            fail(error)
        }
    }

    func add(_ text: String, date: String?, time: String?, notes: String = "") {
        var title = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        var day = date, at = time
        if day == nil && at == nil {
            let p = Phrase.read(title)
            title = p.title; day = p.date; at = p.time
        }
        if at != nil && day == nil { day = Days.today }
        let now = Date()
        let item = Todo(id: UUID(), title: title, notes: notes, dueDate: day, dueTime: at, done: false, doneAt: nil,
                        addedBy: "app", createdAt: now, updatedAt: now)
        withAnimation(.smooth) { items.append(item) }
        Cache.save(items)
        write {
            try await $0.insert(["id": item.id.db, "title": item.title, "notes": item.notes,
                                 "due_date": orNull(item.dueDate), "due_time": orNull(item.dueTime), "added_by": "app"])
        } undo: { [weak self] in self?.items.removeAll { $0.id == item.id } }
    }

    func toggle(_ item: Todo) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        let was = items[i]
        withAnimation(.smooth) {
            items[i].done.toggle()
            items[i].doneAt = items[i].done ? Date() : nil
            items[i].updatedAt = Date()
        }
        let now = items[i].done
        Cache.save(items)
        write { try await $0.update(item.id, ["done": now]) } undo: { [weak self] in
            if let j = self?.items.firstIndex(where: { $0.id == item.id }) { self?.items[j] = was }
        }
    }

    func save(_ item: Todo) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        let was = items[i]
        var next = item
        next.title = next.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !next.title.isEmpty else { return }
        if next.done != was.done { next.doneAt = next.done ? Date() : nil }
        next.updatedAt = Date()
        withAnimation(.smooth) { items[i] = next }
        Cache.save(items)
        write {
            try await $0.update(item.id, ["title": next.title, "notes": next.notes, "done": next.done,
                                          "due_date": orNull(next.dueDate), "due_time": orNull(next.dueTime)])
        } undo: { [weak self] in
            if let j = self?.items.firstIndex(where: { $0.id == item.id }) { self?.items[j] = was }
        }
    }

    func delete(_ item: Todo) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        let was = items[i]
        withAnimation(.smooth) { _ = items.remove(at: i) }
        Cache.save(items)
        write { try await $0.delete(item.id) } undo: { [weak self] in self?.items.append(was) }
    }

    func clearFinished() {
        let done = items.filter(\.done)
        guard !done.isEmpty else { return }
        withAnimation(.smooth) { items.removeAll(where: \.done) }
        Cache.save(items)
        for d in done {
            write { try await $0.delete(d.id) } undo: { [weak self] in self?.items.append(d) }
        }
    }

    private func write(_ op: @escaping (API) async throws -> Void, undo: @escaping () -> Void) {
        guard let api else { return }
        writes += 1
        Task {
            defer { writes -= 1 }
            do { try await op(api) }
            catch {
                withAnimation(.smooth) { undo() }
                Cache.save(items)
                fail(error)
            }
        }
    }

    // MARK: messages

    func fail(_ error: Error) {
        let e = error as? APIError
        if e?.status == 401 { phase = .signIn }
        show(e?.message ?? error.localizedDescription, failed: true)
    }

    func show(_ text: String, failed: Bool = false) {
        toastTask?.cancel()
        withAnimation(.smooth) { toast = text; toastFailed = failed }
        toastTask = Task {
            try? await Task.sleep(for: .seconds(3.5))
            if !Task.isCancelled { withAnimation(.smooth) { toast = nil } }
        }
    }
}

/// JSON null for a missing date or time.
func orNull(_ s: String?) -> Any {
    if let s { return s }
    return NSNull()
}
