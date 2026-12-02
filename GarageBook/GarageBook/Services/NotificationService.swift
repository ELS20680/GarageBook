//
//  NotificationService.swift
//  GarageBook
//
//  Local notifications for service reminders (UserNotifications). No server needed.
//

import Foundation
import UserNotifications

/// Lets notifications show as a banner while the app is open (iOS hides them by default).
final class ForegroundNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}

@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()
    private let delegate = ForegroundNotificationDelegate()
    /// Every reminder we schedule starts with this, so we can replace them all at once.
    private let prefix = "garagebook.reminder."
    /// Hour of the day (local time) when reminders go off.
    private let reminderHour = 9

    private init() {}

    /// Call once when the app starts.
    func install() {
        center.delegate = delegate
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// Shows the system permission prompt (only the first time).
    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Replaces all scheduled reminders with the ones for `items`.
    /// A date reminder sends two notifications at 9:00: 3 days before, and on the day itself.
    func sync(_ items: [ReminderItem]) async {
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)

        let status = await authorizationStatus()
        guard status == .authorized || status == .provisional || status == .ephemeral else { return }

        let calendar = Calendar.current
        for (index, item) in items.enumerated() {
            guard let dueDate = item.dueDate else { continue }
            let onTheDay = calendar.date(bySettingHour: reminderHour, minute: 0, second: 0, of: dueDate)
            let threeBefore = onTheDay.flatMap { calendar.date(byAdding: .day, value: -3, to: $0) }

            if let threeBefore {
                await schedule(id: "\(prefix)\(index).soon", at: threeBefore,
                               title: "Service due in 3 days: \(item.title)",
                               body: "\(item.vehicleName) · due \(dueDate.formatted(date: .abbreviated, time: .omitted)).")
            }
            if let onTheDay {
                await schedule(id: "\(prefix)\(index).day", at: onTheDay,
                               title: "Service due today: \(item.title)",
                               body: "\(item.vehicleName) is due for service today.")
            }
        }
    }

    /// A notification in 5 seconds, so the feature can be shown without waiting for a date.
    func sendTest() async {
        let content = UNMutableNotificationContent()
        content.title = "Service due: Oil change"
        content.body = "Daily Driver · this is a test notification from GarageBook."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: "garagebook.test", content: content, trigger: trigger))
    }

    // MARK: - Helpers

    private func schedule(id: String, at date: Date, title: String, body: String) async {
        guard date > .now else { return }   // never schedule something in the past
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
