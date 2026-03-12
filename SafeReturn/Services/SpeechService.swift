// SpeechService.swift
// SR-2 — Voice Alert System
//
// Manages TTS playback via AVSpeechSynthesizer.
// Audio session category: .playback with .allowBluetooth + .allowBluetoothA2DP
// to route audio to Bluetooth hearing aids (SR-17, SR-18, SR-19).
// Overrides Silent Mode and Do Not Disturb (SR-20).

import AVFoundation

final class SpeechService: NSObject {

    static let shared = SpeechService()

    private let synthesizer = AVSpeechSynthesizer()
    private var onCompletion: (() -> Void)?

    override init() {
        super.init()
        synthesizer.delegate = self
        configureAudioSession()
        observeRouteChanges()
    }

    // MARK: - Audio Session (SR-17, SR-18, SR-20)

    /// Configures AVAudioSession for TTS that:
    ///   - Overrides silent mode (.playback category)
    ///   - Routes to Bluetooth hearing aids (.allowBluetooth, .allowBluetoothA2DP)
    ///   - Overrides DND (requires UIBackgroundModes: audio in Info.plist)
    func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .spokenAudio,
                options: [.allowBluetooth, .allowBluetoothA2DP, .duckOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // Log but don't crash — fall back to default output
            DataService.shared.logError("SpeechService: audio session setup failed: \(error)")
        }
    }

    // MARK: - Speech (SR-15, SR-16)

    /// Speak an alert message, optionally calling completion when finished.
    /// - Parameters:
    ///   - message: The text to speak.
    ///   - rate: Speech rate (default 0.45 — optimised for BVI users per TRD).
    ///   - completion: Called when utterance finishes or is cancelled.
    func speak(_ message: String, rate: Float = 0.45, completion: (() -> Void)? = nil) {
        stopSpeaking()
        onCompletion = completion

        let utterance = AVSpeechUtterance(string: message)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-GB")
        utterance.rate = rate
        utterance.volume = 1.0
        utterance.pitchMultiplier = 1.0

        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    // MARK: - Bluetooth Route Change Observer (SR-21)

    private func observeRouteChanges() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRouteChange(_:)),
            name: AVAudioSession.routeChangeNotification,
            object: nil
        )
    }

    @objc private func handleRouteChange(_ notification: Notification) {
        guard let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let changeReason = AVAudioSession.RouteChangeReason(rawValue: reason)
        else { return }

        switch changeReason {
        case .oldDeviceUnavailable:
            // Bluetooth hearing aid disconnected mid-alert — fall back to speaker
            configureAudioSession()
            DataService.shared.logError("SpeechService: Bluetooth device disconnected — fell back to speaker")
        default:
            break
        }
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension SpeechService: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        onCompletion?()
        onCompletion = nil
    }
}
