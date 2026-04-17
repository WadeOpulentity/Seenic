import Foundation
import Supabase

// MARK: - Place Service Protocol

protocol PlaceServiceProtocol {
    func fetchNearbyPlaces(latitude: Double, longitude: Double, radius: Double) async throws -> [Place]
    func searchPlaces(query: String) async throws -> [Place]
    func fetchTrendingPlaces() async throws -> [Place]
    func fetchPlacesByCategory(_ category: String) async throws -> [Place]
    func fetchPostsAlongRoute(points: [(lat: Double, lng: Double)], radiusMeters: Double) async throws -> [Post]
    func fetchNearbyPosts(latitude: Double, longitude: Double, radiusMeters: Double) async throws -> [Post]
}

// MARK: - Supabase Implementation

final class SupabasePlaceService: PlaceServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    func fetchNearbyPlaces(latitude: Double, longitude: Double, radius: Double) async throws -> [Place] {
        let places: [Place] = try await client.from("places")
            .select()
            .order("post_count", ascending: false)
            .limit(50)
            .execute()
            .value
        return places
    }

    func searchPlaces(query: String) async throws -> [Place] {
        let places: [Place] = try await client.from("places")
            .select()
            .ilike("name", pattern: "%\(query)%")
            .limit(20)
            .execute()
            .value
        return places
    }

    func fetchTrendingPlaces() async throws -> [Place] {
        let places: [Place] = try await client.from("places")
            .select()
            .order("post_count", ascending: false)
            .limit(10)
            .execute()
            .value
        return places
    }

    func fetchPlacesByCategory(_ category: String) async throws -> [Place] {
        let places: [Place] = try await client.from("places")
            .select()
            .eq("category", value: category)
            .order("post_count", ascending: false)
            .execute()
            .value
        return places
    }

    func fetchPostsAlongRoute(points: [(lat: Double, lng: Double)], radiusMeters: Double) async throws -> [Post] {
        struct RoutePoint: Encodable {
            let lat: Double
            let lng: Double
        }
        struct RouteParams: Encodable {
            let routePoints: [RoutePoint]
            let radiusMeters: Double

            enum CodingKeys: String, CodingKey {
                case routePoints = "route_points"
                case radiusMeters = "radius_meters"
            }
        }

        let routePoints = points.map { RoutePoint(lat: $0.lat, lng: $0.lng) }
        let params = RouteParams(routePoints: routePoints, radiusMeters: radiusMeters)

        let posts: [Post] = try await client.rpc("posts_along_route", params: params)
            .execute()
            .value
        return posts
    }

    func fetchNearbyPosts(latitude: Double, longitude: Double, radiusMeters: Double) async throws -> [Post] {
        struct NearbyParams: Encodable {
            let userLat: Double
            let userLng: Double
            let radiusMeters: Double
            let maxResults: Int

            enum CodingKeys: String, CodingKey {
                case userLat = "user_lat"
                case userLng = "user_lng"
                case radiusMeters = "radius_meters"
                case maxResults = "max_results"
            }
        }

        let params = NearbyParams(userLat: latitude, userLng: longitude, radiusMeters: radiusMeters, maxResults: 50)
        let posts: [Post] = try await client.rpc("nearby_posts", params: params)
            .execute()
            .value
        return posts
    }
}

// MARK: - Mock Implementation

final class MockPlaceService: PlaceServiceProtocol {
    func fetchNearbyPlaces(latitude: Double, longitude: Double, radius: Double) async throws -> [Place] {
        try await Task.sleep(for: .milliseconds(400))
        return Place.mocks
    }

    func searchPlaces(query: String) async throws -> [Place] {
        try await Task.sleep(for: .milliseconds(200))
        let lowered = query.lowercased()
        return Place.mocks.filter {
            $0.name.lowercased().contains(lowered) ||
            $0.category.lowercased().contains(lowered)
        }
    }

    func fetchTrendingPlaces() async throws -> [Place] {
        try await Task.sleep(for: .milliseconds(300))
        return Place.mocks.sorted { $0.postCount > $1.postCount }
    }

    func fetchPlacesByCategory(_ category: String) async throws -> [Place] {
        try await Task.sleep(for: .milliseconds(300))
        return Place.mocks.filter { $0.category.lowercased() == category.lowercased() }
    }

    func fetchPostsAlongRoute(points: [(lat: Double, lng: Double)], radiusMeters: Double) async throws -> [Post] {
        try await Task.sleep(for: .milliseconds(500))
        #if DEBUG
        return Post.all
        #else
        return []
        #endif
    }

    func fetchNearbyPosts(latitude: Double, longitude: Double, radiusMeters: Double) async throws -> [Post] {
        try await Task.sleep(for: .milliseconds(400))
        #if DEBUG
        return Post.all
        #else
        return []
        #endif
    }
}
