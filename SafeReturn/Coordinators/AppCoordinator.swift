// AppCoordinator.swift
// SR-9 — Onboarding & Accessibility
// Root coordinator. Routes between Onboarding, Admin, and Alert flows.

import SwiftUI
import Combine

/// The top-level coordinator that owns navigation state for the entire app.
@MainActor
final class AppCoordinator: ObservableObject {

    enum Route {
        case onboarding
        case admin
        case alert(incident: IncidentLog)
    }

    @Published var currentRoute: Route = .onboarding

    private let geofenceCoordinator: GeofenceCoordinator
    private let adminCoordinator: AdminCoordinator
    private var cancellables = Set<AnyCancellable>()

    init() {
        self.geofenceCoordinator = GeofenceCoordinator()
        self.adminCoordinator = AdminCoordinator()
    }

    func start() {
        // Route to admin if onboarding is complete, otherwise show onboarding
        if DataService.shared.isOnboardingComplete {
            currentRoute = .admin
            geofenceCoordinator.startMonitoring()
        } else {
            currentRoute = .onboarding
        }

        // Listen for active incident recovery on relaunch (SR-44)
        NotificationCenter.default
            .publisher(for: .activeIncidentRecovered)
            .compactMap { $0.object as? IncidentLog }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] incident in
                self?.currentRoute = .alert(incident: incident)
            }
            .store(in: &cancellables)

        // Listen for new geofence exit events
        NotificationCenter.default
            .publisher(for: .geofenceExitDetected)
            .compactMap { $0.object as? IncidentLog }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] incident in
                self?.currentRoute = .alert(incident: incident)
            }
            .store(in: &cancellables)
    }

    func onboardingComplete() {
        currentRoute = .admin
        geofenceCoordinator.startMonitoring()
    }
}

// MARK: - Coordinator Root View

struct CoordinatorView: View {
    @ObservedObject var coordinator: AppCoordinator

    var body: some View {
        switch coordinator.currentRoute {
        case .onboarding:
            OnboardingView(coordinator: coordinator)
        case .admin:
            AdminView()
        case .alert(let incident):
            AlertView(incident: incident)
        }
    }
}
