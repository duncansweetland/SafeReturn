// SafeLocation+Extension.swift
// SR-1 — Geofence Engine
// Convenience extension on the SafeLocation CoreData entity.

import CoreLocation

extension SafeLocation {

    /// Decoded polygon vertices from stored JSON data.
    var polygonCoordinates: [CLLocationCoordinate2D] {
        guard let data = polygonData,
              let coords = try? JSONDecoder().decode([[Double]].self, from: data)
        else { return [] }
        return coords.compactMap { pair in
            guard pair.count == 2 else { return nil }
            return CLLocationCoordinate2D(latitude: pair[0], longitude: pair[1])
        }
    }

    /// Geographic centre of the polygon (used as CLMonitor circular wake trigger centre).
    var centerCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: centerLatitude, longitude: centerLongitude)
    }

    /// Encode and store polygon coordinates as JSON data.
    func setPolygon(_ coordinates: [CLLocationCoordinate2D]) {
        let pairs = coordinates.map { [$0.latitude, $0.longitude] }
        polygonData = try? JSONEncoder().encode(pairs)
        if !coordinates.isEmpty {
            centerLatitude  = coordinates.reduce(0) { $0 + $1.latitude  } / Double(coordinates.count)
            centerLongitude = coordinates.reduce(0) { $0 + $1.longitude } / Double(coordinates.count)
        }
    }
}
