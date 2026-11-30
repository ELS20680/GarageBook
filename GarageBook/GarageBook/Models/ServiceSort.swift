//
//  ServiceSort.swift
//  GarageBook
//

import Foundation

/// How the service history is ordered.
enum ServiceSort: String, CaseIterable, Identifiable {
    case newest
    case oldest
    case mostExpensive
    case cheapest

    var id: String { rawValue }

    var label: String {
        switch self {
        case .newest: return "Newest first"
        case .oldest: return "Oldest first"
        case .mostExpensive: return "Most expensive"
        case .cheapest: return "Cheapest"
        }
    }
}
