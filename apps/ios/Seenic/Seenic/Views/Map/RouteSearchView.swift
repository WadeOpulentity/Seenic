import SwiftUI
import MapKit

struct RouteSearchView: View {
    let initialPostStops: [Post]
    var onRouteFound: (MKRoute?, [Post], MKMapItem?, DensityTier?) -> Void

    init(
        initialPostStops: [Post] = [],
        onRouteFound: @escaping (MKRoute?, [Post], MKMapItem?, DensityTier?) -> Void
    ) {
        self.initialPostStops = initialPostStops
        self.onRouteFound = onRouteFound
        _postStops = State(initialValue: initialPostStops)
    }

    @State private var destination = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var selectedDestination: MKMapItem?
    @State private var stops: [MKMapItem] = []
    @State private var postStops: [Post] = []
    @State private var addingStopIndex: Int? = nil
    @State private var stopSearchText = ""
    @State private var stopSearchResults: [MKMapItem] = []
    @State private var isCalculating = false
    @State private var previewRoute: MKRoute?
    @State private var showSwipeBuilder = false
    @State private var corridorScenics: [Post] = []
    @State private var corridorMiles: Double = 0
    @State private var showMustSeePicker = false
    @State private var corridorSavedPosts: [Post] = []
    @State private var isLoadingMustSees = false
    @State private var showLocationAlert = false
    @State private var locationAlertMessage = ""
    @FocusState private var isSearchFocused: Bool
    @FocusState private var isStopSearchFocused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locationManager) private var locationManager
    @Environment(\.services) private var services
    @Environment(\.appState) private var appState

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
                if locationManager.authorizationStatus == .notDetermined {
                    locationManager.requestPermission()
                } else if locationManager.authorizationStatus == .authorizedWhenInUse
                            || locationManager.authorizationStatus == .authorizedAlways {
                    locationManager.startUpdating()
                }
            }
            .alert("Location needed", isPresented: $showLocationAlert) {
                if locationManager.authorizationStatus == .denied
                    || locationManager.authorizationStatus == .restricted {
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    Button("Cancel", role: .cancel) {}
                } else {
                    Button("OK", role: .cancel) {}
                }
            } message: {
                Text(locationAlertMessage)
            }
            .fullScreenCover(isPresented: $showSwipeBuilder) {
                if let userLoc = locationManager.lastLocation, let dest = selectedDestination {
                    ScenicSwipeView(
                        allScenics: corridorScenics,
                        destination: dest,
                        originLocation: userLoc,
                        totalMiles: corridorMiles
                    ) { route, posts, mapItem, density in
                        // Merge pre-seeded post stops with swiped picks; pre-seeded take priority.
                        var byId: [String: Post] = [:]
                        for p in postStops { byId[p.id] = p }
                        for p in posts where byId[p.id] == nil { byId[p.id] = p }
                        onRouteFound(route, Array(byId.values), mapItem, density)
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
                color: locationReady ? SeenicColor.sage : SeenicColor.textMuted,
                label: originLabel,
                isFixed: true
            )
            if !locationReady {
                locationHintBanner
            }

            // Pre-seeded post stops (from Add-to-Route / Plan-from-Here)
            ForEach(Array(postStops.enumerated()), id: \.element.id) { index, post in
                connectingLine
                routeRow(
                    color: SeenicColor.golden.opacity(0.8),
                    label: post.title,
                    isFixed: false,
                    onRemove: { postStops.remove(at: index); recalcPreview() }
                )
            }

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

    private var locationReady: Bool { locationManager.lastLocation != nil }

    private var originLabel: String {
        switch locationManager.authorizationStatus {
        case .denied, .restricted: return "Location disabled"
        case .notDetermined:       return "Location permission needed"
        default:                   return locationReady ? "Current Location" : "Locating…"
        }
    }

    private var locationIsBlocked: Bool {
        let s = locationManager.authorizationStatus
        return s == .denied || s == .restricted
    }

    private var locationHintBanner: some View {
        Button {
            let status = locationManager.authorizationStatus
            if status == .denied || status == .restricted {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } else if status == .notDetermined {
                locationManager.requestPermission()
            } else {
                locationManager.startUpdating()
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: locationIsBlocked ? "location.slash.fill" : "location.fill")
                    .font(.system(size: 12))
                Text(locationIsBlocked ? "Enable location in Settings to build routes from here" : "Tap to enable location")
                    .font(SeenicFont.body(12, weight: .medium))
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(SeenicColor.golden)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(SeenicColor.golden.opacity(0.08))
        }
        .buttonStyle(.plain)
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
            // Stats preview (skeleton while MKDirections is still computing)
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
            } else {
                statsSkeleton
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

                // Tertiary: Add Must-Sees along this route
                Button {
                    loadMustSeesAlongRoute()
                } label: {
                    HStack(spacing: 8) {
                        if isLoadingMustSees {
                            ProgressView().tint(SeenicColor.golden)
                        } else {
                            Image(systemName: "bookmark")
                                .font(.system(size: 13))
                        }
                        Text(isLoadingMustSees ? "Checking your Must-Sees..." : "Add Must-Sees along this route")
                            .font(SeenicFont.body(14, weight: .medium))
                    }
                    .foregroundStyle(SeenicColor.golden)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(SeenicColor.golden.opacity(0.1))
                    )
                }
                .disabled(isLoadingMustSees)
            }
        }
        .sheet(isPresented: $showMustSeePicker) {
            MustSeeCorridorSheet(
                candidates: corridorSavedPosts,
                alreadyPicked: Set(postStops.map(\.id))
            ) { picks in
                var existing = Dictionary(uniqueKeysWithValues: postStops.map { ($0.id, $0) })
                for post in picks where existing[post.id] == nil {
                    postStops.append(post)
                    existing[post.id] = post
                }
                recalcPreview()
            }
        }
    }

    // MARK: - Must-See corridor filter

    private func loadMustSeesAlongRoute() {
        guard let dest = selectedDestination else { return }
        guard let origin = requireLocation() else { return }
        isLoadingMustSees = true

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: origin.coordinate))
        request.destination = dest
        request.transportType = .automobile

        MKDirections(request: request).calculate { response, _ in
            guard let route = response?.routes.first else {
                Task { @MainActor in isLoadingMustSees = false }
                return
            }

            Task {
                let saved = (try? await services.posts.fetchSavedPosts()) ?? []
                let filtered = Self.postsWithinCorridor(
                    posts: saved,
                    polyline: route.polyline,
                    radiusMeters: 25_000 // ~15mi corridor
                )
                await MainActor.run {
                    corridorSavedPosts = filtered
                    isLoadingMustSees = false
                    showMustSeePicker = true
                }
            }
        }
    }

    private static func postsWithinCorridor(posts: [Post], polyline: MKPolyline, radiusMeters: Double) -> [Post] {
        let total = polyline.pointCount
        guard total > 0 else { return [] }
        let stride = max(1, total / 60)
        var corridor: [CLLocation] = []
        corridor.reserveCapacity(total / stride + 1)
        for i in Swift.stride(from: 0, to: total, by: stride) {
            let c = polyline.points()[i].coordinate
            corridor.append(CLLocation(latitude: c.latitude, longitude: c.longitude))
        }
        return posts.filter { post in
            guard let lat = post.latitude, let lng = post.longitude else { return false }
            let here = CLLocation(latitude: lat, longitude: lng)
            return corridor.contains { here.distance(from: $0) < radiusMeters }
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

    // MARK: - Skeleton

    private var statsSkeleton: some View {
        HStack(spacing: 0) {
            skeletonCell(label: "Drive")
            Spacer()
            Divider().frame(height: 32)
            Spacer()
            skeletonCell(label: "Distance")
            Spacer()
            Divider().frame(height: 32)
            Spacer()
            skeletonCell(label: "Stops")
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(.white)
                .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
        )
    }

    private func skeletonCell(label: String) -> some View {
        VStack(spacing: 6) {
            Capsule()
                .fill(SeenicColor.mist.opacity(0.7))
                .frame(width: 16, height: 10)
            Capsule()
                .fill(SeenicColor.mist)
                .frame(width: 52, height: 14)
                .shimmer()
            Text(label)
                .font(SeenicFont.body(10))
                .foregroundStyle(SeenicColor.textMuted)
        }
    }

    // MARK: - Logic

    // Returns the user's location, or surfaces an actionable alert and returns nil.
    private func requireLocation() -> CLLocation? {
        if let loc = locationManager.lastLocation { return loc }
        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestPermission()
            locationAlertMessage = "Tap Allow on the location prompt so Seenic can build a route from where you are."
        case .denied, .restricted:
            locationAlertMessage = "Seenic needs location access to build a route from your current location. Enable it in Settings."
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.startUpdating()
            locationAlertMessage = "Still getting a GPS fix — try again in a moment."
        @unknown default:
            locationAlertMessage = "Location unavailable."
        }
        showLocationAlert = true
        return nil
    }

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
        // Silent no-op: preview refresh runs on selection/waypoint edits.
        // The build buttons are what surface the alert.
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
        guard let userLocation = requireLocation() else { return }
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

            corridorMiles = route.distance / 1609.34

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
        guard let userLocation = requireLocation() else { return }
        isCalculating = true

        // Build the full waypoint list: origin -> post stops -> location stops -> destination
        var allPoints = [MKMapItem(placemark: MKPlacemark(coordinate: userLocation.coordinate))]
        for post in postStops {
            if let lat = post.latitude, let lng = post.longitude {
                let item = MKMapItem(placemark: MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng)))
                item.name = post.title
                allPoints.append(item)
            }
        }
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
                    let discovered = try await services.places.fetchPostsAlongRoute(points: points, radiusMeters: 10000)
                    // Pre-seeded post stops take priority; dedupe by id.
                    var byId: [String: Post] = [:]
                    for p in postStops { byId[p.id] = p }
                    for p in discovered where byId[p.id] == nil { byId[p.id] = p }
                    onRouteFound(route, Array(byId.values), dest, nil)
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

// MARK: - Must-See Corridor Picker

struct MustSeeCorridorSheet: View {
    let candidates: [Post]
    let alreadyPicked: Set<String>
    var onDone: ([Post]) -> Void

    @State private var selected: Set<String> = []
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if candidates.isEmpty {
                    EmptyStateView(
                        icon: "bookmark",
                        title: "No Must-Sees along this route",
                        subtitle: "None of your saved scenics are within ~15 miles of this route. Save more as you scroll and try again."
                    )
                    .padding(.top, 40)
                } else {
                    List {
                        Section {
                            ForEach(candidates) { post in
                                row(for: post)
                                    .listRowBackground(SeenicColor.bg)
                            }
                        } header: {
                            Text("\(candidates.count) Must-See\(candidates.count == 1 ? "" : "s") within ~15 miles of this route")
                                .font(SeenicFont.body(12, weight: .medium))
                                .foregroundStyle(SeenicColor.textMuted)
                                .textCase(nil)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(SeenicColor.bg)
            .navigationTitle("Add Must-Sees")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(SeenicColor.textMuted)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        let picks = candidates.filter { selected.contains($0.id) }
                        onDone(picks)
                        dismiss()
                    } label: {
                        Text(selected.isEmpty ? "Done" : "Add \(selected.count)")
                            .font(SeenicFont.body(14, weight: .semibold))
                            .foregroundStyle(selected.isEmpty ? SeenicColor.textMuted : SeenicColor.golden)
                    }
                    .disabled(candidates.isEmpty)
                }
            }
        }
    }

    private func row(for post: Post) -> some View {
        let isPicked = alreadyPicked.contains(post.id)
        let isSelected = selected.contains(post.id)

        return Button {
            guard !isPicked else { return }
            if isSelected { selected.remove(post.id) } else { selected.insert(post.id) }
        } label: {
            HStack(spacing: 12) {
                AsyncImage(url: post.imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    case .failure, .empty:
                        SeenicColor.mist
                    @unknown default:
                        SeenicColor.mist
                    }
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 3) {
                    Text(post.title)
                        .font(SeenicFont.body(15, weight: .semibold))
                        .foregroundStyle(SeenicColor.text)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Image(systemName: "mappin").font(.system(size: 10))
                        Text(post.location).font(SeenicFont.body(12))
                    }
                    .foregroundStyle(SeenicColor.textMuted)
                }

                Spacer()

                if isPicked {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(SeenicColor.sage)
                } else {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(isSelected ? SeenicColor.golden : SeenicColor.textMuted.opacity(0.5))
                }
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isPicked ? 0.6 : 1.0)
    }
}
