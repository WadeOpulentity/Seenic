import Foundation
import CoreLocation
import MapKit

// Pure-logic helpers that turn an origin → destination + candidate posts into
// a gap-aware swipe queue and a segmented progress track.
enum RouteCorridorBuilder {

    // MARK: - Anchor selection

    // Picks major cities whose projection onto origin→dest lies within
    // a corridor around the route. Returns anchors ordered by progress (0..1).
    static func anchors(
        origin: CLLocationCoordinate2D,
        destination: CLLocationCoordinate2D,
        maxCount: Int = 3,
        corridorMiles: Double = 60
    ) -> [AnchorCity] {
        let minSpacing = 0.22 // min progress distance between any two chosen anchors
        let edgeBuffer = 0.12 // don't pick anchors within this of origin/destination
        let corridorMeters = corridorMiles * 1609.34

        let candidates: [(AnchorCity, Double)] = AnchorCityDatabase.all.compactMap { city in
            let progress = routeProgress(
                point: (city.lat, city.lng),
                from: (origin.latitude, origin.longitude),
                to: (destination.latitude, destination.longitude)
            )
            guard progress > edgeBuffer, progress < (1 - edgeBuffer) else { return nil }
            let perpendicular = perpendicularMeters(
                point: (city.lat, city.lng),
                from: (origin.latitude, origin.longitude),
                to: (destination.latitude, destination.longitude)
            )
            guard perpendicular <= corridorMeters else { return nil }
            return (city, progress)
        }

        // Greedy: rank by population, accept if far enough from already-chosen anchors.
        let byPop = candidates.sorted { $0.0.population > $1.0.population }
        var chosen: [(AnchorCity, Double)] = []
        for (city, progress) in byPop {
            if chosen.count >= maxCount { break }
            let tooClose = chosen.contains { abs($0.1 - progress) < minSpacing }
            if !tooClose {
                chosen.append((city, progress))
            }
        }
        return chosen.sorted { $0.1 < $1.1 }.map(\.0)
    }

    // MARK: - Segments

    // Build origin → anchor → ... → destination segments. The first and last
    // segments bracket origin/destination; middles go anchor → anchor.
    static func segments(
        origin: CLLocationCoordinate2D,
        destination: CLLocationCoordinate2D,
        originLabel: String,
        destinationLabel: String,
        anchors: [AnchorCity]
    ) -> [RouteSegment] {
        let anchorsWithProgress: [(AnchorCity, Double)] = anchors.map { anchor in
            let progress = routeProgress(
                point: (anchor.lat, anchor.lng),
                from: (origin.latitude, origin.longitude),
                to: (destination.latitude, destination.longitude)
            )
            return (anchor, progress)
        }

        var segments: [RouteSegment] = []
        var previousProgress = 0.0
        var previousAnchor: AnchorCity? = nil

        for (anchor, progress) in anchorsWithProgress {
            segments.append(RouteSegment(
                id: "seg-\(segments.count)",
                startAnchor: previousAnchor,
                endAnchor: anchor,
                startProgress: previousProgress,
                endProgress: progress,
                endLabel: anchor.shortLabel
            ))
            previousProgress = progress
            previousAnchor = anchor
        }

        // Final segment to destination
        segments.append(RouteSegment(
            id: "seg-\(segments.count)",
            startAnchor: previousAnchor,
            endAnchor: nil,
            startProgress: previousProgress,
            endProgress: 1.0,
            endLabel: destinationLabel
        ))

        _ = originLabel // reserved for future origin-label use
        return segments
    }

    // MARK: - Post progress

    // Stamps every candidate post with its progress along origin→dest, sorted ascending.
    // Posts without coordinates are filtered out.
    static func postsWithProgress(
        _ posts: [Post],
        origin: CLLocationCoordinate2D,
        destination: CLLocationCoordinate2D
    ) -> [(Post, Double)] {
        posts.compactMap { post -> (Post, Double)? in
            guard let lat = post.latitude, let lng = post.longitude else { return nil }
            let progress = routeProgress(
                point: (lat, lng),
                from: (origin.latitude, origin.longitude),
                to: (destination.latitude, destination.longitude)
            )
            return (post, progress)
        }
        .sorted { $0.1 < $1.1 }
    }

    // MARK: - Geometry

    // Projects point onto the origin→dest line and returns clamped [0,1].
    static func routeProgress(
        point: (Double, Double),
        from: (Double, Double),
        to: (Double, Double)
    ) -> Double {
        let dx = to.1 - from.1
        let dy = to.0 - from.0
        let len2 = dx * dx + dy * dy
        guard len2 > 0 else { return 0 }
        let t = ((point.1 - from.1) * dx + (point.0 - from.0) * dy) / len2
        return max(0, min(1, t))
    }

    // Approx perpendicular distance from point to origin→dest line in meters.
    // Uses equirectangular projection — good enough for continental scale.
    static func perpendicularMeters(
        point: (Double, Double),
        from: (Double, Double),
        to: (Double, Double)
    ) -> Double {
        let midLat = (from.0 + to.0) / 2
        let metersPerDegLat = 111_111.0
        let metersPerDegLng = 111_111.0 * cos(midLat * .pi / 180)

        let px = (point.1 - from.1) * metersPerDegLng
        let py = (point.0 - from.0) * metersPerDegLat
        let dx = (to.1 - from.1) * metersPerDegLng
        let dy = (to.0 - from.0) * metersPerDegLat

        let len2 = dx * dx + dy * dy
        guard len2 > 0 else { return 0 }
        let cross = abs(px * dy - py * dx)
        return cross / sqrt(len2)
    }
}

// MARK: - Build state for the swipe view

@Observable
final class RouteBuildState {
    private(set) var ordered: [(post: Post, progress: Double)]
    private(set) var acceptedIds: Set<String> = []
    private(set) var skippedIds: Set<String> = []
    var density: DensityTier
    let segments: [RouteSegment]
    let origin: CLLocationCoordinate2D
    let destination: CLLocationCoordinate2D
    let totalMiles: Double

    // Cursor in [0,1]. The next card shown must have progress >= cursor,
    // unless user explicitly jumps to a segment.
    private(set) var cursor: Double = 0.0

    // Points at the current index in `ordered` that we've advanced to.
    private(set) var pointer: Int = 0

    init(
        ordered: [(Post, Double)],
        segments: [RouteSegment],
        origin: CLLocationCoordinate2D,
        destination: CLLocationCoordinate2D,
        totalMiles: Double,
        density: DensityTier
    ) {
        self.ordered = ordered
        self.segments = segments
        self.origin = origin
        self.destination = destination
        self.totalMiles = totalMiles
        self.density = density
    }

    // The post currently shown. Returns nil if queue exhausted.
    var currentCard: Post? {
        currentEntry?.post
    }

    var currentEntry: (post: Post, progress: Double)? {
        guard pointer < ordered.count else { return nil }
        return ordered[pointer]
    }

    // Accepted posts in progress order.
    var acceptedStops: [Post] {
        ordered.filter { acceptedIds.contains($0.post.id) }.map(\.post)
    }

    // Count of committed stops per segment (for the progress bar).
    func acceptedCount(inSegment segment: RouteSegment) -> Int {
        ordered.reduce(0) { count, pair in
            guard acceptedIds.contains(pair.post.id) else { return count }
            return (pair.progress >= segment.startProgress && pair.progress < segment.endProgress)
                ? count + 1
                : count
        }
    }

    var targetStops: Int { density.targetStops }
    var acceptedCount: Int { acceptedIds.count }
    var hasHitTarget: Bool { acceptedCount >= targetStops }

    // The furthest progress reached by any accepted stop — drives the
    // golden "snake" trail around the screen. No pick yet = 0.
    var trailProgress: Double {
        ordered
            .filter { acceptedIds.contains($0.post.id) }
            .map(\.progress)
            .max() ?? 0.0
    }

    // Where along the route the next pick has to be (as a fraction).
    var nextAllowedProgress: Double { cursor }

    var milesToNextSlot: Double {
        guard let entry = currentEntry else { return 0 }
        let delta = max(0, cursor - entry.progress)
        return delta * totalMiles
    }

    // Segment containing the currently-shown card.
    var currentSegment: RouteSegment? {
        guard let entry = currentEntry else { return segments.last }
        return segments.first { entry.progress >= $0.startProgress && entry.progress < $0.endProgress }
            ?? segments.last
    }

    // MARK: - Swipe actions

    func accept() {
        guard let entry = currentEntry else { return }
        acceptedIds.insert(entry.post.id)
        cursor = min(1.0, entry.progress + density.gapFraction)
        advanceToCursor()
    }

    func skip() {
        guard let entry = currentEntry else { return }
        skippedIds.insert(entry.post.id)
        pointer += 1
        // cursor doesn't advance on skip — we just try the next post
    }

    // Jump the cursor to a segment boundary (user tapped an anchor chip).
    func jump(toSegment segment: RouteSegment) {
        cursor = segment.startProgress
        advanceToCursor()
    }

    // Density changed mid-session — recompute gap from most-recent commit.
    func setDensity(_ new: DensityTier) {
        density = new
        if let last = ordered.filter({ acceptedIds.contains($0.post.id) }).last {
            cursor = min(1.0, last.progress + density.gapFraction)
        } else {
            cursor = 0.0
        }
        advanceToCursor()
    }

    // Move pointer forward until we reach a post with progress >= cursor
    // that isn't already accepted or skipped.
    private func advanceToCursor() {
        while pointer < ordered.count {
            let entry = ordered[pointer]
            if acceptedIds.contains(entry.post.id) || skippedIds.contains(entry.post.id) {
                pointer += 1
                continue
            }
            if entry.progress < cursor {
                pointer += 1
                continue
            }
            break
        }
    }

    // When pointer is past all remaining posts in current segment,
    // returns the next segment that has at least one unvisited post.
    var nextSegmentWithCandidate: RouteSegment? {
        guard let current = currentSegment else { return nil }
        let currentIndex = segments.firstIndex { $0.id == current.id } ?? 0
        for i in (currentIndex + 1)..<segments.count {
            let seg = segments[i]
            let hasCandidate = ordered.contains { entry in
                !acceptedIds.contains(entry.post.id) &&
                !skippedIds.contains(entry.post.id) &&
                entry.progress >= seg.startProgress &&
                entry.progress < seg.endProgress
            }
            if hasCandidate { return seg }
        }
        return nil
    }

    var isExhausted: Bool {
        pointer >= ordered.count
    }
}
