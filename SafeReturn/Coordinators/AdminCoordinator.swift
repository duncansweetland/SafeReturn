// AdminCoordinator.swift
// SR-6 — Caregiver Admin UI
// Owns navigation within the caregiver admin settings section.

import Foundation
import SwiftUI

@MainActor
final class AdminCoordinator: ObservableObject {

    enum AdminRoute {
        case dashboard
        case safeLocationSetup
        case contactManagement
        case timeWindowSetup
        case incidentLog
        case settings
    }

    @Published var route: AdminRoute = .dashboard

    func navigate(to route: AdminRoute) {
        self.route = route
    }
}
