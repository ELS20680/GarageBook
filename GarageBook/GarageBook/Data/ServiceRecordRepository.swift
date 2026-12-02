//
//  ServiceRecordRepository.swift
//  GarageBook
//
//  Same pattern as VehicleRepository: the ViewModel never touches SwiftData directly.
//

import Foundation
import SwiftData

// MARK: - Contract

@MainActor
protocol ServiceRecordRepository {
    func fetchVehicles() throws -> [Vehicle]
    func fetchRecords(query: String, category: ServiceCategory?, vehicle: Vehicle?, sort: ServiceSort) throws -> [ServiceRecord]  // Read
    func add(_ draft: ServiceRecordDraft) throws                                    // Create
    func update(_ record: ServiceRecord, with draft: ServiceRecordDraft) throws     // Update
    func delete(_ record: ServiceRecord) throws                                     // Delete
    // Reminders added by hand
    func fetchManualReminders() throws -> [Reminder]
    func addReminder(_ draft: ReminderDraft) throws
    func deleteReminder(id: PersistentIdentifier) throws
}

// MARK: - SwiftData implementation

@MainActor
final class SwiftDataServiceRecordRepository: ServiceRecordRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func fetchVehicles() throws -> [Vehicle] {
        try context.fetch(FetchDescriptor<Vehicle>(sortBy: [SortDescriptor(\Vehicle.name)]))
    }

    func fetchRecords(query: String, category: ServiceCategory?, vehicle: Vehicle?, sort: ServiceSort) throws -> [ServiceRecord] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let all = try context.fetch(FetchDescriptor<ServiceRecord>())

        // Filters and search run in memory: the history of one garage is small,
        // and this also lets the search look inside the parts.
        var result = all.filter { record in
            if let category, record.category != category { return false }
            if let vehicle, record.vehicle?.persistentModelID != vehicle.persistentModelID { return false }
            guard !term.isEmpty else { return true }
            return record.title.localizedStandardContains(term)
                || record.notes.localizedStandardContains(term)
                || record.category.displayName.localizedStandardContains(term)
                || (record.vehicle?.name.localizedStandardContains(term) ?? false)
                || record.parts.contains {
                    $0.name.localizedStandardContains(term)
                    || $0.brand.localizedStandardContains(term)
                    || $0.partNumber.localizedStandardContains(term)
                }
        }

        switch sort {
        case .newest: result.sort { $0.date > $1.date }
        case .oldest: result.sort { $0.date < $1.date }
        case .mostExpensive: result.sort { $0.cost > $1.cost }
        case .cheapest: result.sort { $0.cost < $1.cost }
        }
        return result
    }

    func add(_ draft: ServiceRecordDraft) throws {
        let clean = try draft.validated()
        guard let vehicle = clean.vehicle else { throw ServiceRecordError.missingVehicle }

        let record = ServiceRecord(title: clean.title)
        context.insert(record)
        apply(clean, to: record)
        record.vehicle = vehicle

        // Keep the vehicle's odometer up to date.
        if clean.mileage > vehicle.currentMileage {
            vehicle.currentMileage = clean.mileage
        }
        try saveChanges()
    }

    func update(_ record: ServiceRecord, with draft: ServiceRecordDraft) throws {
        // Validate first, so a live model is never half-changed.
        let clean = try draft.validated()
        apply(clean, to: record)
        if let vehicle = clean.vehicle {
            record.vehicle = vehicle
            if clean.mileage > vehicle.currentMileage {
                vehicle.currentMileage = clean.mileage
            }
        }
        try saveChanges()
    }

    func delete(_ record: ServiceRecord) throws {
        context.delete(record)   // its parts are deleted too (cascade rule)
        try saveChanges()
    }

    // MARK: - Manual reminders

    func fetchManualReminders() throws -> [Reminder] {
        try context.fetch(FetchDescriptor<Reminder>())
    }

    func addReminder(_ draft: ReminderDraft) throws {
        let clean = try draft.validated()
        guard let vehicle = clean.vehicle else { throw ReminderError.missingVehicle }
        let reminder = Reminder(
            title: clean.title,
            category: clean.category,
            dueDate: clean.hasDate ? clean.date : nil,
            dueMileage: clean.hasMileage ? clean.mileage : nil
        )
        context.insert(reminder)
        reminder.vehicle = vehicle
        try saveChanges()
    }

    func deleteReminder(id: PersistentIdentifier) throws {
        guard let reminder = context.model(for: id) as? Reminder else { return }
        context.delete(reminder)
        try saveChanges()
    }

    // MARK: - Helpers

    private func apply(_ clean: ServiceRecordDraft, to record: ServiceRecord) {
        record.title = clean.title
        record.category = clean.category
        record.date = clean.date
        record.mileage = clean.mileage
        record.cost = clean.cost
        record.notes = clean.notes
        record.receiptPhotoData = clean.receiptPhotoData
        record.nextServiceDate = clean.hasNextDate ? clean.nextDate : nil
        record.nextServiceMileage = clean.hasNextMileage ? clean.nextMileage : nil

        // Replace the parts with the ones from the form.
        for part in record.parts { context.delete(part) }
        record.parts = clean.parts.map {
            Part(name: $0.name, brand: $0.brand, partNumber: $0.partNumber,
                 price: $0.price, quantity: $0.quantity)
        }
    }

    /// Save explicitly so failures can be reported; undo the change if it fails.
    private func saveChanges() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
