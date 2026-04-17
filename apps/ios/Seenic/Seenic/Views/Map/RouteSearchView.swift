import SwiftUI
import MapKit

struct RouteSearchView: View {
    var onRouteFound: (MKRoute?, [Post], MKMapItem?) -> Void

    @State private var destination = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var selectedDestination: MKMapItem?
    @State private var stops: [MKMapItem] = []
    @State private var addingStopIndex: Int? = nil
    @State private var stopSearchText = ""
    @State private var stopSearchResults: [MKMapItem] = []
    @State private var isCalculating = false
    @State private var previewRoute: MKRoute?
    @State private var showSwipeBuilder = false
    @State private var corridorScenics: [Post] = []
    @FocusState private var isSearchFocused: Bool
    @FocusState private var isStopSearchFocused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locationManager) private var locationManager
    @Environment(\.services) private var services

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Plan Route")
                        .font(SeenicFont.display(24, weight: .medium))
                        .italic()
                        .foregroundStyle(SeenicColor.text)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(SeenicColor.textMuted)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(SeenicColor.mist.opacity(0.5)))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 12)

                ScrollView {
                    VStack(spacing: 12) {
                        // Route builder card
                        routeBuilderCard

                        // Search results (for destination or stop)
                        if addingStopIndex != nil && !stopSearchResults.isEmpty {
                            searchResultsList(results: stopSearchResults, isStop: true)
                        } else if !searchResults.isEmpty && selectedDestination == nil {
                            searchResultsList(results: searchResults, isStop: false)
                        }

                        // Route preview + config
                        if selectedDestination != nil && searchResults.isEmpty && addingStopIndex == nil {
                            routeConfigSection
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .background(SeenicColor.bg)
            .navigationBarHidden(true)
            .onChange(of: destination) { _, val in
                if selectedDestination == nil { searchPlaces(query: val) }
            }
            .onChange(of: stopSearchText) { _, val in
                searchPlaces(query: val, forStops: true)
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { isSearchFocused = true }
            }
            .fullScreenCover(isPresented: $showSwipeBuilder) {
                if let userLoc = locationManager.lastLocation, let dest = selectedDestination {
                    ScenicSwipeView(
                        allScenics: corridorScenics,
                        destination: dest,
                        originLocation: userLoc
                    ) { route, posts, mapItem in
                        onRouteFound(route, posts, mapItem)
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - Route Builder Card

    private var routeBuilderCard: some View {
        VStack(spacing: 0) {
            // Origin
            routeRow(
                color: SeenicColor.sage,
                label: "Current Location",
                isFixed: true
            )

            // Stops
            ForEach(Array(stops.enumerated()), id: \.offset) { index, stop in
                connectingLine
                routeRow(
                    color: SeenicColor.sky,
                    label: stop.name ?? "Stop \(index + 1)",
                    isFixed: false,
                    onRemove: { stops.remove(at: index); recalcPreview() }
                )
            }

            // Add stop button
            if selectedDestination != nil && addingStopIndex == nil {
                connectingLine
                Button {
                    addingStopIndex = stops.count
                    stopSearchText = ""
                    stopSearchResults = []
                    isStopSearchFocused = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle")
                            .font(.system(size: 16))
                            .foregroundStyle(SeenicColor.golden)
                        Text("Add a stop")
                            .font(SeenicFont.body(14))
                            .foregroundStyle(SeenicColor.golden)
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
            }

            // Stop search field (inline)
            if addingStopIndex != nil {
                connectingLine
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(SeenicColor.sky).frame(width: 8, height: 8)
                        Circle().stroke(SeenicColor.sky.opacity(0.3), lineWidth: 3).frame(width: 14, height: 14)
                    }
                    TextField("Search for a stop...", text: $stopSearchText)
                        .textFieldStyle(.plain)
                        .font(SeenicFont.body(15))
                        .foregroundStyle(SeenicColor.text)
                        .focused($isStopSearchFocused)
                    Button {
                        addingStopIndex = nil
                        stopSearchText = ""
                        stopSearchResults = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(SeenicColor.textMuted)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }

            connectingLine

            // Destination
            if selectedDestination != nil {
                routeRow(
                    color: SeenicColor.golden,
                    label: destination,
                    isFixed: false,
                    onRemove: {
                        selectedDestination = nil
                        destination = ""
                        previewRoute = nil
                        stops = []
                        isSearchFocused = true
                    }
                )
            } else {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(SeenicColor.golden).frame(width: 8, height: 8)
                        Circle().stroke(SeenicColor.golden.opacity(0.3), lineWidth: 3).frame(width: 14, height: 14)
                    }
                    TextField("Where to?", text: $destination)
                        .textFieldStyle(.plain)
                        .font(SeenicFont.body(15))
                        .foregroundStyle(SeenicColor.text)
                        .focused($isSearchFocused)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(.white)
                .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
        )
    }

    // MARK: - Search Results

    private func searchResultsList(results: [MKMapItem], isStop: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(results.prefix(5), id: \.self) { item in
                Button {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    if isStop {
                        stops.append(item)
                        addingStopIndex = nil
                        stopSearchText = ""
                        stopSearchResults = []
                        recalcPreview()
                    } else {
                        selectDestination(item)
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(isStop ? SeenicColor.sky : SeenicColor.golden)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name ?? "Unknown")
                                .font(SeenicFont.body(15, weight: .medium))
                                .foregroundStyle(SeenicColor.text)
                            let parts = [item.placemark.locality, item.placemark.administrativeArea].compactMap { $0 }
                            if !parts.isEmpty {
                                Text(parts.joined(separator: ", "))
                                    .font(SeenicFont.body(13))
                                    .foregroundStyle(SeenicColor.textMuted)
                            }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(.white)
                .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
        )
    }

    // MARK: - Route Config

    private var routeConfigSection: some View {
        VStack(spacing: 12) {
            // Stats preview
            if let route = previewRoute {
                HStack(spacing: 0) {
                    statCell(icon: "clock", value: formatDuration(route.expectedTravelTime), label: "Drive")
                    Spacer()
                    Divider().frame(height: 32)
                    Spacer()
                    statCell(icon: "road.lanes", value: formatDistance(route.distance), label: "Distance")
                    Spacer()
                    Divider().frame(height: 32)
                    Spacer()
                    statCell(icon: "mappin.and.ellipse", value: "\(stops.count + 2)", label: "Stops")
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .fill(.white)
                        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
                )
            }

            // Loading
            if isCalculating {
                HStack(spacing: 12) {
                    ProgressView().tint(SeenicColor.golden)
                    Text("Scanning for scenics...")
                        .font(SeenicFont.body(14))
                        .foregroundStyle(SeenicColor.textMuted)
                }
                .padding(.vertical, 12)
            }

            if !isCalculating {
                // Primary: Build Seenic Route (swipe mode)
                Button {
                    if let dest = selectedDestination {
                        loadScenicsForSwipe(to: dest)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                        Text("Build Seenic Route")
                            .font(SeenicFont.body(17, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(SeenicColor.goldenGradient)
                    )
                }

                // Secondary: Quick find
                Button {
                    if let dest = selectedDestination {
                        calculateRoute(to: dest)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "binoculars")
                            .font(.system(size: 14))
                        Text("Quick Find Scenics")
                            .font(SeenicFont.body(15, weight: .medium))
                    }
                    .foregroundStyle(SeenicColor.text)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: SeenicRadius.md)
                                    .stroke(SeenicColor.mist, lineWidth: 1)
                            )
                    )
                }
            }
        }
    }

    // MARK: - Helpers

    private func routeRow(color: Color, label: String, isFixed: Bool, onRemove: (() -> Void)? = nil) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().fill(color).frame(width: 8, height: 8)
                Circle().stroke(color.opacity(0.3), lineWidth: 3).frame(width: 14, height: 14)
            }
            Text(label)
                .font(SeenicFont.body(15, weight: isFixed ? .regular : .medium))
                .foregroundStyle(isFixed ? SeenicColor.textSoft : SeenicColor.text)
            Spacer()
            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(SeenicColor.textMuted)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var connectingLine: some View {
        HStack {
            Rectangle()
                .fill(SeenicColor.mist)
                .frame(width: 1.5, height: 12)
                .padding(.leading, 22)
            Spacer()
        }
    }

    private func statCell(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(SeenicColor.golden)
            Text(value)
                .font(SeenicFont.body(15, weight: .bold))
                .foregroundStyle(SeenicColor.text)
            Text(label)
                .font(SeenicFont.body(10))
                .foregroundStyle(SeenicColor.textMuted)
        }
    }

    // MARK: - Logic

    private func searchPlaces(query: String, forStops: Bool = false) {
        guard query.count >= 2 else {
            if forStops { stopSearchResults = [] } else { searchResults = [] }
            return
        }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        MKLocalSearch(request: request).start { response, _ in
            if forStops {
                stopSearchResults = response?.mapItems ?? []
            } else {
                searchResults = response?.mapItems ?? []
            }
        }
    }

    private func selectDestination(_ item: MKMapItem) {
        selectedDestination = item
        destination = item.name ?? ""
        searchResults = []
        previewRouteOnly(to: item)
    }

    private func recalcPreview() {
        guard let dest = selectedDestination else { return }
        previewRouteOnly(to: dest)
    }

    private func previewRouteOnly(to dest: MKMapItem) {
        guard let userLocation = locationManager.lastLocation else { return }

        // Build waypoints: origin -> stops -> destination
        var waypoints = [MKMapItem(placemark: MKPlacemark(coordinate: userLocation.coordinate))]
        waypoints.append(contentsOf: stops)
        waypoints.append(dest)

        // Calculate multi-leg route for preview (just first+last for time estimate)
        let request = MKDirections.Request()
        request.source = waypoints.first
        request.destination = waypoints.last
        request.transportType = .automobile
        MKDirections(request: request).calculate { response, _ in
            previewRoute = response?.routes.first
        }
    }

    private func loadScenicsForSwipe(to dest: MKMapItem) {
        guard let userLocation = locationManager.lastLocation else { return }
        isCalculating = true

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: userLocation.coordinate))
        request.destination = dest
        request.transportType = .automobile

        MKDirections(request: request).calculate { response, _ in
            guard let route = response?.routes.first else { isCalculating = false; return }

            let polyline = route.polyline
            let pointCount = polyline.pointCount
            let stride = max(1, pointCount / 80)
            var points: [(lat: Double, lng: Double)] = []
            for i in Swift.stride(from: 0, to: pointCount, by: stride) {
                let coord = polyline.points()[i].coordinate
                points.append((lat: coord.latitude, lng: coord.longitude))
            }

            Task {
                do {
                    // Wide corridor (50km) to get lots of options for swiping
                    corridorScenics = try await services.places.fetchPostsAlongRoute(points: points, radiusMeters: 50000)
                    isCalculating = false
                    showSwipeBuilder = true
                } catch {
                    isCalculating = false
                }
            }
        }
    }

    private func calculateRoute(to dest: MKMapItem) {
        guard let userLocation = locationManager.lastLocation else { return }
        isCalculating = true

        // Build the full waypoint list
        var allPoints = [MKMapItem(placemark: MKPlacemark(coordinate: userLocation.coordinate))]
        allPoints.append(contentsOf: stops)
        allPoints.append(dest)

        // Calculate route through all waypoints
        calculateMultiLegRoute(waypoints: allPoints) { route in
            guard let route else { isCalculating = false; return }

            let polyline = route.polyline
            let pointCount = polyline.pointCount
            let stride = max(1, pointCount / 80)
            var points: [(lat: Double, lng: Double)] = []
            for i in Swift.stride(from: 0, to: pointCount, by: stride) {
                let coord = polyline.points()[i].coordinate
                points.append((lat: coord.latitude, lng: coord.longitude))
            }

            Task {
                do {
                    let posts = try await services.places.fetchPostsAlongRoute(points: points, radiusMeters: 10000)
                    onRouteFound(route, posts, dest)
                    isCalculating = false
                    dismiss()
                } catch {
                    isCalculating = false
                }
            }
        }
    }

    private func calculateMultiLegRoute(waypoints: [MKMapItem], completion: @escaping (MKRoute?) -> Void) {
        // For simplicity, calculate from first to last (MKDirections doesn't support waypoints natively)
        // A full implementation would calculate leg-by-leg and combine
        let request = MKDirections.Request()
        request.source = waypoints.first
        request.destination = waypoints.last
        request.transportType = .automobile
        MKDirections(request: request).calculate { response, _ in
            completion(response?.routes.first)
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes) min"
    }

    private func formatDistance(_ meters: Double) -> String {
        let miles = meters / 1609.34
        if miles >= 100 { return "\(Int(miles)) mi" }
        return String(format: "%.1f mi", miles)
    }
}
