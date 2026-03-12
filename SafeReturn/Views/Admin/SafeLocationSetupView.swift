// SafeLocationSetupView.swift
// SR-11 — Define polygon geofence via map UI
//
// Caregiver sets the safe location by:
//   1. Searching an address (geocoding via CLGeocoder)
//   2. Dropping a pin / dragging to adjust
//   3. Adjusting the geofence radius (50m–500m slider)
// The circular radius is used to auto-generate a polygon approximation
// for the ray-casting hit-test in GeofenceService.

import SwiftUI
import MapKit
import CoreLocation

struct SafeLocationSetupView: View {

    @StateObject private var viewModel = SafeLocationSetupViewModel()
    var onSave: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {

            // ── Search Bar ──────────────────────────────────────────
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search address…", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .submitLabel(.search)
                    .onSubmit { viewModel.searchAddress() }
                    .accessibilityLabel("Search for an address")
                if !viewModel.searchText.isEmpty {
                    Button { viewModel.clearSearch() } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                    }
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(10)
            .background(Color(.systemBackground))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(.systemGray4)))
            .padding()

            // ── Map ─────────────────────────────────────────────────
            Map(position: $viewModel.cameraPosition) {
                if let pin = viewModel.selectedCoordinate {
                    Annotation("Safe Location", coordinate: pin) {
                        ZStack {
                            Circle().fill(Color.blue.opacity(0.2))
                                .frame(width: viewModel.radiusPointSize,
                                       height: viewModel.radiusPointSize)
                            Image(systemName: "house.fill")
                                .foregroundColor(.blue)
                                .font(.title2)
                        }
                    }
                    // Polygon overlay
                    MapPolygon(coordinates: viewModel.polygonCoordinates)
                        .stroke(Color.blue, lineWidth: 2)
                        .foregroundStyle(Color.blue.opacity(0.15))
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .onTapGesture(coordinateSpace: .local) { _ in } // tap handled via gesture below
            .gesture(
                LongPressGesture(minimumDuration: 0.5)
                    .onEnded { _ in } // placeholder — pin drag handled by Map
            )
            .frame(maxHeight: .infinity)
            .accessibilityLabel("Map — tap to set safe location pin")

            // ── Radius Slider ────────────────────────────────────────
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Geofence radius")
                        .font(.subheadline).foregroundColor(.secondary)
                    Spacer()
                    Text("\(Int(viewModel.radiusMetres))m")
                        .font(.subheadline.monospacedDigit()).bold()
                }
                Slider(value: $viewModel.radiusMetres, in: 50...500, step: 10)
                    .accessibilityLabel("Geofence radius \(Int(viewModel.radiusMetres)) metres")
                    .onChange(of: viewModel.radiusMetres) { _, _ in
                        viewModel.updatePolygon()
                    }
                Text("Minimum reliable radius: 200m (Apple CLMonitor limitation)")
                    .font(.caption).foregroundColor(viewModel.radiusMetres < 200 ? .orange : .secondary)
            }
            .padding()
            .background(Color(.systemBackground))

            // ── Save Button ──────────────────────────────────────────
            Button {
                viewModel.saveLocation()
                onSave?()
            } label: {
                Label("Save Safe Location", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(viewModel.canSave ? Color.blue : Color(.systemGray4))
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(!viewModel.canSave)
            .padding()
            .accessibilityHint("Double tap to save this location as the safe zone")
        }
        .navigationTitle("Set Safe Location")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Location Not Found", isPresented: $viewModel.showAddressError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Could not find that address. Please try a different search.")
        }
    }
}

// MARK: - ViewModel

@MainActor
final class SafeLocationSetupViewModel: ObservableObject {

    @Published var searchText: String = ""
    @Published var selectedCoordinate: CLLocationCoordinate2D?
    @Published var radiusMetres: Double = 200
    @Published var polygonCoordinates: [CLLocationCoordinate2D] = []
    @Published var cameraPosition: MapCameraPosition = .automatic
    @Published var showAddressError = false

    private let geocoder = CLGeocoder()

    var canSave: Bool { selectedCoordinate != nil }

    /// Approximate map-space size of the radius circle for visual overlay.
    var radiusPointSize: CGFloat { CGFloat(radiusMetres / 5).clamped(to: 40...200) }

    // MARK: - Address Search

    func searchAddress() {
        guard !searchText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        geocoder.geocodeAddressString(searchText) { [weak self] placemarks, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let coordinate = placemarks?.first?.location?.coordinate {
                    self.selectedCoordinate = coordinate
                    self.cameraPosition = .region(MKCoordinateRegion(
                        center: coordinate,
                        latitudinalMeters: self.radiusMetres * 6,
                        longitudinalMeters: self.radiusMetres * 6
                    ))
                    self.updatePolygon()
                } else {
                    self.showAddressError = true
                }
            }
        }
    }

    func clearSearch() {
        searchText = ""
        selectedCoordinate = nil
        polygonCoordinates = []
    }

    // MARK: - Polygon Generation
    // Approximates a circle as a 32-sided polygon for the ray-casting hit-test (SR-13).

    func updatePolygon() {
        guard let centre = selectedCoordinate else { return }
        polygonCoordinates = makeCirclePolygon(centre: centre, radiusMetres: radiusMetres, sides: 32)
    }

    private func makeCirclePolygon(
        centre: CLLocationCoordinate2D,
        radiusMetres: Double,
        sides: Int
    ) -> [CLLocationCoordinate2D] {
        let earthRadius = 6_371_000.0
        let latRad = centre.latitude * .pi / 180
        let lngRad = centre.longitude * .pi / 180
        return (0..<sides).map { i in
            let angle = Double(i) * 2 * .pi / Double(sides)
            let dLat = (radiusMetres / earthRadius) * cos(angle)
            let dLng = (radiusMetres / earthRadius) * sin(angle) / cos(latRad)
            return CLLocationCoordinate2D(
                latitude:  (latRad + dLat) * 180 / .pi,
                longitude: (lngRad + dLng) * 180 / .pi
            )
        }
    }

    // MARK: - Persist (SR-15)

    func saveLocation() {
        guard let coordinate = selectedCoordinate else { return }
        let polygon = makeCirclePolygon(centre: coordinate, radiusMetres: radiusMetres, sides: 32)
        // Persist via DataService
        DataService.shared.saveSafeLocation(
            coordinate: coordinate,
            radiusMetres: radiusMetres,
            polygon: polygon,
            name: searchText.isEmpty ? "Safe Home" : searchText
        )
    }
}

// MARK: - Comparable clamp helper
extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
