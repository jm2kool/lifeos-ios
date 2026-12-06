import Foundation
import ActivityKit
import WidgetKit

/// Keeps the "now watching" Live Activity (Lock Screen + Dynamic Island) in step with Intermission mode.
@MainActor
enum NowWatchingActivity {
    /// Inside LiveContainer the Live Activity can't start, and asking can raise an exception: skip it then.
    static func sync(_ sessions: [WatchSession]) {
        _ = MatineeTry { syncNow(sessions) }
    }

    private static func syncNow(_ sessions: [WatchSession]) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        // The running film, else the one you paused most recently (shown as "Intermission").
        let current = sessions.first(where: \.running)
            ?? sessions.max { ($0.lastStop?.when ?? $0.started) < ($1.lastStop?.when ?? $1.started) }
        let live = Activity<WatchActivityAttributes>.activities
        // A different film, or the next episode of the same show (its title is fixed once started): end it.
        for a in live where a.attributes.filmID != current?.film.id || a.attributes.title != current?.title {
            Task { await a.end(nil, dismissalPolicy: .immediate) }
        }
        guard let s = current else { return }
        let state = WatchActivityAttributes.ContentState(runStartedAt: s.runStartedAt, banked: s.banked, runtime: s.runtime,
                                                         mood: s.lastStop?.mood, note: s.lastStop?.note)
        // A paused film fades from the Lock Screen after a few hours.
        let content = ActivityContent(state: state, staleDate: s.running ? nil : Date.now.addingTimeInterval(4 * 3600))
        if let a = live.first(where: { $0.attributes.filmID == s.film.id && $0.attributes.title == s.title }) {
            Task { await a.update(content) }
        } else {
            let attrs = WatchActivityAttributes(filmID: s.film.id, title: s.title, year: s.film.year)
            _ = try? Activity.request(attributes: attrs, content: content, pushType: nil)
        }
    }
}

/// Gets your watchlist to the home-screen widget: through the folder the app shares with it when
/// iOS allows that, and always through your account server too (for sideloaded builds without it).
@Observable @MainActor
final class WatchlistWidget {
    static let shared = WatchlistWidget()
    enum Status: Equatable { case unknown, syncing, ok, needsSetup, offline, noServer }
    private(set) var status: Status = .unknown
    @ObservationIgnored private var last: [SharedStore.Film]?
    @ObservationIgnored private var pushTask: Task<Void, Never>?

    var sharedFolder: Bool { SharedStore.hasSharedFolder }

    static func publish(_ films: [FilmRef]) { shared.publish(films) }

    func publish(_ films: [FilmRef], force: Bool = false) {
        let out = films.map { SharedStore.Film(id: $0.id, title: $0.title, year: $0.year, poster: $0.poster) }
        guard force || out != last else { return }
        last = out
        SharedStore.saveWatchlist(out)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedStore.widgetKind)
        pushTask?.cancel()
        pushTask = Task {
            try? await Task.sleep(for: .seconds(force ? 0 : 1.5))
            guard !Task.isCancelled else { return }
            guard let server = Self.server, let device = SharedStore.deviceKey else { status = .noServer; return }
            status = .syncing
            switch await SharedStore.pushRemote(out, device: device, server: server) {
            case .ok:
                status = .ok
                WidgetCenter.shared.reloadTimelines(ofKind: SharedStore.widgetKind)
            case .needsSetup: status = .needsSetup
            case .offline: status = .offline
            }
        }
    }

    /// The server the widget can reach: the one baked into the app (the widget can't see Settings).
    static var server: SharedStore.Server? { SharedStore.bakedServer() }
}
