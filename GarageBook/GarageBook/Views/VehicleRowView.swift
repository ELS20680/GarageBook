//
//  VehicleRowView.swift
//  GarageBook
//

import SwiftUI

/// One card in the vehicle list.
struct VehicleRowView: View {
    let vehicle: Vehicle

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                VehiclePhotoView(photoData: vehicle.photoData, type: vehicle.type, size: 52)

                VStack(alignment: .leading, spacing: 2) {
                    Text(vehicle.name)
                        .font(.gbHeadline)
                    Text(vehicle.fullName)
                        .font(.subheadline)
                        .foregroundStyle(Color.gbSecondaryText)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(String(format: "%06ld", vehicle.currentMileage))
                        .font(.gbOdometer)
                        .foregroundStyle(Color.gbAccent)
                    Text("KM")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.gbSecondaryText)
                }
            }

            if let due = vehicle.nextMileageService {
                ServiceDueBar(title: due.title, kmLeft: due.kmLeft, used: due.used)
            }
        }
        .gbCard(padding: 12)
        .accessibilityElement(children: .combine)
    }
}
