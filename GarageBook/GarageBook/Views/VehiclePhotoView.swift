//
//  VehiclePhotoView.swift
//  GarageBook
//

import SwiftUI

/// Shows the vehicle's photo, or an teal gradient with its type icon when there is no photo.
struct VehiclePhotoView: View {
    let photoData: Data?
    let type: VehicleType
    var size: CGFloat = 56

    var body: some View {
        Group {
            if let photoData, let uiImage = UIImage(data: photoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: type.systemImage)
                    .font(.system(size: size * 0.4, weight: .semibold))
                    .foregroundStyle(Color.gbOnAccent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(GBStyle.accentGradient)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .accessibilityHidden(true)
    }
}
