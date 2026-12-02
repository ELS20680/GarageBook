//
//  ReminderDraft.swift
//  GarageBook
//

import Foundation

/// Why a reminder could not be saved. Shown inside the form.
enum ReminderError: LocalizedError {
    case missingVehicle
    case missingTitle
    case missingDue
    case dateInPast
    case mileageTooLow(current: Int)

    var errorDescription: String? {
        switch self {
        case .missingVehicle: "Please choose a vehicle."
        case .missingTitle: "Please give the reminder a title (for example Rotate tires)."
        case .missingDue: "Turn on a date, a mileage, or both."
        case .dateInPast: "The date must be today or later."
        case .mileageTooLow(let current): "The mileage must be higher than the vehicle's current mileage (\(current.formatted()) km)."
        }
    }
}

/// A plain copy of the editable reminder fields. The form edits this copy.
struct ReminderDraft {
    var vehicle: Vehicle?
    var title = ""
    var category: ServiceCategory = .other
    var hasDate = true
    var date = Calendar.current.date(byAdding: .month, value: 1, to: .now) ?? .now
    var hasMileage = false
    var mileage = 0

    init(vehicle: Vehicle? = nil) {
        self.vehicle = vehicle
        if let vehicle { mileage = vehicle.currentMileage + 5_000 }
    }

    var cleanTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Enables the Save button.
    var isValid: Bool {
        vehicle != nil && !cleanTitle.isEmpty && (hasDate || hasMileage)
    }

    /// The rules in one place. Throws the first problem found.
    func validated(now: Date = .now) throws -> ReminderDraft {
        guard let vehicle else { throw ReminderError.missingVehicle }
        guard !cleanTitle.isEmpty else { throw ReminderError.missingTitle }
        guard hasDate || hasMileage else { throw ReminderError.missingDue }
        if hasDate, Calendar.current.startOfDay(for: date) < Calendar.current.startOfDay(for: now) {
            throw ReminderError.dateInPast
        }
        if hasMileage, mileage <= vehicle.currentMileage {
            throw ReminderError.mileageTooLow(current: vehicle.currentMileage)
        }
        var copy = self
        copy.title = cleanTitle
        return copy
    }
}
