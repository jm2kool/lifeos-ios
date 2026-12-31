import Foundation

/// Everything the world shows, worked out from the blocks and sessions alone. Nothing here is stored, so a change
/// made on another device or by the assistant always gives the same sea.
struct Sea: Equatable, Sendable {
    /// Where all your diving adds up to.
    var reached = 0
    /// Metres the strays are holding you up by.
    var lift = 0
    var strays: [Stray] = []
    var log: [Entry] = []
    /// Strays whose blocks you did in the end. They stayed. The newest first.
    var pets: [Pet] = []
    /// Every kind of animal met so far, in the order you met them.
    var met: [Species] = []
    /// Costumes that drifted by on a dive and came home with you, in the order they turned up.
    var washedUp: [Ware] = []
    /// Sand dollars that gear brought in, on top of the ones for metres.
    var extraDollars = 0
    /// Seconds focused in each thing you've worn since gear began. See `Gear.level`.
    var worn: [String: Int] = [:]
    var minutesToday = 0
    var minutesThisWeek = 0
    /// How far down you've been in each subject's own sea, and in open water, which has no subject.
    var seas: [UUID?: Int] = [:]

    func reached(in subject: UUID?) -> Int { seas[subject] ?? 0 }
    /// A stray only holds you up in the sea it belongs to.
    func strays(in subject: UUID?) -> [Stray] { strays.filter { $0.block.subjectId == subject } }
    func lift(in subject: UUID?) -> Int { min(Rules.maxLift, reached(in: subject), strays(in: subject).reduce(0) { $0 + $1.lift }) }
    func depth(in subject: UUID?) -> Int { max(0, reached(in: subject) - lift(in: subject)) }

    var depth: Int { max(0, reached - lift) }
    var zone: Zone { Zone.at(depth) }

    /// A stray that's yours now, hat and all.
    struct Pet: Identifiable, Equatable, Sendable {
        var id: UUID
        var stage: Int
        var subjectId: UUID?
        /// The dive that won it over.
        var title: String
        var since: Date
        var name: String { Strays.name(for: id) }
    }

    /// One dive in the logbook, and whoever turned up.
    struct Entry: Identifiable, Equatable, Sendable {
        var session: Session
        /// Of all your diving together.
        var from: Int
        var to: Int
        /// In that subject's sea.
        var seaFrom = 0
        var seaTo = 0
        var sighting: Species?
        var firstSighting = false
        /// Something to wear that came up with you.
        var washedUp: Ware?
        /// The stray that stopped running, if the dive finished a block you'd put off.
        var tamed: UUID?
        var id: UUID { session.id }
    }

    static func build(blocks: [Block], sessions: [Session], now: Date, calendar: Calendar, realms: [UUID: Realm] = [:], opened: Date = Realm.opened, look: Look? = nil) -> Sea {
        let dives = sessions.filter { $0.deletedAt == nil }.sorted { ($0.startedAt, $0.id.uuidString) < ($1.startedAt, $1.id.uuidString) }
        var sea = Sea()
        var seen: Set<String> = []
        for d in dives {
            let from = sea.reached
            sea.reached += d.metres
            let deep = sea.seas[d.subjectId] ?? 0, there = deep + d.metres
            sea.seas[d.subjectId] = there
            var e = Entry(session: d, from: from, to: sea.reached, seaFrom: deep, seaTo: there)
            // Whoever and whatever is only in this sea comes first.
            let realm = d.startedAt >= opened ? d.subjectId.flatMap { realms[$0] } : nil
            let native = realm.flatMap { Species.native(of: $0, at: there, seed: Seed(d.id), seen: seen, luck: d.gear?.luck ?? 0) }
            let ours = realm.flatMap { Drift.find(on: d, in: $0, depth: there, had: Set(sea.washedUp.map(\.key))) }
            if d.focusedSeconds >= (d.gear?.luck ?? 0 > 0 ? Gear.lampNeeds : Rules.sightingNeeds), let s = native ?? Species.sighting(at: sea.reached, seed: Seed(d.id), seen: seen) {
                e.sighting = s
                e.firstSighting = seen.insert(s.name).inserted
            }
            if let w = Drift.rare(on: d, reached: sea.reached, had: Set(sea.washedUp.map(\.key))) ?? ours ?? Drift.find(on: d, reached: sea.reached, had: Set(sea.washedUp.map(\.key))) {
                e.washedUp = w
                sea.washedUp.append(w)
            }
            if e.firstSighting, let s = e.sighting { sea.met.append(s) }
            if d.strayPushes > 0, d.outcome == .done, let id = d.blockId {
                e.tamed = id
                sea.pets.removeAll { $0.id == id }
                sea.pets.insert(Pet(id: id, stage: max(1, min(3, d.strayPushes)), subjectId: d.subjectId, title: d.title, since: d.endedAt), at: 0)
            }
            if let g = d.gear {
                sea.extraDollars += g.dollars
                for k in g.worn { sea.worn[k, default: 0] += d.focusedSeconds }
            }
            sea.log.append(e)
        }
        let last = dives.last { $0.focusedSeconds >= Rules.shakesThemOff }?.endedAt
        sea.strays = Strays.around(blocks: blocks, lastDive: last, now: now)
        for i in sea.strays.indices { sea.strays[i].owed = Delay.owed(sea.strays[i].block, dives) }
        if let look {
            let calm = Gear.Kit(look.only(Set(Ware.all.filter { !$0.isFound }.map(\.key)).union(sea.washedUp.map(\.key))), time: sea.worn).calm
            for i in sea.strays.indices { sea.strays[i].pull = 1 - Double(calm) / 100 }
        }
        sea.lift = min(Rules.maxLift, sea.reached, sea.strays.reduce(0) { $0 + $1.lift })
        let day = calendar.startOfDay(for: now)
        let week = calendar.date(byAdding: .day, value: -6, to: day) ?? day
        sea.minutesToday = dives.filter { $0.startedAt >= day }.reduce(0) { $0 + $1.focusedSeconds } / 60
        sea.minutesThisWeek = dives.filter { $0.startedAt >= week }.reduce(0) { $0 + $1.focusedSeconds } / 60
        return sea
    }

    /// Where a test's wreck lies: as deep as you'd be on the day if you dive every block planned before it.
    func wreckDepth(of exam: Exam, blocks: [Block], now: Date) -> Int {
        let ahead = blocks.filter { $0.deletedAt == nil && $0.status == .planned && $0.endAt > now && $0.startAt < exam.heldAt }
        let minutes = ahead.reduce(0.0) { $0 + $1.duration / 60 }
        return reached + max(100, Int(minutes * Rules.metresPerMinute))
    }
}
