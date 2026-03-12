// AppDelegate.swift
// SR-7 — Background Execution
// Registers BGTaskScheduler tasks on launch and handles remote push wakes.

import UIKit
import BackgroundTasks
import CoreLocation

class AppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        registerBackgroundTasks()
        recoverActiveIncidentIfNeeded()
        return true
    }

    // MARK: - Background Tasks (SR-41, SR-42)

    private func registerBackgroundTasks() {
        // BGProcessingTask — nightly geofence condition refresh
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: BGTaskIdentifiers.geofenceRefresh,
            using: nil
        ) { task in
            GeofenceService.shared.handleGeofenceRefreshTask(task as! BGProcessingTask)
        }

        // BGAppRefreshTask — location heartbeat
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: BGTaskIdentifiers.locationHeartbeat,
            using: nil
        ) { task in
            GeofenceService.shared.handleLocationHeartbeatTask(task as! BGAppRefreshTask)
        }
    }

    // MARK: - Recovery (SR-44)

    private func recoverActiveIncidentIfNeeded() {
        // On cold launch, check for an unresolved active incident in CoreData
        // and resume the alert flow if found.
        DataService.shared.fetchActiveIncident { incident in
            guard let incident else { return }
            NotificationCenter.default.post(
                name: .activeIncidentRecovered,
                object: incident
            )
        }
    }

    // MARK: - Remote Push (SR-43)

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        // Silent push — wake app for geofence condition refresh
        GeofenceService.shared.refreshConditionsIfNeeded { success in
            completionHandler(success ? .newData : .failed)
        }
    }
}

// MARK: - Constants

enum BGTaskIdentifiers {
    static let geofenceRefresh  = "com.safeturn.geofence.refresh"
    static let locationHeartbeat = "com.safeturn.location.heartbeat"
}

extension Notification.Name {
    static let activeIncidentRecovered = Notification.Name("activeIncidentRecovered")
}
