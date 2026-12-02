//
//  ServiceMonthGroup.swift
//  GarageBook
//
//  Groups service records by month ("December 2026 · $139.68") so a long history is easy to scan.
//

import Foundation
import SwiftData

struct ServiceMonthGroup: Identifiable {
    /// First day of the month.
    let id: Date
    let records: [ServiceRecord]

    var title: String { id.formatted(.dateTime.month(.wide).year()) }
    var total: Double { records.reduce(0) { $0 + $1.cost } }

    /// Groups records by month. The order of the records inside a month is kept as given.
    static func groups(from records: [ServiceRecord], oldestFirst: Bool = false,
                       calendar: Calendar = .current) -> [ServiceMonthGroup] {
        let byMonth = Dictionary(grouping: records) { record in
            calendar.date(from: calendar.dateComponents([.year, .month], from: record.date)) ?? record.date
        }
        return byMonth
            .map { ServiceMonthGroup(id: $0.key, records: $0.value) }
            .sorted { oldestFirst ? $0.id < $1.id : $0.id > $1.id }
    }

    /// Search and category filter for one vehicle's history, newest first, grouped by month.
    static func history(of records: [ServiceRecord], category: ServiceCategory?, query: String) -> [ServiceMonthGroup] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let matching = records
            .filter { $0.modelContext != nil }
            .filter { record in
                if let category, record.category != category { return false }
                guard !term.isEmpty else { return true }
                return record.title.localizedStandardContains(term)
                    || record.notes.localizedStandardContains(term)
                    || record.parts.contains { $0.name.localizedStandardContains(term) }
            }
            .sorted { $0.date > $1.date }
        return groups(from: matching)
    }
}

extension ServiceSort {
    /// Month headers only make sense when the list is ordered by date.
    var groupsByMonth: Bool { self == .newest || self == .oldest }
}
