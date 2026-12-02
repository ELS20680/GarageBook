//
//  MonthlyCostChart.swift
//  GarageBook
//

import SwiftUI
import Charts

/// Stacked bars: how much was spent each month, split by category.
struct MonthlyCostChart: View {
    let data: [MonthlyCost]

    var body: some View {
        Chart(data) { item in
            BarMark(
                x: .value("Month", item.month, unit: .month),
                y: .value("Spent", item.amount)
            )
            .foregroundStyle(by: .value("Category", item.category.displayName))
            .cornerRadius(3)
        }
        .chartForegroundStyleScale(
            domain: ServiceCategory.allCases.map(\.displayName),
            range: ServiceCategory.allCases.map(\.color)
        )
        .chartLegend(.hidden)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 6)) { _ in
                AxisGridLine().foregroundStyle(Color.gbCardBorder)
                AxisValueLabel(format: .dateTime.month(.abbreviated))
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine().foregroundStyle(Color.gbCardBorder)
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(amount, format: .currency(code: "CAD").precision(.fractionLength(0)))
                    }
                }
            }
        }
        .frame(height: 220)
        .accessibilityLabel("Monthly spending, split by category")
        .accessibilityValue(summary)
    }

    /// Read out by VoiceOver.
    private var summary: String {
        let months = Dictionary(grouping: data) { $0.month }
        return months.keys.sorted().map { month in
            let total = months[month]?.reduce(0) { $0 + $1.amount } ?? 0
            return "\(month.formatted(.dateTime.month(.wide))): \(total.formatted(.currency(code: "CAD")))"
        }.joined(separator: ". ")
    }
}
