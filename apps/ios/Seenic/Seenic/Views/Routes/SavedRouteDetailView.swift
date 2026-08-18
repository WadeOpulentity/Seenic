import SwiftUI
import MapKit
import CoreLocation

struct SavedRouteDetailView: View {
    let routeId: String
    var onChanged: (() -> Void)? = nil

    @Environment(\.services) private var services
    @Environment(\.locationManager) private var locationManager
    @Environment(\.appState) private var appState
    @Environment(\.dismiss) private var dismissView

    @State private var bundle: RouteWithStops?
    @State private var isLoading = true
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var showRenameAlert = false
    @State private var renameText = ""
    @State private var showDeleteConfirm = false
    @State private var showLocationPrime = false
    @State private var showNavAppChooser = false
    @State private var pendingLaunchFromCurrent = true
    @State private var planFromStop: Post? = nil
    @State private var showEditStops = false
    @State private var showReportSheet = false
    @State private var isCopying = false
    @State private var copiedRouteId: String? = nil

    private var isOwner: Bool {
        guard let route = bundle?.route else { return false }
        return route.userId.lowercased() == (appState.currentUser?.id ?? "").lowercased()
    }

    private let store = ActiveRouteStore.shared
    private let tracker = RouteTrackingManager.shared

    var body: some View {
        ZStack {
            SeenicColor.dark.ignoresSafeArea()

            if isLoading {
                ProgressView()
                    .tint(.white)
            } else if let bundle {
                content(bundle: bundle)
            } else {
                EmptyStateView(icon: "exclamationmark.triangle", title: "Couldn't load route", subtitle: "Try again later")
                    .foregroundStyle(.white)
            }
        }
        .preferredColorScheme(.dark)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(bundle?.route.name ?? "Route")
                    .font(SeenicFont.body(16, weight: .semibold))
                    .foregroundStyle(.white)
            }
            if let bundle {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        if isOwner {
                            Button {
                                renameText = bundle.route.name
                                showRenameAlert = true
                            } label: { Label("Rename", systemImage: "pencil") }

                            Button {
                                showEditStops = true
                            } label: { Label("Edit Stops", systemImage: "arrow.up.arrow.down") }

                            Button {
                                Task { await togglePublic() }
                            } label: {
                                Label(bundle.route.isPublic ? "Make Private" : "Make Public",
                                      systemImage: bundle.route.isPublic ? "lock" : "globe")
                            }

                            Button {
                                Task { await duplicate() }
                            } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                        }

                        ShareLink(item: shareString(bundle: bundle)) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }

                        Divider()

                        if isOwner {
                            Button(role: .destructive) {
                                showDeleteConfirm = true
                            } label: { Label("Delete", systemImage: "trash") }
                        } else {
                            Button(role: .destructive) {
                                showReportSheet = true
                            } label: { Label("Report Route", systemImage: "flag") }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
            }
        }
        .task { await load() }
        .alert("Rename Route", isPresented: $showRenameAlert) {
            TextField("Route name", text: $renameText)
            Button("Save") { Task { await rename() } }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete this route?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { Task { await deleteRoute() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This can't be undone.")
        }
        .sheet(isPresented: $showLocationPrime) {
            LocationPrimeSheet {
                showLocationPrime = false
                tracker.requestAlwaysAuthorization()
                // We'll launch regardless of decision — tracker will only register
                // geofences if Always is granted.
                continueLaunch()
            }
            .presentationDetents([.medium])
        }
        .fullScreenCover(item: $planFromStop) { post in
            RouteSearchView(initialPostStops: [post]) { _, _, _, _ in }
        }
        .sheet(isPresented: $showEditStops) {
            if let bundle {
                EditStopsSheet(bundle: bundle) { orderedPostIds in
                    Task {
                        try? await services.routes.updateStops(routeId: routeId, orderedPostIds: orderedPostIds)
                        await load()
                        onChanged?()
                    }
                }
            }
        }
        .sheet(isPresented: $showReportSheet) {
            ReportSheet(target: .route(id: routeId))
        }
        .confirmationDialog("Open in", isPresented: $showNavAppChooser, titleVisibility: .visible) {
            Button("Apple Maps") {
                NavigationLauncher.preferred = .apple
                showNavAppChooser = false
                performLaunch(app: .apple)
            }
            Button("Google Maps") {
                NavigationLauncher.preferred = .google
                showNavAppChooser = false
                performLaunch(app: .google)
            }
            Button("Cancel", role: .cancel) { showNavAppChooser = false }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private func content(bundle: RouteWithStops) -> some View {
        let stops = bundle.stops.sorted { $0.position < $1.position }
        let byPost = Dictionary(uniqueKeysWithValues: bundle.posts.map { ($0.id, $0) })

        ScrollView {
            VStack(spacing: 18) {
                heroMap(bundle: bundle).frame(height: 220)

                progressHeader(bundle: bundle)

                stopList(stops: stops, byPost: byPost)

                actionButtons(bundle: bundle)
            }
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
    }

    private func heroMap(bundle: RouteWithStops) -> some View {
        Map(position: $cameraPosition, interactionModes: [.pan, .zoom]) {
            ForEach(bundle.orderedPosts) { post in
                if let lat = post.latitude, let lng = post.longitude {
                    Annotation(post.title, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng)) {
                        ZStack {
                            Circle()
                                .fill(stopIsVisited(post: post, bundle: bundle) ? SeenicColor.sage : SeenicColor.golden)
                                .frame(width: 14, height: 14)
                            Circle()
                                .stroke(.white, lineWidth: 2)
                                .frame(width: 14, height: 14)
                        }
                    }
                }
            }

            if let polyline = makePolyline(posts: bundle.orderedPosts, destLat: bundle.route.destinationLat, destLng: bundle.route.destinationLng) {
                MapPolyline(polyline)
                    .stroke(SeenicColor.golden, lineWidth: 3)
            }
        }
        .onAppear { fitCamera(to: bundle) }
    }

    private func progressHeader(bundle: RouteWithStops) -> some View {
        HStack(spacing: 14) {
            ProgressRing(fraction: bundle.totalCount == 0 ? 0 : Double(bundle.visitedCount) / Double(bundle.totalCount))
                .frame(width: 54, height: 54)
                .overlay {
                    Text("\(bundle.visitedCount)/\(bundle.totalCount)")
                        .font(SeenicFont.body(12, weight: .semibold))
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(bundle.route.destinationName ?? "Route")
                    .font(SeenicFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                HStack(spacing: 10) {
                    if let d = bundle.route.distanceMeters {
                        Label(formatMiles(d), systemImage: "road.lanes")
                            .labelStyle(.titleAndIcon)
                    }
                    if let t = bundle.route.durationSeconds {
                        Label(formatHoursMinutes(t), systemImage: "clock")
                            .labelStyle(.titleAndIcon)
                    }
                    if bundle.route.isPublic {
                        Label("Public", systemImage: "globe")
                            .labelStyle(.titleAndIcon)
                    }
                }
                .font(SeenicFont.body(12))
                .foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
        }
        .padding(.horizontal, 16)
    }

    private func stopList(stops: [RouteStop], byPost: [String: Post]) -> some View {
        VStack(spacing: 10) {
            ForEach(Array(stops.enumerated()), id: \.element.id) { idx, stop in
                if let post = byPost[stop.postId] {
                    stopRow(index: idx, post: post, visited: stop.isVisited)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func stopRow(index: Int, post: Post, visited: Bool) -> some View {
        stopRowContent(index: index, post: post, visited: visited)
            .contextMenu {
                Button {
                    planFromStop = post
                } label: {
                    Label("Start new route from here", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                }
            }
    }

    private func stopRowContent(index: Int, post: Post, visited: Bool) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(visited ? SeenicColor.sage : SeenicColor.golden.opacity(0.25))
                    .frame(width: 26, height: 26)
                if visited {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    Text("\(index + 1)")
                        .font(SeenicFont.body(12, weight: .semibold))
                        .foregroundStyle(SeenicColor.golden)
                }
            }

            AsyncImage(url: post.imageURL) { phase in
                switch phase {
                case .success(let img): img.resizable().aspectRatio(contentMode: .fill)
                default: SeenicColor.mist
                }
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(post.title)
                    .font(SeenicFont.body(14, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(post.location)
                    .font(SeenicFont.body(11))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(.white.opacity(visited ? 0.03 : 0.06))
        )
    }

    @ViewBuilder
    private func actionButtons(bundle: RouteWithStops) -> some View {
        if isOwner {
            ownerActionButtons(bundle: bundle)
        } else {
            visitorActionButtons(bundle: bundle)
        }
    }

    /// Community view: you can't run someone else's route directly — save a copy first.
    @ViewBuilder
    private func visitorActionButtons(bundle: RouteWithStops) -> some View {
        VStack(spacing: 10) {
            if let copiedRouteId {
                NavigationLink {
                    SavedRouteDetailView(routeId: copiedRouteId)
                } label: {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Saved — Open My Copy")
                            .font(SeenicFont.body(17, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(SeenicColor.sage)
                    )
                }
            } else {
                Button {
                    Task { await saveACopy() }
                } label: {
                    HStack {
                        if isCopying {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "square.and.arrow.down")
                            Text("Save a Copy")
                                .font(SeenicFont.body(17, weight: .semibold))
                        }
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(SeenicColor.goldenGradient)
                    )
                }
                .disabled(isCopying)

                Text("Copies the \(bundle.totalCount) stops into your routes so you can drive it yourself.")
                    .font(SeenicFont.body(12))
                    .foregroundStyle(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func ownerActionButtons(bundle: RouteWithStops) -> some View {
        let hasRemaining = bundle.visitedCount < bundle.totalCount
        VStack(spacing: 10) {
            Button {
                startOrContinue(bundle: bundle, fromCurrent: true)
            } label: {
                HStack {
                    Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                    Text(hasRemaining ? (bundle.visitedCount == 0 ? "Start Route" : "Continue") : "Route Complete")
                        .font(SeenicFont.body(17, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .fill(hasRemaining ? AnyShapeStyle(SeenicColor.goldenGradient) : AnyShapeStyle(SeenicColor.sage))
                )
            }
            .disabled(!hasRemaining)

            if bundle.visitedCount > 0 {
                Button {
                    Task { await restart() }
                } label: {
                    Text("Restart from beginning")
                        .font(SeenicFont.body(14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .stroke(.white.opacity(0.18), lineWidth: 1)
                        )
                }
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Actions

    private func load() async {
        do {
            bundle = try await services.routes.fetchRouteWithStops(routeId: routeId)
        } catch {}
        isLoading = false
    }

    private func rename() async {
        let newName = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !newName.isEmpty else { return }
        try? await services.routes.renameRoute(routeId: routeId, name: newName)
        await load()
        onChanged?()
    }

    private func togglePublic() async {
        guard let route = bundle?.route else { return }
        try? await services.routes.setPublic(routeId: routeId, isPublic: !route.isPublic)
        await load()
        onChanged?()
    }

    private func duplicate() async {
        _ = try? await services.routes.duplicateRoute(sourceId: routeId, newName: nil)
        onChanged?()
    }

    private func saveACopy() async {
        isCopying = true
        if let newId = try? await services.routes.savePublicRouteCopy(sourceId: routeId) {
            copiedRouteId = newId
            HapticEngine.success()
        }
        isCopying = false
    }

    private func deleteRoute() async {
        try? await services.routes.deleteRoute(routeId: routeId)
        onChanged?()
        dismissView()
    }

    private func restart() async {
        try? await services.routes.clearVisited(routeId: routeId)
        await load()
    }

    /// Entry point for Continue / Start. Handles permission prompt then nav-app choice.
    private func startOrContinue(bundle: RouteWithStops, fromCurrent: Bool) {
        pendingLaunchFromCurrent = fromCurrent

        if !tracker.hasAlwaysAuthorization {
            showLocationPrime = true
            return
        }
        continueLaunch()
    }

    private func continueLaunch() {
        if let preferred = NavigationLauncher.preferred {
            performLaunch(app: preferred)
        } else {
            showNavAppChooser = true
        }
    }

    private func performLaunch(app: NavApp) {
        guard let bundle else { return }

        // Start tracking in-app so the bar shows up and geofences register.
        tracker.startTracking(route: bundle)
        Task { try? await services.routes.touchResumed(routeId: routeId) }

        // Build waypoints for the nav app from unvisited stops only.
        let byId = Dictionary(uniqueKeysWithValues: bundle.posts.map { ($0.id, $0) })
        let stops = bundle.stops
            .sorted { $0.position < $1.position }
            .filter { !$0.isVisited }
            .compactMap { stop -> (CLLocationCoordinate2D, String)? in
                guard let post = byId[stop.postId],
                      let lat = post.latitude, let lng = post.longitude else { return nil }
                return (CLLocationCoordinate2D(latitude: lat, longitude: lng), post.title)
            }
            .map { (coordinate: $0.0, name: $0.1) }

        guard let destLat = bundle.route.destinationLat,
              let destLng = bundle.route.destinationLng else {
            // If we don't have a stored destination, use the last stop as destination.
            guard let last = stops.last else { return }
            let waypoints = Array(stops.dropLast())
            NavigationLauncher.launch(
                waypoints: waypoints,
                destination: (last.coordinate, last.name),
                using: app
            )
            return
        }

        let destination = (
            CLLocationCoordinate2D(latitude: destLat, longitude: destLng),
            bundle.route.destinationName ?? "Destination"
        )

        NavigationLauncher.launch(
            waypoints: stops,
            destination: destination,
            using: app
        )
    }

    // MARK: - Helpers

    private func stopIsVisited(post: Post, bundle: RouteWithStops) -> Bool {
        bundle.stops.first(where: { $0.postId == post.id })?.isVisited ?? false
    }

    private func shareString(bundle: RouteWithStops) -> String {
        "Check out my Seenic route: \(bundle.route.name) — \(bundle.totalCount) scenic stops"
    }

    private func fitCamera(to bundle: RouteWithStops) {
        let coords = bundle.orderedPosts.compactMap { post -> CLLocationCoordinate2D? in
            guard let lat = post.latitude, let lng = post.longitude else { return nil }
            return CLLocationCoordinate2D(latitude: lat, longitude: lng)
        }
        guard !coords.isEmpty else { return }

        let lats = coords.map(\.latitude)
        let lngs = coords.map(\.longitude)
        let minLat = lats.min()!, maxLat = lats.max()!
        let minLng = lngs.min()!, maxLng = lngs.max()!

        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLng + maxLng) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max(maxLat - minLat, 0.05) * 1.4,
            longitudeDelta: max(maxLng - minLng, 0.05) * 1.4
        )
        cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
    }

    private func makePolyline(posts: [Post], destLat: Double?, destLng: Double?) -> MKPolyline? {
        var coords: [CLLocationCoordinate2D] = []
        for post in posts {
            if let lat = post.latitude, let lng = post.longitude {
                coords.append(CLLocationCoordinate2D(latitude: lat, longitude: lng))
            }
        }
        if let dLat = destLat, let dLng = destLng {
            coords.append(CLLocationCoordinate2D(latitude: dLat, longitude: dLng))
        }
        guard coords.count >= 2 else { return nil }
        return MKPolyline(coordinates: coords, count: coords.count)
    }

    private func formatMiles(_ meters: Double) -> String {
        let miles = meters / 1609.34
        return miles >= 100 ? "\(Int(miles)) mi" : String(format: "%.0f mi", miles)
    }

    private func formatHoursMinutes(_ seconds: Double) -> String {
        let h = Int(seconds) / 3600
        let m = (Int(seconds) % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}

// MARK: - Progress Ring

private struct ProgressRing: View {
    let fraction: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.12), lineWidth: 4)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, fraction)))
                .stroke(
                    SeenicColor.golden,
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
    }
}

// MARK: - Location Priming Sheet

private struct LocationPrimeSheet: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "location.north.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(SeenicColor.golden)
                .padding(.top, 24)

            Text("Auto-check scenic stops")
                .font(SeenicFont.body(20, weight: .semibold))
                .foregroundStyle(.white)

            Text("Seenic will use your location only while a route is active — we set up geofences around each stop so we can check them off as you pass. No background tracking outside of an active route.")
                .font(SeenicFont.body(14))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Spacer(minLength: 0)

            Button {
                onContinue()
            } label: {
                Text("Allow Location Access")
                    .font(SeenicFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(SeenicColor.goldenGradient)
                    )
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SeenicColor.dark)
        .preferredColorScheme(.dark)
    }
}
