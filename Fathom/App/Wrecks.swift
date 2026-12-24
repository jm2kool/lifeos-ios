import SwiftUI

/// Wrecks to explore once a test is over, and the party after the last one. The rules are in Core/Wreck.swift.
extension Store {
    func waits(_ e: Exam) -> Bool { Wreck.waits(e, finds, now: now) }
    func explored(_ e: Exam) -> Bool { Wreck.explored(e, finds) }
    var wreckToMention: Exam? { Wreck.mention(exams, finds, now: now) }
    var partyDue: Exam? { Party.due(exams, finds, now: now) }
    var partyAgain: Exam? { Party.again(exams, finds, now: now) }
}

extension Ship {
    func explore(_ e: Exam) { exploring = store.exam(e.id) ?? e }

    /// How it went is said, and the sheet is really gone. A cover can't open while a sheet is still closing.
    func debriefed() {
        guard let e = exploreNext else { return }
        exploreNext = nil
        explore(e)
    }

    /// Waits for a quiet moment on the first screen, then up it goes. Marked as it starts, so it only happens once.
    func partyWhenQuiet() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            store.refresh()
            guard let e = store.partyDue else { return }
            guard quiet, upToDate else { continue }
            store.found(.party, Party.key, test: e.id)
            partying = e
            return
        }
    }

    /// Nothing open, nobody down there, and somebody looking.
    private var quiet: Bool {
        let open = asking != nil || debriefing != nil || exploreNext != nil || exploring != nil || partying != nil || calming != nil || rating != nil
        let showing = showsSettings || showsRewards || showsAir || showsYear || aboard
        return !open && !showing && place == .now && choice == nil && captain.dive == nil && UIApplication.shared.applicationState == .active
    }

    /// The other phone may have had the party already, so hear from it first.
    private var upToDate: Bool { !account.signedIn || (courier.lastSync != nil && courier.state == .idle) }
}
