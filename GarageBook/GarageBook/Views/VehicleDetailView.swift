//
//  VehicleDetailView.swift
//  GarageBook
//

import SwiftUI

/// Everything about one vehicle: a hero header, key numbers and its latest services.
struct VehicleDetailView: View {
    let vehicle: Vehicle
    let vm: VehicleListViewModel
    let serviceVM: ServiceListViewModel

    @State private var editing = false
    @State private var addingService = false
    @State private var updatingMileage = false
    @State private var fuelingUp = false

    /// The 5 most recent service records, newest first.
    private var recentRecords: [ServiceRecord] {
        Array(vehicle.serviceRecords.sorted { $0.date > $1.date }.prefix(5))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                hero

                HStack(spacing: 12) {
                    StatTile(title: "Mileage",
                             value: "\(vehicle.currentMileage.formatted()) km",
                             systemImage: "speedometer")
                    StatTile(title: "Records",
                             value: "\(vehicle.serviceRecords.count)",
                             systemImage: "wrench.and.screwdriver.fill")
                    StatTile(title: "Spent",
                             value: vehicle.totalSpent.formatted(.currency(code: "CAD")),
                             systemImage: "dollarsign.circle.fill")
                }

                HStack(spacing: 12) {
                    quickAction("Update mileage", systemImage: "speedometer") { updatingMileage = true }
                    quickAction("Fuel up", systemImage: "fuelpump.fill") {
                        serviceVM.reload()
                        fuelingUp = true
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Recent services")
                            .font(.gbHeadline)
                        Spacer()
                        Button {
                            serviceVM.reload()   // refresh the vehicle list used by the form
                            addingService = true
                        } label: {
                            Label("Add service", systemImage: "plus.circle.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                    }

                    if recentRecords.isEmpty {
                        Text("No service records yet. Tap Add service to log the first one.")
                            .foregroundStyle(Color.gbSecondaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .gbCard(padding: 14)
                    } else {
                        ForEach(recentRecords) { record in
                            NavigationLink(value: record) {
                                recordRow(record)
                            }
                            .buttonStyle(.plain)
                        }
                        if vehicle.serviceRecords.count > recentRecords.count {
                            NavigationLink {
                                VehicleHistoryView(vehicle: vehicle)
                            } label: {
                                HStack {
                                    Text("See all \(vehicle.serviceRecords.count) services")
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.footnote.weight(.bold))
                                }
                                .foregroundStyle(Color.gbAccent)
                                .gbCard(padding: 12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Color.gbBackground.ignoresSafeArea())
        .navigationTitle(vehicle.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { editing = true }
            }
        }
        .sheet(isPresented: $addingService) {
            ServiceRecordFormView(mode: .add(defaultVehicle: vehicle), vehicles: serviceVM.vehicles) { draft in
                try serviceVM.add(draft)
            }
        }
        .sheet(isPresented: $editing) {
            VehicleFormView(mode: .edit(vehicle)) { draft in
                try vm.update(vehicle, with: draft)
            }
        }
        .sheet(isPresented: $updatingMileage) {
            UpdateMileageSheet(vehicle: vehicle) { mileage in
                try vm.updateMileage(of: vehicle, to: mileage)
            }
        }
        .sheet(isPresented: $fuelingUp) {
            FuelUpSheet(vehicle: vehicle) { draft in
                try serviceVM.add(draft)
            }
        }
        .sensoryFeedback(.success, trigger: vehicle.currentMileage)
    }

    // MARK: - Pieces

    private func quickAction(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.gbAccent)
                .frame(maxWidth: .infinity)
                .gbCard(padding: 12)
        }
        .buttonStyle(.plain)
    }

    /// Big photo (or gradient) with the vehicle's name on top.
    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if let data = vehicle.photoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    GBStyle.accentGradient
                        .overlay(
                            Image(systemName: vehicle.type.systemImage)
                                .font(.system(size: 72, weight: .semibold))
                                .foregroundStyle(Color.gbOnAccent.opacity(0.35))
                        )
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .clipped()

            LinearGradient(colors: [.clear, .black.opacity(0.65)],
                           startPoint: .center, endPoint: .bottom)

            VStack(alignment: .leading, spacing: 2) {
                Text(vehicle.fullName)
                    .font(.gbTitle)
                    .foregroundStyle(.white)
                Text(vehicle.type.displayName)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(16)
        }
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func recordRow(_ record: ServiceRecord) -> some View {
        HStack(spacing: 12) {
            Image(systemName: record.category.systemImage)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(record.category.color, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(record.title)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                Text(record.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(Color.gbSecondaryText)
            }

            Spacer()

            Text(record.cost.formatted(.currency(code: "CAD")))
                .font(.system(.subheadline, design: .monospaced, weight: .bold))
        }
        .gbCard(padding: 12)
    }
}
