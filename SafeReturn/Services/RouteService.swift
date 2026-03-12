// RouteService.swift
// SR-4 — Routing Engine
//
// Layered routing architecture (TRD Section 9.2 / ADR):
//   Primary:   Google Maps Routes API  (pedestrian, real-time, UK quality)
//   Enrichment: OSM Overpass API       (kerb-level accessibility data at setup time)
//   Display:   Apple MapKit            (offline tile rendering)
//
// Google Maps API key must be in iOS Keychain (SR-50, ADR-002).

import CoreLocation
import MapKit

final class RouteService {

    static let shared = RouteService()

    // MARK: - Types

    struct Route {
        let steps: [RouteStep]
        let totalDistanceMetres: Double
        let estimatedDurationSeconds: TimeInterval
    }

    struct RouteStep {
        let instruction: String      // Human-readable navigation instruction
        let coordinate: CLLocationCoordinate2D
        let distanceMetres: Double
        let hasKerbAtEnd: Bool       // From OSM Overpass enrichment
    }

    // MARK: - Route Calculation (SR-26)

    /// Calculate a pedestrian route from origin to the user's safe location.
    /// - Parameters:
    ///   - origin: Current user location.
    ///   - destination: Safe location coordinate.
    ///   - completion: Called with the calculated route or an error.
    func calculateRoute(
        from origin: CLLocationCoordinate2D,
        to destination: CLLocationCoordinate2D,
        completion: @escaping (Result<Route, Error>) -> Void
    ) {
        guard let apiKey = KeychainService.shared.retrieve(key: .googleMapsAPIKey) else {
            completion(.failure(RouteError.missingAPIKey))
            return
        }

        fetchGoogleMapsRoute(from: origin, to: destination, apiKey: apiKey) { [weak self] result in
            switch result {
            case .success(let steps):
                // Enrich with OSM kerb data (SR-27)
                self?.enrichWithKerbData(steps: steps) { enrichedSteps in
                    let route = Route(
                        steps: enrichedSteps,
                        totalDistanceMetres: enrichedSteps.reduce(0) { $0 + $1.distanceMetres },
                        estimatedDurationSeconds: Double(enrichedSteps.count) * 30
                    )
                    completion(.success(route))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    // MARK: - Google Maps Routes API (SR-26)

    private func fetchGoogleMapsRoute(
        from origin: CLLocationCoordinate2D,
        to destination: CLLocationCoordinate2D,
        apiKey: String,
        completion: @escaping (Result<[RouteStep], Error>) -> Void
    ) {
        // TODO SR-26: Implement Google Maps Routes API v2 call
        // POST https://routes.googleapis.com/directions/v2:computeRoutes
        // travelMode: WALK, routingPreference: TRAFFIC_UNAWARE
        // fieldMask: routes.legs.steps.navigationInstruction,routes.legs.steps.endLocation
        completion(.success([]))
    }

    // MARK: - OSM Overpass Kerb Enrichment (SR-27)

    private func enrichWithKerbData(
        steps: [RouteStep],
        completion: @escaping ([RouteStep]) -> Void
    ) {
        // TODO SR-27: Query OSM Overpass API for kerb nodes near each step endpoint
        // kerb=* tags: flush, lowered, raised, no — map to hasKerbAtEnd
        completion(steps)
    }

    // MARK: - Route Recalculation (SR-29)

    func recalculateIfDeviated(
        currentLocation: CLLocationCoordinate2D,
        currentRoute: Route,
        destination: CLLocationCoordinate2D,
        deviationThresholdMetres: Double = 25,
        completion: @escaping (Route?) -> Void
    ) {
        let isDeviated = isLocationDeviatedFromRoute(
            location: currentLocation,
            route: currentRoute,
            thresholdMetres: deviationThresholdMetres
        )
        guard isDeviated else { completion(nil); return }
        calculateRoute(from: currentLocation, to: destination) { result in
            completion(try? result.get())
        }
    }

    private func isLocationDeviatedFromRoute(
        location: CLLocationCoordinate2D,
        route: Route,
        thresholdMetres: Double
    ) -> Bool {
        let userCL = CLLocation(latitude: location.latitude, longitude: location.longitude)
        return !route.steps.contains { step in
            let stepCL = CLLocation(latitude: step.coordinate.latitude, longitude: step.coordinate.longitude)
            return userCL.distance(from: stepCL) <= thresholdMetres
        }
    }

    // MARK: - Errors

    enum RouteError: LocalizedError {
        case missingAPIKey
        case networkError(Error)
        case noRouteFound

        var errorDescription: String? {
            switch self {
            case .missingAPIKey:   return "Google Maps API key not found in Keychain"
            case .networkError(let e): return "Network error: \(e.localizedDescription)"
            case .noRouteFound:   return "No pedestrian route found"
            }
        }
    }
}
