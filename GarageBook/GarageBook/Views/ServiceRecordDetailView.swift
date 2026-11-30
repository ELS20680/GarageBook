//
//  ServiceRecordDetailView.swift
//  GarageBook
//

import SwiftUI

/// Everything about one service: cost, details, next service, parts, notes and receipt.
struct ServiceRecordDetailView: View {
    let record: ServiceRecord
    let vm: ServiceListViewModel

    @State private var editing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                card {
                    infoRow("Vehicle", record.vehicle?.name ?? "Unknown")
                    divider
                    infoRow("Date", record.date.formatted(date: .long, time: .omitted))
                    divider
                    infoRow("Mileage", "\(record.mileage.formatted()) km")
                }

                if record.nextServiceDate != nil || record.nextServiceMileage != nil {
                    card {
                        Text("Next service")
                            .font(.gbHeadline)
                        if let date = record.nextServiceDate {
                            infoRow("Date", date.formatted(date: .long, time: .omitted))
                        }
                        if let mileage = record.nextServiceMileage {
                            infoRow("Mileage", "\(mileage.formatted()) km")
                        }
                    }
                }

                if !record.parts.isEmpty {
                    card {
                        Text("Parts")
                            .font(.gbHeadline)
                        ForEach(record.parts) { part in
                            partRow(part)
                        }
                    }
                }

                if !record.notes.isEmpty {
                    card {
                        Text("Notes")
                            .font(.gbHeadline)
                        Text(record.notes)
                            .foregroundStyle(Color.gbSecondaryText)
                    }
                }

                if let data = record.receiptPhotoData, let image = UIImage(data: data) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Receipt")
                            .font(.gbHeadline)
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .accessibilityLabel("Receipt photo")
                    }
                }
            }
            .padding(16)
        }
        .background(Color.gbBackground.ignoresSafeArea())
        .navigationTitle(record.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { editing = true }
            }
        }
        .sheet(isPresented: $editing) {
            ServiceRecordFormView(mode: .edit(record), vehicles: vm.vehicles) { draft in
                try vm.update(record, with: draft)
            }
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: record.category.systemImage)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(record.category.color, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(record.category.displayName)
                    .font(.subheadline)
                    .foregroundStyle(Color.gbSecondaryText)
                Text(record.cost.formatted(.currency(code: "CAD")))
                    .font(.system(.title, design: .monospaced, weight: .bold))
                    .foregroundStyle(Color.gbAccent)
            }
            Spacer()
        }
        .gbCard()
        .accessibilityElement(children: .combine)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gbCard()
    }

    private var divider: some View {
        Divider().overlay(Color.gbCardBorder)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(Color.gbSecondaryText)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
        }
        .font(.subheadline)
    }

    private func partRow(_ part: Part) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(part.name)
                    .font(.subheadline.weight(.semibold))
                let details = [part.brand, part.partNumber].filter { !$0.isEmpty }.joined(separator: " · ")
                if !details.isEmpty {
                    Text(details)
                        .font(.caption)
                        .foregroundStyle(Color.gbSecondaryText)
                }
            }
            Spacer()
            Text("\(part.quantity) × \(part.price.formatted(.currency(code: "CAD")))")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(Color.gbSecondaryText)
        }
    }
}
