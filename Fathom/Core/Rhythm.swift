import Foundation

/// When in the day dives go best. One counts as clean if you never wandered off and didn't come up early.
/// `fathom.focus_times` in the database counts the same way.
struct Rhythm: Equatable, Sendable {
    enum Part: String, CaseIterable, Sendable {
        case morning, afternoon, evening, night

        init(hour: Int) {
            switch hour {
            case 5..<12: self = .morning
            case 12..<17: self = .afternoon
            case 17..<21: self = .evening
            default: self = .night
            }
        }
    }

    struct Tally: Equatable, Sendable {
        var part: Part
        var dives = 0
        var clean = 0
        var share: Double { dives == 0 ? 0 : Double(clean) / Double(dives) }
        /// Two dives prove nothing.
        var known: Bool { dives >= Rhythm.enough }
    }

    static let enough = 3
    static let days = 60
    /// A smaller lead than this is luck.
    static let lead = 0.15

    var tallies = Part.allCases.map { Tally(part: $0) }

    init(_ sessions: [Session], now: Date, calendar: Calendar) {
        for s in sessions where s.deletedAt == nil && s.focusedSeconds >= 60 && s.startedAt > now.addingTimeInterval(-Double(Self.days) * 86_400) {
            guard let i = tallies.firstIndex(where: { $0.part == Part(hour: calendar.component(.hour, from: s.startedAt)) }) else { continue }
            tallies[i].dives += 1
            if s.driftCount == 0, s.plannedMinutes == 0 || s.focusedSeconds * 10 >= s.plannedMinutes * 60 * 9 { tallies[i].clean += 1 }
        }
    }

    /// Whether there's enough to compare yet.
    var ready: Bool { tallies.filter(\.known).count >= 2 }

    /// The part of the day that's clearly better than the worst one.
    var best: Tally? {
        let known = tallies.filter(\.known).sorted { ($0.share, $0.dives) > ($1.share, $1.dives) }
        guard ready, let top = known.first, let low = known.last, top.share - low.share >= Self.lead else { return nil }
        return top
    }
}
