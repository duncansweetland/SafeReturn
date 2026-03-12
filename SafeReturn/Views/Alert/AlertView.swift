// AlertView.swift
// SR-2 — Voice Alert | SR-3 — Gesture Detection | SR-9 — Accessibility
//
// Shown immediately when a geofence exit is confirmed.
// Designed for use without sight: large text, high contrast, full VoiceOver support.

import SwiftUI

struct AlertView: View {

    let incident: IncidentLog
    @StateObject private var viewModel: AlertViewModel

    init(incident: IncidentLog) {
        self.incident = incident
        _viewModel = StateObject(wrappedValue: AlertViewModel(incident: incident))
    }

    var body: some View {
        ZStack {
            Color.red.ignoresSafeArea()

            VStack(spacing: 32) {
                Text("⚠️")
                    .font(.system(size: 80))
                    .accessibilityHidden(true)

                Text("You have left\nyour safe area")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .accessibilityLabel("Alert: you have left your safe area")

                Text(viewModel.currentInstruction)
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .accessibilityLabel(viewModel.currentInstruction)

                if viewModel.state == .listeningForGesture {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(2)
                        .accessibilityLabel("Listening for gesture")
                }
            }
            .padding()
        }
        .onAppear {
            viewModel.startAlertSequence()
        }
    }
}
