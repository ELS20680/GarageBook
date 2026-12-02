//
//  FuelUpSheet.swift
//  GarageBook
//
//  The quick way to log fuel: cost, odometer and date. Saves a normal service record
//  (category Fuel), so it shows in the history and in the cost dashboard.
//

import SwiftUI

struct FuelUpSheet: View {
    let vehicle: Vehicle
    /// Throws, so a failed save comes back to this sheet.
    let onSave: (ServiceRecordDraft) throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: ServiceRecordDraft
    @State private var saveError: String?

    init(vehicle: Vehicle, onSave: @escaping (ServiceRecordDraft) throws -> Void) {
        self.vehicle = vehicle
        self.onSave = onSave
        var draft = ServiceRecordDraft(vehicle: vehicle)
        draft.title = "Fuel"
        draft.category = .fuel
        draft.mileage = vehicle.currentMileage
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    FormAmountRow(label: "Amount paid", value: $draft.cost)
                    FormNumberRow(label: "Odometer", prompt: "e.g. 45000", unit: "km", value: $draft.mileage)
                    DatePicker("Date", selection: $draft.date, displayedComponents: .date)
                } header: {
                    Text("Fuel up · \(vehicle.name)")
                } footer: {
                    Text("Saved as a Fuel service. It counts in your costs.")
                }
                .listRowBackground(Color.gbCard)

                if let saveError {
                    Section("Could not save") {
                        Text(saveError).foregroundStyle(.red)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.gbBackground)
            .navigationTitle("Fuel Up")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try onSave(draft)
                            dismiss()
                        } catch {
                            saveError = error.localizedDescription
                        }
                    }
                    .disabled(draft.cost <= 0)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
