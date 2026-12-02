//
//  CategoryCostChart.swift
//  GarageBook
//

import SwiftUI
import Charts

/// A donut chart of spending per category, with a legend underneath.
struct CategoryCostChart: View {
    let data: [CategoryCost]
    let total: Double

    var body: some View {
        VStack(spacing: 16) {
            Chart(data) { item in
                SectorMark(
                    angle: .value("Spent", item.amount),
                    innerRadius: .ratio(0.62),
                    angularInset: 2
                )
                .cornerRadius(4)
                .foregroundStyle(by: .value("Category", item.category.displayName))
            }
            .chartForegroundStyleScale(
                domain: ServiceCategory.allCases.map(\.displayName),
                range: ServiceCategory.allCases.map(\.color)
            )
            .chartLegend(.hidden)
            .frame(height: 200)
            .overlay {
                VStack(spacing: 2) {
                    Text(total.formatted(.currency(code: "CAD")))
                        .font(.system(.title3, design: .monospaced, weight: .bold))
                    Text("total")
                        .font(.caption)
                        .foregroundStyle(Color.gbSecondaryText)
                }
            }
            .accessibilityHidden(true)   // the legend below says the same in text

            VStack(spacing: 10) {
                ForEach(data) { item in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(item.category.color)
                            .frame(width: 10, height: 10)
                        Text(item.category.displayName)
                        Spacer()
                        Text(item.share.formatted(.percent.precision(.fractionLength(0))))
                            .foregroundStyle(Color.gbSecondaryText)
                            .frame(width: 44, alignment: .trailing)
                        Text(item.amount.formatted(.currency(code: "CAD")))
                            .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                    }
                    .font(.subheadline)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
