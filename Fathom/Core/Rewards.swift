import Foundation

/// How big a reward is. You choose this for each reward; how much focus each size takes is fixed, see `Rewards`.
enum RewardSize: String, Codable, Sendable, CaseIterable, Comparable {
    case nice, great, intense, superIntense = "super_intense"

    var rank: Int { Self.allCases.firstIndex(of: self) ?? 0 }
    static func < (a: Self, b: Self) -> Bool { a.rank < b.rank }
}

/// Something worth diving for. The list is yours to change.
struct Reward: SyncRow {
    static let table = "rewards"
    static var shelf: WritableKeyPath<Book, [Self]> { \.rewards }
    var id = UUID()
    var title = ""
    var size = RewardSize.nice
    /// The built-in idea this one stands in for, if you changed or deleted one of those.
    var idea: String?
    var deletedAt: Date?
}

/// A reward you've earned. It keeps its own title, so changing the list later never changes what you've won.
struct Prize: SyncRow {
    static let table = "prizes"
    static var shelf: WritableKeyPath<Book, [Self]> { \.prizes }
    var id = UUID()
    /// Which one this is, counting from the very first: `Rewards.step` of focus for each.
    var mark: Int
    var title = ""
    /// The other thing in a mystery chest, until you've picked one of the two. The one you pick becomes the title.
    var other: String?
    var size = RewardSize.nice
    /// Everything in it: two things while you still have to choose, or just the one.
    var choices: [String] { [title] + (other.map { [$0] } ?? []) }
    /// The dive that reached it.
    var sessionId: UUID?
    var wonAt: Date
    var usedAt: Date?
    var deletedAt: Date?
}

/// Focus long enough, all your dives together, and a chest comes up. When they come is fixed on purpose, or it wouldn't
/// be fair: the app never offers a way to change it. What's inside is drawn from your own list.
enum Rewards {
    /// One chest for every two hours of real focus. Bonus metres don't count, only time.
    static let step = 2 * 3600
    /// How many chests from one of each size to the next: every 2 h, 8 h, 20 h and 40 h.
    static let every: [RewardSize: Int] = [.nice: 1, .great: 4, .intense: 10, .superIntense: 20]

    static func hours(_ size: RewardSize) -> Int { every[size, default: 1] * step / 3600 }
    /// The biggest size that falls on this mark.
    static func size(of mark: Int) -> RewardSize { RewardSize.allCases.last { mark % every[$0, default: 1] == 0 } ?? .nice }

    static func focused(_ sessions: [Session]) -> Int { sessions.reduce(0) { $0 + ($1.deletedAt == nil ? $1.focusedSeconds : 0) } }
    static func marks(_ seconds: Int) -> Int { seconds / step }

    /// The next chest, how far off it is, and how far along you are from the last one.
    struct Next: Equatable, Sendable {
        var size: RewardSize
        var seconds: Int
        var progress: Double
        /// Rounded up, so it never says 0 while there's some left.
        var minutes: Int { (seconds + 59) / 60 }
    }

    /// The next chest of any size, or of one size.
    static func next(after seconds: Int, _ size: RewardSize? = nil) -> Next {
        var mark = marks(seconds) + 1
        while let size, self.size(of: mark) != size { mark += 1 }
        let from = size == nil ? (mark - 1) * step : 0
        return Next(size: self.size(of: mark), seconds: mark * step - seconds, progress: Double(seconds - from) / Double(mark * step - from))
    }

    // MARK: Your list

    /// Everything that can turn up: your own, and the built-in ideas you've left alone.
    static func list(_ rows: [Reward]) -> [Reward] {
        let changed = Set(rows.compactMap(\.idea))
        let order = Dictionary(uniqueKeysWithValues: ideas.enumerated().map { ($1.idea ?? "", $0) })
        return (rows.filter { $0.deletedAt == nil } + ideas.filter { !changed.contains($0.idea ?? "") })
            .sorted { ($0.size.rank, order[$0.idea ?? ""] ?? .max, $0.title, $0.id.uuidString) < ($1.size.rank, order[$1.idea ?? ""] ?? .max, $1.title, $1.id.uuidString) }
    }

    /// To start you off. They only become rows of yours once you change one.
    static let ideas: [Reward] = {
        let all: [(RewardSize, [(String, String)])] = [
            (.nice, [("half-hour", "30 minutes off, no guilt"), ("snack", "Your favourite snack"), ("episode", "An episode of something"),
                     ("game", "Half an hour of a game"), ("walk", "A walk with good music")]),
            (.great, [("hour", "A free hour, whenever you like"), ("food", "Get yourself some good food"), ("dessert", "Dessert from somewhere nice"),
                      ("nap", "A long nap, phone off")]),
            (.intense, [("evening", "A whole evening off"), ("film", "A film, with popcorn"), ("friends", "Out with friends, no books"),
                        ("treat", "Something small you've been wanting")]),
            (.superIntense, [("day", "A full day off"), ("day-out", "A day out, you pick where"), ("big-treat", "The thing you've been saving for")]),
        ]
        var n: UInt8 = 0
        return all.flatMap { size, list in
            list.map { key, title in
                n += 1
                // Only to tell them apart on this screen. A changed one gets an id of its own.
                return Reward(id: UUID(uuid: (0xfa, 0x70, 0, n, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, 0, n)), title: title, size: size, idea: key)
            }
        }
    }()

    // MARK: Winning

    /// Every chest that's been reached and not given out yet, filled. The same dive always finds the same things.
    static func won(by dive: Session, sessions: [Session], prizes: [Prize], rewards: [Reward]) -> [Prize] {
        let given = Set(prizes.map(\.mark)), reached = marks(focused(sessions))
        guard reached > 0 else { return [] }
        var luck = Seed(dive.id), all = prizes.sorted { $0.mark < $1.mark }, new: [Prize] = []
        let list = list(rewards)
        for mark in 1...reached where !given.contains(mark) {
            let before = all.flatMap { $0.choices.reversed() }
            guard let r = draw(size(of: mark), from: list, before: before, &luck) else { break }
            var p = Prize(mark: mark, title: r.title, size: r.size, sessionId: dive.id, wonAt: dive.endedAt)
            if isMystery(mark) { p.other = second(to: r, from: list, before: before, dive, mark) }
            all.append(p)
            new.append(p)
        }
        return new
    }

    /// About one chest in five holds two things, and you pick one. It goes by the mark alone, so it's settled long before you
    /// get there, it's the same on every phone, and there are never two of them running.
    static func isMystery(_ mark: Int) -> Bool {
        guard mark > 1 else { return false }
        var luck = Seed(UInt64(mark) &* 7919 &+ 2)
        return luck.unit() < 0.25 && !isMystery(mark - 1)
    }

    /// The other thing in a mystery chest: as big as the first, and never the same. Nothing if the list has no other.
    /// It has luck of its own, so the first things turn up just as they would have.
    private static func second(to first: Reward, from list: [Reward], before: [String], _ dive: Session, _ mark: Int) -> String? {
        var luck = Seed(Seed(dive.id).value ^ UInt64(mark) &* 0x9E37_79B9)
        return draw(first.size, from: list.filter { $0.size == first.size && $0.title != first.title }, before: before, &luck)?.title
    }

    /// One at random from that size, leaning away from what came up lately. An empty size borrows from the next one down,
    /// or up if there's nothing below.
    static func draw(_ size: RewardSize, from list: [Reward], before: [String], _ luck: inout Seed) -> Reward? {
        let sizes = RewardSize.allCases.filter { $0 <= size }.reversed() + RewardSize.allCases.filter { $0 > size }
        guard let pool = sizes.lazy.map({ s in list.filter { $0.size == s } }).first(where: { !$0.isEmpty }) else { return nil }
        let titles = Set(pool.map(\.title))
        let lately = Set(before.filter(titles.contains).suffix(titles.count / 2))
        return luck.pick(pool.filter { !lately.contains($0.title) })
    }
}
