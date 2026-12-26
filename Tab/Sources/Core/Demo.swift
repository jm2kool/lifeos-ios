#if DEBUG
import Foundation

/// Made-up numbers for the build's screenshots (TAB_DEMO). Not in the app that ships.
enum Demo {
    static func everything() -> Everything {
        let names = ["Alpha", "Bravo", "Charlie", "Delta", "Echo", "Foxtrot", "Golf", "Hotel", "India"]
        let kinds = ["app", "website", "app", "video", "app", "research", "document", "app", "chat"]
        var e = Everything()
        e.projects = names.enumerated().map { Project(name: $1, slot: $0 < 8 ? $0 + 1 : 0) }
        let now = Date()
        for i in 0..<34 {
            let p = (i * i + i / 3) % names.count
            let at = now.addingTimeInterval(-Double(i) * 41 * 3600 - 1800)
            let id = "demo-\(i)"
            let usd = Double((i * 37) % 23 + 1) * (p < 3 ? 1.9 : 0.55)
            e.chats.append(Chat(id: id, title: "Sample chat \(i + 1) about \(names[p])", project: names[p], kind: kinds[p],
                                firstAt: at.addingTimeInterval(-7200), lastAt: at, estimated: i % 6 == 3))
            for h in 0..<3 {
                e.usage.append(Usage(chatId: id, hour: at.addingTimeInterval(-Double(h) * 3600),
                                     model: ["claude-opus-5-6", "claude-opus-5-6", "claude-sonnet-5-6"][h], input: 4000, output: 42_000,
                                     cacheRead: 6_200_000, cacheWrite: 180_000, costUsd: usd * [0.5, 0.35, 0.15][h]))
            }
            e.entries.append(Entry(id: UUID(), chatId: id, label: "Sample: first version built", at: at.addingTimeInterval(-3600), costUsd: usd * 0.7))
            e.entries.append(Entry(id: UUID(), chatId: id, label: "Sample: fixes after testing", at: at, costUsd: usd * 0.3))
        }
        e.settings = Plan(planName: "Sample plan", planPrice: 2000, planCurrency: "INR")
        return e
    }
}
#endif
