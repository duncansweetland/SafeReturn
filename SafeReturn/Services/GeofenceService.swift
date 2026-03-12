// GeofenceService.swift
// SR-1 — Geofence Engine
//
// Two-stage polygon geofence approach (TRD Section 5.1):
//   Stage 1 — CLMonitor circular wake trigger (200m radius outer circle)
//   Stage 2 — In-process ray-casting polygon hit-test once awake
//
// iOS 18 Note: CLServiceSession is required from iOS 18 to maintain
// CLMonitor background delivery. See SR-14 (iOS 18 CLServiceSession migration).

import CoreLocation
import BackgroundTasks
import Combine

/// Singleton that owns all geofence monitoring logic.
final class GeofenceService: NSObject {

    static let shared = GeofenceService()

    // MARK: - Properties

    private var monitor: CLMonitor?
    private var locationManager: CLLocationManager?
    private var currentPolygon: [CLLocationCoordinate2D] = []
    private var safeLocationCenter: CLLocationCoordinate2D?
    private let wakeRadius: CLLocationDistance = 200 // metres (minimum reliable CLMonitor radius)

    // MARK: - Monitoring Lifecycle (SR-11, SR-12, SR-13)

    func startMonitoring() {
        guard let safeLocation = DataService.shared.fetchSafeLocation() else { return }
        currentPolygon = safeLocation.polygonCoordinates
        safeLocationCenter = safeLocation.centerCoordinate

        setupLocationManager()
        Task { await startCLMonitor() }
        startServiceSessionIfNeeded() // SR-14: iOS 18 CLServiceSession
    }

    /// Restores monitoring from persisted CoreData state — called on cold launch (SR-15).
    func restoreMonitoringIfNeeded() {
        restorePersistedGeofence()
    }

    func stopMonitoring() {
        Task { await tearDownCLMonitor() }
    }

    func updateSafeLocation(_ location: SafeLocation) {
        currentPolygon = location.polygonCoordinates
        safeLocationCenter = location.centerCoordinate
        stopMonitoring()
        startMonitoring()
    }

    // MARK: - CLMonitor (iOS 17+)

    @MainActor
    private func startCLMonitor() async {
        guard let center = safeLocationCenter else { return }
        monitor = CLMonitor("SafeReturnGeofenceMonitor")
        let condition = CLMonitor.CircularGeographicCondition(
            center: center,
            radius: wakeRadius
        )
        await monitor?.add(condition, identifier: "safehome-outer-circle")
        await processMonitorEvents()
    }

    @MainActor
    private func processMonitorEvents() async {
        guard let monitor else { return }
        for await event in await monitor.events {
            switch event.state {
            case .unsatisfied:
                // User has left the outer circle wake zone — run polygon hit-test
                handleOuterCircleExit(event: event)
            case .satisfied:
                // User has returned inside the outer circle
                break
            default:
                break
            }
        }
    }

    private func tearDownCLMonitor() async {
        guard let monitor else { return }
        await monitor.remove("safehome-outer-circle")
        self.monitor = nil
    }

    // MARK: - Stage 2: Ray-Casting Polygon Hit-Test (SR-13)
    // TRD Section 5.2 — called only after outer circle exit wakes the app.

    private func handleOuterCircleExit(event: CLMonitor.Event) {
        guard let lastLocation = locationManager?.location else { return }
        let coordinate = lastLocation.coordinate

        if !isCoordinateInsidePolygon(coordinate, polygon: currentPolygon) {
            // Confirmed outside polygon — create incident and fire alert
            let incident = DataService.shared.createIncident(triggerLocation: lastLocation)
            NotificationCenter.default.post(
                name: .geofenceExitDetected,
                object: incident
            )
        }
    }

    /// Ray-casting algorithm for point-in-polygon test.
    /// - Parameters:
    ///   - point: The coordinate to test.
    ///   - polygon: Ordered array of polygon vertex coordinates.
    /// - Returns: `true` if the point is inside the polygon.
    func isCoordinateInsidePolygon(
        _ point: CLLocationCoordinate2D,
        polygon: [CLLocationCoordinate2D]
    ) -> Bool {
        let n = polygon.count
        guard n >= 3 else { return false }
        var inside = false
        var j = n - 1
        for i in 0..<n {
            let xi = polygon[i].longitude, yi = polygon[i].latitude
            let xj = polygon[j].longitude, yj = polygon[j].latitude
            let intersects = ((yi > point.latitude) != (yj > point.latitude)) &&
                (point.longitude < (xj - xi) * (point.latitude - yi) / (yj - yi) + xi)
            if intersects { inside.toggle() }
            j = i
        }
        return inside
    }

    // MARK: - CLLocationManager Setup

    private func setupLocationManager() {
        locationManager = CLLocationManager()
        locationManager?.delegate = self
        locationManager?.desiredAccuracy = kCLLocationAccuracyBest
        locationManager?.allowsBackgroundLocationUpdates = true
        locationManager?.pausesLocationUpdatesAutomatically = false
        locationManager?.requestAlwaysAuthorization()
    }

    // MARK: - BGTask Handlers (SR-41, SR-42)

    func handleGeofenceRefreshTask(_ task: BGProcessingTask) {
        task.expirationHandler = { task.setTaskCompleted(success: false) }
        // Re-register CLMonitor conditions
        stopMonitoring()
        startMonitoring()
        task.setTaskCompleted(success: true)
        scheduleNextGeofenceRefresh()
    }

    func handleLocationHeartbeatTask(_ task: BGAppRefreshTask) {
        task.expirationHandler = { task.setTaskCompleted(success: false) }
        DataService.shared.logHeartbeat()
        task.setTaskCompleted(success: true)
        scheduleNextHeartbeat()
    }

    func refreshConditionsIfNeeded(completion: @escaping (Bool) -> Void) {
        stopMonitoring()
        startMonitoring()
        completion(true)
    }

    // MARK: - BGTask Scheduling

    private func scheduleNextGeofenceRefresh() {
        let request = BGProcessingTaskRequest(identifier: BGTaskIdentifiers.geofenceRefresh)
        request.requiresNetworkConnectivity = false
        request.requiresExternalPower = false
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60 * 8) // 8 hours
        try? BGTaskScheduler.shared.submit(request)
    }

    private func scheduleNextHeartbeat() {
        let request = BGAppRefreshTaskRequest(identifier: BGTaskIdentifiers.locationHeartbeat)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 15) // 15 minutes
        try? BGTaskScheduler.shared.submit(request)
    }
}

// MARK: - CLLocationManagerDelegate

extension GeofenceService: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways:
            startMonitoring()
        case .denied, .restricted:
            NotificationCenter.default.post(name: .locationPermissionDenied, object: nil)
        default:
            break
        }
    }
}

extension Notification.Name {
    static let geofenceExitDetected   = Notification.Name("geofenceExitDetected")
    static let locationPermissionDenied = Notification.Name("locationPermissionDenied")
}
