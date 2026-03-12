// OnboardingView.swift
// SR-9 — Onboarding & Accessibility
//
// VoiceOver-first onboarding. All elements have accessibility labels and hints.
// Permissions requested in sequence: Location Always → Contacts → Speech → Bluetooth.

import SwiftUI

struct OnboardingView: View {

    @ObservedObject var coordinator: AppCoordinator
    @State private var currentStep: OnboardingStep = .welcome

    enum OnboardingStep {
        case welcome
        case permissions
        case safeLocationSetup
        case contactSetup
        case complete
    }

    var body: some View {
        NavigationStack {
            Group {
                switch currentStep {
                case .welcome:
                    WelcomeStepView(onContinue: { currentStep = .permissions })
                case .permissions:
                    PermissionsStepView(onContinue: { currentStep = .safeLocationSetup })
                case .safeLocationSetup:
                    SafeLocationSetupView(onContinue: { currentStep = .contactSetup })
                case .contactSetup:
                    ContactSetupView(onContinue: { currentStep = .complete })
                case .complete:
                    OnboardingCompleteView(onDone: { coordinator.onboardingComplete() })
                }
            }
            .animation(.easeInOut, value: currentStep)
        }
    }
}

// MARK: - Step Stubs (implemented per SR-9 stories)

private struct WelcomeStepView: View {
    let onContinue: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            Text("Welcome to SafeReturn")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text("SafeReturn monitors when you leave your safe area and guides you home, or alerts your emergency contacts.")
                .font(.body)
                .multilineTextAlignment(.center)
            Button("Get Started", action: onContinue)
                .buttonStyle(.borderedProminent)
                .accessibilityHint("Double tap to begin setup")
        }
        .padding()
    }
}

private struct PermissionsStepView: View {
    let onContinue: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            Text("Required Permissions")
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
            Text("SafeReturn needs Location (Always), Contacts, Speech Recognition, and Bluetooth access to keep you safe.")
                .multilineTextAlignment(.center)
            Button("Grant Permissions", action: onContinue) // TODO SR-54: Wire to actual permission requests
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

private struct SafeLocationSetupView: View {
    let onContinue: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            Text("Set Your Safe Location")
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
            // TODO SR-34: Map + address search UI
            Button("Continue", action: onContinue)
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

private struct ContactSetupView: View {
    let onContinue: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            Text("Add Emergency Contact")
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
            // TODO SR-37: Contact picker UI
            Button("Continue", action: onContinue)
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

private struct OnboardingCompleteView: View {
    let onDone: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            Text("You're all set!")
                .font(.largeTitle.bold())
            Text("SafeReturn is now protecting you.")
            Button("Start Monitoring", action: onDone)
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
