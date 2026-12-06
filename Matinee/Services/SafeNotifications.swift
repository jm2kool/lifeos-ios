import Foundation
import UserNotifications

/// The notification centre, if this copy of Matinee is allowed one.
///
/// Inside LiveContainer, iOS doesn't know Matinee as an installed app, and asking for the notification centre can
/// raise an exception that closes Matinee the moment it opens. This asks once, catches that, and leaves
/// notifications off instead (LiveContainer's "Fix Local Notifications" switch for Matinee turns them back on).
enum SafeNotifications {
    static let center: UNUserNotificationCenter? = {
        var center: UNUserNotificationCenter?
        let failure = MatineeTry { center = UNUserNotificationCenter.current() }
        return failure == nil ? center : nil
    }()

    /// Sets who shows notifications while Matinee is open, without risking a crash.
    static func setDelegate(_ delegate: UNUserNotificationCenterDelegate) {
        guard let center else { return }
        _ = MatineeTry { center.delegate = delegate }
    }
}
