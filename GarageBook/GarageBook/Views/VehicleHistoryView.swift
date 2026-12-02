//
//  VehicleHistoryView.swift
//  GarageBook
//
//  The full service history of one vehicle, grouped by month, with search and a category filter.
//  Opened from "See all" on the vehicle screen. Tapping a row opens the service detail.
//

import SwiftUI

struct VehicleHistoryView: View {
    let vehicle: Vehicle

    @State private var category: ServiceCategory?
    @State private var query = ""

    private var groups: [ServiceMonthGroup] {
        ServiceMonthGroup.history(of: vehicle.serviceRecords, category: category, query: query)
    }

    var body: some View {
        List {
            CategoryFilterBar(selected: $category)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

            ForEach(groups) { group in
                Section {
                    ForEach(group.records) { record in
                        // Hidden link so the card has no default chevron.
                        ZStack {
                            NavigationLink(value: record) { EmptyView() }
                                .opacity(0)
                            ServiceRecordRowView(record: record)
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }
                } header: {
                    MonthHeader(title: group.title, total: group.total)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.gbBackground)
        .navigationTitle("\(vehicle.name) history")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Search title, notes or parts")
        .overlay {
            if groups.isEmpty {
                ContentUnavailableView("No matching services",
                                       systemImage: "magnifyingglass",
                                       description: Text("Try another search or filter."))
            }
        }
    }
}

/// "December 2026        $139.68", used as a section header in the service lists.
struct MonthHeader: View {
    let title: String
    let total: Double

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(total.formatted(.currency(code: "CAD")))
                .font(.system(.footnote, design: .monospaced, weight: .bold))
                .foregroundStyle(Color.gbAccent)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Color.gbSecondaryText)
        .textCase(nil)
        .padding(.vertical, 4)
    }
}
