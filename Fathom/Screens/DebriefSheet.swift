import SwiftUI

/// The test's over. A score if there is one, and which chapters went badly.
struct DebriefSheet: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let exam: Exam
    @State private var mark = Mark()
    @State private var badly: Set<UUID> = []

    var body: some View {
        let chapters = exam.debriefedAt == nil ? exam.chapterIds.compactMap { store.chapter($0) }.filter { $0.deletedAt == nil } : []
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(exam.title).label()
                    Text("How did it go?").font(.story(30, .medium)).foregroundStyle(Color.foam)
                }
                ScoreFields(mark: $mark, hint: "Leave it empty until you know.")
                if !chapters.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("What went badly?").label()
                        Text("Tap those, and they come back in \(Revision.gaps[0]) days.").font(.footnote).foregroundStyle(Color.haze).padding(.top, 4).padding(.bottom, 6)
                        ForEach(chapters) { c in
                            let on = badly.contains(c.id)
                            Button { if on { badly.remove(c.id) } else { badly.insert(c.id) }; Feel.tick() } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: on ? "arrow.counterclockwise.circle.fill" : "circle").foregroundStyle(on ? Color(Effort.hard) : .deep)
                                    Text(c.name).foregroundStyle(on ? Color.foam : .haze).multilineTextAlignment(.leading)
                                    Spacer()
                                }
                                .frame(minHeight: 44).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("badly-\(c.name)")
                        }
                    }
                }
            }
            .padding(.horizontal, 22).padding(.top, 34).padding(.bottom, 20)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button { ship.exploreNext = exam; done() } label: {
                    HStack(spacing: 10) {
                        Circle().fill(Color.lamp).frame(width: 8, height: 8).shadow(color: .lamp, radius: 6)
                        Text(store.explored(exam) ? "Back to the wreck" : "Explore the wreck").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.foam)
                    }
                    .frame(maxWidth: .infinity, minHeight: 50).contentShape(Capsule())
                }
                .buttonStyle(.plain).glassEffect(.regular.interactive(), in: Capsule()).padding(.horizontal, 22)
                .opacity(mark.fine ? 1 : 0.4).accessibilityIdentifier("explore")
                SheetButton(title: "Done") { done() }
            }
            .disabled(!mark.fine)
        }
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        .scrollDismissesKeyboard(.interactively)
        .onAppear { mark = Mark(exam.score, exam.outOf) }
    }

    private func done() {
        store.debrief(exam, score: mark.score, outOf: mark.outOf, badly: badly)
        Feel.arrive()
        dismiss()
    }
}

/// How a past paper went, once it's marked.
struct ScoreSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let paper: Session
    @State private var mark = Mark()

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text(paper.title).label().lineLimit(2)
                Text("How did it go?").font(.story(30, .medium)).foregroundStyle(Color.foam)
            }
            ScoreFields(mark: $mark, hint: "Under its test, next to the others.")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22).padding(.top, 34)
        .frame(maxWidth: .infinity, alignment: .leading)
        .safeAreaInset(edge: .bottom) {
            SheetButton(title: "Save") {
                store.mark(paper.id, score: mark.score, outOf: mark.outOf)
                Feel.tug()
                dismiss()
            }
            .disabled(!mark.fine)
        }
        .presentationDetents([.medium]).presentationDragIndicator(.visible)
        .onAppear {
            // Usually out of the same as the one before.
            let before = store.exam(paper.testId).flatMap { e in store.papers(for: e).first { $0.outOf != nil }?.outOf ?? e.outOf }
            mark = Mark(paper.score, paper.outOf ?? before)
        }
    }
}

/// What's been typed. Empty is fine, half of it isn't.
struct Mark: Equatable {
    var got = ""
    var of = ""

    init(_ score: Double? = nil, _ outOf: Double? = nil) {
        got = score.map(Self.words) ?? ""
        of = outOf.map(Self.words) ?? ""
    }

    var score: Double? { Self.number(got) }
    var outOf: Double? { Self.number(of) }
    var fine: Bool {
        if got.trimmingCharacters(in: .whitespaces).isEmpty { return true }
        guard let score, let outOf else { return false }
        return score >= 0 && outOf > 0 && score <= outOf
    }

    static func words(_ n: Double) -> String { n.formatted(.number.grouping(.never).precision(.fractionLength(0...2))) }
    static func words(_ score: Double?, _ outOf: Double?) -> String? {
        guard let score, let outOf, outOf > 0 else { return nil }
        return "\(words(score))/\(words(outOf)) · \(Int((score / outOf * 100).rounded()))%"
    }
    private static func number(_ s: String) -> Double? { Double(s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")) }
}

private struct ScoreFields: View {
    @Binding var mark: Mark
    var hint: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                field("Score", $mark.got, "score")
                Text("out of").font(.story(18)).foregroundStyle(Color.haze)
                field("80", $mark.of, "out-of")
            }
            Text(mark.fine ? hint : "It needs both numbers, and no more than full marks.").font(.footnote).foregroundStyle(mark.fine ? Color.haze : .coral)
        }
    }

    private func field(_ empty: String, _ text: Binding<String>, _ id: String) -> some View {
        TextField(empty, text: text).keyboardType(.decimalPad).font(.dial(24)).foregroundStyle(Color.foam).multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 56).key(in: RoundedRectangle(cornerRadius: 18)).accessibilityIdentifier(id)
    }
}

/// Past papers for one test: how long it is, a way to start one, and how the others went.
struct Papers: View {
    @Environment(Ship.self) private var ship
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let exam: Exam
    @Binding var minutes: Int?
    @State private var marking: Session?

    var body: some View {
        let long = minutes ?? 120, done = store.papers(for: exam)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Past papers").label()
                Spacer()
                Menu {
                    ForEach([45, 60, 75, 90, 105, 120, 135, 150, 180, 195, 240], id: \.self) { m in Button(Words.minutes(m)) { minutes = m } }
                } label: { Text(Words.minutes(long)).font(.subheadline.weight(.medium)).foregroundStyle(Color.lamp).frame(minHeight: 44).contentShape(Rectangle()) }
                    .accessibilityLabel("How long the paper is, \(Words.minutes(long))")
            }
            Button { dismiss(); ship.paper(exam, minutes: long) } label: {
                Label("Do one now", systemImage: "doc.text").font(.subheadline.weight(.semibold)).foregroundStyle(Color.lamp).frame(maxWidth: .infinity, minHeight: 48).key(in: RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(.plain).accessibilityIdentifier("paper").accessibilityHint("One dive, as long as the real thing")
            ForEach(done) { s in
                Button { Feel.tick(); marking = s } label: {
                    HStack {
                        Text("\(Words.day(s.startedAt)), \(Words.minutes(max(1, s.minutes)))").foregroundStyle(Color.haze)
                        Spacer()
                        Text(Mark.words(s.score, s.outOf) ?? "Add the score").foregroundStyle(s.score == nil ? Color.lamp : .foam).monospacedDigit()
                    }
                    .font(.subheadline).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityIdentifier("done-paper")
            }
        }
        .sheet(item: $marking) { ScoreSheet(paper: $0) }
    }
}
