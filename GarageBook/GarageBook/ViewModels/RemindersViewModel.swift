//
//  RemindersViewModel.swift
//  GarageBook
//
//  State of the Reminders screen. The rules live in ReminderCalculator,
//  the notifications in NotificationService. No SwiftUI code in here.
//

import Foundation
import Observation
import UserNotifications

@MainActor
@Observable
final class RemindersViewModel {

    // MARK: - Screen state
    private(set) var items: [ReminderItem] = []
    private(set) var vehicles: [Vehicle] = []
    private(set) var permission: UNAuthorizationStatus = .notDetermined
    private(set) var infoMessage: String?
    private(set) var errorMessage: String?

    @ObservationIgnored private let repo: any ServiceRecordRepository

    init(repo: any ServiceRecordRepository) {
        self.repo = repo
        reload()
    }

    var overdueCount: Int { items.filter { $0.status == .overdue }.count }

    // MARK: - Load

    func reload() {
        do {
            let records = try repo.fetchRecords(query: "", category: nil, vehicle: nil, sort: .newest)
            let manual = try repo.fetchManualReminders()
            items = ReminderCalculator.items(from: records, manual: manual)
            vehicles = try repo.fetchVehicles()
            errorMessage = nil
        } catch {
            errorMessage = "Could not load reminders: \(error.localizedDescription)"
        }
    }

    /// Reload, check the permission and re-schedule the notifications.
    func refresh() async {
        reload()
        permission = await NotificationService.shared.authorizationStatus()
        await NotificationService.shared.sync(items)
    }

    // MARK: - User actions

    /// Throws, so the form can show the error and keep what the user typed.
    func add(_ draft: ReminderDraft) throws {
        try repo.addReminder(draft)
        reload()
        Task { await NotificationService.shared.sync(items) }
    }

    /// Only reminders added by hand can be deleted here. The others come from a service record.
    func delete(_ item: ReminderItem) {
        guard let id = item.manualID else { return }
        do {
            try repo.deleteReminder(id: id)
            reload()
            Task { await NotificationService.shared.sync(items) }
        } catch {
            errorMessage = "Could not delete the reminder: \(error.localizedDescription)"
        }
    }

    func enableNotifications() async {
        await NotificationService.shared.requestAuthorization()
        await refresh()
    }

    func sendTestNotification() async {
        if permission == .notDetermined {
            await enableNotifications()
        }
        guard permission == .authorized || permission == .provisional || permission == .ephemeral else {
            infoMessage = "Notifications are turned off. Turn them on in Settings first."
            return
        }
        await NotificationService.shared.sendTest()
        infoMessage = "Test notification sent. It arrives in 5 seconds."
        try? await Task.sleep(for: .seconds(6))
        infoMessage = nil
    }
}
