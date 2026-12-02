//
//  Reminder.swift
//  GarageBook
//
//  A reminder the user adds by hand ("Renew registration", "Rotate tires").
//  Reminders that come from a service record's "Next service" fields are not stored here.
//

import Foundation
import SwiftData

@Model
final class Reminder {
    var title: String
    var category: ServiceCategory
    var dueDate: Date?
    var dueMileage: Int?
    var createdAt: Date
    var vehicle: Vehicle?

    init(title: String, category: ServiceCategory = .other,
         dueDate: Date? = nil, dueMileage: Int? = nil, createdAt: Date = .now) {
        self.title = title
        self.category = category
        self.dueDate = dueDate
        self.dueMileage = dueMileage
        self.createdAt = createdAt
    }
}
