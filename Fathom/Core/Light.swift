import Foundation

/// What a dive with no limit brings home: a light that started following you, and grew for as long as you stayed. No two are
/// alike, they're only found with the line off, and once it's yours nothing takes it back. Worked out from the dive itself.
struct Light: Identifiable, Equatable, Sendable {
    var id: UUID
    var seconds: Int
    var at: Date
    var title: String
    var subjectId: UUID?

    /// Minutes under for each: a spark, a glow, a halo, a crown and a midnight sun.
    static let steps = [20, 45, 75, 120, 180]
    static let kinds = ["Spark", "Glow", "Halo", "Crown", "Midnight sun"]

    init?(_ s: Session) {
        guard s.deletedAt == nil, s.plannedMinutes == 0, s.testId == nil, Light.grade(s.focusedSeconds) > 0 else { return nil }
        id = s.id; seconds = s.focusedSeconds; at = s.startedAt; title = s.title; subjectId = s.subjectId
    }

    /// 0 is nothing yet, then 1 to 5.
    static func grade(_ seconds: Int) -> Int { steps.filter { seconds >= $0 * 60 }.count }
    var grade: Int { Light.grade(seconds) }
    var kind: String { Light.kinds[max(0, grade - 1)] }

    /// The newest first.
    static func all(_ sessions: [Session]) -> [Light] { sessions.compactMap(Light.init).sorted { ($0.at, $0.id.uuidString) > ($1.at, $1.id.uuidString) } }

    var name: String { Light.name(for: id) }
    static func name(for id: UUID) -> String {
        var s = Seed(id)
        return s.pick(firsts) + " " + s.pick(lasts)
    }
    private static let firsts = ["Slow", "Quiet", "Second", "Winter", "Velvet", "Borrowed", "Patient", "Paper", "Hollow", "Early", "Distant", "Salt", "Silver", "Sleeping", "Little", "Unhurried", "Lost", "Ninth", "Gentle", "Hidden"]
    private static let lasts = ["Ember", "Aurora", "Comet", "Lullaby", "Lighthouse", "Star", "Candle", "Moon", "Morning", "Orchid", "Signal", "Firefly", "Echo", "Snow", "Compass", "Dandelion", "Harbour", "Sparkler", "Feather", "Bell"]

    /// What's said the moment it grows, while you're still down there.
    static func word(_ grade: Int) -> String? {
        switch grade {
        case 1: "A light has started to follow you. It grows for as long as you stay."
        case 2: "It's brighter now. And with no line, you're falling faster."
        case 3: "It has a halo. You're sinking twice as fast as when you set off."
        case 4: "It has a crown. Not many people have seen one of these."
        case 5: "A midnight sun. They don't get brighter than that, so come up whenever you like."
        default: nil
        }
    }
}
