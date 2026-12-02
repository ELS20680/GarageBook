//
//  ServiceListViewModel.swift
//  GarageBook
//
//  State of the Services screen: search, category and vehicle filters, sort.
//  No SwiftUI code in here.
//

import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ServiceListViewModel {

    // MARK: - Screen state
    private(set) var items: [ServiceRecord] = []
    private(set) var vehicles: [Vehicle] = []
    var query = ""
    var category: ServiceCategory? {
        didSet { reload() }
    }
    var vehicleFilter: Vehicle? {
        didSet { reload() }
    }
    var sort: ServiceSort = .newest {
        didSet { if sort != oldValue { reload() } }
    }
    private(set) var errorMessage: String?

    @ObservationIgnored private let repo: any ServiceRecordRepository

    init(repo: any ServiceRecordRepository) {
        self.repo = repo
        reload()
    }

    /// Records that still exist. Protects the screen if a vehicle (and its records)
    /// was deleted on another tab since the last reload.
    var liveItems: [ServiceRecord] {
        items.filter { $0.modelContext != nil }
    }

    var totalCost: Double {
        liveItems.reduce(0) { $0 + $1.cost }
    }

    var hasActiveFilter: Bool {
        category != nil || vehicleFilter != nil || !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Load and search

    func reload() {
        if let selected = vehicleFilter, selected.modelContext == nil {
            vehicleFilter = nil   // that vehicle was deleted
        }
        do {
            vehicles = try repo.fetchVehicles()
            items = try repo.fetchRecords(query: query, category: category, vehicle: vehicleFilter, sort: sort)
            errorMessage = nil
        } catch {
            errorMessage = "Could not load services: \(error.localizedDescription)"
        }
    }

    /// Called from `.task(id: query)`: waits 250 ms so we don't search on every keystroke.
    func searchAfterDebounce(for requestedQuery: String) async {
        do {
            if !requestedQuery.isEmpty { try await Task.sleep(for: .milliseconds(250)) }
            try Task.checkCancellation()
        } catch {
            return   // cancelled because the user kept typing
        }
        guard requestedQuery == query else { return }
        reload()
    }

    func clearFilters() {
        query = ""
        category = nil
        vehicleFilter = nil
    }

    /// Keeps the scheduled notifications in line with the records after every change.
    private func syncReminders() {
        guard let all = try? repo.fetchRecords(query: "", category: nil, vehicle: nil, sort: .newest) else { return }
        let manual = (try? repo.fetchManualReminders()) ?? []
        let items = ReminderCalculator.items(from: all, manual: manual)
        Task { await NotificationService.shared.sync(items) }
    }

    // MARK: - User actions

    /// add and update throw, so the form can show the error and keep what the user typed.
    func add(_ draft: ServiceRecordDraft) throws {
        try repo.add(draft)
        reload()
        syncReminders()
    }

    func update(_ record: ServiceRecord, with draft: ServiceRecordDraft) throws {
        try repo.update(record, with: draft)
        reload()
        syncReminders()
    }

    /// delete is called from the list (no form open), so it reports errors itself.
    func delete(_ record: ServiceRecord) {
        do {
            try repo.delete(record)
            reload()
            syncReminders()
        } catch {
            errorMessage = "Could not delete the service: \(error.localizedDescription)"
        }
    }
}
