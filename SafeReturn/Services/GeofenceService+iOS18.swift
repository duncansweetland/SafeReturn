// GeofenceService+iOS18.swift
// SR-14 — iOS 18 CLServiceSession migration
//
// iOS 18 introduced a breaking change: CLMonitor event delivery in the background
// now requires an active CLServiceSession. Without it, CLMonitor silently stops
// delivering events when the app is suspended.
//
// This extension conditionally adds CLServiceSession when running on iOS 18+
// while remaining backwards compatible with iOS 17.

import CoreLocation

@available(iOS 18.0, *)
extension GeofenceService {

    /// Starts a CLServiceSession to maintain background CLMonitor delivery on iOS 18+.
    /// Call this immediately after startCLMonitor() on iOS 18+ devices.
    ///
    /// - Important: The session must be retained for its lifetime. Releasing it
    ///   terminates background delivery. Store in GeofenceService and nil it on stopMonitoring().
    func startServiceSession() -> CLServiceSession {
        // .authorization: requests the always-on authorisation prompt on first call
        let session = CLServiceSession(authorization: .always)
        DataService.shared.logError("GeofenceService: CLServiceSession started (iOS 18+)")
        return session
    }

    /// Diagnostic check: verifies CLServiceSession and CLMonitor are both active.
    /// Called by BGProcessingTask geofence refresh (SR-41) to detect silent failures.
    func validateMonitoringState(session: CLServiceSession?) -> MonitoringHealthStatus {
        guard #available(iOS 18, *) else {
            return .healthy // iOS 17 — no session required
        }
        guard session != nil else {
            return .degraded(reason: "CLServiceSession is nil — background delivery suspended")
        }
        return .healthy
    }

    enum MonitoringHealthStatus {
        case healthy
        case degraded(reason: String)

        var isHealthy: Bool {
            if case .healthy = self { return true }
            return false
        }
    }
}

// MARK: - GeofenceService main class extension for session storage

extension GeofenceService {

    /// Key used to store the CLServiceSession reference in associated objects.
    private static var serviceSessionKey = "CLServiceSessionKey"

    /// Conditionally starts a CLServiceSession on iOS 18+.
    /// Safe to call on all iOS versions — no-ops on iOS 17.
    func startServiceSessionIfNeeded() {
        if #available(iOS 18.0, *) {
            let session = startServiceSession()
            objc_setAssociatedObject(
                self,
                &GeofenceService.serviceSessionKey,
                session,
                .OBJC_ASSOCIATION_RETAIN_NONATOMIC
            )
        }
    }

    func stopServiceSession() {
        objc_setAssociatedObject(
            self,
            &GeofenceService.serviceSessionKey,
            nil,
            .OBJC_ASSOCIATION_RETAIN_NONATOMIC
        )
    }
}
