import SwiftUI

struct EditSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Todo
    @State private var hasDate: Bool
    @State private var date: Date
    @State private var hasTime: Bool
    @State private var time: Date

    init(item: Todo) {
        _draft = State(initialValue: item)
        _hasDate = State(initialValue: item.dueDate != nil)
        _date = State(initialValue: item.day ?? Date())
        _hasTime = State(initialValue: item.dueTime != nil)
        _time = State(initialValue: item.time ?? Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("To-do", text: $draft.title, axis: .vertical)
                        .font(.body.weight(.medium))
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(1...6)
                }
                Section {
                    Toggle(isOn: $hasDate.animation()) { Label("Date", systemImage: "calendar") }
                    if hasDate {
                        DatePicker("Day", selection: $date, displayedComponents: .date)
                    }
                    Toggle(isOn: $hasTime.animation()) { Label("Time", systemImage: "clock") }
                    if hasTime {
                        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    }
                }
                Section {
                    Toggle(isOn: $draft.done) { Label("Done", systemImage: "checkmark.circle") }
                }
                Section {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        store.delete(draft)
                        dismiss()
                    }
                } footer: {
                    Text((draft.fromClaude ? "Added by Claude" : "Added here") + " · " + Days.label(Days.string(draft.createdAt)))
                }
            }
            .navigationTitle("Edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var next = draft
                        next.dueDate = (hasDate || hasTime) ? Days.string(hasDate ? date : Date()) : nil
                        next.dueTime = hasTime ? Days.timeString(time) : nil
                        store.save(next)
                        dismiss()
                    }
                    .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
