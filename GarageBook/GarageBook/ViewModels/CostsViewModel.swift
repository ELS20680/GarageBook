//
//  CostsViewModel.swift
//  GarageBook
//
//  Turns the service records into the numbers and chart data of the Costs screen.
//  Everything shown is a plain value copy, so the screen never holds on to a record
//  that was deleted on another tab. No SwiftUI code in here.
//

import Foundation
import Observation
import SwiftData

// MARK: - Chart data

/// How far back the dashboard looks.
enum CostPeriod: String, CaseIterable, Identifiable {
    case threeMonths
    case sixMonths
    case oneYear
    case allTime

    var id: String { rawValue }

    /// Short text for the segmented picker.
    var label: String {
        switch self {
        case .threeMonths: return "3 mo"
        case .sixMonths: return "6 mo"
        case .oneYear: return "1 year"
        case .allTime: return "All"
        }
    }

    var title: String {
        switch self {
        case .threeMonths: return "Last 3 months"
        case .sixMonths: return "Last 6 months"
        case .oneYear: return "Last 12 months"
        case .allTime: return "All time"
        }
    }

    /// First day included in the period (nil = no limit).
    func startDate(now: Date = .now, calendar: Calendar = .current) -> Date? {
        switch self {
        case .threeMonths: return calendar.date(byAdding: .month, value: -3, to: now)
        case .sixMonths: return calendar.date(byAdding: .month, value: -6, to: now)
        case .oneYear: return calendar.date(byAdding: .month, value: -12, to: now)
        case .allTime: return nil
        }
    }
}

/// One stacked bar segment: how much was spent in a category during a month.
struct MonthlyCost: Identifiable {
    let month: Date
    let category: ServiceCategory
    let amount: Double
    var id: String { "\(month.timeIntervalSince1970)-\(category.rawValue)" }
}

/// One slice of the category donut.
struct CategoryCost: Identifiable {
    let category: ServiceCategory
    let amount: Double
    let share: Double   // 0...1
    var id: ServiceCategory { category }
}

/// A row of the "Biggest expenses" list.
struct ExpenseItem: Identifiable {
    let id = UUID()
    let title: String
    let vehicleName: String
    let date: Date
    let cost: Double
    let category: ServiceCategory
}

// MARK: - ViewModel

@MainActor
@Observable
final class CostsViewModel {

    // MARK: - Screen state
    private(set) var vehicles: [Vehicle] = []
    var vehicleFilter: Vehicle? {
        didSet { reload() }
    }
    var period: CostPeriod = .sixMonths {
        didSet { if period != oldValue { reload() } }
    }

    private(set) var totalSpent = 0.0
    private(set) var serviceCount = 0
    private(set) var costPerKm: Double?
    private(set) var monthly: [MonthlyCost] = []
    private(set) var byCategory: [CategoryCost] = []
    private(set) var topExpenses: [ExpenseItem] = []
    private(set) var errorMessage: String?

    @ObservationIgnored private let repo: any ServiceRecordRepository

    init(repo: any ServiceRecordRepository) {
        self.repo = repo
        reload()
    }

    var averagePerService: Double {
        serviceCount > 0 ? totalSpent / Double(serviceCount) : 0
    }

    var isEmpty: Bool { serviceCount == 0 }

    // MARK: - Load

    func reload() {
        if let selected = vehicleFilter, selected.modelContext == nil {
            vehicleFilter = nil   // that vehicle was deleted
        }
        do {
            vehicles = try repo.fetchVehicles()
            let all = try repo.fetchRecords(query: "", category: nil, vehicle: vehicleFilter, sort: .oldest)
            let start = period.startDate()
            let records = all.filter { record in
                record.modelContext != nil && (start.map { record.date >= $0 } ?? true)
            }
            compute(from: records)
            errorMessage = nil
        } catch {
            errorMessage = "Could not load costs: \(error.localizedDescription)"
        }
    }

    // MARK: - Calculations

    private func compute(from records: [ServiceRecord]) {
        serviceCount = records.count
        totalSpent = records.reduce(0) { $0 + $1.cost }

        // Cost per km: for each vehicle, the km driven between its first and last service
        // in the period. Vehicles with a single service can't tell us a distance.
        var cost = 0.0
        var km = 0
        let byVehicle = Dictionary(grouping: records) { $0.vehicle?.persistentModelID }
        for group in byVehicle.values where group.count > 1 {
            let mileages = group.map(\.mileage)
            let span = (mileages.max() ?? 0) - (mileages.min() ?? 0)
            if span > 0 {
                cost += group.reduce(0) { $0 + $1.cost }
                km += span
            }
        }
        costPerKm = km > 0 ? cost / Double(km) : nil

        // Monthly stacked bars.
        let calendar = Calendar.current
        var monthTotals: [Date: [ServiceCategory: Double]] = [:]
        for record in records {
            let month = calendar.dateInterval(of: .month, for: record.date)?.start ?? record.date
            monthTotals[month, default: [:]][record.category, default: 0] += record.cost
        }
        monthly = monthTotals
            .flatMap { month, categories in
                categories.map { MonthlyCost(month: month, category: $0.key, amount: $0.value) }
            }
            .sorted { $0.month < $1.month }

        // Category donut.
        var categoryTotals: [ServiceCategory: Double] = [:]
        for record in records {
            categoryTotals[record.category, default: 0] += record.cost
        }
        byCategory = categoryTotals
            .filter { $0.value > 0 }
            .map { CategoryCost(category: $0.key, amount: $0.value, share: totalSpent > 0 ? $0.value / totalSpent : 0) }
            .sorted { $0.amount > $1.amount }

        // Three biggest single expenses.
        topExpenses = records
            .sorted { $0.cost > $1.cost }
            .prefix(3)
            .map { ExpenseItem(title: $0.title,
                               vehicleName: $0.vehicle?.name ?? "Unknown",
                               date: $0.date,
                               cost: $0.cost,
                               category: $0.category) }
    }
}
