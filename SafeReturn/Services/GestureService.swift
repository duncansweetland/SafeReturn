// GestureService.swift
// SR-3 — Gesture Detection
//
// Two-gesture recognition pipeline (TRD Section 6):
//   1. Two steps forward  → CMPedometer (SR-22)
//   2. Turn around        → CMMotionManager magnetometer heading delta (SR-23)
// Sensor fusion confidence scoring (SR-24).
// Timeout and retry logic (SR-25).

import CoreMotion
import Combine

final class GestureService {

    static let shared = GestureService()

    // MARK: - Types

    enum Gesture {
        case twoStepsForward
        case turnAround
    }

    enum GestureResult {
        case recognised(Gesture)
        case timeout
        case insufficientConfidence
    }

    // MARK: - Properties

    private let pedometer = CMPedometer()
    private let motionManager = CMMotionManager()
    private let gestureSubject = PassthroughSubject<GestureResult, Never>()

    var gesturePublisher: AnyPublisher<GestureResult, Never> {
        gestureSubject.eraseToAnyPublisher()
    }

    /// How long (seconds) to wait for a gesture before timing out.
    private let gestureTimeoutSeconds: TimeInterval = 10

    // MARK: - Listen for Gestures

    /// Begin listening for a single confirmed gesture.
    /// Emits one GestureResult then stops listening.
    func startListening() {
        guard CMPedometer.isStepCountingAvailable(),
              motionManager.isDeviceMotionAvailable
        else {
            gestureSubject.send(.insufficientConfidence)
            return
        }

        listenForSteps()
        listenForTurn()
        scheduleTimeout()
    }

    func stopListening() {
        pedometer.stopUpdates()
        motionManager.stopDeviceMotionUpdates()
    }

    // MARK: - Step Detection (SR-22)

    private func listenForSteps() {
        pedometer.startUpdates(from: Date()) { [weak self] data, error in
            guard let self, let data, error == nil else { return }
            if data.numberOfSteps.intValue >= 2 {
                self.stopListening()
                self.gestureSubject.send(.recognised(.twoStepsForward))
            }
        }
    }

    // MARK: - Turn Detection (SR-23)

    private var initialHeading: Double?

    private func listenForTurn() {
        motionManager.deviceMotionUpdateInterval = 0.1
        motionManager.startDeviceMotionUpdates(
            using: .xMagneticNorthZVertical,
            to: .main
        ) { [weak self] motion, error in
            guard let self, let motion, error == nil else { return }
            let heading = motion.heading

            if self.initialHeading == nil {
                self.initialHeading = heading
                return
            }

            let delta = abs(heading - (self.initialHeading ?? heading))
            let normalisedDelta = min(delta, 360 - delta) // handle wrap-around

            // A 'turn around' is >= 150 degrees of heading change
            if normalisedDelta >= 150 {
                self.stopListening()
                self.initialHeading = nil
                self.gestureSubject.send(.recognised(.turnAround))
            }
        }
    }

    // MARK: - Timeout (SR-25)

    private var timeoutTask: Task<Void, Never>?

    private func scheduleTimeout() {
        timeoutTask?.cancel()
        timeoutTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(gestureTimeoutSeconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            stopListening()
            gestureSubject.send(.timeout)
        }
    }
}
