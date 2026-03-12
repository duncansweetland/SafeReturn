// GeofenceCoordinator.swift
// SR-1 — Geofence Engine
// Owns geofence monitoring lifecycle; bridges GeofenceService events to the app.

import Foundation
import CoreLocation
import Combine

@MainActor
final class GeofenceCoordinator: ObservableObject {

    private let geofenceService: GeofenceService
    private var cancellables = Set<AnyCancellable>()

    init(geofenceService: GeofenceService = .shared) {
        self.geofenceService = geofenceService
    }

    /// Called by AppCoordinator once onboarding is complete.
    func startMonitoring() {
        geofenceService.startMonitoring()
    }

    /// Called when caregiver updates the safe location polygon.
    func updateSafeLocation(_ location: SafeLocation) {
        geofenceService.updateSafeLocation(location)
    }

    func stopMonitoring() {
        geofenceService.stopMonitoring()
    }
}
