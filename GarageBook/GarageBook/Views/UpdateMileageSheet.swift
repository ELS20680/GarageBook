//
//  UpdateMileageSheet.swift
//  GarageBook
//
//  One field: the odometer reading now. Keeps "km left" numbers accurate without logging a service.
//

import SwiftUI

struct UpdateMileageSheet: View {
    let vehicle: Vehicle
    /// Throws, so a failed save comes back to this sheet.
    let onSave: (Int) throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var mileage: Int
    @State private var saveError: String?

    init(vehicle: Vehicle, onSave: @escaping (Int) throws -> Void) {
        self.vehicle = vehicle
        self.onSave = onSave
        _mileage = State(initialValue: vehicle.currentMileage)
    }

    private var isValid: Bool { mileage >= vehicle.currentMileage && mileage > 0 }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    FormNumberRow(label: "Odometer", prompt: "e.g. 45000", unit: "km", value: $mileage)
                } header: {
                    Text(vehicle.name)
                } footer: {
                    Text("Now at \(vehicle.currentMileage.formatted()) km. Enter the reading on the dashboard today.")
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
            .navigationTitle("Update Mileage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try onSave(mileage)
                            dismiss()
                        } catch {
                            saveError = error.localizedDescription
                        }
                    }
                    .disabled(!isValid)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
