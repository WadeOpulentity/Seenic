import Foundation
import Supabase

// MARK: - Place Service Protocol

enum PostCategorySort: String {
    case trending, nearby, recent
}

protocol PlaceServiceProtocol {
    func fetchNearbyPlaces(latitude: Double, longitude: Double, radius: Double) async throws -> [Place]
    func searchPlaces(query: String) async throws -> [Place]
    func fetchTrendingPlaces() async throws -> [Place]
    func fetchPlacesByCategory(_ category: String) async throws -> [Place]
    func fetchPostsAlongRoute(points: [(lat: Double, lng: Double)], radiusMeters: Double) async throws -> [Post]
    func fetchNearbyPosts(latitude: Double, longitude: Double, radiusMeters: Double) async throws -> [Post]
    func fetchPostsByCategory(
        categoryId: String,
        sort: PostCategorySort,
        userLat: Double?,
        userLng: Double?,
        page: Int,
        limit: Int
    ) async throws -> [Post]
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

    func fetchPostsByCategory(
        categoryId: String,
        sort: PostCategorySort,
        userLat: Double?,
        userLng: Double?,
        page: Int,
        limit: Int
    ) async throws -> [Post] {
        struct Params: Encodable {
            let patterns: [String]
            let sort: String
            let userLat: Double?
            let userLng: Double?
            let maxResults: Int
            let pageOffset: Int

            enum CodingKeys: String, CodingKey {
                case patterns
                case sort
                case userLat = "user_lat"
                case userLng = "user_lng"
                case maxResults = "max_results"
                case pageOffset = "page_offset"
            }
        }

        let params = Params(
            patterns: CategoryNormalizer.patterns(for: categoryId),
            sort: sort.rawValue,
            userLat: userLat,
            userLng: userLng,
            maxResults: limit,
            pageOffset: page * limit
        )

        // Try the RPC first; if it's not deployed yet (or errors), fall back to
        // client-side filtering of the explore feed so the UI still works.
        do {
            let posts: [Post] = try await client.rpc("posts_by_category", params: params)
                .execute()
                .value
            return posts
        } catch {
            return try await fallbackCategoryFilter(
                categoryId: categoryId,
                sort: sort,
                page: page,
                limit: limit
            )
        }
    }

    private func fallbackCategoryFilter(
        categoryId: String,
        sort: PostCategorySort,
        page: Int,
        limit: Int
    ) async throws -> [Post] {
        // Pull a generous page of explore posts and filter by normalizer.
        let postSelect = "*, author:profiles!author_id(username, display_name, avatar_url)"
        let pool: [Post] = try await client.from("posts")
            .select(postSelect)
            .order("created_at", ascending: false)
            .limit(200)
            .execute()
            .value

        var matching = pool.filter { post in
            guard let label = post.category?.label else { return false }
            return CategoryNormalizer.matchesClient(label: label, categoryId: categoryId)
        }

        switch sort {
        case .trending:
            let now = Date()
            matching.sort { a, b in
                scoreFor(a, now: now) > scoreFor(b, now: now)
            }
        case .recent:
            matching.sort { $0.createdAt > $1.createdAt }
        case .nearby:
            // Without user location here, fall back to recency.
            matching.sort { $0.createdAt > $1.createdAt }
        }

        let start = page * limit
        guard start < matching.count else { return [] }
        return Array(matching[start..<min(start + limit, matching.count)])
    }

    private func scoreFor(_ post: Post, now: Date) -> Double {
        let ageDays = max(1, now.timeIntervalSince(post.createdAt) / 86400)
        let engagement = Double(post.likeCount) * 1.0
                       + Double(post.saveCount) * 2.0
                       + Double(post.commentCount) * 1.5
        return engagement / pow(ageDays + 2, 1.5)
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

    func fetchPostsByCategory(
        categoryId: String,
        sort: PostCategorySort,
        userLat: Double?,
        userLng: Double?,
        page: Int,
        limit: Int
    ) async throws -> [Post] {
        try await Task.sleep(for: .milliseconds(200))
        #if DEBUG
        let matches = Post.all.filter { post in
            guard let label = post.category?.label else { return false }
            return CategoryNormalizer.matchesClient(label: label, categoryId: categoryId)
        }
        let start = page * limit
        guard start < matches.count else { return [] }
        return Array(matches[start..<min(start + limit, matches.count)])
        #else
        return []
        #endif
    }
}
