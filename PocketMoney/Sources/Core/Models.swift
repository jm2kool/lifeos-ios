import Foundation

struct Category: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var details: String
    var symbol: String
    var colorHex: String
    var sortOrder: Int
    var archived: Bool
}

struct CycleSettings: Codable, Hashable {
    var userId: UUID
    var resetDay: Int
    var resetAmountPaise: Int64
    var startBalancePaise: Int64?
    var startedAt: Date?
    var tz: String
    var weeklyCheckDow: Int
}

struct Payment: Codable, Identifiable, Hashable {
    var id: UUID
    var amountPaise: Int64
    var direction: String
    var payeeName: String?
    var payeeUpi: String?
    var paidAt: Date
    var status: String
    var upiTxnId: String?
    var note: String?
    var categoryId: UUID?
    var categorySource: String?
    var inboxState: String
    var source: String
    var confidence: Double
    var rawText: String?
    var paybackId: UUID?
    /// "payment", or "topup" for money added on top of the allowance
    var kind: String?
    /// "gpay" or "fam", when the receipt said which app it went through
    var paidWith: String?

    var isCredit: Bool { direction == "credit" }
    var isTopUp: Bool { kind == "topup" }
    var viaFam: Bool { paidWith == "fam" }
    var flow: Flow { isTopUp ? .topUp : (isCredit ? .received : .paid) }
    var counts: Bool { status != "failed" }
    var title: String {
        if let p = payeeName, !p.isEmpty { return p.capitalizedPayee }
        if let u = payeeUpi, !u.isEmpty { return u }
        return isTopUp ? "Top up" : (isCredit ? "Money in" : "Payment")
    }
    /// What the Inbox and lists show: + for money in.
    var signed: Int64 { isCredit ? amountPaise : -amountPaise }
}

/// Which way money moved: paid out, came in, or a top up on top of the allowance.
enum Flow: String, CaseIterable, Identifiable {
    case paid, received, topUp
    var id: Self { self }
    var label: String {
        switch self {
        case .paid: "Paid"
        case .received: "Received"
        case .topUp: "Top up"
        }
    }
    var isIn: Bool { self != .paid }
    var kind: String { self == .topUp ? "topup" : "payment" }
}

struct Payback: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var reason: String
    var amountPaise: Int64
    var dueDate: String
    var createdAt: Date
    var paidAt: Date?
    var due: Date { Day.date(dueDate) ?? .now }
}

struct Upcoming: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var amountPaise: Int64
    var nextDate: String
    var `repeat`: String
    var categoryId: UUID?
    var isSubscription: Bool
    var payeeHint: String?
    var next: Date { Day.date(nextDate) ?? .now }

    static let repeats: [(String, String)] = [("monthly", "Every month"), ("every28", "Every 28 days"), ("weekly", "Every week"),
                                               ("yearly", "Every year"), ("once", "Just once")]
    var repeatText: String { Self.repeats.first { $0.0 == self.repeat }?.1 ?? self.repeat }

    /// The date after this one.
    func following() -> Date? {
        let c = Day.calendar
        switch self.repeat {
        case "weekly": return c.date(byAdding: .day, value: 7, to: next)
        case "every28": return c.date(byAdding: .day, value: 28, to: next)
        case "yearly": return c.date(byAdding: .year, value: 1, to: next)
        case "monthly": return c.date(byAdding: .month, value: 1, to: next)
        default: return nil
        }
    }
}

struct PayeeRule: Codable, Identifiable, Hashable {
    var id: UUID
    var matchKind: String
    var value: String
    var categoryId: UUID
}

struct DeviceToken: Codable, Identifiable, Hashable {
    var id: UUID
    var label: String
    var scope: String
    var createdAt: Date
    var lastUsedAt: Date?
    var revokedAt: Date?
}

/// What cycle_summary() works out on the server.
struct Summary: Codable, Hashable {
    var setUp: Bool
    var today: String?
    var cycleStart: String?
    var nextReset: String?
    var daysLeft: Int?
    var resetAmountPaise: Int64?
    var balancePaise: Int64?
    var spentPaise: Int64?
    var receivedPaise: Int64?
    var toppedUpPaise: Int64?
    var famSpentPaise: Int64?
    var setAsidePaise: Int64?
    var safePerDayPaise: Int64?
    var todaySpentPaise: Int64?

    var balance: Int64 { balancePaise ?? 0 }
    var safe: Int64 { safePerDayPaise ?? 0 }
    var todaySpent: Int64 { todaySpentPaise ?? 0 }
    var days: Int { max(daysLeft ?? 1, 1) }
    var reset: Int64 { resetAmountPaise ?? 0 }
    var aside: Int64 { setAsidePaise ?? 0 }
    var toppedUp: Int64 { toppedUpPaise ?? 0 }
    var famSpent: Int64 { famSpentPaise ?? 0 }
    var resetDate: Date? { Day.date(nextReset) }
    var start: Date? { Day.date(cycleStart) }
    /// Tight when the daily limit is under ₹50 or today is already over it.
    var tight: Bool { setUp && (safe < 5000 || todaySpent > safe) }
}

struct IngestResult: Codable {
    var ok: Bool
    var message: String?
    var paymentId: UUID?
    var inboxState: String?
    var duplicate: Bool?
}

extension String {
    /// "CHAI POINT" -> "Chai Point", leaves mixed case alone.
    var capitalizedPayee: String {
        let letters = self.filter(\.isLetter)
        guard !letters.isEmpty, letters == letters.uppercased() else { return self }
        return self.lowercased().capitalized
    }
}
