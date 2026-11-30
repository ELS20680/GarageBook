//
//  ServiceRecordDraft.swift
//  GarageBook
//

import Foundation

/// Why a service record could not be saved. Shown to the user inside the form.
enum ServiceRecordError: LocalizedError {
    case missingVehicle
    case missingTitle
    case negativeMileage
    case negativeCost
    case partMissingName
    case invalidPart
    case nextMileageTooLow
    case nextDateBeforeService

    var errorDescription: String? {
        switch self {
        case .missingVehicle: "Please choose a vehicle."
        case .missingTitle: "Please give the service a title (for example Oil change)."
        case .negativeMileage: "Mileage cannot be negative."
        case .negativeCost: "Cost cannot be negative."
        case .partMissingName: "Every part needs a name. Fill it in or remove the part."
        case .invalidPart: "A part has a negative price or a quantity below 1."
        case .nextMileageTooLow: "The next service mileage must be higher than this service's mileage."
        case .nextDateBeforeService: "The next service date must be after this service's date."
        }
    }
}

/// A plain copy of one part, edited by the form.
struct PartDraft: Identifiable, Equatable {
    var id = UUID()
    var name = ""
    var brand = ""
    var partNumber = ""
    var price = 0.0
    var quantity = 1
}

/// A plain copy of the editable service record fields.
/// The form edits this copy, so a live ServiceRecord is only changed when the user taps Save.
struct ServiceRecordDraft {
    var vehicle: Vehicle?
    var title = ""
    var category: ServiceCategory = .other
    var date = Date.now
    var mileage = 0
    var cost = 0.0
    var notes = ""
    var receiptPhotoData: Data?
    var hasNextDate = false
    var nextDate = Calendar.current.date(byAdding: .month, value: 6, to: .now) ?? .now
    var hasNextMileage = false
    var nextMileage = 0
    var parts: [PartDraft] = []

    init(vehicle: Vehicle? = nil) {
        self.vehicle = vehicle
        mileage = vehicle?.currentMileage ?? 0
        nextMileage = mileage + 5000
    }

    init(record: ServiceRecord) {
        vehicle = record.vehicle
        title = record.title
        category = record.category
        date = record.date
        mileage = record.mileage
        cost = record.cost
        notes = record.notes
        receiptPhotoData = record.receiptPhotoData
        if let next = record.nextServiceDate {
            hasNextDate = true
            nextDate = next
        }
        if let next = record.nextServiceMileage {
            hasNextMileage = true
            nextMileage = next
        } else {
            nextMileage = record.mileage + 5000
        }
        parts = record.parts.map {
            PartDraft(name: $0.name, brand: $0.brand, partNumber: $0.partNumber,
                      price: $0.price, quantity: $0.quantity)
        }
    }

    /// Sum of the itemized parts (informational: the total cost is typed by the user).
    var partsSubtotal: Double {
        parts.reduce(0) { $0 + $1.price * Double($1.quantity) }
    }

    /// Single source of truth for the rules. Returns a trimmed copy or throws.
    func validated() throws -> ServiceRecordDraft {
        var clean = self
        clean.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        clean.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        for index in clean.parts.indices {
            clean.parts[index].name = clean.parts[index].name.trimmingCharacters(in: .whitespacesAndNewlines)
            clean.parts[index].brand = clean.parts[index].brand.trimmingCharacters(in: .whitespacesAndNewlines)
            clean.parts[index].partNumber = clean.parts[index].partNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        guard clean.vehicle != nil else { throw ServiceRecordError.missingVehicle }
        guard !clean.title.isEmpty else { throw ServiceRecordError.missingTitle }
        guard clean.mileage >= 0 else { throw ServiceRecordError.negativeMileage }
        guard clean.cost >= 0 else { throw ServiceRecordError.negativeCost }
        for part in clean.parts {
            guard !part.name.isEmpty else { throw ServiceRecordError.partMissingName }
            guard part.price >= 0, part.quantity >= 1 else { throw ServiceRecordError.invalidPart }
        }
        if clean.hasNextMileage, clean.nextMileage <= clean.mileage {
            throw ServiceRecordError.nextMileageTooLow
        }
        if clean.hasNextDate, clean.nextDate < Calendar.current.startOfDay(for: clean.date) {
            throw ServiceRecordError.nextDateBeforeService
        }
        return clean
    }

    /// Used to enable or disable the Save button.
    var isValid: Bool {
        (try? validated()) != nil
    }
}
