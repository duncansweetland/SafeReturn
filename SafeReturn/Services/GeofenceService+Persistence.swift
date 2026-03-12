// GeofenceService+Persistence.swift
// SR-15 — Geofence persistence across app restart
//
// Ensures CLMonitor conditions are re-registered after:
//   - Cold launch (app killed by OS)
//   - App update
//   - Device restart
//
// Strategy: on every launch, DataService checks for a saved SafeLocation
// and GeofenceService re-registers the outer circle condition immediately.
// The BGProcessingTask (SR-41) provides a nightly refresh as backup.

import CoreLocation
import Foundation

extension GeofenceService {

    /// Re-registers CLMonitor conditions from persisted CoreData state.
    /// Called on cold launch by AppDelegate and after every BGProcessingTask refresh.
    func restorePersistedGeofence() {
        guard let savedLocation = DataService.shared.fetchSafeLocation() else {
            DataService.shared.logError("GeofenceService: No persisted safe location found — monitoring not started")
            return
        }

        // Restore in-memory polygon from CoreData
        currentPolygon = savedLocation.polygonCoordinates
        safeLocationCenter = savedLocation.centerCoordinate

        // Re-register CLMonitor outer circle condition
        Task { await startCLMonitor() }

        // Start iOS 18 CLServiceSession if needed
        startServiceSessionIfNeeded()

        DataService.shared.logError("GeofenceService: Restored geofence for '\(savedLocation.name ?? "unknown")' at \(savedLocation.centerLatitude), \(savedLocation.centerLongitude)")
    }

    /// Verifies that persisted geofence data matches the active CLMonitor condition.
    /// Returns false if they are out of sync (e.g. after data migration).
    func isGeofenceSyncedWithPersistence() -> Bool {
        guard let saved = DataService.shared.fetchSafeLocation() else { return false }
        guard let activeCenter = safeLocationCenter else { return false }
        let savedCenter = saved.centerCoordinate
        let tolerance = 0.00001 // ~1 metre
        return abs(activeCenter.latitude  - savedCenter.latitude)  < tolerance &&
               abs(activeCenter.longitude - savedCenter.longitude) < tolerance
    }
}

// MARK: - DataService extension for SafeLocation persistence

extension DataService {

    /// Saves or updates the single SafeLocation record in CoreData.
    func saveSafeLocation(
        coordinate: CLLocationCoordinate2D,
        radiusMetres: Double,
        polygon: [CLLocationCoordinate2D],
        name: String
    ) {
        context.perform {
            // Fetch existing or create new
            let request: NSFetchRequest<SafeLocation> = SafeLocation.fetchRequest()
            let location = (try? self.context.fetch(request).first) ?? SafeLocation(context: self.context)

            location.id = location.id ?? UUID()
            location.name = name
            location.centerLatitude  = coordinate.latitude
            location.centerLongitude = coordinate.longitude
            location.radiusMetres    = radiusMetres
            location.createdAt       = location.createdAt ?? Date()
            location.updatedAt       = Date()
            location.setPolygon(polygon)

            try? self.context.save()

            // Notify GeofenceService to refresh CLMonitor with new boundary
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .safeLocationUpdated,
                    object: location
                )
            }
        }
    }
}

extension Notification.Name {
    static let safeLocationUpdated = Notification.Name("safeLocationUpdated")
}
