//
//  ReminderFormView.swift
//  GarageBook
//
//  The "New Reminder" sheet. It edits a copy (ReminderDraft) and hands it to onSave.
//

import SwiftUI

struct ReminderFormView: View {
    private let vehicles: [Vehicle]
    /// Called when Save is tapped. It throws, so a failed save comes back to this form.
    private let onSave: (ReminderDraft) throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: ReminderDraft
    @State private var saveError: String?

    init(vehicles: [Vehicle], onSave: @escaping (ReminderDraft) throws -> Void) {
        self.vehicles = vehicles
        self.onSave = onSave
        _draft = State(initialValue: ReminderDraft(vehicle: vehicles.count == 1 ? vehicles.first : nil))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Vehicle", selection: $draft.vehicle) {
                        Text("Choose…").tag(Vehicle?.none)
                        ForEach(vehicles) { vehicle in
                            Text(vehicle.name).tag(Optional(vehicle))
                        }
                    }
                    FormTextRow(label: "Title", prompt: "e.g. Rotate tires", text: $draft.title)
                    Picker("Category", selection: $draft.category) {
                        ForEach(ServiceCategory.allCases) { category in
                            Label(category.displayName, systemImage: category.systemImage).tag(category)
                        }
                    }
                } header: {
                    Text("Reminder")
                }
                .listRowBackground(Color.gbCard)

                Section {
                    Toggle("Remind by date", isOn: $draft.hasDate)
                    if draft.hasDate {
                        DatePicker("Date", selection: $draft.date, in: Date.now..., displayedComponents: .date)
                    }
                    Toggle("Remind by mileage", isOn: $draft.hasMileage)
                    if draft.hasMileage {
                        FormNumberRow(label: "At", prompt: "e.g. 50000", unit: "km", value: $draft.mileage)
                    }
                } header: {
                    Text("When")
                } footer: {
                    if let vehicle = draft.vehicle {
                        Text("\(vehicle.name) is at \(vehicle.currentMileage.formatted()) km now. Date reminders send a notification at 9:00.")
                    } else {
                        Text("Turn on one or both. Date reminders send a notification at 9:00.")
                    }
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
            .navigationTitle("New Reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!draft.isValid)
                }
            }
            .onChange(of: draft.vehicle) { _, newVehicle in
                // Suggest a mileage a bit above the chosen vehicle's current one.
                if let newVehicle, !draft.hasMileage {
                    draft.mileage = newVehicle.currentMileage + 5_000
                }
            }
        }
    }

    private func save() {
        do {
            try onSave(draft)
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
    }
}
