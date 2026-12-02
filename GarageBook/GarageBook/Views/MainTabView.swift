//
//  MainTabView.swift
//  GarageBook
//
//  The app's main navigation: one tab per feature.
//

import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TabView {
            VehicleListView(context: modelContext)
                .tabItem { Label("Garage", systemImage: "car.fill") }

            ServicesTabView(context: modelContext)
                .tabItem { Label("Services", systemImage: "wrench.and.screwdriver.fill") }

            CostsTabView(context: modelContext)
                .tabItem { Label("Costs", systemImage: "chart.bar.xaxis") }

            RemindersTabView(context: modelContext)
                .tabItem { Label("Reminders", systemImage: "bell.badge.fill") }
        }
        .tint(Color.gbAccent)
        .preferredColorScheme(.dark)
        .task {
            // Start of the app: show notifications while open, and re-schedule all reminders.
            NotificationService.shared.install()
            let vm = RemindersViewModel(repo: SwiftDataServiceRecordRepository(context: modelContext))
            await vm.refresh()
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(SampleData.previewContainer)
}
