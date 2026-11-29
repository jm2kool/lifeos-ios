import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Apple Intelligence on the phone, when it's there: sorts payments, writes the cycle summary, answers questions.
/// Everything works without it; it only fills in the extras.
enum Brain {
    static var available: Bool {
        #if canImport(FoundationModels)
        if case .available = SystemLanguageModel.default.availability { return true }
        #endif
        return false
    }

    private static func ask(_ prompt: String, instructions: String) async -> String? {
        #if canImport(FoundationModels)
        guard available else { return nil }
        do {
            let session = LanguageModelSession(instructions: instructions)
            let r = try await session.respond(to: prompt)
            let s = r.content.trimmingCharacters(in: .whitespacesAndNewlines)
            return s.isEmpty ? nil : s
        } catch { return nil }
        #else
        return nil
        #endif
    }

    static func pickCategory(for p: Payment, from cats: [Category]) async -> Category? {
        let list = cats.map { "- \($0.name): \($0.details)" }.joined(separator: "\n")
        let what = [p.payeeName, p.payeeUpi, p.note].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
        guard !what.isEmpty else { return nil }
        let prompt = """
        A student in India paid \(Money.text(p.amountPaise)) by UPI to: \(what).
        Which one category fits best? Categories:
        \(list)
        Answer with the category name only, exactly as written. If none fits, answer Other.
        """
        guard let a = await ask(prompt, instructions: "You sort UPI payments into budget categories. Reply with one category name and nothing else.") else { return nil }
        let clean = a.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " .\"'*-"))
        return cats.first { $0.name.lowercased() == clean } ?? cats.first { clean.contains($0.name.lowercased()) }
    }

    static func summary(context: String) async -> String? {
        await ask("Here is my pocket money this cycle:\n\(context)\nWrite two or three short, friendly sentences on how it's going and one thing to watch. Use ₹. No lists, no headings.",
                  instructions: "You are a calm, brief money coach for a student. Plain words, no judgement, no emoji.")
    }

    static func answer(_ question: String, context: String) async -> String? {
        await ask("My money data:\n\(context)\n\nQuestion: \(question)",
                  instructions: "You answer questions about the user's pocket money from the data given, in one or two short sentences, with ₹ amounts. If the data doesn't say, say so. Never invent payments.")
    }
}

/// A plain-text picture of the cycle for the model, and simple answers when the model isn't there.
extension Store {
    var brainContext: String {
        guard let s = summary else { return "Not set up yet." }
        var lines = [
            "Left this cycle: \(Money.text(s.balance)) of \(Money.text(s.reset)).",
            "Days until reset: \(s.days)\(s.resetDate.map { " (\(Day.short($0)))" } ?? "").",
            "Daily limit: \(Money.text(s.safe)). Spent today: \(Money.text(s.todaySpent)).",
            "Set aside for paybacks and bills before reset: \(Money.text(s.aside)).",
            "Spending by category this cycle:"
        ]
        lines += slices.map { "- \($0.name): \(Money.text($0.paise))" }
        lines.append("Recent payments:")
        lines += cyclePayments.prefix(40).map { p in
            "- \(Day.short(p.paidAt)) \(p.isCredit ? "received" : "paid") \(Money.text(p.amountPaise)) \(p.isCredit ? "from" : "to") \(p.title)\(category(p.categoryId).map { " [\($0.name)]" } ?? "")"
        }
        let owed = paybacks.filter { $0.paidAt == nil }
        if !owed.isEmpty { lines.append("Paybacks owed: " + owed.map { "\($0.name) \(Money.text($0.amountPaise)) by \(Day.short($0.due))" }.joined(separator: "; ")) }
        if !upcoming.isEmpty { lines.append("Bills: " + upcoming.map { "\($0.name) \(Money.text($0.amountPaise)) on \(Day.short($0.next))" }.joined(separator: "; ")) }
        return lines.joined(separator: "\n")
    }

    /// Answers the common questions straight from the numbers.
    func plainAnswer(_ q: String) -> String {
        let t = q.lowercased()
        guard let s = summary else { return "Finish setting up first." }
        if let c = active.first(where: { t.contains($0.name.lowercased()) || $0.name.lowercased().split(separator: " ").contains(where: { $0.count > 3 && t.contains($0) }) }) {
            let v = slices.first { $0.id == c.id }?.paise ?? 0
            return "You've spent \(Money.text(v)) on \(c.name.lowercased()) this cycle."
        }
        if t.contains("today") { return "You've spent \(Money.text(s.todaySpent)) today. Your daily limit is \(Money.text(s.safe))." }
        if t.contains("owe") || t.contains("payback") {
            let owed = paybacks.filter { $0.paidAt == nil }
            if owed.isEmpty { return "You don't owe anyone right now." }
            return "You owe " + owed.map { "\($0.name) \(Money.text($0.amountPaise))" }.joined(separator: ", ") + "."
        }
        if t.contains("most") || t.contains("biggest") {
            if let top = slices.first { return "\(top.name) is your biggest, at \(Money.text(top.paise)) this cycle." }
        }
        return "You have \(Money.text(s.balance)) left for \(s.days) days, so about \(Money.text(s.safe)) a day."
    }
}
