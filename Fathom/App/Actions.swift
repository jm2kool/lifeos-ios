import AppIntents

/// Siri, Shortcuts and the Action button. These need a normal sideloaded install: iOS doesn't see actions of apps
/// inside LiveContainer, where the widget's buttons and fathom:// links do the same jobs.
struct StartDive: AppIntent {
    static let title: LocalizedStringResource = "Start a dive"
    static let description = IntentDescription("Starts a focus session on whatever's planned now. Leave Minutes empty for the length you last chose, or use 0 for no limit.")
    static let openAppWhenRun = true
    @Parameter(title: "Minutes") var minutes: Int?

    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        let ship = Ship.shared
        if let d = ship.captain.dive, d.isUnderway { return .result(dialog: "You're already down, on \(d.title).") }
        if let d = ship.captain.dive, d.phase == .arrived { return .result(dialog: "You've just come up from \(d.title). Finish up on screen first.") }
        ship.store.refresh()
        ship.dive(minutes: minutes)
        return .result(dialog: "Going down.")
    }
}

struct PauseDive: AppIntent {
    static let title: LocalizedStringResource = "Pause the dive"
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        guard Ship.shared.captain.dive?.phase == .down else { return .result(dialog: "There's no dive running.") }
        Ship.shared.captain.pause()
        return .result(dialog: "Clock's stopped.")
    }
}

struct ResumeDive: AppIntent {
    static let title: LocalizedStringResource = "Carry on with the dive"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        guard Ship.shared.captain.dive?.phase == .paused else { return .result(dialog: "Nothing's paused.") }
        Ship.shared.captain.resume()
        return .result(dialog: "Back down.")
    }
}

struct WhatsNext: AppIntent {
    static let title: LocalizedStringResource = "What's next"
    static let description = IntentDescription("Says what's on now and what comes after.")
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        let ship = Ship.shared, store = ship.store
        store.refresh()
        if let d = ship.captain.dive, d.isUnderway { return .result(dialog: "You're down on \(d.title), \(d.free ? "\(Int(d.focused(at: Date()) / 60)) minutes so far" : "\(Int(d.remaining(at: Date()) / 60) + 1) minutes to go").") }
        switch store.focus {
        case .current(let b): return .result(dialog: "\(store.title(b)), until \(Words.time(b.endAt)).")
        case .next(let b): return .result(dialog: "\(store.title(b)) at \(Words.time(b.startAt)).")
        case .loose(let b): return .result(dialog: "\(store.title(b)) slipped by, and it's still doable.")
        case .meal(let m, let next): return .result(dialog: "\(m.name) until \(Words.time(m.span.end)).\(next.map { " Then \(store.title($0))." } ?? "")")
        case .open: return .result(dialog: "Nothing planned. Open water.")
        }
    }
}

struct FathomShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartDive(), phrases: ["Start a dive in \(.applicationName)", "Dive with \(.applicationName)", "Start \(.applicationName)"], shortTitle: "Dive", systemImageName: "arrow.down")
        AppShortcut(intent: WhatsNext(), phrases: ["What's next in \(.applicationName)"], shortTitle: "What's next", systemImageName: "questionmark")
        AppShortcut(intent: PauseDive(), phrases: ["Pause \(.applicationName)"], shortTitle: "Pause", systemImageName: "pause")
        AppShortcut(intent: ResumeDive(), phrases: ["Resume \(.applicationName)", "Carry on in \(.applicationName)"], shortTitle: "Carry on", systemImageName: "play")
    }
}
