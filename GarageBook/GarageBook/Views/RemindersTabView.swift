//
//  RemindersTabView.swift
//  GarageBook
//
//  Upcoming services, most urgent first, plus the notification permission.
//  The View shows state; the rules live in ReminderCalculator.
//

import SwiftUI
import SwiftData
import UserNotifications

@MainActor
struct RemindersTabView: View {
    @State private var vm: RemindersViewModel
    @Environment(\.openURL) private var openURL
    @State private var showingAdd = false

    init(context: ModelContext) {
        _vm = State(initialValue: RemindersViewModel(
            repo: SwiftDataServiceRecordRepository(context: context)
        ))
    }

    var body: some View {
        NavigationStack {
            List {
                if let message = vm.errorMessage {
                    Text(message).foregroundStyle(.red)
                        .listRowBackground(Color.clear)
                }
                if let message = vm.infoMessage {
                    Label(message, systemImage: "checkmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(Color.gbAccent)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                permissionBanner

                ForEach(vm.items) { item in
                    ReminderRowView(item: item)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .swipeActions(edge: .trailing) {
                            // Reminders from a service record are changed by editing that service.
                            if item.manualID != nil {
                                Button(role: .destructive) {
                                    vm.delete(item)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.gbBackground)
            .navigationTitle("Reminders")
            .overlay { emptyState }
            .sheet(isPresented: $showingAdd) {
                ReminderFormView(vehicles: vm.vehicles) { draft in
                    try vm.add(draft)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Label("Add reminder", systemImage: "plus")
                    }
                    .disabled(vm.vehicles.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            Task { await vm.sendTestNotification() }
                        } label: {
                            Label("Send test notification", systemImage: "bell.badge")
                        }
                    } label: {
                        Label("More", systemImage: "ellipsis.circle")
                    }
                }
            }
            .task { await vm.refresh() }   // runs every time the tab appears
        }
    }

    // MARK: - Pieces

    /// Asks for notification permission, or explains how to turn it back on.
    @ViewBuilder
    private var permissionBanner: some View {
        switch vm.permission {
        case .notDetermined:
            banner(
                icon: "bell.badge.fill",
                title: "Get notified",
                message: "Turn on notifications to be reminded on the day a service is due.",
                buttonTitle: "Turn on"
            ) {
                Task { await vm.enableNotifications() }
            }
        case .denied:
            banner(
                icon: "bell.slash.fill",
                title: "Notifications are off",
                message: "You will still see reminders here, but GarageBook can't notify you.",
                buttonTitle: "Open Settings"
            ) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
        default:
            EmptyView()
        }
    }

    private func banner(icon: String, title: String, message: String,
                        buttonTitle: String, action: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.gbAccent)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.gbHeadline)
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Color.gbSecondaryText)
                Button(buttonTitle, action: action)
                    .buttonStyle(.borderedProminent)
                    .tint(Color.gbAccent)
                    .foregroundStyle(Color.gbOnAccent)
                    .controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gbCard(padding: 14)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
    }

    @ViewBuilder
    private var emptyState: some View {
        if vm.items.isEmpty && vm.errorMessage == nil {
            ContentUnavailableView(
                "No reminders",
                systemImage: "bell",
                description: Text("Tap + to add one, or turn on \"Remind by date\" or \"Remind by mileage\" when you log a service.")
            )
        }
    }
}

#Preview {
    RemindersTabView(context: SampleData.previewContainer.mainContext)
        .modelContainer(SampleData.previewContainer)
}
