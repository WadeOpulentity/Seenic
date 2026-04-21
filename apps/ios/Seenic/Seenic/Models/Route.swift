import Foundation

struct SavedRoute: Identifiable, Codable, Hashable {
    let id: String
    let userId: String
    var name: String
    let destinationName: String?
    let originLat: Double?
    let originLng: Double?
    let destinationLat: Double?
    let destinationLng: Double?
    let distanceMeters: Double?
    let durationSeconds: Double?
    var scenicCount: Int
    let radiusMeters: Double?
    var isPublic: Bool
    var saveCount: Int
    let lastResumedAt: Date?
    let sourceRouteId: String?
    let densityTier: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name
        case userId = "user_id"
        case destinationName = "destination_name"
        case originLat = "origin_lat"
        case originLng = "origin_lng"
        case destinationLat = "destination_lat"
        case destinationLng = "destination_lng"
        case distanceMeters = "distance_meters"
        case durationSeconds = "duration_seconds"
        case scenicCount = "scenic_count"
        case radiusMeters = "radius_meters"
        case isPublic = "is_public"
        case saveCount = "save_count"
        case lastResumedAt = "last_resumed_at"
        case sourceRouteId = "source_route_id"
        case densityTier = "density_tier"
        case createdAt = "created_at"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        userId = try c.decode(String.self, forKey: .userId)
        name = try c.decode(String.self, forKey: .name)
        destinationName = try c.decodeIfPresent(String.self, forKey: .destinationName)
        originLat = try c.decodeIfPresent(Double.self, forKey: .originLat)
        originLng = try c.decodeIfPresent(Double.self, forKey: .originLng)
        destinationLat = try c.decodeIfPresent(Double.self, forKey: .destinationLat)
        destinationLng = try c.decodeIfPresent(Double.self, forKey: .destinationLng)
        distanceMeters = try c.decodeIfPresent(Double.self, forKey: .distanceMeters)
        durationSeconds = try c.decodeIfPresent(Double.self, forKey: .durationSeconds)
        scenicCount = try c.decodeIfPresent(Int.self, forKey: .scenicCount) ?? 0
        radiusMeters = try c.decodeIfPresent(Double.self, forKey: .radiusMeters)
        isPublic = try c.decodeIfPresent(Bool.self, forKey: .isPublic) ?? false
        saveCount = try c.decodeIfPresent(Int.self, forKey: .saveCount) ?? 0
        lastResumedAt = try c.decodeIfPresent(Date.self, forKey: .lastResumedAt)
        sourceRouteId = try c.decodeIfPresent(String.self, forKey: .sourceRouteId)
        densityTier = try c.decodeIfPresent(String.self, forKey: .densityTier)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

struct RouteStop: Identifiable, Codable, Hashable {
    let routeId: String
    let postId: String
    var position: Int
    var visitedAt: Date?

    var id: String { "\(routeId)-\(postId)" }
    var isVisited: Bool { visitedAt != nil }

    enum CodingKeys: String, CodingKey {
        case routeId = "route_id"
        case postId = "post_id"
        case position
        case visitedAt = "visited_at"
    }
}

struct RouteWithStops {
    let route: SavedRoute
    let stops: [RouteStop]
    let posts: [Post]

    var orderedPosts: [Post] {
        let byId = Dictionary(uniqueKeysWithValues: posts.map { ($0.id, $0) })
        return stops
            .sorted { $0.position < $1.position }
            .compactMap { byId[$0.postId] }
    }

    var visitedCount: Int { stops.filter(\.isVisited).count }
    var totalCount: Int { stops.count }
    var nextUnvisited: RouteStop? {
        stops.sorted { $0.position < $1.position }.first { !$0.isVisited }
    }
    var isComplete: Bool { !stops.isEmpty && visitedCount == totalCount }
}
