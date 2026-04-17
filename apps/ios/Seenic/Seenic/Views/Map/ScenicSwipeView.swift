import SwiftUI
import MapKit

struct ScenicSwipeView: View {
    let allScenics: [Post]
    let destination: MKMapItem
    let originLocation: CLLocation
    var onComplete: (MKRoute?, [Post], MKMapItem?) -> Void

    @State private var scenicQueue: [Post] = []
    @State private var acceptedStops: [Post] = []
    @State private var currentIndex = 0
    @State private var estimatedTime: TimeInterval = 0
    @State private var estimatedDistance: Double = 0
    @State private var isFinishing = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            // Background
            SeenicColor.dark
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(.ultraThinMaterial, in: Circle())
                    }

                    Spacer()

                    VStack(spacing: 2) {
                        Text("Build Your Route")
                            .font(SeenicFont.body(14, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("\(scenicQueue.count - currentIndex) scenics left")
                            .font(SeenicFont.body(11))
                            .foregroundStyle(.white.opacity(0.4))
                    }

                    Spacer()

                    // Done button
                    Button { finishRoute() } label: {
                        Text("Done")
                            .font(SeenicFont.body(15, weight: .semibold))
                            .foregroundStyle(SeenicColor.golden)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(.white.opacity(0.1)))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // Card stack
                ZStack {
                    if currentIndex < scenicQueue.count {
                        // Next card (behind)
                        if currentIndex + 1 < scenicQueue.count {
                            cardPlaceholder(for: scenicQueue[currentIndex + 1])
                                .scaleEffect(0.92)
                                .opacity(0.5)
                        }

                        // Current card
                        ScenicSwipeCard(
                            post: scenicQueue[currentIndex],
                            detourMinutes: 0,
                            onSwiped: { accepted in
                                handleSwipe(accepted: accepted)
                            }
                        )
                        .id(scenicQueue[currentIndex].id)
                    } else {
                        // All done
                        allDoneView
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Bottom status bar
                bottomBar
            }

            if isFinishing {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                VStack(spacing: 16) {
                    ProgressView()
                        .tint(SeenicColor.golden)
                        .scaleEffect(1.5)
                    Text("Building your route...")
                        .font(SeenicFont.body(15))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            buildQueue()
        }
    }

    // MARK: - All Done View

    private var allDoneView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.circle")
                .font(.system(size: 56, weight: .thin))
                .foregroundStyle(SeenicColor.golden)
            Text("You've seen them all!")
                .font(SeenicFont.display(24, weight: .medium))
                .italic()
                .foregroundStyle(.white)
            Text("\(acceptedStops.count) scenic stops added")
                .font(SeenicFont.body(15))
                .foregroundStyle(.white.opacity(0.5))

            Button { finishRoute() } label: {
                Text("Build Route")
                    .font(SeenicFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(SeenicColor.goldenGradient)
                    )
            }
            .padding(.horizontal, 32)
            Spacer()
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack(spacing: 0) {
            // Accepted count
            VStack(spacing: 2) {
                Text("\(acceptedStops.count)")
                    .font(SeenicFont.body(20, weight: .bold))
                    .foregroundStyle(SeenicColor.golden)
                Text("stops")
                    .font(SeenicFont.body(10))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .frame(maxWidth: .infinity)

            // Swipe hints
            VStack(spacing: 6) {
                HStack(spacing: 24) {
                    VStack(spacing: 2) {
                        Image(systemName: "hand.point.left")
                            .font(.system(size: 16))
                            .foregroundStyle(.red.opacity(0.5))
                        Text("Skip")
                            .font(SeenicFont.body(10))
                            .foregroundStyle(.white.opacity(0.3))
                    }
                    VStack(spacing: 2) {
                        Image(systemName: "hand.point.right")
                            .font(.system(size: 16))
                            .foregroundStyle(SeenicColor.sage)
                        Text("Add")
                            .font(SeenicFont.body(10))
                            .foregroundStyle(.white.opacity(0.3))
                    }
                }
            }
            .frame(maxWidth: .infinity)

            // Progress
            VStack(spacing: 2) {
                Text("\(currentIndex)/\(scenicQueue.count)")
                    .font(SeenicFont.body(20, weight: .bold))
                    .foregroundStyle(.white)
                Text("viewed")
                    .font(SeenicFont.body(10))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(.ultraThinMaterial)
    }

    // MARK: - Card Placeholder (background card)

    private func cardPlaceholder(for post: Post) -> some View {
        GeometryReader { geo in
            AsyncImage(url: post.imageURL) { phase in
                if case .success(let image) = phase {
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
    }

    // MARK: - Logic

    private func buildQueue() {
        // Sort scenics by geographic position along the route
        // Simple approach: sort by latitude (north-south) or by distance from origin
        let originCoord = originLocation.coordinate
        let destCoord = destination.placemark.coordinate

        scenicQueue = allScenics
            .filter { $0.latitude != nil && $0.longitude != nil }
            .sorted { a, b in
                // Project onto route: how far along the origin→dest line is this post?
                let aProgress = routeProgress(
                    point: (a.latitude!, a.longitude!),
                    from: (originCoord.latitude, originCoord.longitude),
                    to: (destCoord.latitude, destCoord.longitude)
                )
                let bProgress = routeProgress(
                    point: (b.latitude!, b.longitude!),
                    from: (originCoord.latitude, originCoord.longitude),
                    to: (destCoord.latitude, destCoord.longitude)
                )
                return aProgress < bProgress
            }
    }

    private func handleSwipe(accepted: Bool) {
        if accepted && currentIndex < scenicQueue.count {
            acceptedStops.append(scenicQueue[currentIndex])
        }
        currentIndex += 1
    }

    private func finishRoute() {
        guard !isFinishing else { return }
        if acceptedStops.isEmpty {
            dismiss()
            return
        }

        isFinishing = true

        // Calculate route through accepted stops
        var waypoints = [MKMapItem(placemark: MKPlacemark(coordinate: originLocation.coordinate))]
        for stop in acceptedStops {
            if let lat = stop.latitude, let lng = stop.longitude {
                waypoints.append(MKMapItem(placemark: MKPlacemark(
                    coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng)
                )))
            }
        }
        waypoints.append(destination)

        // Calculate the full route (first to last for now)
        let request = MKDirections.Request()
        request.source = waypoints.first
        request.destination = waypoints.last
        request.transportType = .automobile

        MKDirections(request: request).calculate { response, _ in
            let route = response?.routes.first
            onComplete(route, acceptedStops, destination)
            isFinishing = false
            dismiss()
        }
    }

    // Project a point onto the line from→to, return 0..1 progress
    private func routeProgress(point: (Double, Double), from: (Double, Double), to: (Double, Double)) -> Double {
        let dx = to.1 - from.1
        let dy = to.0 - from.0
        let len2 = dx * dx + dy * dy
        guard len2 > 0 else { return 0 }
        let t = ((point.1 - from.1) * dx + (point.0 - from.0) * dy) / len2
        return max(0, min(1, t))
    }
}
