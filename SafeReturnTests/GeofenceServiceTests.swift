// GeofenceServiceTests.swift
// SR-10 — Testing & QA (SR-56)
//
// Unit tests for GeofenceService ray-casting polygon hit-test.
// These tests do NOT require a physical device or CLLocationManager.

import XCTest
import CoreLocation
@testable import SafeReturn

final class GeofenceServiceTests: XCTestCase {

    private let service = GeofenceService.shared

    // MARK: - Ray-Casting Tests (SR-13)

    /// A point clearly inside a simple square polygon should return true.
    func testPointInsideSquarePolygon() {
        let polygon = squarePolygon(centre: CLLocationCoordinate2D(latitude: 51.5, longitude: -0.1), side: 0.01)
        let point = CLLocationCoordinate2D(latitude: 51.5, longitude: -0.1) // dead centre
        XCTAssertTrue(service.isCoordinateInsidePolygon(point, polygon: polygon))
    }

    /// A point clearly outside the polygon should return false.
    func testPointOutsideSquarePolygon() {
        let polygon = squarePolygon(centre: CLLocationCoordinate2D(latitude: 51.5, longitude: -0.1), side: 0.01)
        let point = CLLocationCoordinate2D(latitude: 51.6, longitude: -0.1) // far north
        XCTAssertFalse(service.isCoordinateInsidePolygon(point, polygon: polygon))
    }

    /// A point exactly on the polygon boundary is implementation-defined;
    /// test that it at least returns a Bool without crashing.
    func testPointOnBoundaryDoesNotCrash() {
        let polygon = squarePolygon(centre: CLLocationCoordinate2D(latitude: 51.5, longitude: -0.1), side: 0.01)
        let boundaryPoint = polygon[0] // vertex
        _ = service.isCoordinateInsidePolygon(boundaryPoint, polygon: polygon)
    }

    /// Degenerate case: fewer than 3 vertices should return false.
    func testDegeneratePolygonReturnsFalse() {
        let twoPoints = [
            CLLocationCoordinate2D(latitude: 51.5, longitude: -0.1),
            CLLocationCoordinate2D(latitude: 51.6, longitude: -0.1)
        ]
        let point = CLLocationCoordinate2D(latitude: 51.55, longitude: -0.1)
        XCTAssertFalse(service.isCoordinateInsidePolygon(point, polygon: twoPoints))
    }

    // MARK: - Helpers

    private func squarePolygon(centre: CLLocationCoordinate2D, side: Double) -> [CLLocationCoordinate2D] {
        let half = side / 2
        return [
            CLLocationCoordinate2D(latitude: centre.latitude - half, longitude: centre.longitude - half),
            CLLocationCoordinate2D(latitude: centre.latitude - half, longitude: centre.longitude + half),
            CLLocationCoordinate2D(latitude: centre.latitude + half, longitude: centre.longitude + half),
            CLLocationCoordinate2D(latitude: centre.latitude + half, longitude: centre.longitude - half),
        ]
    }
}
