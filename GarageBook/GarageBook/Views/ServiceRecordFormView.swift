//
//  ServiceRecordFormView.swift
//  GarageBook
//
//  The Add / Edit sheet for a service record. It edits a copy (ServiceRecordDraft)
//  and hands it to onSave.
//

import SwiftUI
import PhotosUI

struct ServiceRecordFormView: View {
    enum Mode {
        case add(defaultVehicle: Vehicle?)
        case edit(ServiceRecord)
    }

    private let mode: Mode
    private let vehicles: [Vehicle]
    /// Called when Save is tapped. It throws, so a failed save comes back to this form.
    private let onSave: (ServiceRecordDraft) throws -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var draft: ServiceRecordDraft
    @State private var pickerItem: PhotosPickerItem?
    @State private var scanItem: PhotosPickerItem?
    @State private var scanVM: InvoiceScanViewModel
    /// The "What service did you do?" button the user tapped (nil until one is tapped).
    @State private var quickPick: ServiceCategory?
    @State private var saveError: String?

    init(mode: Mode, vehicles: [Vehicle],
         scanner: any InvoiceScanning = GeminiInvoiceService(),
         onSave: @escaping (ServiceRecordDraft) throws -> Void) {
        self.mode = mode
        self.vehicles = vehicles
        self.onSave = onSave
        _scanVM = State(initialValue: InvoiceScanViewModel(scanner: scanner))
        switch mode {
        case .add(let defaultVehicle):
            _draft = State(initialValue: ServiceRecordDraft(vehicle: defaultVehicle))
        case .edit(let record):
            _draft = State(initialValue: ServiceRecordDraft(record: record))
        }
    }

    private var title: String {
        switch mode {
        case .add: "New Service"
        case .edit: "Edit Service"
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                scanSection

                if case .add = mode {
                    quickPickSection
                }

                Section {
                    Picker("Vehicle", selection: $draft.vehicle) {
                        Text("Choose…").tag(Vehicle?.none)
                        ForEach(vehicles) { vehicle in
                            Text(vehicle.name).tag(Optional(vehicle))
                        }
                    }
                    FormTextRow(label: "Title", prompt: "e.g. Oil change", text: $draft.title)
                    Picker("Category", selection: $draft.category) {
                        ForEach(ServiceCategory.allCases) { category in
                            Label(category.displayName, systemImage: category.systemImage).tag(category)
                        }
                    }
                    DatePicker("Date", selection: $draft.date, displayedComponents: .date)
                    FormNumberRow(label: "Mileage", prompt: "e.g. 45000", unit: "km", value: $draft.mileage)
                    FormAmountRow(label: "Total cost", value: $draft.cost)
                } header: {
                    Text("Service")
                } footer: {
                    Text("Total cost is the full amount you paid, parts included.")
                }
                .listRowBackground(Color.gbCard)

                partsSection

                Section {
                    Toggle("Remind by date", isOn: $draft.hasNextDate)
                    if draft.hasNextDate {
                        DatePicker("Date", selection: $draft.nextDate, displayedComponents: .date)
                    }
                    Toggle("Remind by mileage", isOn: $draft.hasNextMileage)
                    if draft.hasNextMileage {
                        FormNumberRow(label: "Next service at", prompt: "e.g. 50000", unit: "km", value: $draft.nextMileage)
                    }
                } header: {
                    Text("Next service")
                } footer: {
                    Text(quickPick == nil
                         ? "Used by the Reminders tab. Turn on one or both."
                         : "Suggested from the service type. Change it if you like.")
                }
                .listRowBackground(Color.gbCard)

                Section("Receipt") {
                    HStack(spacing: 16) {
                        if let data = draft.receiptPhotoData, let image = UIImage(data: data) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 64, height: 64)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .accessibilityHidden(true)
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            PhotosPicker(selection: $pickerItem, matching: .images) {
                                Label(draft.receiptPhotoData == nil ? "Add receipt photo" : "Change photo",
                                      systemImage: "doc.text.image")
                            }
                            if draft.receiptPhotoData != nil {
                                Button("Remove photo", role: .destructive) {
                                    draft.receiptPhotoData = nil
                                    pickerItem = nil
                                }
                            }
                        }
                    }
                }
                .listRowBackground(Color.gbCard)

                Section("Notes (optional)") {
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...6)
                }
                .listRowBackground(Color.gbCard)

                if let saveError {
                    Section("Could not save") {
                        Text(saveError).foregroundStyle(.red)
                        Text("Your changes are still here. Fix the problem and tap Save again.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.gbBackground)
            .navigationTitle(title)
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
            .onChange(of: pickerItem) { _, newItem in
                loadPhoto(from: newItem)
            }
            .onChange(of: scanItem) { _, newItem in
                scanInvoice(from: newItem)
            }
            .onChange(of: draft.vehicle) { oldVehicle, newVehicle in
                // When adding, start from the chosen vehicle's current mileage.
                if case .add = mode, draft.mileage == (oldVehicle?.currentMileage ?? 0) {
                    draft.mileage = newVehicle?.currentMileage ?? 0
                    // The suggested next mileage depends on the current one.
                    if quickPick != nil { draft.applySuggestedNextService() }
                }
            }
        }
    }

    /// "Scan invoice with AI": pick a photo, Gemini reads it, the form below is filled in for review.
    private var scanSection: some View {
        Section {
            PhotosPicker(selection: $scanItem, matching: .images) {
                Label("Scan an invoice with AI", systemImage: "sparkles")
                    .fontWeight(.semibold)
            }
            .disabled(scanVM.isScanning)

            switch scanVM.state {
            case .idle:
                EmptyView()
            case .scanning:
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Reading the invoice…")
                        .foregroundStyle(Color.gbSecondaryText)
                }
            case .success(let message):
                Label(message, systemImage: "checkmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(Color.gbAccent)
            case .failure(let message):
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(Color(hex: 0xFF6B6B))
            }
        } footer: {
            Text("Choose a photo of an invoice or receipt. Gemini reads it and fills in the form below. You can change anything before saving.")
        }
        .listRowBackground(Color.gbCard)
    }

    /// "What service did you do?": one tap fills in the title and suggests the next service.
    private var quickPickSection: some View {
        Section {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(ServiceCategory.allCases) { category in
                    Button {
                        pickQuick(category)
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: category.systemImage)
                                .font(.title3.weight(.semibold))
                            Text(category.quickLabel)
                                .font(.footnote.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .foregroundStyle(quickPick == category ? Color.gbOnAccent : Color.primary)
                        .background(
                            quickPick == category ? Color.gbAccent : Color.gbBackground,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(quickPick == category ? .isSelected : [])
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("What service did you do?")
        } footer: {
            Text("Tap one to fill in the title and suggest when the next one is due.")
        }
        .listRowBackground(Color.gbCard)
        .sensoryFeedback(.selection, trigger: quickPick)
    }

    private func pickQuick(_ category: ServiceCategory) {
        let previousTitle = quickPick?.quickTitle
        if draft.title.isEmpty || draft.title == previousTitle {
            draft.title = category.quickTitle
        }
        draft.category = category
        quickPick = category
        draft.applySuggestedNextService()
    }

    private var partsSection: some View {
        Section {
            ForEach($draft.parts) { $part in
                VStack(alignment: .leading, spacing: 10) {
                    FormTextRow(label: "Part", prompt: "e.g. Oil filter", text: $part.name)
                    FormTextRow(label: "Brand", prompt: "optional", text: $part.brand)
                    FormTextRow(label: "Part number", prompt: "optional", text: $part.partNumber, capitalization: .characters)
                    FormAmountRow(label: "Price each", value: $part.price)
                    Stepper("Quantity: \(part.quantity)", value: $part.quantity, in: 1...99)
                }
                .padding(.vertical, 4)
            }
            .onDelete { draft.parts.remove(atOffsets: $0) }

            Button {
                draft.parts.append(PartDraft())
            } label: {
                Label("Add part", systemImage: "plus.circle.fill")
            }
        } header: {
            Text("Parts (optional)")
        } footer: {
            if !draft.parts.isEmpty {
                Text("Parts subtotal: \(draft.partsSubtotal.formatted(.currency(code: "CAD"))). Swipe a part left to remove it.")
            }
        }
        .listRowBackground(Color.gbCard)
    }

    private func save() {
        do {
            try onSave(draft)
            dismiss()   // only after the save worked
        } catch {
            saveError = error.localizedDescription
        }
    }

    /// Loads the chosen photo in the background, then stores a smaller version.
    private func loadPhoto(from item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let small = ImageCompressor.jpegData(from: data) {
                draft.receiptPhotoData = small
            }
        }
    }

    /// Loads the invoice photo, sends it to the AI and fills in the draft with what comes back.
    private func scanInvoice(from item: PhotosPickerItem?) {
        guard let item else { return }
        scanVM.reset()
        Task {
            defer { scanItem = nil }   // so the same photo can be picked again
            guard let data = try? await item.loadTransferable(type: Data.self) else { return }
            if let result = await scanVM.scan(photo: data) {
                draft.apply(result.invoice, photo: result.photo)
                quickPick = draft.category == .other ? nil : draft.category
                // Suggest the next service too, unless the invoice already gave one.
                if !draft.hasNextDate && !draft.hasNextMileage {
                    draft.applySuggestedNextService()
                }
            }
        }
    }
}
