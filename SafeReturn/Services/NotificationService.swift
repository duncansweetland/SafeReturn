// NotificationService.swift
// SR-5 — Notifications & Communications
//
// Handles: Twilio SMS (SR-30), CallKit automated call (SR-31),
//          what3words location encoding (SR-33),
//          notification preferences (SR-34).
//
// IMPORTANT: Twilio credentials must be stored in iOS Keychain (SR-50).
// Use sandbox credentials only during development (ADR-002).

import Foundation
import CallKit
import CoreLocation

final class NotificationService {

    static let shared = NotificationService()

    // MARK: - SMS via Twilio (SR-30)

    /// Sends an SMS alert to the primary emergency contact.
    /// Uses a background URLSession with a CoreData retry queue for resilience.
    func sendSMSAlert(incident: IncidentLog, contact: EmergencyContact) {
        guard let accountSID = KeychainService.shared.retrieve(key: .twilioAccountSID),
              let authToken  = KeychainService.shared.retrieve(key: .twilioAuthToken),
              let fromNumber = KeychainService.shared.retrieve(key: .twilioFromNumber)
        else {
            DataService.shared.logError("NotificationService: Twilio credentials missing from Keychain")
            return
        }

        let w3wLocation = what3wordsDescription(for: incident.triggerLocation)
        let body = """
        ALERT: \(incident.userProfile?.name ?? "Your person") has left their safe area.
        Location: \(w3wLocation)
        Time: \(incident.timestamp?.formatted() ?? "unknown")
        SafeReturn — tap to view incident log.
        """

        let smsRequest = TwilioSMSRequest(
            accountSID: accountSID,
            authToken: authToken,
            from: fromNumber,
            to: contact.phoneNumber ?? "",
            body: body
        )

        DataService.shared.enqueueSMSRequest(smsRequest) // queued with retry
    }

    // MARK: - Automated Call via CallKit (SR-31)

    func initiateEmergencyCall(to contact: EmergencyContact) {
        guard let phoneNumber = contact.phoneNumber,
              let handle = URL(string: "tel://\(phoneNumber.filter { $0.isNumber })")
        else { return }
        UIApplication.shared.open(handle)
    }

    // MARK: - what3words (SR-33)

    private func what3wordsDescription(for location: GPSTrace?) -> String {
        guard let lat = location?.latitude, let lon = location?.longitude else {
            return "location unavailable"
        }
        // TODO SR-33: Replace with what3words API call
        return "lat:\(String(format: "%.5f", lat)), lon:\(String(format: "%.5f", lon))"
    }

    // MARK: - Escalation (SR-32)

    /// Escalates to secondary contact if primary has not responded within `timeoutSeconds`.
    func escalateIfNeeded(incident: IncidentLog, timeoutSeconds: TimeInterval = 120) {
        Task {
            try? await Task.sleep(nanoseconds: UInt64(timeoutSeconds * 1_000_000_000))
            guard incident.status == "active",
                  let secondaryContact = DataService.shared.fetchSecondaryContact()
            else { return }
            sendSMSAlert(incident: incident, contact: secondaryContact)
            initiateEmergencyCall(to: secondaryContact)
        }
    }
}

// MARK: - Twilio Request Model

struct TwilioSMSRequest: Codable {
    let accountSID: String
    let authToken: String
    let from: String
    let to: String
    let body: String
}
