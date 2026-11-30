//
//  ServiceRecordRowView.swift
//  GarageBook
//

import SwiftUI

/// One card in the service history list.
struct ServiceRecordRowView: View {
    let record: ServiceRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.category.systemImage)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(record.category.color, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(record.title)
                    .font(.gbHeadline)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.gbSecondaryText)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(record.cost.formatted(.currency(code: "CAD")))
                .font(.system(.subheadline, design: .monospaced, weight: .bold))
        }
        .gbCard(padding: 12)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        let date = record.date.formatted(date: .abbreviated, time: .omitted)
        if let name = record.vehicle?.name {
            return "\(name) · \(date) · \(record.mileage.formatted()) km"
        }
        return "\(date) · \(record.mileage.formatted()) km"
    }
}
