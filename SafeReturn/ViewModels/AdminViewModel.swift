// AdminViewModel.swift
// SR-6 — Caregiver Admin UI

import Foundation
import Combine

@MainActor
final class AdminViewModel: ObservableObject {

    @Published var emergencyContacts: [EmergencyContact] = []
    @Published var incidentLogs: [IncidentLog] = []
    @Published var isMonitoringEnabled: Bool = false

    func loadData() {
        // TODO SR-37, SR-39: Load contacts and incident logs from DataService
    }

    func toggleMonitoring() {
        isMonitoringEnabled.toggle()
        // TODO SR-6: Persist preference and start/stop GeofenceService accordingly
    }
}
