import SwiftUI
import MapKit

struct LocationPickerView: View {
    @Binding var locationName: String
    @Binding var latitude: Double
    @Binding var longitude: Double
    var onContinue: () -> Void

    @State private var searchText = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var isSearching = false
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var hasSetInitialMap = false
    @Environment(\.locationManager) private var locationManager

    private var hasLocation: Bool {
        !locationName.isEmpty && (latitude != 0 || longitude != 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                Spacer().frame(height: 20)

                Text("Where is this view?")
                    .font(SeenicFont.display(28, weight: .medium))
                    .italic()
                    .foregroundStyle(.white)

                // Show current auto-detected location
                if hasLocation && searchText.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(SeenicColor.sage)
                        Text(locationName)
                            .font(SeenicFont.body(14, weight: .medium))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("Auto-detected")
                            .font(SeenicFont.body(11))
                            .foregroundStyle(.white.opacity(0.3))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.sm)
                            .fill(SeenicColor.sage.opacity(0.15))
                            .overlay(
                                RoundedRectangle(cornerRadius: SeenicRadius.sm)
                                    .stroke(SeenicColor.sage.opacity(0.3), lineWidth: 1)
                            )
                    )
                }

                // Search to change location
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.white.opacity(0.4))
                    TextField(hasLocation ? "Change location..." : "Search for a place...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(SeenicFont.body(16))
                        .foregroundStyle(.white)
                        .textInputAutocapitalization(.never)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .fill(.white.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .stroke(.white.opacity(0.1), lineWidth: 1)
                        )
                )

                // Use current location button (if no auto-fill yet)
                if !hasLocation {
                    Button {
                        useCurrentLocation()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 14))
                            Text("Use Current Location")
                                .font(SeenicFont.body(14, weight: .medium))
                        }
                        .foregroundStyle(SeenicColor.golden)
                    }
                }
            }
            .padding(.horizontal, 28)

            // Search results
            if !searchResults.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(searchResults, id: \.self) { item in
                            Button {
                                selectMapItem(item)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "mappin.circle.fill")
                                        .foregroundStyle(SeenicColor.golden)
                                        .font(.system(size: 20))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.name ?? "Unknown")
                                            .font(SeenicFont.body(15, weight: .medium))
                                            .foregroundStyle(.white)
                                        if let locality = item.placemark.locality,
                                           let admin = item.placemark.administrativeArea {
                                            Text("\(locality), \(admin)")
                                                .font(SeenicFont.body(13))
                                                .foregroundStyle(.white.opacity(0.4))
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(.horizontal, 28)
                                .padding(.vertical, 12)
                            }
                        }
                    }
                }
            } else if hasLocation {
                // Mini map showing selected location
                Map(position: $cameraPosition) {
                    Annotation("", coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude)) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(SeenicColor.golden)
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.md))
                .padding(.horizontal, 28)
                .padding(.top, 16)
                .onAppear {
                    if !hasSetInitialMap {
                        hasSetInitialMap = true
                        cameraPosition = .region(MKCoordinateRegion(
                            center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                        ))
                    }
                }

                Spacer()
            } else {
                Spacer()
            }

            // Continue button
            Button(action: onContinue) {
                Text("Continue")
                    .font(SeenicFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(hasLocation
                                  ? SeenicColor.goldenGradient
                                  : LinearGradient(colors: [.white.opacity(0.1), .white.opacity(0.1)], startPoint: .leading, endPoint: .trailing))
                    )
            }
            .disabled(!hasLocation)
            .padding(.horizontal, 28)
            .padding(.bottom, 40)
        }
        .onChange(of: searchText) { _, newValue in
            searchPlaces(query: newValue)
        }
    }

    private func useCurrentLocation() {
        guard let loc = locationManager.lastLocation else { return }
        latitude = loc.coordinate.latitude
        longitude = loc.coordinate.longitude
        cameraPosition = .region(MKCoordinateRegion(
            center: loc.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        ))
        CLGeocoder().reverseGeocodeLocation(loc) { placemarks, _ in
            if let placemark = placemarks?.first {
                let parts = [placemark.locality, placemark.administrativeArea].compactMap { $0 }
                locationName = parts.isEmpty ? "Current Location" : parts.joined(separator: ", ")
            }
        }
    }

    private func searchPlaces(query: String) {
        guard query.count >= 2 else {
            searchResults = []
            return
        }
        isSearching = true
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        MKLocalSearch(request: request).start { response, _ in
            searchResults = response?.mapItems ?? []
            isSearching = false
        }
    }

    private func selectMapItem(_ item: MKMapItem) {
        let coord = item.placemark.coordinate
        latitude = coord.latitude
        longitude = coord.longitude

        let parts = [item.placemark.locality, item.placemark.administrativeArea].compactMap { $0 }
        locationName = parts.isEmpty ? (item.name ?? "Unknown") : parts.joined(separator: ", ")

        searchText = ""
        searchResults = []
        hasSetInitialMap = true
        cameraPosition = .region(MKCoordinateRegion(
            center: coord,
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        ))
    }
}
