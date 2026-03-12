// SafeReturnApp.swift
// SR-9 — Onboarding & Accessibility
// Entry point. Boots AppCoordinator and requests required permissions.

import SwiftUI

@main
struct SafeReturnApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    private let appCoordinator = AppCoordinator()

    var body: some Scene {
        WindowGroup {
            CoordinatorView(coordinator: appCoordinator)
                .onAppear {
                    appCoordinator.start()
                }
        }
    }
}
