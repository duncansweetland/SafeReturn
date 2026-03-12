// AlertViewModel.swift
// SR-2 — Voice Alert System | SR-3 — Gesture Detection
//
// Drives the AlertView. Owns the voice prompt sequence and gesture listening loop.

import Foundation
import Combine

@MainActor
final class AlertViewModel: ObservableObject {

    enum AlertState {
        case initialising
        case speakingAlert
        case listeningForGesture
        case navigating
        case resolved
        case escalated
    }

    @Published var state: AlertState = .initialising
    @Published var currentInstruction: String = ""

    private let incident: IncidentLog
    private let speechService: SpeechService
    private let gestureService: GestureService
    private let notificationService: NotificationService
    private var cancellables = Set<AnyCancellable>()

    init(
        incident: IncidentLog,
        speechService: SpeechService = .shared,
        gestureService: GestureService = .shared,
        notificationService: NotificationService = .shared
    ) {
        self.incident = incident
        self.speechService = speechService
        self.gestureService = gestureService
        self.notificationService = notificationService
    }

    func startAlertSequence() {
        state = .speakingAlert
        let message = "You have left your safe area. Take two steps forward to continue, or turn around to return home."
        currentInstruction = message
        speechService.speak(message) { [weak self] in
            self?.beginGestureListening()
        }

        // Fire SMS and call notifications immediately
        if let contact = DataService.shared.fetchPrimaryContact() {
            notificationService.sendSMSAlert(incident: incident, contact: contact)
        }
    }

    private func beginGestureListening() {
        state = .listeningForGesture
        gestureService.gesturePublisher
            .receive(on: DispatchQueue.main)
            .first()
            .sink { [weak self] result in
                self?.handleGestureResult(result)
            }
            .store(in: &cancellables)
        gestureService.startListening()
    }

    private func handleGestureResult(_ result: GestureService.GestureResult) {
        switch result {
        case .recognised(.twoStepsForward):
            state = .navigating
            speechService.speak("Navigating you home. Follow the instructions.")
        case .recognised(.turnAround):
            state = .resolved
            speechService.speak("Good. You are heading back to your safe area.")
        case .timeout, .insufficientConfidence:
            // No gesture detected — escalate
            state = .escalated
            speechService.speak("No response detected. Alerting your emergency contact.")
            notificationService.escalateIfNeeded(incident: incident)
        }
    }
}
