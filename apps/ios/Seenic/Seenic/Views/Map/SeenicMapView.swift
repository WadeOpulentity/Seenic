import SwiftUI
import MapKit
import Contacts

struct SeenicMapView: View {
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 38.0, longitude: -98.0),
            span: MKCoordinateSpan(latitudeDelta: 35, longitudeDelta: 35)
        )
    )
    @State private var selectedPost: Post? = nil
    @State private var nearbyPosts: [Post] = []
    @State private var myPosts: [Post] = []
    @State private var showRouteSearch = false
    @State private var routePosts: [Post] = []
    @State private var routePolyline: MKRoute? = nil
    @State private var routeLegs: [MKRoute] = []
    @State private var showMyPosts = false
    @State private var isLoadingPosts = false
    @State private var routeDestination: MKMapItem?
    @State private var routeSaved = false
    @State private var routeSaving = false
    @State private var routeSaveError: String? = nil
    @State private var routeDensity: DensityTier? = nil
    @State private var showSaveRouteSheet = false
    @State private var routeName = ""
    @State private var currentSpan: MKCoordinateSpan = MKCoordinateSpan(latitudeDelta: 35, longitudeDelta: 35)
    @State private var selectedCategory: String? = nil
    @State private var viewportTask: Task<Void, Never>? = nil
    @Environment(\.locationManager) private var locationManager
    @Environment(\.services) private var services
    @Environment(\.appState) private var appState

    // Categories surfaced as map filter chips; ids match CategoryNormalizer.
    private static let filterChips: [(id: String, label: String, icon: String)] = [
        ("trails", "Trails", "figure.hiking"),
        ("mountains", "Mountains", "mountain.2"),
        ("beaches", "Beaches", "water.waves"),
        ("lakes", "Lakes", "drop"),
        ("forests", "Forests", "leaf"),
        ("desert", "Desert", "sun.max"),
        ("nightsky", "Night Sky", "sparkles"),
        ("hidden", "Hidden Gems", "eye.slash"),
    ]

    private var displayPosts: [Post] {
        // Route stops are curated — never filter them away.
        if !routePosts.isEmpty { return routePosts }
        let base = showMyPosts ? myPosts : nearbyPosts
        guard let selectedCategory else { return base }
        return base.filter { post in
            guard let label = post.category?.label else { return false }
            return CategoryNormalizer.matchesClient(label: label, categoryId: selectedCategory)
        }
    }

    private var postsWithCoordinates: [Post] {
        displayPosts.filter { $0.latitude != nil && $0.longitude != nil }
    }

    // Cluster posts into grid cells sized by current zoom. Individual pins when
    // a cell has only one post, cluster badges when multiple. Routes always show
    // individual pins (ordered stops are meaningful).
    private var mapItems: [MapItem] {
        let posts = postsWithCoordinates
        // When viewing a route, never cluster — the ordered stops matter.
        if !routePosts.isEmpty {
            return posts.map { .single($0) }
        }
        // Cell size ~ span / 8 so ~8×8 grid across the screen.
        let cellSize = max(currentSpan.latitudeDelta, currentSpan.longitudeDelta) / 8.0
        // Below ~0.8° span (~55 miles), show all pins individually.
        if cellSize < 0.1 {
            return posts.map { .single($0) }
        }
        var buckets: [String: [Post]] = [:]
        for post in posts {
            guard let lat = post.latitude, let lng = post.longitude else { continue }
            let key = "\(Int(lat / cellSize)),\(Int(lng / cellSize))"
            buckets[key, default: []].append(post)
        }
        return buckets.values.map { bucket in
            bucket.count == 1 ? .single(bucket[0]) : .cluster(bucket)
        }
    }

    enum MapItem: Identifiable {
        case single(Post)
        case cluster([Post])

        var id: String {
            switch self {
            case .single(let post): return "p-\(post.id)"
            case .cluster(let posts): return "c-" + posts.map(\.id).sorted().joined(separator: "-")
            }
        }

        var coordinate: CLLocationCoordinate2D {
            switch self {
            case .single(let post):
                return CLLocationCoordinate2D(latitude: post.latitude ?? 0, longitude: post.longitude ?? 0)
            case .cluster(let posts):
                let lat = posts.compactMap(\.latitude).reduce(0, +) / Double(posts.count)
                let lng = posts.compactMap(\.longitude).reduce(0, +) / Double(posts.count)
                return CLLocationCoordinate2D(latitude: lat, longitude: lng)
            }
        }
    }

    var body: some View {
        ZStack {
            // Map
            Map(position: $cameraPosition) {
                UserAnnotation()

                ForEach(mapItems) { item in
                    switch item {
                    case .single(let post):
                        Annotation(post.title, coordinate: item.coordinate) {
                            MapAnnotationView(post: post) {
                                selectedPost = post
                            }
                        }
                    case .cluster(let posts):
                        Annotation("", coordinate: item.coordinate) {
                            ClusterBadgeView(posts: posts) {
                                zoomToCluster(posts)
                            }
                        }
                    }
                }

                // Draw all route legs
                ForEach(Array(routeLegs.enumerated()), id: \.offset) { _, leg in
                    MapPolyline(leg.polyline)
                        .stroke(SeenicColor.golden, lineWidth: 4)
                }
                if routeLegs.isEmpty, let route = routePolyline {
                    MapPolyline(route.polyline)
                        .stroke(SeenicColor.golden, lineWidth: 4)
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .mapControls {}
            .onMapCameraChange(frequency: .onEnd) { ctx in
                currentSpan = ctx.region.span
                scheduleViewportLoad(region: ctx.region)
            }
            .ignoresSafeArea()

            // Controls overlay
            VStack(spacing: 0) {
                // Top bar
                HStack(spacing: 8) {
                    Button { showRouteSearch = true } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Plan Route")
                                .font(SeenicFont.body(13, weight: .medium))
                        }
                        .foregroundStyle(SeenicColor.dark)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            Capsule().fill(SeenicColor.bg)
                                .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                        )
                    }

                    Button {
                        showMyPosts.toggle()
                        if showMyPosts { routePosts = []; routePolyline = nil }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: showMyPosts ? "person.fill" : "person")
                                .font(.system(size: 12, weight: .semibold))
                            Text("My Scenics")
                                .font(SeenicFont.body(13, weight: .medium))
                        }
                        .foregroundStyle(showMyPosts ? .white : SeenicColor.dark)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            Capsule().fill(showMyPosts ? SeenicColor.golden : SeenicColor.bg)
                                .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                        )
                    }

                    Spacer()

                    if !routePosts.isEmpty {
                        Button {
                            routePosts = []
                            routePolyline = nil
                            routeLegs = []
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(SeenicColor.dark)
                                .frame(width: 34, height: 34)
                                .background(
                                    Circle().fill(SeenicColor.bg)
                                        .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                                )
                        }
                    }

                    Button { recenter() } label: {
                        Image(systemName: "location")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(SeenicColor.dark)
                            .frame(width: 34, height: 34)
                            .background(
                                Circle().fill(SeenicColor.bg)
                                    .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                            )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // Category filter chips (hidden while a planned route is on screen)
                if routePosts.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Self.filterChips, id: \.id) { chip in
                                let isSelected = selectedCategory == chip.id
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        selectedCategory = isSelected ? nil : chip.id
                                    }
                                    HapticEngine.selection()
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: chip.icon)
                                            .font(.system(size: 10, weight: .semibold))
                                        Text(chip.label)
                                            .font(SeenicFont.body(12, weight: .medium))
                                    }
                                    .foregroundStyle(isSelected ? .white : SeenicColor.dark)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule().fill(isSelected ? SeenicColor.golden : SeenicColor.bg)
                                            .shadow(color: .black.opacity(0.12), radius: 5, y: 2)
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                }

                Spacer()

                // Route info bar OR bottom carousel (not both)
                if !routeLegs.isEmpty || routePolyline != nil {
                    routeInfoBar()
                } else {
                    bottomCarousel
                }
            }
        }
        .sheet(item: $selectedPost) { post in
            PlaceDetailSheet(post: post)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showRouteSearch) {
            RouteSearchView { route, posts, destination, density in
                routePolyline = route
                routePosts = posts
                routeDestination = destination
                routeDensity = density
                routeSaved = false
                showMyPosts = false

                // Calculate multi-leg route through each scenic stop
                if let dest = destination, !posts.isEmpty {
                    calculateMultiLegRoute(stops: posts, destination: dest)
                }

                if let rect = route?.polyline.boundingMapRect {
                    cameraPosition = .rect(rect)
                }
            }
        }
        .alert("Name Your Route", isPresented: $showSaveRouteSheet) {
            TextField("Route name", text: $routeName)
            Button("Save") {
                saveRoute(route: routePolyline, name: routeName)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Give this route a name so you can find it later")
        }
        .alert(
            "Couldn't save route",
            isPresented: Binding(
                get: { routeSaveError != nil },
                set: { if !$0 { routeSaveError = nil } }
            ),
            presenting: routeSaveError
        ) { _ in
            Button("OK", role: .cancel) { routeSaveError = nil }
        } message: { msg in
            Text(msg)
        }
        .task {
            await loadNearbyPosts()
            await loadMyPosts()
        }
    }

    // MARK: - Route Info Bar

    private func routeInfoBar() -> some View {
        let totalTime = routeLegs.isEmpty
            ? (routePolyline?.expectedTravelTime ?? 0)
            : routeLegs.reduce(0) { $0 + $1.expectedTravelTime }
        let totalDist = routeLegs.isEmpty
            ? (routePolyline?.distance ?? 0)
            : routeLegs.reduce(0) { $0 + $1.distance }

        return VStack(spacing: 0) {
            // Stats row
            HStack(spacing: 0) {
                statPill(icon: "clock", value: formatDuration(totalTime))
                statPill(icon: "road.lanes", value: formatDistance(totalDist))
                statPill(icon: "camera.viewfinder", value: "\(routePosts.count) scenics")

                Spacer()

                // Save
                Button {
                    routeName = "Route to \(routeDestination?.name ?? "destination")"
                    showSaveRouteSheet = true
                } label: {
                    if routeSaving {
                        ProgressView().tint(SeenicColor.golden)
                    } else {
                        Image(systemName: routeSaved ? "checkmark.circle.fill" : "bookmark")
                            .font(.system(size: 18))
                            .foregroundStyle(routeSaved ? SeenicColor.sage : SeenicColor.textMuted)
                    }
                }
                .disabled(routeSaving)
                .disabled(routeSaved)
                .padding(.trailing, 4)

                // Share
                ShareLink(item: "Check out my Seenic route: \(routePosts.count) scenic stops over \(formatDistance(totalDist))!") {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16))
                        .foregroundStyle(SeenicColor.textMuted)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            // Start Route button
            Button { openInMaps() } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                        .font(.system(size: 13))
                    Text("Start Route")
                        .font(SeenicFont.body(15, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: SeenicRadius.sm)
                        .fill(SeenicColor.goldenGradient)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(SeenicColor.bg)
                .shadow(color: .black.opacity(0.15), radius: 10, y: -2)
        )
        .padding(.horizontal, 8)
        .padding(.bottom, 4)
    }

    private func statPill(icon: String, value: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(SeenicColor.golden)
            Text(value)
                .font(SeenicFont.body(12, weight: .semibold))
                .foregroundStyle(SeenicColor.dark)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Capsule().fill(SeenicColor.bgWarm))
        .padding(.trailing, 6)
    }

    // MARK: - Bottom Carousel

    private var bottomCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(postsWithCoordinates) { post in
                    Button {
                        withAnimation(.easeInOut(duration: 0.5)) {
                            if let lat = post.latitude, let lng = post.longitude {
                                cameraPosition = .region(MKCoordinateRegion(
                                    center: CLLocationCoordinate2D(latitude: lat, longitude: lng),
                                    span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
                                ))
                            }
                        }
                        selectedPost = post
                    } label: {
                        mapCard(post)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }

    private func mapCard(_ post: Post) -> some View {
        HStack(spacing: 10) {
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
            .frame(width: 50, height: 50)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(post.title)
                    .font(SeenicFont.body(13, weight: .semibold))
                    .foregroundStyle(SeenicColor.dark)
                    .lineLimit(1)
                HStack(spacing: 3) {
                    Image(systemName: "mappin")
                        .font(.system(size: 8))
                    Text(post.location)
                        .font(SeenicFont.body(11))
                }
                .foregroundStyle(SeenicColor.textMuted)
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(SeenicColor.bg)
                .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
        )
    }

    // MARK: - Helpers

    private func zoomToCluster(_ posts: [Post]) {
        let coords = posts.compactMap { post -> CLLocationCoordinate2D? in
            guard let lat = post.latitude, let lng = post.longitude else { return nil }
            return CLLocationCoordinate2D(latitude: lat, longitude: lng)
        }
        guard !coords.isEmpty else { return }
        let lats = coords.map(\.latitude)
        let lngs = coords.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude: (lats.min()! + lats.max()!) / 2,
            longitude: (lngs.min()! + lngs.max()!) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max((lats.max()! - lats.min()!) * 1.6, 0.05),
            longitudeDelta: max((lngs.max()! - lngs.min()!) * 1.6, 0.05)
        )
        withAnimation(.easeInOut(duration: 0.4)) {
            cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
        }
    }

    private func recenter() {
        if let location = locationManager.lastLocation {
            withAnimation(.easeInOut(duration: 0.5)) {
                cameraPosition = .region(MKCoordinateRegion(
                    center: location.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.5, longitudeDelta: 0.5)
                ))
            }
        }
    }

    private func loadNearbyPosts() async {
        isLoadingPosts = true
        do {
            nearbyPosts = BlockListStore.shared.filter(
                try await services.posts.fetchExploreFeed(page: 0, limit: 100)
            )
        } catch {}
        isLoadingPosts = false
    }

    /// Debounced viewport loading — when the camera settles on a region small
    /// enough to be meaningful, swap in the posts inside it (server-side bbox
    /// query) so dense areas aren't capped by the initial 100-post feed load.
    private func scheduleViewportLoad(region: MKCoordinateRegion) {
        guard routePosts.isEmpty, !showMyPosts else { return }
        // At continental zoom the bbox is effectively "everything" — the
        // initial feed load already covers it.
        guard region.span.latitudeDelta < 20 else { return }

        viewportTask?.cancel()
        let padLat = region.span.latitudeDelta * 0.2
        let padLng = region.span.longitudeDelta * 0.2
        let minLat = region.center.latitude - region.span.latitudeDelta / 2 - padLat
        let maxLat = region.center.latitude + region.span.latitudeDelta / 2 + padLat
        let minLng = region.center.longitude - region.span.longitudeDelta / 2 - padLng
        let maxLng = region.center.longitude + region.span.longitudeDelta / 2 + padLng

        viewportTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            guard let posts = try? await services.posts.fetchPostsInViewport(
                minLat: minLat, minLng: minLng, maxLat: maxLat, maxLng: maxLng, limit: 150
            ) else { return }
            guard !Task.isCancelled, routePosts.isEmpty, !showMyPosts else { return }
            nearbyPosts = BlockListStore.shared.filter(posts)
        }
    }

    private func loadMyPosts() async {
        guard let userId = appState.currentUser?.id else { return }
        do {
            myPosts = try await services.posts.fetchUserPosts(userId: userId)
        } catch {}
    }

    private func openInMaps() {
        guard let dest = routeDestination else { return }

        // Build waypoint list: all scenic stops + destination
        var mapItems: [MKMapItem] = []

        // Sort scenic stops geographically along route
        let originCoord = locationManager.lastLocation?.coordinate ?? CLLocationCoordinate2D()
        let destCoord = dest.placemark.coordinate

        let sortedStops = routePosts
            .filter { $0.latitude != nil && $0.longitude != nil }
            .sorted { a, b in
                routeProgress(
                    point: (a.latitude!, a.longitude!),
                    from: (originCoord.latitude, originCoord.longitude),
                    to: (destCoord.latitude, destCoord.longitude)
                ) < routeProgress(
                    point: (b.latitude!, b.longitude!),
                    from: (originCoord.latitude, originCoord.longitude),
                    to: (destCoord.latitude, destCoord.longitude)
                )
            }

        // Limit to top 5 stops to avoid Apple Maps issues
        for stop in sortedStops.prefix(5) {
            if let lat = stop.latitude, let lng = stop.longitude {
                let coord = CLLocationCoordinate2D(latitude: lat, longitude: lng)
                let addressDict = [CNPostalAddressStreetKey: stop.location] as [String: Any]
                let placemark = MKPlacemark(coordinate: coord, addressDictionary: addressDict)
                let item = MKMapItem(placemark: placemark)
                item.name = stop.location // Use location name, not post title
                mapItems.append(item)
            }
        }

        mapItems.append(dest)

        MKMapItem.openMaps(
            with: mapItems,
            launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving]
        )
    }

    private func saveRoute(route: MKRoute?, name: String? = nil) {
        let destCoord = routeDestination?.placemark.coordinate
        let originCoord = locationManager.lastLocation?.coordinate
        let destName = routeDestination?.name ?? "Unknown"
        let routeTitle = (name ?? "").isEmpty ? "Route to \(destName)" : name!

        let distance = routeLegs.isEmpty
            ? (route?.distance ?? 0)
            : routeLegs.reduce(0) { $0 + $1.distance }
        let duration = routeLegs.isEmpty
            ? (route?.expectedTravelTime ?? 0)
            : routeLegs.reduce(0) { $0 + $1.expectedTravelTime }

        let orderedStopIds = sortedStopIds(
            posts: routePosts,
            originLat: originCoord?.latitude,
            originLng: originCoord?.longitude,
            destLat: destCoord?.latitude,
            destLng: destCoord?.longitude
        )

        routeSaving = true
        routeSaveError = nil

        Task {
            do {
                _ = try await services.routes.createRoute(
                    name: routeTitle,
                    destinationName: destName,
                    originLat: originCoord?.latitude,
                    originLng: originCoord?.longitude,
                    destinationLat: destCoord?.latitude,
                    destinationLng: destCoord?.longitude,
                    distanceMeters: distance,
                    durationSeconds: duration,
                    radiusMeters: 5000,
                    densityTier: routeDensity?.rawValue,
                    orderedStopPostIds: orderedStopIds
                )
                await MainActor.run {
                    routeSaving = false
                    routeSaved = true
                    HapticEngine.success()
                }
            } catch {
                print("🔴 createRoute failed: \(error)")
                await MainActor.run {
                    routeSaving = false
                    routeSaveError = describe(error)
                }
            }
        }
    }

    private func describe(_ error: Error) -> String {
        let base = (error as NSError).localizedDescription
        let nested = (error as NSError).userInfo["error_description"] as? String
        return nested ?? base
    }

    private func sortedStopIds(
        posts: [Post],
        originLat: Double?,
        originLng: Double?,
        destLat: Double?,
        destLng: Double?
    ) -> [String] {
        let withCoords = posts.filter { $0.latitude != nil && $0.longitude != nil }
        guard let oLat = originLat, let oLng = originLng,
              let dLat = destLat, let dLng = destLng else {
            return withCoords.map(\.id)
        }
        return withCoords
            .sorted { a, b in
                routeProgress(
                    point: (a.latitude!, a.longitude!),
                    from: (oLat, oLng),
                    to: (dLat, dLng)
                ) < routeProgress(
                    point: (b.latitude!, b.longitude!),
                    from: (oLat, oLng),
                    to: (dLat, dLng)
                )
            }
            .map(\.id)
    }

    private func calculateMultiLegRoute(stops: [Post], destination: MKMapItem) {
        guard let origin = locationManager.lastLocation else { return }

        // Build waypoints: origin → each scenic stop (sorted by route position) → destination
        var waypoints: [CLLocationCoordinate2D] = [origin.coordinate]
        let destCoord = destination.placemark.coordinate

        // Sort stops by geographic progress along the route
        let sortedStops = stops
            .filter { $0.latitude != nil && $0.longitude != nil }
            .sorted { a, b in
                let aProgress = routeProgress(
                    point: (a.latitude!, a.longitude!),
                    from: (origin.coordinate.latitude, origin.coordinate.longitude),
                    to: (destCoord.latitude, destCoord.longitude)
                )
                let bProgress = routeProgress(
                    point: (b.latitude!, b.longitude!),
                    from: (origin.coordinate.latitude, origin.coordinate.longitude),
                    to: (destCoord.latitude, destCoord.longitude)
                )
                return aProgress < bProgress
            }

        for stop in sortedStops {
            if let lat = stop.latitude, let lng = stop.longitude {
                waypoints.append(CLLocationCoordinate2D(latitude: lat, longitude: lng))
            }
        }
        waypoints.append(destCoord)

        // Calculate each leg
        var legs: [MKRoute] = []
        let group = DispatchGroup()

        for i in 0..<(waypoints.count - 1) {
            group.enter()
            let request = MKDirections.Request()
            request.source = MKMapItem(placemark: MKPlacemark(coordinate: waypoints[i]))
            request.destination = MKMapItem(placemark: MKPlacemark(coordinate: waypoints[i + 1]))
            request.transportType = .automobile

            MKDirections(request: request).calculate { response, _ in
                if let route = response?.routes.first {
                    DispatchQueue.main.async {
                        legs.append(route)
                    }
                }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            routeLegs = legs
            // Update total time/distance from legs
            let totalTime = legs.reduce(0) { $0 + $1.expectedTravelTime }
            let totalDist = legs.reduce(0) { $0 + $1.distance }
            // Create a synthetic "summary" route using the first leg's polyline for the info bar
            routePolyline = legs.first
            // Zoom to fit all legs
            if let first = legs.first {
                var rect = first.polyline.boundingMapRect
                for leg in legs.dropFirst() {
                    rect = rect.union(leg.polyline.boundingMapRect)
                }
                cameraPosition = .rect(rect)
            }
        }
    }

    private func routeProgress(point: (Double, Double), from: (Double, Double), to: (Double, Double)) -> Double {
        let dx = to.1 - from.1
        let dy = to.0 - from.0
        let len2 = dx * dx + dy * dy
        guard len2 > 0 else { return 0 }
        let t = ((point.1 - from.1) * dx + (point.0 - from.0) * dy) / len2
        return max(0, min(1, t))
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes) min"
    }

    private func formatDistance(_ meters: Double) -> String {
        let miles = meters / 1609.34
        if miles >= 100 {
            return "\(Int(miles)) mi"
        }
        return String(format: "%.1f mi", miles)
    }
}
