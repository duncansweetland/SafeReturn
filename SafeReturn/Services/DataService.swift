// DataService.swift
// SR-8 — Data & Security
//
// CoreData stack with NSFileProtectionCompleteUnlessOpen (SR-47).
// Single source of truth for all persistent state.
// All writes go through NSManagedObjectContext.perform (never synchronous main thread).

import CoreData
import Foundation

final class DataService {

    static let shared = DataService()

    // MARK: - CoreData Stack

    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "SafeReturn")

        // Apply file protection (SR-47)
        let storeURL = container.persistentStoreDescriptions.first?.url
        let options: [AnyHashable: Any] = [
            NSPersistentStoreFileProtectionKey: FileProtectionType.completeUnlessOpen
        ]
        container.persistentStoreDescriptions.first?.setOption(
            FileProtectionType.completeUnlessOpen as NSObject,
            forKey: NSPersistentStoreFileProtectionKey
        )

        container.loadPersistentStores { _, error in
            if let error {
                // In production, surface to user and offer data recovery
                fatalError("CoreData store failed to load: \(error)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        return container
    }()

    private var context: NSManagedObjectContext { persistentContainer.viewContext }

    // MARK: - Onboarding

    var isOnboardingComplete: Bool {
        fetchUserProfile() != nil
    }

    // MARK: - User Profile

    func fetchUserProfile() -> UserProfile? {
        let request: NSFetchRequest<UserProfile> = UserProfile.fetchRequest()
        return try? context.fetch(request).first
    }

    // MARK: - Safe Location

    func fetchSafeLocation() -> SafeLocation? {
        let request: NSFetchRequest<SafeLocation> = SafeLocation.fetchRequest()
        return try? context.fetch(request).first
    }

    // MARK: - Emergency Contacts

    func fetchPrimaryContact() -> EmergencyContact? {
        let request: NSFetchRequest<EmergencyContact> = EmergencyContact.fetchRequest()
        request.predicate = NSPredicate(format: "isPrimary == YES")
        return try? context.fetch(request).first
    }

    func fetchSecondaryContact() -> EmergencyContact? {
        let request: NSFetchRequest<EmergencyContact> = EmergencyContact.fetchRequest()
        request.predicate = NSPredicate(format: "isPrimary == NO")
        return try? context.fetch(request).first
    }

    // MARK: - Incidents

    func createIncident(triggerLocation: CLLocation) -> IncidentLog {
        var result: IncidentLog!
        context.performAndWait {
            let incident = IncidentLog(context: context)
            incident.id = UUID()
            incident.timestamp = Date()
            incident.status = "active"
            let trace = GPSTrace(context: context)
            trace.latitude = triggerLocation.coordinate.latitude
            trace.longitude = triggerLocation.coordinate.longitude
            trace.timestamp = Date()
            trace.accuracy = triggerLocation.horizontalAccuracy
            incident.triggerLocation = trace
            incident.userProfile = fetchUserProfile()
            try? context.save()
            result = incident
        }
        return result
    }

    func fetchActiveIncident(completion: @escaping (IncidentLog?) -> Void) {
        context.perform {
            let request: NSFetchRequest<IncidentLog> = IncidentLog.fetchRequest()
            request.predicate = NSPredicate(format: "status == 'active'")
            request.fetchLimit = 1
            completion(try? self.context.fetch(request).first)
        }
    }

    // MARK: - SMS Retry Queue (SR-30)

    func enqueueSMSRequest(_ request: TwilioSMSRequest) {
        // TODO SR-30: Persist to CoreData NotificationLog and dispatch via background URLSession
    }

    // MARK: - Heartbeat & Error Logging

    func logHeartbeat() {
        // TODO SR-42: Write heartbeat entry to IncidentLog or a dedicated HeartbeatLog entity
    }

    func logError(_ message: String) {
        #if DEBUG
        print("[SafeReturn Error] \(message)")
        #endif
        // TODO: Write to structured error log in CoreData
    }
}

// MARK: - CoreLocation import for incident creation
import CoreLocation
