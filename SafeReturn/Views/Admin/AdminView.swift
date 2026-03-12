// AdminView.swift
// SR-6 — Caregiver Admin UI

import SwiftUI

struct AdminView: View {

    @StateObject private var viewModel = AdminViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section("Monitoring") {
                    Toggle("Active", isOn: $viewModel.isMonitoringEnabled)
                        .onChange(of: viewModel.isMonitoringEnabled) { _, _ in
                            viewModel.toggleMonitoring()
                        }
                        .accessibilityLabel(viewModel.isMonitoringEnabled ? "Monitoring active" : "Monitoring inactive")
                }

                Section("Setup") {
                    NavigationLink("Safe Location") {
                        // TODO SR-34: SafeLocationSetupView
                        Text("Safe Location Setup")
                    }
                    NavigationLink("Time Windows") {
                        // TODO SR-36: TimeWindowView
                        Text("Time Window Setup")
                    }
                    NavigationLink("Emergency Contacts") {
                        // TODO SR-37: ContactManagementView
                        Text("Contact Management")
                    }
                }

                Section("History") {
                    NavigationLink("Incident Log") {
                        // TODO SR-39: IncidentLogView
                        Text("Incident Log")
                    }
                }

                Section("Settings") {
                    NavigationLink("App Settings") {
                        // TODO SR-38: PINSettingsView, BT hearing aid test, satellite toggle
                        Text("Settings")
                    }
                }
            }
            .navigationTitle("SafeReturn")
            .onAppear { viewModel.loadData() }
        }
    }
}
