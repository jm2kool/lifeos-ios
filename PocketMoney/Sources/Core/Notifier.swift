import UserNotifications

/// Reminders the day before a payback or bill, at 9 in the morning.
enum Notifier {
    static func ask() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func schedule(paybacks: [Payback], upcoming: [Upcoming]) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { s in
            guard s.authorizationStatus == .authorized || s.authorizationStatus == .provisional else { return }
            center.removePendingNotificationRequests(withIdentifiers: (0..<64).map { "pm.remind.\($0)" })
            var items: [(Date, String, String)] = []
            for b in paybacks where b.paidAt == nil {
                items.append((b.due, "Pay \(b.name) back tomorrow", "\(Money.text(b.amountPaise))\(b.reason.isEmpty ? "" : " for \(b.reason)")"))
            }
            for u in upcoming { items.append((u.next, "\(u.name) is due tomorrow", Money.text(u.amountPaise))) }
            var soon: [(Date, String, String)] = []
            for item in items {
                guard let before = Day.calendar.date(byAdding: .day, value: -1, to: item.0),
                      let at = Day.calendar.date(bySettingHour: 9, minute: 0, second: 0, of: before), at > .now else { continue }
                soon.append((at, item.1, item.2))
            }
            soon.sort { $0.0 < $1.0 }
            if soon.count > 60 { soon = Array(soon.prefix(60)) }
            for (i, item) in soon.enumerated() {
                let c = UNMutableNotificationContent()
                c.title = item.1; c.body = item.2; c.sound = .default
                let comps = Day.calendar.dateComponents(in: Day.calendar.timeZone, from: item.0)
                let trig = UNCalendarNotificationTrigger(dateMatching: DateComponents(year: comps.year, month: comps.month, day: comps.day, hour: comps.hour, minute: comps.minute), repeats: false)
                center.add(UNNotificationRequest(identifier: "pm.remind.\(i)", content: c, trigger: trig))
            }
        }
    }
}
