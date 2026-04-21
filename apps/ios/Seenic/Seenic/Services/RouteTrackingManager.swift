import Foundation
import CoreLocation
import UserNotifications

/// Owns geofencing for an active route. When the user starts a route, we
/// register a CLCircularRegion around each unvisited stop. On entry, we mark
/// the stop visited (local + server) and surface a local notification.
///
/// iOS caps simultaneous geofences at 20 per app. We prioritize the next 20
/// unvisited stops ordered by route position.
@MainActor
final class RouteTrackingManager: NSObject {
    static let shared = RouteTrackingManager()

    private let locationManager = CLLocationManager()
    private let store = ActiveRouteStore.shared
    private let routeService: RouteServiceProtocol = SupabaseRouteService()
    private let geofenceRadius: CLLocationDistance = 200

    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.allowsBackgroundLocationUpdates = false
    }

    // MARK: Permissions

    var authorizationStatus: CLAuthorizationStatus { locationManager.authorizationStatus }

    var hasAlwaysAuthorization: Bool {
        locationManager.authorizationStatus == .authorizedAlways
    }

    func requestAlwaysAuthorization() {
        locationManager.requestAlwaysAuthorization()
    }

    // MARK: Start / stop

    func startTracking(route: RouteWithStops) {
        store.begin(with: route)
        registerGeofences()
    }

    func stopTracking() {
        clearGeofences()
        store.end()
    }

    /// Call this after refreshing visited state from the server so that
    /// geofences match the latest unvisited-only set.
    func refreshGeofences() {
        registerGeofences()
    }

    // MARK: Geofencing

    private func registerGeofences() {
        clearGeofences()
        guard hasAlwaysAuthorization else { return }
        guard let route = store.activeRoute else { return }

        let unvisitedStops = store.stops
            .sorted { $0.position < $1.position }
            .filter { !$0.isVisited }

        let byPostId = Dictionary(uniqueKeysWithValues: store.posts.map { ($0.id, $0) })

        var registered = 0
        for stop in unvisitedStops {
            if registered >= 20 { break }
            guard let post = byPostId[stop.postId],
                  let lat = post.latitude,
                  let lng = post.longitude else { continue }

            let region = CLCircularRegion(
                center: CLLocationCoordinate2D(latitude: lat, longitude: lng),
                radius: geofenceRadius,
                identifier: "seenic-stop:\(route.id):\(stop.postId)"
            )
            region.notifyOnEntry = true
            region.notifyOnExit = false
            locationManager.startMonitoring(for: region)
            registered += 1
        }
    }

    private func clearGeofences() {
        for region in locationManager.monitoredRegions where region.identifier.hasPrefix("seenic-stop:") {
            locationManager.stopMonitoring(for: region)
        }
    }

    // MARK: Visit handling

    private func handleEntered(identifier: String) {
        // id format: "seenic-stop:<routeId>:<postId>"
        let parts = identifier.split(separator: ":")
        guard parts.count == 3 else { return }
        let routeId = String(parts[1])
        let postId = String(parts[2])

        guard store.activeRoute?.id == routeId else { return }

        store.markVisitedLocally(postId: postId)
        postLocalNotification(for: postId)

        Task {
            try? await routeService.markVisited(routeId: routeId, postId: postId)
            // Re-register so we stop monitoring the just-visited stop.
            registerGeofences()
        }
    }

    private func postLocalNotification(for postId: String) {
        guard let post = store.posts.first(where: { $0.id == postId }) else { return }
        let content = UNMutableNotificationContent()
        content.title = "You've reached \(post.title)"
        content.body = post.location.isEmpty ? "Pull over for a view." : post.location
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "seenic-visit-\(postId)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}

extension RouteTrackingManager: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        let id = region.identifier
        Task { @MainActor in
            self.handleEntered(identifier: id)
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            if manager.authorizationStatus == .authorizedAlways {
                self.registerGeofences()
            }
        }
    }
}
