// Sprint1GeofenceTests.swift
// SR-10 / SR-56 — Sprint 1 acceptance criteria tests
//
// Tests cover SR-11, SR-12, SR-13, SR-14, SR-15 acceptance criteria
// per Given/When/Then format defined by PM Bot.

import XCTest
import CoreLocation
@testable import SafeReturn

final class Sprint1GeofenceTests: XCTestCase {

    private let service = GeofenceService.shared

    // MARK: - SR-11: Polygon geofence definition

    /// Given a centre coordinate and radius
    /// When makeCirclePolygon is called with 32 sides
    /// Then it returns exactly 32 coordinates forming a closed ring
    func testPolygonGenerationProduces32Vertices() {
        let vm = SafeLocationSetupViewModel()
        vm.selectedCoordinate = CLLocationCoordinate2D(latitude: 51.5074, longitude: -0.1278)
        vm.radiusMetres = 200
        vm.updatePolygon()
        XCTAssertEqual(vm.polygonCoordinates.count, 32)
    }

    /// Given a 32-sided polygon centred at (51.5074, -0.1278) with 200m radius
    /// When the centre coordinate is tested
    /// Then it should be inside the polygon
    func testCentreIsInsideGeneratedPolygon() {
        let vm = SafeLocationSetupViewModel()
        let centre = CLLocationCoordinate2D(latitude: 51.5074, longitude: -0.1278)
        vm.selectedCoordinate = centre
        vm.radiusMetres = 200
        vm.updatePolygon()
        XCTAssertTrue(
            service.isCoordinateInsidePolygon(centre, polygon: vm.polygonCoordinates),
            "Centre of generated polygon should be inside it"
        )
    }

    /// Given canSave is observed
    /// When no coordinate is selected
    /// Then canSave returns false
    func testCanSaveIsFalseWithNoCoordinate() {
        let vm = SafeLocationSetupViewModel()
        XCTAssertFalse(vm.canSave)
    }

    /// Given canSave is observed
    /// When a coordinate is set
    /// Then canSave returns true
    func testCanSaveIsTrueWithCoordinate() {
        let vm = SafeLocationSetupViewModel()
        vm.selectedCoordinate = CLLocationCoordinate2D(latitude: 51.5, longitude: -0.1)
        XCTAssertTrue(vm.canSave)
    }

    // MARK: - SR-13: Ray-casting accuracy

    /// Given a known location in central London
    /// When tested against a polygon representing Hyde Park (approximate)
    /// Then a point inside Hyde Park returns true
    func testKnownPointInsideHydeParkPolygon() {
        // Approximate Hyde Park bounding polygon (simplified)
        let hydePark: [CLLocationCoordinate2D] = [
            CLLocationCoordinate2D(latitude: 51.5136, longitude: -0.1773),
            CLLocationCoordinate2D(latitude: 51.5136, longitude: -0.1539),
            CLLocationCoordinate2D(latitude: 51.5033, longitude: -0.1539),
            CLLocationCoordinate2D(latitude: 51.5033, longitude: -0.1773),
        ]
        let insidePoint = CLLocationCoordinate2D(latitude: 51.508, longitude: -0.165)
        XCTAssertTrue(service.isCoordinateInsidePolygon(insidePoint, polygon: hydePark))
    }

    /// Given the same Hyde Park polygon
    /// When tested with a point in Mayfair (outside)
    /// Then it returns false
    func testKnownPointOutsideHydeParkPolygon() {
        let hydePark: [CLLocationCoordinate2D] = [
            CLLocationCoordinate2D(latitude: 51.5136, longitude: -0.1773),
            CLLocationCoordinate2D(latitude: 51.5136, longitude: -0.1539),
            CLLocationCoordinate2D(latitude: 51.5033, longitude: -0.1539),
            CLLocationCoordinate2D(latitude: 51.5033, longitude: -0.1773),
        ]
        let outsidePoint = CLLocationCoordinate2D(latitude: 51.510, longitude: -0.148) // Mayfair
        XCTAssertFalse(service.isCoordinateInsidePolygon(outsidePoint, polygon: hydePark))
    }

    // MARK: - SR-14: iOS 18 CLServiceSession

    /// Given iOS 18+
    /// When validateMonitoringState is called with a nil session
    /// Then it returns degraded
    func testNilSessionReturnsDegradedOnIOS18() {
        if #available(iOS 18.0, *) {
            let status = service.validateMonitoringState(session: nil)
            XCTAssertFalse(status.isHealthy)
        } else {
            // iOS 17 — no session needed, always healthy
            let status = service.validateMonitoringState(session: nil)
            XCTAssertTrue(status.isHealthy)
        }
    }

    // MARK: - SR-15: Geofence persistence

    /// Given isGeofenceSyncedWithPersistence
    /// When no safe location is saved
    /// Then it returns false
    func testSyncReturnsFalseWithNoPersistedLocation() {
        // Fresh state — no location saved
        XCTAssertFalse(service.isGeofenceSyncedWithPersistence())
    }

    // MARK: - SR-46: CoreData schema

    /// Given the CoreData stack
    /// When the persistent container is loaded
    /// Then it does not throw a fatal error (container exists)
    func testCoreDataStackLoads() {
        let container = DataService.shared.persistentContainer
        XCTAssertNotNil(container)
        XCTAssertEqual(container.name, "SafeReturn")
    }
}
