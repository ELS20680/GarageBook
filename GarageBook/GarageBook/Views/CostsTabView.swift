//
//  CostsTabView.swift
//  GarageBook
//
//  The cost dashboard: key numbers, spending per month, spending per category
//  and the biggest expenses. The View shows state; the numbers come from the ViewModel.
//

import SwiftUI
import SwiftData

@MainActor
struct CostsTabView: View {
    @State private var vm: CostsViewModel

    init(context: ModelContext) {
        _vm = State(initialValue: CostsViewModel(
            repo: SwiftDataServiceRecordRepository(context: context)
        ))
    }

    var body: some View {
        @Bindable var model = vm

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    filters(model: $model)

                    if let message = model.errorMessage {
                        Text(message).foregroundStyle(.red)
                    }

                    if model.isEmpty {
                        ContentUnavailableView(
                            "No spending yet",
                            systemImage: "chart.bar.xaxis",
                            description: Text("Log a service with a cost in the Services tab, or pick a longer period.")
                        )
                        .padding(.top, 40)
                    } else {
                        tiles
                        card(title: "Spending per month", subtitle: model.period.title) {
                            MonthlyCostChart(data: model.monthly)
                        }
                        card(title: "Where the money goes", subtitle: nil) {
                            CategoryCostChart(data: model.byCategory, total: model.totalSpent)
                        }
                        if !model.topExpenses.isEmpty {
                            card(title: "Biggest expenses", subtitle: nil) {
                                VStack(spacing: 12) {
                                    ForEach(model.topExpenses) { expense in
                                        expenseRow(expense)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color.gbBackground.ignoresSafeArea())
            .navigationTitle("Costs")
            .onAppear { vm.reload() }   // records may have changed on another tab
        }
    }

    // MARK: - Pieces

    private func filters(model: Bindable<CostsViewModel>) -> some View {
        VStack(spacing: 12) {
            Picker("Period", selection: model.period) {
                ForEach(CostPeriod.allCases) { period in
                    Text(period.label).tag(period)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Label("Vehicle", systemImage: "car.fill")
                    .foregroundStyle(Color.gbSecondaryText)
                Spacer()
                Picker("Vehicle", selection: model.vehicleFilter) {
                    Text("All vehicles").tag(Vehicle?.none)
                    ForEach(vm.vehicles) { vehicle in
                        Text(vehicle.name).tag(Optional(vehicle))
                    }
                }
                .pickerStyle(.menu)
                .tint(Color.gbAccent)
            }
            .font(.subheadline)
            .gbCard(padding: 12)
        }
    }

    private var tiles: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            StatTile(title: "Total spent",
                     value: vm.totalSpent.formatted(.currency(code: "CAD")),
                     systemImage: "dollarsign.circle.fill")
            StatTile(title: "Services",
                     value: "\(vm.serviceCount)",
                     systemImage: "wrench.and.screwdriver.fill")
            StatTile(title: "Average per service",
                     value: vm.averagePerService.formatted(.currency(code: "CAD")),
                     systemImage: "equal.circle.fill")
            StatTile(title: "Cost per km",
                     value: vm.costPerKm.map { $0.formatted(.currency(code: "CAD").precision(.fractionLength(2))) } ?? "Not enough data",
                     systemImage: "speedometer")
        }
    }

    private func card<Content: View>(title: String, subtitle: String?, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.gbHeadline)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(Color.gbSecondaryText)
                }
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gbCard()
    }

    private func expenseRow(_ expense: ExpenseItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: expense.category.systemImage)
                .font(.footnote.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(expense.category.color, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title)
                    .font(.subheadline.weight(.semibold))
                Text("\(expense.vehicleName) · \(expense.date.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(Color.gbSecondaryText)
            }
            Spacer()
            Text(expense.cost.formatted(.currency(code: "CAD")))
                .font(.system(.subheadline, design: .monospaced, weight: .bold))
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    CostsTabView(context: SampleData.previewContainer.mainContext)
        .modelContainer(SampleData.previewContainer)
}
