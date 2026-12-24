import SwiftUI

struct ExamSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var exam: Exam
    var isNew: Bool
    @State private var over = false

    var body: some View { if over { DebriefSheet(exam: exam) } else { form } }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                TextField("What's the test?", text: $exam.title, axis: .vertical).font(.story(28, .medium)).foregroundStyle(Color.foam).lineLimit(1...3)
                SubjectChips(chosen: $exam.subjectId).onChange(of: exam.subjectId) { exam.chapterIds = [] }
                DatePicker("When", selection: $exam.heldAt).font(.story(19)).foregroundStyle(Color.foam)
                if let s = exam.subjectId, !store.chapters(of: s).isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("What's on it").label().padding(.bottom, 6)
                        ForEach(store.chapters(of: s)) { c in
                            let on = exam.chapterIds.contains(c.id)
                            Button {
                                if on { exam.chapterIds.removeAll { $0 == c.id } } else { exam.chapterIds.append(c.id) }
                                Feel.tick()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: on ? "checkmark.square.fill" : "square").foregroundStyle(on ? Color.lamp : .deep)
                                    Text(c.title.isEmpty ? "Chapter \(c.number ?? 0)" : c.title).foregroundStyle(on ? Color.foam : .haze).multilineTextAlignment(.leading)
                                    Spacer()
                                }
                                .frame(minHeight: 44).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                }
                if !isNew {
                    Papers(exam: exam, minutes: $exam.minutes)
                    HStack(spacing: 24) {
                        Button("It's over") { exam.doneAt = Date(); store.put(exam); over = true }.foregroundStyle(Color.foam)
                        Button("Delete", role: .destructive) {
                            let old = exam
                            store.delete(exam)
                            store.toast = .init(text: "Deleted \(old.title).") { store.put(old) }
                            dismiss()
                        }
                    }
                    .font(.subheadline.weight(.medium))
                }
            }
            .padding(.horizontal, 22).padding(.top, 30).padding(.bottom, 20)
        }
        .safeAreaInset(edge: .bottom) {
            SheetButton(title: isNew ? "Add it" : "Save") {
                if exam.title.isEmpty { exam.title = store.subject(exam.subjectId).map { "\($0.name) test" } ?? "Test" }
                store.put(exam)
                Feel.tug()
                dismiss()
            }
        }
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }
}

struct ChapterSheet: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var chapter: Chapter
    var isNew: Bool
    /// Finds it a time.
    var plan: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            TextField("Chapter name", text: $chapter.title, axis: .vertical).font(.story(28, .medium)).foregroundStyle(Color.foam).lineLimit(1...3)
            if isNew {
                SubjectChips(chosen: Binding(get: { chapter.subjectId }, set: {
                    guard let s = $0 else { return }
                    chapter.subjectId = s
                    chapter.number = (store.chapters(of: s).compactMap(\.number).max() ?? 0) + 1
                }))
            }
            Stepper("Number \(chapter.number ?? 0)", value: Binding(get: { chapter.number ?? 0 }, set: { chapter.number = $0 }), in: 0...99).foregroundStyle(Color.haze)
            if !isNew, let felt = chapter.felt {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(Voice.name(felt)). " + (store.left(chapter).map { "Again \(Words.again($0)), for \(Words.minutes(chapter.minutes))." } ?? "\(Voice.resting(chapter, store.exams, at: store.now)).")).font(.subheadline).foregroundStyle(Color.haze)
                    Button { dismiss(); ship.goOver(chapter) } label: {
                        Text("Go over it now").font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp).padding(.horizontal, 16).frame(height: 44).key()
                    }
                    .buttonStyle(.plain)
                }
            }
            if !isNew {
                Button { Feel.tick(); plan() } label: {
                    Text("Plan a block for it").font(.subheadline.weight(.semibold)).foregroundStyle(Color.foam).padding(.horizontal, 16).frame(height: 44).key()
                }
                .buttonStyle(.plain)
                Button("Delete", role: .destructive) {
                    let old = chapter
                    store.delete(chapter)
                    store.toast = .init(text: "Deleted \(old.title).") { store.put(old) }
                    dismiss()
                }
                .font(.subheadline.weight(.medium))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22).padding(.top, 34)
        .safeAreaInset(edge: .bottom) {
            SheetButton(title: isNew ? "Add it" : "Save") {
                if isNew { chapter.sort = (store.chapters(of: chapter.subjectId).map(\.sort).max() ?? 0) + 1 }
                store.put(chapter)
                dismiss()
            }
        }
        .presentationDetents([.medium]).presentationDragIndicator(.visible)
    }
}
