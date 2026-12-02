//
//  ServiceSuggestion.swift
//  GarageBook
//
//  Smart defaults: after the user says what service they did, the app suggests when the next one is due.
//

import Foundation

extension ServiceCategory {
    /// Typical gap before the next service. A nil value means "no suggestion for that".
    var suggestedInterval: (months: Int?, km: Int?) {
        switch self {
        case .oil: return (6, 8_000)
        case .tires: return (6, 10_000)
        case .brakes: return (12, 30_000)
        case .other: return (12, nil)
        case .fuel, .mod: return (nil, nil)
        }
    }

    /// Short name on the "What service did you do?" buttons.
    var quickLabel: String {
        switch self {
        case .oil: return "Oil change"
        case .tires: return "Tires"
        case .brakes: return "Brakes"
        case .fuel: return "Fuel"
        case .mod: return "Mod"
        case .other: return "Other"
        }
    }

    /// Title put in the form when the button is tapped. Empty means the user types their own.
    var quickTitle: String {
        switch self {
        case .oil: return "Oil change"
        case .tires: return "Tire change"
        case .brakes: return "Brake service"
        case .fuel: return "Fuel"
        case .mod: return "Modification"
        case .other: return ""
        }
    }
}

extension ServiceRecordDraft {
    /// Turns on "Next service" with a date and/or mileage that fit the category.
    /// A value with nothing to suggest is turned off.
    mutating func applySuggestedNextService(calendar: Calendar = .current) {
        let interval = category.suggestedInterval

        if let months = interval.months, let next = calendar.date(byAdding: .month, value: months, to: date) {
            hasNextDate = true
            nextDate = next
        } else {
            hasNextDate = false
        }

        // Needs a known mileage (the vehicle must be chosen first).
        if let km = interval.km, mileage > 0 {
            hasNextMileage = true
            nextMileage = mileage + km
        } else {
            hasNextMileage = false
        }
    }

}
