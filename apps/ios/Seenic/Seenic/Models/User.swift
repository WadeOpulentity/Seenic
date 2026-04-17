import Foundation

struct User: Identifiable, Codable {
    let id: String
    let email: String
    let displayName: String
    let username: String
    let bio: String?
    let avatarURL: URL?
    let interests: [String]
    let postCount: Int
    let followerCount: Int
    let followingCount: Int
    let isFollowing: Bool
    let hasCompletedOnboarding: Bool
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, email, username, bio, interests
        case displayName = "display_name"
        case avatarURL = "avatar_url"
        case postCount = "post_count"
        case followerCount = "follower_count"
        case followingCount = "following_count"
        case isFollowing = "is_following"
        case hasCompletedOnboarding = "has_completed_onboarding"
        case createdAt = "created_at"
    }

    init(
        id: String,
        email: String,
        displayName: String,
        username: String,
        bio: String? = nil,
        avatarURL: URL? = nil,
        interests: [String] = [],
        postCount: Int = 0,
        followerCount: Int = 0,
        followingCount: Int = 0,
        isFollowing: Bool = false,
        hasCompletedOnboarding: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.email = email
        self.displayName = displayName
        self.username = username
        self.bio = bio
        self.avatarURL = avatarURL
        self.interests = interests
        self.postCount = postCount
        self.followerCount = followerCount
        self.followingCount = followingCount
        self.isFollowing = isFollowing
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName) ?? ""
        username = try container.decodeIfPresent(String.self, forKey: .username) ?? ""
        bio = try container.decodeIfPresent(String.self, forKey: .bio)
        avatarURL = try container.decodeIfPresent(URL.self, forKey: .avatarURL)
        interests = try container.decodeIfPresent([String].self, forKey: .interests) ?? []
        postCount = try container.decodeIfPresent(Int.self, forKey: .postCount) ?? 0
        followerCount = try container.decodeIfPresent(Int.self, forKey: .followerCount) ?? 0
        followingCount = try container.decodeIfPresent(Int.self, forKey: .followingCount) ?? 0
        isFollowing = try container.decodeIfPresent(Bool.self, forKey: .isFollowing) ?? false
        hasCompletedOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

extension User {
    static let mock = User(
        id: "user-001",
        email: "wade@seenic.app",
        displayName: "Wade",
        username: "wade",
        bio: "Embracing reality, one place at a time",
        avatarURL: nil,
        interests: ["trails", "mountains", "sunsets"],
        postCount: 8,
        followerCount: 128,
        followingCount: 87,
        isFollowing: false,
        hasCompletedOnboarding: true,
        createdAt: Date()
    )

    static let mockOthers: [User] = [
        User(id: "user-002", email: "maya@seenic.app", displayName: "Maya", username: "maya_r",
             bio: "Trail runner. Early mornings.", avatarURL: nil, interests: ["trails", "mountains"],
             postCount: 12, followerCount: 340, followingCount: 95, isFollowing: true, hasCompletedOnboarding: true, createdAt: Date()),
        User(id: "user-003", email: "alex@seenic.app", displayName: "Alex", username: "trail.alex",
             bio: "Chasing golden hour everywhere", avatarURL: nil, interests: ["sunsets", "beaches"],
             postCount: 24, followerCount: 512, followingCount: 201, isFollowing: false, hasCompletedOnboarding: true, createdAt: Date()),
        User(id: "user-004", email: "ryan@seenic.app", displayName: "Ryan", username: "ryan.peaks",
             bio: "If there's a summit, I'm going up", avatarURL: nil, interests: ["mountains", "trails"],
             postCount: 18, followerCount: 890, followingCount: 67, isFollowing: true, hasCompletedOnboarding: true, createdAt: Date()),
    ]
}
