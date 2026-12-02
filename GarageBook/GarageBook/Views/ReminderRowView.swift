//
//  ReminderRowView.swift
//  GarageBook
//

import SwiftUI

extension ReminderStatus {
    /// Red, amber or teal. Used for the chip and the icon ring.
    var color: Color {
        switch self {
        case .overdue: return Color(hex: 0xFF6B6B)
        case .soon: return Color(hex: 0xFBBF24)
        case .upcoming: return Color.gbAccent
        }
    }
}

/// One card in the reminders list.
struct ReminderRowView: View {
    let item: ReminderItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: item.category.systemImage)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(item.category.color, in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.gbHeadline)
                Text(item.vehicleName)
                    .font(.subheadline)
                    .foregroundStyle(Color.gbSecondaryText)
                if let text = item.dateText {
                    Label(text, systemImage: "calendar")
                        .font(.footnote)
                }
                if let text = item.mileageText {
                    Label(text, systemImage: "speedometer")
                        .font(.footnote)
                }
            }

            Spacer(minLength: 8)

            Text(item.status.label)
                .font(.caption.weight(.bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(item.status.color.opacity(0.18), in: Capsule())
                .foregroundStyle(item.status.color)
        }
        .gbCard(padding: 12)
        .accessibilityElement(children: .combine)
    }
}
