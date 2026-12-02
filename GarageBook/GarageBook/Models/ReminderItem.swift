//
//  ReminderItem.swift
//  GarageBook
//
//  What the Reminders screen shows, and the rules that decide it.
//

import Foundation
import SwiftData

/// How urgent a reminder is. The order matters: overdue comes first.
enum ReminderStatus: Int, Comparable, Sendable {
    case overdue
    case soon
    case upcoming

    static func < (lhs: ReminderStatus, rhs: ReminderStatus) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var label: String {
        switch self {
        case .overdue: return "Overdue"
        case .soon: return "Due soon"
        case .upcoming: return "Upcoming"
        }
    }
}

/// One upcoming service. A plain copy, so it never points at a deleted record.
struct ReminderItem: Identifiable, Sendable {
    let id = UUID()
    let title: String
    let vehicleName: String
    let category: ServiceCategory
    let dueDate: Date?
    let dueMileage: Int?
    let daysLeft: Int?
    let kmLeft: Int?
    let status: ReminderStatus
    /// Set when the user added this reminder by hand (so it can be deleted). Nil when it comes from a service record.
    let manualID: PersistentIdentifier?

    /// "Dec 15, 2026 · in 13 days"
    var dateText: String? {
        guard let dueDate, let daysLeft else { return nil }
        let day = dueDate.formatted(date: .abbreviated, time: .omitted)
        if daysLeft < 0 { return "\(day) · \(-daysLeft) day\(daysLeft == -1 ? "" : "s") overdue" }
        if daysLeft == 0 { return "\(day) · today" }
        return "\(day) · in \(daysLeft) day\(daysLeft == 1 ? "" : "s")"
    }

    /// "At 104,800 km · 6,300 km left"
    var mileageText: String? {
        guard let dueMileage, let kmLeft else { return nil }
        let target = "At \(dueMileage.formatted()) km"
        if kmLeft <= 0 { return "\(target) · \((-kmLeft).formatted()) km over" }
        return "\(target) · \(kmLeft.formatted()) km left"
    }
}

/// The reminder rules in one place.
enum ReminderCalculator {
    /// A date reminder is "soon" this many days before it is due.
    static let soonDays = 14
    /// A mileage reminder is "soon" this many km before it is due.
    static let soonKm = 500

    private struct Key: Hashable {
        let vehicle: PersistentIdentifier?
        let category: ServiceCategory
    }

    /// Rules:
    /// - From service records: for each vehicle and category, only the most recent service counts.
    ///   Logging a new oil change replaces the reminder of the old one, and if the new one has no next service, the reminder is gone.
    /// - Reminders added by hand are always shown, until the user deletes them.
    /// - A reminder can have a date, a mileage, or both. It uses the more urgent of the two.
    /// - The result is sorted: overdue first, then soon, then upcoming.
    static func items(from records: [ServiceRecord], manual: [Reminder] = [],
                      now: Date = .now, calendar: Calendar = .current) -> [ReminderItem] {
        let live = records.filter { $0.modelContext != nil }
        let groups = Dictionary(grouping: live) { Key(vehicle: $0.vehicle?.persistentModelID, category: $0.category) }
        let today = calendar.startOfDay(for: now)

        var result: [(item: ReminderItem, sortKey: Double)] = []

        for group in groups.values {
            guard let latest = group.max(by: { ($0.date, $0.mileage) < ($1.date, $1.mileage) }),
                  latest.nextServiceDate != nil || latest.nextServiceMileage != nil
            else { continue }
            result.append(build(title: latest.title, vehicle: latest.vehicle, category: latest.category,
                                dueDate: latest.nextServiceDate, dueMileage: latest.nextServiceMileage,
                                manualID: nil, today: today, calendar: calendar))
        }

        for reminder in manual where reminder.modelContext != nil {
            guard reminder.dueDate != nil || reminder.dueMileage != nil else { continue }
            result.append(build(title: reminder.title, vehicle: reminder.vehicle, category: reminder.category,
                                dueDate: reminder.dueDate, dueMileage: reminder.dueMileage,
                                manualID: reminder.persistentModelID, today: today, calendar: calendar))
        }

        return result
            .sorted { ($0.item.status, $0.sortKey) < ($1.item.status, $1.sortKey) }
            .map(\.item)
    }

    private static func build(title: String, vehicle: Vehicle?, category: ServiceCategory,
                              dueDate: Date?, dueMileage: Int?, manualID: PersistentIdentifier?,
                              today: Date, calendar: Calendar) -> (item: ReminderItem, sortKey: Double) {
        var daysLeft: Int?
        if let dueDate {
            daysLeft = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: dueDate)).day
        }
        var kmLeft: Int?
        if let dueMileage, let vehicle {
            kmLeft = dueMileage - vehicle.currentMileage
        }

        var statuses: [ReminderStatus] = []
        if let daysLeft {
            statuses.append(daysLeft < 0 ? .overdue : (daysLeft <= soonDays ? .soon : .upcoming))
        }
        if let kmLeft {
            statuses.append(kmLeft <= 0 ? .overdue : (kmLeft <= soonKm ? .soon : .upcoming))
        }

        let item = ReminderItem(
            title: title,
            vehicleName: vehicle?.name ?? "Unknown vehicle",
            category: category,
            dueDate: dueDate,
            dueMileage: dueMileage,
            daysLeft: daysLeft,
            kmLeft: kmLeft,
            status: statuses.min() ?? .upcoming,
            manualID: manualID
        )

        // Inside one status, the closest one first (we assume about 50 km per day to compare km with days).
        let byDate = daysLeft.map(Double.init) ?? .infinity
        let byKm = kmLeft.map { Double($0) / 50 } ?? .infinity
        return (item, min(byDate, byKm))
    }
}
