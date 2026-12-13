import SwiftUI

/// The always-there field at the bottom. Typing "tomorrow 4pm" sets the date and time; the chips do it by tap.
struct AddBar: View {
    @Environment(Store.self) private var store
    @State private var text = ""
    @State private var day: String?
    @State private var time: String?
    @State private var picking = false
    @FocusState private var focused: Bool

    private var blank: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// What the typed words would set, shown before adding.
    private var guess: String? {
        guard day == nil, !blank else { return nil }
        let p = Phrase.read(text)
        guard let d = p.date ?? (p.time != nil ? Days.today : nil) else { return nil }
        return when(d, p.time)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if focused || day != nil {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip("Today", "sun.max", on: day == Days.today && time == nil) { set(Days.today) }
                        chip("Tomorrow", "sunrise", on: day == Days.tomorrow && time == nil) { set(Days.tomorrow) }
                        chip(day != nil && (time != nil || (day != Days.today && day != Days.tomorrow)) ? when(day!, time) : "Pick…",
                             "calendar", on: day != nil && (time != nil || (day != Days.today && day != Days.tomorrow))) { picking = true }
                        if day != nil {
                            chip("No date", "xmark", on: false) { day = nil; time = nil }
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if let g = guess {
                Label(g, systemImage: "calendar")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.tint)
                    .padding(.leading, 18)
                    .transition(.opacity)
            }
            HStack(spacing: 8) {
                TextField("Add a to-do", text: $text)
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit { add(keepOpen: true) }
                Button { add(keepOpen: false) } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .symbolRenderingMode(.hierarchical)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .disabled(blank)
                .opacity(blank ? 0.35 : 1)
            }
            .padding(.leading, 18).padding(.trailing, 6).padding(.vertical, 6)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .animation(.smooth, value: focused)
        .animation(.smooth, value: day)
        .animation(.smooth, value: guess)
        .sheet(isPresented: $picking) {
            DayPicker(day: $day, time: $time)
                .presentationDetents([.medium, .large])
        }
    }

    private func set(_ d: String) {
        if day == d && time == nil { day = nil } else { day = d; time = nil }
    }

    private func when(_ d: String, _ t: String?) -> String {
        let label = Days.label(d)
        guard let t else { return label }
        let parts = t.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2, let at = Calendar.current.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: Date()) else { return label }
        return "\(label), \(Days.clock(at))"
    }

    private func add(keepOpen: Bool) {
        guard !blank else { focused = false; return }
        store.add(text, date: day, time: time)
        text = ""
        day = nil
        time = nil
        if keepOpen { focused = true }
    }

    private func chip(_ title: String, _ icon: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 12).padding(.vertical, 7)
        }
        .buttonStyle(.plain)
        .foregroundStyle(on ? Color.white : Color.primary)
        .background(on ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.regularMaterial), in: .capsule)
    }
}

/// A day, and a time if you want one.
struct DayPicker: View {
    @Binding var day: String?
    @Binding var time: String?
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()
    @State private var hasTime = false
    @State private var at = Date()

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Day", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                Toggle("Add a time", isOn: $hasTime.animation())
                if hasTime {
                    DatePicker("Time", selection: $at, displayedComponents: .hourAndMinute)
                }
            }
            .navigationTitle("When")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Set") {
                        day = Days.string(date)
                        time = hasTime ? Days.timeString(at) : nil
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let d = day.flatMap(Days.date) { date = d }
                if let t = time {
                    let p = t.split(separator: ":").compactMap { Int($0) }
                    if p.count >= 2, let x = Calendar.current.date(bySettingHour: p[0], minute: p[1], second: 0, of: Date()) { at = x; hasTime = true }
                }
            }
        }
    }
}
