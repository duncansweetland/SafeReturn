# SafeReturn

iOS app that autonomously navigates blind and visually impaired people to a user-defined safe location when they leave a predefined geofence.

**Platform:** iOS 17+  **Language:** Swift 5.9  **Architecture:** MVVM-C

---

## Project Structure

```
SafeReturn/
├── App/                        Entry point, AppDelegate, BGTask registration
├── Coordinators/               AppCoordinator, GeofenceCoordinator, AdminCoordinator
├── Services/                   Core business logic (no UI dependencies)
│   ├── GeofenceService.swift   SR-1: Two-stage polygon geofence
│   ├── SpeechService.swift     SR-2: TTS + Bluetooth hearing aid routing
│   ├── GestureService.swift    SR-3: CMPedometer + CMMotionManager fusion
│   ├── RouteService.swift      SR-4: Google Maps + OSM + MapKit
│   ├── NotificationService.swift  SR-5: Twilio SMS + CallKit
│   ├── DataService.swift       SR-8: CoreData with file protection
│   └── KeychainService.swift   SR-8: Secure credential storage
├── ViewModels/                 MVVM ViewModels (ObservableObject)
├── Views/                      SwiftUI views
│   ├── Alert/                  SR-2: Geofence exit alert screen
│   ├── Admin/                  SR-6: Caregiver admin UI
│   └── Onboarding/             SR-9: VoiceOver-first onboarding
├── Models/
│   ├── CoreData/               SafeReturn.xcdatamodeld (create in Xcode)
│   └── Domain/                 CoreData entity extensions
├── Resources/                  Info.plist, Assets
SafeReturnTests/                Unit tests (XCTest)
SafeReturnUITests/              UI automation (XCUITest)
```

## JIRA Project

**Project:** SR — https://duncanrosssweetland.atlassian.net/jira/software/projects/SR

| Epic | Branch | Description |
|------|--------|-------------|
| SR-1 | feature/SR-1-geofence-engine | Polygon geofence, CLMonitor |
| SR-2 | feature/SR-2-voice-alert-system | TTS, Bluetooth audio routing |
| SR-3 | feature/SR-3-gesture-detection | Pedometer + magnetometer |
| SR-4 | feature/SR-4-routing-engine | Google Maps + OSM + MapKit |
| SR-5 | feature/SR-5-notifications-communications | Twilio, CallKit, Satellite SOS |
| SR-6 | feature/SR-6-caregiver-admin-ui | Caregiver settings screens |
| SR-7 | feature/SR-7-background-execution | BGTask, silent push |
| SR-8 | feature/SR-8-data-security | CoreData, Keychain, GDPR |
| SR-9 | feature/SR-9-onboarding-accessibility | VoiceOver onboarding |
| SR-10 | feature/SR-10-testing-qa | Unit, integration, UI tests |

## Setup

```bash
# 1. Clone
git clone https://github.com/duncansweetland/SafeReturn.git
cd SafeReturn

# 2. Open in Xcode — create SafeReturn.xcodeproj targeting the SafeReturn/ folder
# Set bundle ID: com.safeturn.app
# Set deployment target: iOS 17.0

# 3. Add credentials to Keychain (never in source code — ADR-002)
# These are set programmatically via KeychainService in the Settings screen

# 4. Resolve SPM dependencies
# File → Packages → Resolve Package Versions

# 5. Run SwiftLint (optional)
swiftlint lint
```

## Security

- All API credentials stored in iOS Keychain (`kSecAttrAccessibleAfterFirstUnlock`)
- CoreData store encrypted with `NSFileProtectionCompleteUnlessOpen`
- Twilio sandbox credentials only during development (ADR-002)
- See `KeychainService.swift` and `DataService.swift`

## Agentic Team

This project is delivered by an AI agent team. See `docs/SafeReturn_Agentic_Team.docx` for the full team design.

| Agent | Role |
|-------|------|
| PM Bot | PRD, acceptance criteria, release sign-off |
| Tech Lead Bot | Architecture, TRD, merge to production |
| Cyber Security Bot | Threat modelling, GDPR |
| Developer Bot | Swift implementation |
| QA Bot | Acceptance testing, defect reporting |
