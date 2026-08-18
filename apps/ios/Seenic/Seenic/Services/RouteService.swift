import Foundation
import Supabase

protocol RouteServiceProtocol {
    func createRoute(
        name: String,
        destinationName: String?,
        originLat: Double?,
        originLng: Double?,
        destinationLat: Double?,
        destinationLng: Double?,
        distanceMeters: Double,
        durationSeconds: Double,
        radiusMeters: Double,
        densityTier: String?,
        orderedStopPostIds: [String]
    ) async throws -> SavedRoute

    func fetchUserRoutes(userId: String) async throws -> [SavedRoute]
    func fetchRouteWithStops(routeId: String) async throws -> RouteWithStops
    func fetchAllUserStops(userId: String) async throws -> [RouteStop]

    func updateStops(routeId: String, orderedPostIds: [String]) async throws
    func renameRoute(routeId: String, name: String) async throws
    func deleteRoute(routeId: String) async throws
    func setPublic(routeId: String, isPublic: Bool) async throws
    func updateRouteMetrics(routeId: String, distanceMeters: Double, durationSeconds: Double) async throws

    func markVisited(routeId: String, postId: String) async throws
    func clearVisited(routeId: String) async throws
    func touchResumed(routeId: String) async throws

    func duplicateRoute(sourceId: String, newName: String?) async throws -> String
    func savePublicRouteCopy(sourceId: String) async throws -> String

    func fetchNearbyPublic(lat: Double, lng: Double, radiusKm: Double, limit: Int) async throws -> [SavedRoute]
    func fetchTrendingPublic(sinceDays: Int, limit: Int) async throws -> [SavedRoute]
    func fetchFriendsPublic(userId: String, limit: Int) async throws -> [SavedRoute]
}

final class SupabaseRouteService: RouteServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    // MARK: Encoders

    private struct NewRoute: Encodable {
        let userId: String
        let name: String
        let destinationName: String?
        let originLat: Double?
        let originLng: Double?
        let destinationLat: Double?
        let destinationLng: Double?
        let distanceMeters: Double
        let durationSeconds: Double
        let radiusMeters: Double
        let densityTier: String?

        enum CodingKeys: String, CodingKey {
            case userId = "user_id"
            case name
            case destinationName = "destination_name"
            case originLat = "origin_lat"
            case originLng = "origin_lng"
            case destinationLat = "destination_lat"
            case destinationLng = "destination_lng"
            case distanceMeters = "distance_meters"
            case durationSeconds = "duration_seconds"
            case radiusMeters = "radius_meters"
            case densityTier = "density_tier"
        }

        // Omit density_tier entirely when nil so the insert doesn't fail on
        // DBs where the column hasn't been migrated yet.
        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(userId, forKey: .userId)
            try c.encode(name, forKey: .name)
            try c.encodeIfPresent(destinationName, forKey: .destinationName)
            try c.encodeIfPresent(originLat, forKey: .originLat)
            try c.encodeIfPresent(originLng, forKey: .originLng)
            try c.encodeIfPresent(destinationLat, forKey: .destinationLat)
            try c.encodeIfPresent(destinationLng, forKey: .destinationLng)
            try c.encode(distanceMeters, forKey: .distanceMeters)
            try c.encode(durationSeconds, forKey: .durationSeconds)
            try c.encode(radiusMeters, forKey: .radiusMeters)
            try c.encodeIfPresent(densityTier, forKey: .densityTier)
        }
    }

    private struct NewStop: Encodable {
        let routeId: String
        let postId: String
        let position: Int

        enum CodingKeys: String, CodingKey {
            case routeId = "route_id"
            case postId = "post_id"
            case position
        }
    }

    // MARK: Create

    func createRoute(
        name: String,
        destinationName: String?,
        originLat: Double?,
        originLng: Double?,
        destinationLat: Double?,
        destinationLng: Double?,
        distanceMeters: Double,
        durationSeconds: Double,
        radiusMeters: Double,
        densityTier: String?,
        orderedStopPostIds: [String]
    ) async throws -> SavedRoute {
        let userId = try await client.auth.session.user.id.uuidString

        let new = NewRoute(
            userId: userId,
            name: name,
            destinationName: destinationName,
            originLat: originLat,
            originLng: originLng,
            destinationLat: destinationLat,
            destinationLng: destinationLng,
            distanceMeters: distanceMeters,
            durationSeconds: durationSeconds,
            radiusMeters: radiusMeters,
            densityTier: densityTier
        )

        let inserted: SavedRoute = try await client.from("routes")
            .insert(new)
            .select()
            .single()
            .execute()
            .value

        if !orderedStopPostIds.isEmpty {
            let stops = orderedStopPostIds.enumerated().map { idx, postId in
                NewStop(routeId: inserted.id, postId: postId, position: idx)
            }
            try await client.from("route_stops").insert(stops).execute()
        }

        return inserted
    }

    // MARK: Read

    func fetchUserRoutes(userId: String) async throws -> [SavedRoute] {
        try await client.from("routes")
            .select()
            .eq("user_id", value: userId)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func fetchRouteWithStops(routeId: String) async throws -> RouteWithStops {
        async let routeTask: SavedRoute = client.from("routes")
            .select()
            .eq("id", value: routeId)
            .single()
            .execute()
            .value

        async let stopsTask: [RouteStop] = client.from("route_stops")
            .select()
            .eq("route_id", value: routeId)
            .order("position", ascending: true)
            .execute()
            .value

        let (route, stops) = try await (routeTask, stopsTask)

        let postIds = stops.map(\.postId)
        var posts: [Post] = []
        if !postIds.isEmpty {
            posts = try await client.from("posts")
                .select("*, author:profiles!author_id(username, display_name, avatar_url)")
                .in("id", values: postIds)
                .execute()
                .value
        }

        return RouteWithStops(route: route, stops: stops, posts: posts)
    }

    func fetchAllUserStops(userId: String) async throws -> [RouteStop] {
        // Fetch user's route ids first, then their stops — avoids a nested PostgREST filter.
        struct IdRow: Codable { let id: String }
        let routes: [IdRow] = try await client.from("routes")
            .select("id")
            .eq("user_id", value: userId)
            .execute()
            .value
        let routeIds = routes.map(\.id)
        guard !routeIds.isEmpty else { return [] }

        let stops: [RouteStop] = try await client.from("route_stops")
            .select()
            .in("route_id", values: routeIds)
            .execute()
            .value
        return stops
    }

    // MARK: Mutate

    func updateStops(routeId: String, orderedPostIds: [String]) async throws {
        try await client.from("route_stops")
            .delete()
            .eq("route_id", value: routeId)
            .execute()

        if !orderedPostIds.isEmpty {
            let stops = orderedPostIds.enumerated().map { idx, postId in
                NewStop(routeId: routeId, postId: postId, position: idx)
            }
            try await client.from("route_stops").insert(stops).execute()
        }
    }

    func renameRoute(routeId: String, name: String) async throws {
        try await client.from("routes")
            .update(["name": name])
            .eq("id", value: routeId)
            .execute()
    }

    func deleteRoute(routeId: String) async throws {
        try await client.from("routes")
            .delete()
            .eq("id", value: routeId)
            .execute()
    }

    func setPublic(routeId: String, isPublic: Bool) async throws {
        try await client.from("routes")
            .update(["is_public": isPublic])
            .eq("id", value: routeId)
            .execute()
    }

    func updateRouteMetrics(routeId: String, distanceMeters: Double, durationSeconds: Double) async throws {
        struct Metrics: Encodable {
            let distanceMeters: Double
            let durationSeconds: Double
            enum CodingKeys: String, CodingKey {
                case distanceMeters = "distance_meters"
                case durationSeconds = "duration_seconds"
            }
        }
        try await client.from("routes")
            .update(Metrics(distanceMeters: distanceMeters, durationSeconds: durationSeconds))
            .eq("id", value: routeId)
            .execute()
    }

    // MARK: Visit tracking

    func markVisited(routeId: String, postId: String) async throws {
        struct Visit: Encodable {
            let visitedAt: String
            enum CodingKeys: String, CodingKey { case visitedAt = "visited_at" }
        }
        let now = ISO8601DateFormatter().string(from: Date())
        try await client.from("route_stops")
            .update(Visit(visitedAt: now))
            .eq("route_id", value: routeId)
            .eq("post_id", value: postId)
            .execute()
    }

    func clearVisited(routeId: String) async throws {
        struct Clear: Encodable {
            let visitedAt: String?
            enum CodingKeys: String, CodingKey { case visitedAt = "visited_at" }
        }
        try await client.from("route_stops")
            .update(Clear(visitedAt: nil))
            .eq("route_id", value: routeId)
            .execute()
    }

    func touchResumed(routeId: String) async throws {
        struct Touch: Encodable {
            let lastResumedAt: String
            enum CodingKeys: String, CodingKey { case lastResumedAt = "last_resumed_at" }
        }
        let now = ISO8601DateFormatter().string(from: Date())
        try await client.from("routes")
            .update(Touch(lastResumedAt: now))
            .eq("id", value: routeId)
            .execute()
    }

    // MARK: Duplicate / save-a-copy

    func duplicateRoute(sourceId: String, newName: String?) async throws -> String {
        struct RpcArgs: Encodable {
            let sourceId: String
            let newName: String?
            enum CodingKeys: String, CodingKey {
                case sourceId = "source_id"
                case newName = "new_name"
            }
        }
        let newId: String = try await client.rpc(
            "duplicate_route",
            params: RpcArgs(sourceId: sourceId, newName: newName)
        ).execute().value
        return newId
    }

    func savePublicRouteCopy(sourceId: String) async throws -> String {
        // Track the save (bumps save_count via trigger) then duplicate.
        let userId = try await client.auth.session.user.id.uuidString
        // Upsert so saving the same route twice doesn't fail on the PK.
        try await client.from("route_saves")
            .upsert(["route_id": sourceId, "user_id": userId])
            .execute()
        return try await duplicateRoute(sourceId: sourceId, newName: nil)
    }

    // MARK: Community discovery

    func fetchNearbyPublic(lat: Double, lng: Double, radiusKm: Double, limit: Int) async throws -> [SavedRoute] {
        struct Args: Encodable {
            let userLat: Double
            let userLng: Double
            let radiusKm: Double
            let maxResults: Int
            enum CodingKeys: String, CodingKey {
                case userLat = "user_lat"
                case userLng = "user_lng"
                case radiusKm = "radius_km"
                case maxResults = "max_results"
            }
        }
        return try await client.rpc(
            "nearby_public_routes",
            params: Args(userLat: lat, userLng: lng, radiusKm: radiusKm, maxResults: limit)
        ).execute().value
    }

    func fetchTrendingPublic(sinceDays: Int, limit: Int) async throws -> [SavedRoute] {
        struct Args: Encodable {
            let sinceDays: Int
            let maxResults: Int
            enum CodingKeys: String, CodingKey {
                case sinceDays = "since_days"
                case maxResults = "max_results"
            }
        }
        return try await client.rpc(
            "trending_public_routes",
            params: Args(sinceDays: sinceDays, maxResults: limit)
        ).execute().value
    }

    func fetchFriendsPublic(userId: String, limit: Int) async throws -> [SavedRoute] {
        struct ConnRow: Codable {
            let followerId: String
            let followingId: String
            enum CodingKeys: String, CodingKey {
                case followerId = "follower_id"
                case followingId = "following_id"
            }
        }
        let conns: [ConnRow] = try await client.from("follows")
            .select("follower_id, following_id")
            .or("follower_id.eq.\(userId),following_id.eq.\(userId)")
            .eq("status", value: "accepted")
            .execute()
            .value

        var friendIds = Set<String>()
        for c in conns {
            if c.followerId != userId { friendIds.insert(c.followerId) }
            if c.followingId != userId { friendIds.insert(c.followingId) }
        }
        if friendIds.isEmpty { return [] }

        return try await client.from("routes")
            .select()
            .in("user_id", values: Array(friendIds))
            .eq("is_public", value: true)
            .order("created_at", ascending: false)
            .limit(limit)
            .execute()
            .value
    }
}

final class MockRouteService: RouteServiceProtocol {
    func createRoute(name: String, destinationName: String?, originLat: Double?, originLng: Double?, destinationLat: Double?, destinationLng: Double?, distanceMeters: Double, durationSeconds: Double, radiusMeters: Double, densityTier: String?, orderedStopPostIds: [String]) async throws -> SavedRoute {
        throw ServiceError.unknown
    }
    func fetchUserRoutes(userId: String) async throws -> [SavedRoute] { [] }
    func fetchRouteWithStops(routeId: String) async throws -> RouteWithStops { throw ServiceError.notFound }
    func fetchAllUserStops(userId: String) async throws -> [RouteStop] { [] }
    func updateStops(routeId: String, orderedPostIds: [String]) async throws {}
    func renameRoute(routeId: String, name: String) async throws {}
    func deleteRoute(routeId: String) async throws {}
    func setPublic(routeId: String, isPublic: Bool) async throws {}
    func updateRouteMetrics(routeId: String, distanceMeters: Double, durationSeconds: Double) async throws {}
    func markVisited(routeId: String, postId: String) async throws {}
    func clearVisited(routeId: String) async throws {}
    func touchResumed(routeId: String) async throws {}
    func duplicateRoute(sourceId: String, newName: String?) async throws -> String { UUID().uuidString }
    func savePublicRouteCopy(sourceId: String) async throws -> String { UUID().uuidString }
    func fetchNearbyPublic(lat: Double, lng: Double, radiusKm: Double, limit: Int) async throws -> [SavedRoute] { [] }
    func fetchTrendingPublic(sinceDays: Int, limit: Int) async throws -> [SavedRoute] { [] }
    func fetchFriendsPublic(userId: String, limit: Int) async throws -> [SavedRoute] { [] }
}
