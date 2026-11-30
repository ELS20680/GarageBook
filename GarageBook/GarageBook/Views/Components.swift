//
//  Components.swift
//  GarageBook
//
//  Small reusable pieces built on the theme.
//

import SwiftUI

/// A small rounded label, e.g. "98,500 km".
struct GBChip: View {
    let text: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.gbAccent.opacity(0.14), in: Capsule())
        .foregroundStyle(Color.gbAccent)
    }
}

/// A square-ish card with an icon, a big value and a caption.
struct StatTile: View {
    let title: String
    let value: String
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color.gbOnAccent)
                .frame(width: 30, height: 30)
                .background(GBStyle.accentGradient, in: Circle())

            Text(value)
                .font(.gbOdometer)
                .foregroundStyle(Color.gbAccent)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(title)
                .font(.caption)
                .foregroundStyle(Color.gbSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gbCard(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Service due bar

extension Vehicle {
    /// The nearest upcoming mileage-based service: (title, km left, fraction of the interval used).
    var nextMileageService: (title: String, kmLeft: Int, used: Double)? {
        serviceRecords
            .compactMap { record -> (String, Int, Double)? in
                guard let next = record.nextServiceMileage, next > currentMileage else { return nil }
                let span = max(next - record.mileage, 1)
                let used = min(max(Double(currentMileage - record.mileage) / Double(span), 0), 1)
                return (record.title, next - currentMileage, used)
            }
            .min { $0.1 < $1.1 }
            .map { (title: $0.0, kmLeft: $0.1, used: $0.2) }
    }
}

/// "Oil change due in 6,300 km" with a progress bar.
struct ServiceDueBar: View {
    let title: String
    let kmLeft: Int
    let used: Double

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("\(title) due")
                    .foregroundStyle(Color.gbSecondaryText)
                Spacer()
                Text("in \(kmLeft.formatted()) km")
                    .fontWeight(.semibold)
            }
            .font(.footnote)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(GBStyle.accentGradient)
                        .frame(width: max(proxy.size.width * used, 8))
                }
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .combine)
    }
}
