//
//  InvoiceScanViewModel.swift
//  GarageBook
//
//  State of the "Scan invoice" button in the service form.
//  It prepares the photo, calls the scanner and reports the result. No SwiftUI code in here.
//

import Foundation
import Observation

@MainActor
@Observable
final class InvoiceScanViewModel {
    enum State: Equatable {
        case idle
        case scanning
        case success(String)
        case failure(String)
    }

    private(set) var state: State = .idle

    @ObservationIgnored private let scanner: any InvoiceScanning

    init(scanner: any InvoiceScanning) {
        self.scanner = scanner
    }

    var isScanning: Bool { state == .scanning }

    /// Returns what the AI found plus the smaller photo to keep as the receipt, or nil if the scan failed.
    func scan(photo data: Data) async -> (invoice: ParsedInvoice, photo: Data)? {
        // Bigger than the vehicle photos, so the small print on an invoice stays readable.
        guard let jpeg = ImageCompressor.jpegData(from: data, maxDimension: 1600, quality: 0.8) else {
            state = .failure("Could not read that photo. Try another one.")
            return nil
        }
        state = .scanning
        do {
            let invoice = try await scanner.parseInvoice(jpegData: jpeg)
            state = .success("Filled in from the invoice. Please check every field before saving.")
            return (invoice, jpeg)
        } catch {
            state = .failure(error.localizedDescription)
            return nil
        }
    }

    func reset() {
        state = .idle
    }
}
