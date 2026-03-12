// GeofenceViewModel.swift
// SR-1 — Geofence Engine | SR-6 — Caregiver Admin UI

import Foundation
import CoreLocation
import Combine
import MapKit

@MainActor
final class GeofenceViewModel: ObservableObject {

    @Published var safeLocation: SafeLocation?
    @Published var polygonOverlay: MKPolygon?
    @Published var isMonitoringActive: Bool = false
    @Published var permissionDenied: Bool = false

    private let geofenceService: GeofenceService
    private var cancellables = Set<AnyCancellable>()

    init(geofenceService: GeofenceService = .shared) {
        self.geofenceService = geofenceService
        loadSafeLocation()
        observePermissions()
    }

    func loadSafeLocation() {
        safeLocation = DataService.shared.fetchSafeLocation()
        if let location = safeLocation {
            let coords = location.polygonCoordinates
            polygonOverlay = MKPolygon(coordinates: coords, count: coords.count)
        }
    }

    func saveSafeLocation(center: CLLocationCoordinate2D, name: String) {
        // TODO SR-34: Persist to CoreData and refresh CLMonitor via GeofenceCoordinator
    }

    private func observePermissions() {
        NotificationCenter.default
            .publisher(for: .locationPermissionDenied)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.permissionDenied = true }
            .store(in: &cancellables)
    }
}
