//
//  ServicesTabView.swift
//  GarageBook
//
//  The service history of all vehicles: search, category filter, vehicle filter,
//  sort, add / edit sheets and delete. The View shows state and forwards actions
//  to the ViewModel. No database code here.
//

import SwiftUI
import SwiftData

@MainActor
struct ServicesTabView: View {
    @State private var vm: ServiceListViewModel
    @State private var presentingAdd = false
    @State private var editingRecord: ServiceRecord?
    @State private var recordToDelete: ServiceRecord?

    init(context: ModelContext) {
        _vm = State(initialValue: ServiceListViewModel(
            repo: SwiftDataServiceRecordRepository(context: context)
        ))
    }

    var body: some View {
        @Bindable var model = vm

        NavigationStack {
            List {
                if let message = model.errorMessage {
                    Text(message).foregroundStyle(.red)
                        .listRowBackground(Color.clear)
                }

                CategoryFilterBar(selected: $model.category)
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                if !model.liveItems.isEmpty {
                    HStack {
                        Text("\(model.liveItems.count) service\(model.liveItems.count == 1 ? "" : "s")")
                        Spacer()
                        Text(model.totalCost.formatted(.currency(code: "CAD")))
                            .font(.system(.footnote, design: .monospaced, weight: .bold))
                            .foregroundStyle(Color.gbAccent)
                    }
                    .font(.footnote)
                    .foregroundStyle(Color.gbSecondaryText)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                }

                if model.sort.groupsByMonth {
                    // Sorted by date: one section per month, with what that month cost.
                    ForEach(ServiceMonthGroup.groups(from: model.liveItems, oldestFirst: model.sort == .oldest)) { group in
                        Section {
                            ForEach(group.records) { record in
                                serviceRow(record)
                            }
                        } header: {
                            MonthHeader(title: group.title, total: group.total)
                        }
                    }
                } else {
                    ForEach(model.liveItems) { record in
                        serviceRow(record)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.gbBackground)
            .navigationTitle("Services")
            .navigationDestination(for: ServiceRecord.self) { record in
                ServiceRecordDetailView(record: record, vm: vm)
            }
            .searchable(text: $model.query, prompt: "Search title, notes or parts")
            .task(id: model.query) {
                await model.searchAfterDebounce(for: model.query)
            }
            .onAppear { vm.reload() }   // vehicles may have changed on another tab
            .overlay { emptyState }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack {
                        sortMenu
                        vehicleFilterMenu
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { presentingAdd = true } label: {
                        Label("Add Service", systemImage: "plus")
                    }
                    .disabled(model.vehicles.isEmpty)
                }
            }
            .sheet(isPresented: $presentingAdd) {
                ServiceRecordFormView(mode: .add(defaultVehicle: model.vehicleFilter ?? model.vehicles.first),
                                      vehicles: model.vehicles) { draft in
                    try vm.add(draft)
                }
            }
            .sheet(item: $editingRecord) { record in
                ServiceRecordFormView(mode: .edit(record), vehicles: model.vehicles) { draft in
                    try vm.update(record, with: draft)
                }
            }
            .confirmationDialog(
                "Delete this service?",
                isPresented: Binding(
                    get: { recordToDelete != nil },
                    set: { if !$0 { recordToDelete = nil } }
                ),
                titleVisibility: .visible,
                presenting: recordToDelete
            ) { record in
                Button("Delete \(record.title)", role: .destructive) {
                    vm.delete(record)
                }
            } message: { record in
                Text("This also removes its \(record.parts.count) part\(record.parts.count == 1 ? "" : "s").")
            }
        }
    }

    // MARK: - Pieces

    /// One service card with its swipe actions.
    private func serviceRow(_ record: ServiceRecord) -> some View {
        // Hidden link so the card has no default chevron.
        ZStack {
            NavigationLink(value: record) { EmptyView() }
                .opacity(0)
            ServiceRecordRowView(record: record)
        }
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                recordToDelete = record
            } label: {
                Label("Delete", systemImage: "trash")
            }
            Button {
                editingRecord = record
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.blue)
        }
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort services", selection: Bindable(vm).sort) {
                ForEach(ServiceSort.allCases) { sort in
                    Text(sort.label).tag(sort)
                }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
        }
        .accessibilityValue(vm.sort.label)
    }

    private var vehicleFilterMenu: some View {
        Menu {
            Picker("Vehicle", selection: Bindable(vm).vehicleFilter) {
                Text("All vehicles").tag(Vehicle?.none)
                ForEach(vm.vehicles) { vehicle in
                    Text(vehicle.name).tag(Optional(vehicle))
                }
            }
        } label: {
            Label("Vehicle", systemImage: vm.vehicleFilter == nil
                  ? "line.3.horizontal.decrease.circle"
                  : "line.3.horizontal.decrease.circle.fill")
        }
        .accessibilityValue(vm.vehicleFilter?.name ?? "All vehicles")
    }

    /// Shown on top of the list when there is nothing to display.
    @ViewBuilder
    private var emptyState: some View {
        if vm.liveItems.isEmpty && vm.errorMessage == nil {
            if vm.vehicles.isEmpty {
                ContentUnavailableView(
                    "Add a vehicle first",
                    systemImage: "car.fill",
                    description: Text("Services belong to a vehicle. Add one in the Garage tab.")
                )
            } else if vm.hasActiveFilter {
                ContentUnavailableView {
                    Label("No matching services", systemImage: "magnifyingglass")
                } description: {
                    Text("Try another search or filter.")
                } actions: {
                    Button("Clear filters") { vm.clearFilters() }
                }
            } else {
                ContentUnavailableView(
                    "No services yet",
                    systemImage: "wrench.and.screwdriver.fill",
                    description: Text("Tap + to log your first service.")
                )
            }
        }
    }
}

#Preview {
    ServicesTabView(context: SampleData.previewContainer.mainContext)
        .modelContainer(SampleData.previewContainer)
}
