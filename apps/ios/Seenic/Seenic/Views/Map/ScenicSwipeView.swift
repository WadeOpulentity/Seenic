import SwiftUI
import MapKit

struct ScenicSwipeView: View {
    let allScenics: [Post]
    let destination: MKMapItem
    let originLocation: CLLocation
    let totalMiles: Double
    var onComplete: (MKRoute?, [Post], MKMapItem?, DensityTier) -> Void

    @State private var state: RouteBuildState?
    @State private var density: DensityTier
    @State private var isFinishing = false
    @State private var showDensitySheet = false
    @Environment(\.dismiss) private var dismiss

    init(
        allScenics: [Post],
        destination: MKMapItem,
        originLocation: CLLocation,
        totalMiles: Double,
        initialDensity: DensityTier? = nil,
        onComplete: @escaping (MKRoute?, [Post], MKMapItem?, DensityTier) -> Void
    ) {
        self.allScenics = allScenics
        self.destination = destination
        self.originLocation = originLocation
        self.totalMiles = totalMiles
        self.onComplete = onComplete
        _density = State(initialValue: initialDensity ?? .scenic)
    }

    var body: some View {
        ZStack {
            SeenicColor.dark.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                if let state {
                    infoRow(state: state)
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                }

                // Card area
                ZStack {
                    if let state, let current = state.currentCard {
                        // Current card
                        ScenicSwipeCard(
                            post: current,
                            detourMinutes: 0,
                            onSwiped: { accepted in
                                handleSwipe(accepted: accepted)
                            }
                        )
                        .id(current.id)
                    } else if state?.isExhausted == true || allScenics.isEmpty {
                        allDoneView
                    } else if let state, let next = state.nextSegmentWithCandidate {
                        jumpPromptCard(state: state, next: next)
                    } else {
                        allDoneView
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                bottomBar
            }

            if let state {
                WraparoundProgressBorder(
                    segments: state.segments,
                    currentProgress: state.currentEntry?.progress,
                    trailProgress: state.trailProgress
                )
            }

            if isFinishing {
                Color.black.opacity(0.5).ignoresSafeArea()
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
        .sheet(isPresented: $showDensitySheet) {
            densitySheet
                .presentationDetents([.height(280)])
                .presentationDragIndicator(.visible)
                .presentationBackground(SeenicColor.dark)
        }
        .onAppear { buildState() }
    }

    private var densitySheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Route density")
                    .font(SeenicFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                Text("How many scenic stops along this route?")
                    .font(SeenicFont.body(13))
                    .foregroundStyle(.white.opacity(0.5))
            }

            if let state {
                DensityPickerView(
                    selection: $density,
                    totalMiles: totalMiles,
                    onChange: { new in
                        state.setDensity(new)
                    }
                )
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(.ultraThinMaterial, in: Circle())
            }

            Spacer()

            Text("Build Your Route")
                .font(SeenicFont.body(15, weight: .semibold))
                .foregroundStyle(.white)

            Spacer()

            Button { finishRoute() } label: {
                Text("Done")
                    .font(SeenicFont.body(15, weight: .semibold))
                    .foregroundStyle(SeenicColor.golden)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(.white.opacity(0.1)))
            }
        }
    }

    // MARK: - Info row (density pill + next-stop readout)

    private func infoRow(state: RouteBuildState) -> some View {
        HStack(spacing: 10) {
            DensityPill(
                tier: density,
                totalMiles: totalMiles,
                onTap: { showDensitySheet = true }
            )

            Spacer()

            nextStopReadout(state: state)
        }
    }

    private func nextStopReadout(state: RouteBuildState) -> some View {
        let entry = state.currentEntry
        let cardMile = Int((entry?.progress ?? 0) * totalMiles)
        let acceptedNow = state.acceptedStops.count
        let targetNow = state.targetStops

        return HStack(spacing: 6) {
            Image(systemName: "arrow.right.circle.fill")
                .font(.system(size: 11))
                .foregroundStyle(SeenicColor.golden.opacity(0.8))
            Text("\(cardMile)mi in · \(acceptedNow)/\(targetNow) picked")
                .font(SeenicFont.body(11, weight: .medium))
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
        }
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 16) {
            HStack(spacing: 6) {
                Image(systemName: "hand.point.left")
                    .font(.system(size: 14))
                    .foregroundStyle(.red.opacity(0.6))
                Text("Skip")
                    .font(SeenicFont.body(12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }

            Spacer()

            if let state, let seg = state.currentSegment {
                HStack(spacing: 6) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 11))
                        .foregroundStyle(SeenicColor.golden.opacity(0.7))
                    Text("Approaching \(seg.endLabel)")
                        .font(SeenicFont.body(12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(1)
                }
            }

            Spacer()

            HStack(spacing: 6) {
                Text("Add")
                    .font(SeenicFont.body(12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                Image(systemName: "hand.point.right")
                    .font(.system(size: 14))
                    .foregroundStyle(SeenicColor.sage)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 20)
        .background(.ultraThinMaterial)
    }

    // MARK: - Jump prompt card

    private func jumpPromptCard(state: RouteBuildState, next: RouteSegment) -> some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "arrow.right.to.line")
                .font(.system(size: 40, weight: .thin))
                .foregroundStyle(SeenicColor.golden)
            Text("No more scenics in this stretch")
                .font(SeenicFont.body(16, weight: .semibold))
                .foregroundStyle(.white)
            Text("Jump ahead to the next segment and keep building.")
                .font(SeenicFont.body(13))
                .foregroundStyle(.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                state.jump(toSegment: next)
                HapticEngine.selection()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "forward.fill")
                    Text("Skip to \(next.endLabel)")
                        .font(SeenicFont.body(15, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Capsule().fill(SeenicColor.goldenGradient))
            }
            Spacer()
        }
    }

    // MARK: - All done view

    private var allDoneView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.circle")
                .font(.system(size: 56, weight: .thin))
                .foregroundStyle(SeenicColor.golden)
            Text(state?.hasHitTarget == true ? "Route complete!" : "You've seen them all!")
                .font(SeenicFont.display(24, weight: .medium))
                .italic()
                .foregroundStyle(.white)
            Text("\(state?.acceptedCount ?? 0) scenic stops added")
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

    // MARK: - Logic

    private func buildState() {
        let origin = originLocation.coordinate
        let destCoord = destination.placemark.coordinate
        let anchors = RouteCorridorBuilder.anchors(origin: origin, destination: destCoord)
        let segments = RouteCorridorBuilder.segments(
            origin: origin,
            destination: destCoord,
            originLabel: "Start",
            destinationLabel: destination.name ?? "Destination",
            anchors: anchors
        )
        let ordered = RouteCorridorBuilder.postsWithProgress(allScenics, origin: origin, destination: destCoord)
        state = RouteBuildState(
            ordered: ordered,
            segments: segments,
            origin: origin,
            destination: destCoord,
            totalMiles: totalMiles,
            density: density
        )
    }

    private func handleSwipe(accepted: Bool) {
        guard let state else { return }
        if accepted {
            state.accept()
            HapticEngine.selection()
            if state.hasHitTarget {
                // Give a moment for the UI to settle before closing
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    finishRoute()
                }
            }
        } else {
            state.skip()
        }
    }

    private func finishRoute() {
        guard !isFinishing else { return }
        guard let state else { dismiss(); return }
        let stops = state.acceptedStops
        if stops.isEmpty {
            dismiss()
            return
        }

        isFinishing = true

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: originLocation.coordinate))
        request.destination = destination
        request.transportType = .automobile

        MKDirections(request: request).calculate { response, _ in
            let route = response?.routes.first
            onComplete(route, stops, destination, density)
            isFinishing = false
            dismiss()
        }
    }
}
