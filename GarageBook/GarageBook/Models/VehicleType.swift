//
//  VehicleType.swift
//  GarageBook
//

import Foundation
import UIKit

/// The kind of vehicle the user owns.
enum VehicleType: String, Codable, CaseIterable, Identifiable {
    case car
    case motorcycle

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .car: return "Car"
        case .motorcycle: return "Motorcycle"
        }
    }

    /// Newer iOS versions have a real motorcycle symbol; older ones fall back to the scooter.
    private static let motorcycleSymbol: String = {
        ["motorcycle.fill", "motorcycle"].first { UIImage(systemName: $0) != nil } ?? "scooter"
    }()

    var systemImage: String {
        switch self {
        case .car: return "car.fill"
        case .motorcycle: return Self.motorcycleSymbol
        }
    }
}
