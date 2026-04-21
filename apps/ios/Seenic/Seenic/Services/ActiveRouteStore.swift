import Foundation
import SwiftUI
import CoreLocation

/// Holds the currently-active route (if any). Populated when the user taps
/// "Continue"/"Start" on a SavedRouteDetailView, cleared when they end or finish.
/// Drives the floating ActiveRouteBarView and Live Activity updates.
@Observable
final class ActiveRouteStore {
    static let shared = ActiveRouteStore()

    private(set) var activeRoute: SavedRoute?
    private(set) var stops: [RouteStop] = []
    private(set) var posts: [Post] = []
    var currentUserLocation: CLLocation?

    private init() {}

    var isActive: Bool { activeRoute != nil }

    var visitedCount: Int { stops.filter(\.isVisited).count }
    var totalCount: Int { stops.count }

    var nextStop: RouteStop? {
        stops.sorted { $0.position < $1.position }.first { !$0.isVisited }
    }

    var nextPost: Post? {
        guard let next = nextStop else { return nil }
        return posts.first { $0.id == next.postId }
    }

    var remainingPosts: [Post] {
        let byId = Dictionary(uniqueKeysWithValues: posts.map { ($0.id, $0) })
        return stops
            .sorted { $0.position < $1.position }
            .filter { !$0.isVisited }
            .compactMap { byId[$0.postId] }
    }

    var progressFraction: Double {
        guard totalCount > 0 else { return 0 }
        return Double(visitedCount) / Double(totalCount)
    }

    // MARK: Mutations

    func begin(with bundle: RouteWithStops) {
        activeRoute = bundle.route
        stops = bundle.stops
        posts = bundle.posts
    }

    func refresh(with bundle: RouteWithStops) {
        guard bundle.route.id == activeRoute?.id else { return }
        stops = bundle.stops
        posts = bundle.posts
    }

    /// Local optimistic update: mark a stop as visited right away. Call the
    /// RouteService to persist, but don't block the UI on it.
    func markVisitedLocally(postId: String) {
        guard let idx = stops.firstIndex(where: { $0.postId == postId }), !stops[idx].isVisited else { return }
        stops[idx].visitedAt = Date()
    }

    func end() {
        activeRoute = nil
        stops = []
        posts = []
    }
}

// MARK: - Environment Key

private struct ActiveRouteStoreKey: EnvironmentKey {
    static let defaultValue = ActiveRouteStore.shared
}

extension EnvironmentValues {
    var activeRouteStore: ActiveRouteStore {
        get { self[ActiveRouteStoreKey.self] }
        set { self[ActiveRouteStoreKey.self] = newValue }
    }
}
