import Foundation

struct PostCategory: Codable {
    let label: String
    let icon: String
}

struct Post: Identifiable, Codable {
    let id: String
    let imageURL: URL
    let title: String
    let location: String
    let latitude: Double?
    let longitude: Double?
    let username: String
    let authorId: String
    let authorAvatarURL: URL?
    let description: String
    let category: PostCategory?
    let likeCount: Int
    let commentCount: Int
    let saveCount: Int
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, title, description, latitude, longitude, username
        case imageURL = "image_url"
        case location = "location_name"
        case authorId = "author_id"
        case authorAvatarURL = "author_avatar_url"
        case categoryLabel = "category_label"
        case categoryIcon = "category_icon"
        case likeCount = "like_count"
        case commentCount = "comment_count"
        case saveCount = "save_count"
        case createdAt = "created_at"
        case author
    }

    // Nested author from Supabase join
    private struct AuthorInfo: Codable {
        let username: String?
        let displayName: String?
        let avatarUrl: String?

        enum CodingKeys: String, CodingKey {
            case username
            case displayName = "display_name"
            case avatarUrl = "avatar_url"
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        imageURL = try container.decode(URL.self, forKey: .imageURL)
        title = try container.decode(String.self, forKey: .title)
        location = try container.decodeIfPresent(String.self, forKey: .location) ?? ""
        latitude = try container.decodeIfPresent(Double.self, forKey: .latitude)
        longitude = try container.decodeIfPresent(Double.self, forKey: .longitude)
        authorId = try container.decodeIfPresent(String.self, forKey: .authorId) ?? ""
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        likeCount = try container.decodeIfPresent(Int.self, forKey: .likeCount) ?? 0
        commentCount = try container.decodeIfPresent(Int.self, forKey: .commentCount) ?? 0
        saveCount = try container.decodeIfPresent(Int.self, forKey: .saveCount) ?? 0
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()

        // Category from separate label/icon columns
        let label = try container.decodeIfPresent(String.self, forKey: .categoryLabel)
        let icon = try container.decodeIfPresent(String.self, forKey: .categoryIcon)
        if let label, let icon {
            category = PostCategory(label: label, icon: icon)
        } else {
            category = nil
        }

        // Author info from joined profile
        if let authorInfo = try container.decodeIfPresent(AuthorInfo.self, forKey: .author) {
            username = authorInfo.username ?? ""
            authorAvatarURL = authorInfo.avatarUrl.flatMap { URL(string: $0) }
        } else {
            username = try container.decodeIfPresent(String.self, forKey: .username) ?? ""
            authorAvatarURL = try container.decodeIfPresent(URL.self, forKey: .authorAvatarURL)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(imageURL, forKey: .imageURL)
        try container.encode(title, forKey: .title)
        try container.encode(location, forKey: .location)
        try container.encodeIfPresent(latitude, forKey: .latitude)
        try container.encodeIfPresent(longitude, forKey: .longitude)
        try container.encode(authorId, forKey: .authorId)
        try container.encode(description, forKey: .description)
        try container.encodeIfPresent(category?.label, forKey: .categoryLabel)
        try container.encodeIfPresent(category?.icon, forKey: .categoryIcon)
        try container.encode(likeCount, forKey: .likeCount)
        try container.encode(commentCount, forKey: .commentCount)
        try container.encode(saveCount, forKey: .saveCount)
        try container.encode(createdAt, forKey: .createdAt)
    }

    init(
        id: String = UUID().uuidString,
        imageURL: URL,
        title: String,
        location: String,
        latitude: Double? = nil,
        longitude: Double? = nil,
        username: String,
        authorId: String = "user-001",
        authorAvatarURL: URL? = nil,
        description: String,
        category: PostCategory? = nil,
        likeCount: Int = 0,
        commentCount: Int = 0,
        saveCount: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.imageURL = imageURL
        self.title = title
        self.location = location
        self.latitude = latitude
        self.longitude = longitude
        self.username = username
        self.authorId = authorId
        self.authorAvatarURL = authorAvatarURL
        self.description = description
        self.category = category
        self.likeCount = likeCount
        self.commentCount = commentCount
        self.saveCount = saveCount
        self.createdAt = createdAt
    }
}

// MARK: - Mock Data (for previews)

#if DEBUG
extension Post {
    static let explore: [Post] = [
        Post(
            id: "post-001",
            imageURL: URL(string: "https://images.unsplash.com/photo-1441974231531-c6227db76b6e?auto=format&fit=crop&w=1200&q=80")!,
            title: "Hidden Falls Trail",
            location: "Jackson, WY",
            latitude: 43.7904,
            longitude: -110.6627,
            username: "maya_r",
            authorId: "user-002",
            description: "A secluded trail winding through old-growth forest to a waterfall you can hear long before you see. Best in early morning when the mist is still rising.",
            category: PostCategory(label: "Trail", icon: "figure.hiking"),
            likeCount: 247,
            commentCount: 18
        ),
        Post(
            id: "post-002",
            imageURL: URL(string: "https://images.unsplash.com/photo-1527549993586-dff825b37782?auto=format&fit=crop&w=1200&q=80")!,
            title: "Sunset at the Buttes",
            location: "Sedona, AZ",
            latitude: 34.8289,
            longitude: -111.7892,
            username: "trail.alex",
            authorId: "user-003",
            description: "The red rock turns impossible shades of orange and purple right around golden hour. Find the unmarked pulloff 2 miles past the main lot.",
            category: PostCategory(label: "Landscape", icon: "mountain.2"),
            likeCount: 512,
            commentCount: 34
        ),
        Post(
            id: "post-003",
            imageURL: URL(string: "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=80")!,
            title: "Summit View",
            location: "Banff, AB",
            latitude: 51.1784,
            longitude: -115.5708,
            username: "ryan.peaks",
            authorId: "user-004",
            description: "Four hours up. Worth every step. The kind of view that makes you forget you have a phone in your pocket -- until you remember everyone needs to see this.",
            category: PostCategory(label: "Mountain", icon: "mountain.2"),
            likeCount: 891,
            commentCount: 67
        ),
        Post(
            id: "post-004",
            imageURL: URL(string: "https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=1200&q=80")!,
            title: "Mirror Lake Dawn",
            location: "Queenstown, NZ",
            latitude: -45.0312,
            longitude: 168.6626,
            username: "jk_photo",
            authorId: "user-002",
            description: "Set your alarm for 5am. The lake is perfectly still before the wind picks up. The mountains reflect like glass. You'll understand when you're standing there.",
            category: PostCategory(label: "Landscape", icon: "water.waves"),
            likeCount: 1203,
            commentCount: 89
        ),
    ]

    static let friends: [Post] = [
        Post(
            id: "post-005",
            imageURL: URL(string: "https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=1200&q=80")!,
            title: "Secret Beach Cove",
            location: "Tulum, MX",
            latitude: 20.2145,
            longitude: -87.4291,
            username: "sophie.travels",
            authorId: "user-003",
            description: "Found this cove by accident -- climbed down a rocky path behind the ruins. No one else was there. Turquoise water, white sand, complete silence.",
            category: PostCategory(label: "Beach", icon: "water.waves"),
            likeCount: 156,
            commentCount: 12
        ),
        Post(
            id: "post-006",
            imageURL: URL(string: "https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&w=1200&q=80")!,
            title: "Stargazer's Ridge",
            location: "Jasper, AB",
            latitude: 52.8737,
            longitude: -117.9545,
            username: "nate.wanders",
            authorId: "user-004",
            description: "Dark sky preserve. No light pollution for miles. Lay on the ridge and watch the Milky Way slowly wheel overhead. Bring a sleeping bag.",
            category: PostCategory(label: "Night Sky", icon: "sparkles"),
            likeCount: 324,
            commentCount: 22
        ),
        Post(
            id: "post-007",
            imageURL: URL(string: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80")!,
            title: "Golden Hour Palms",
            location: "Honolulu, HI",
            latitude: 21.2769,
            longitude: -157.8268,
            username: "kai.lens",
            authorId: "user-002",
            description: "Everyone goes to Waikiki. Walk 20 minutes east and you'll find this stretch -- same sunset, zero crowds, palm trees framing everything perfectly.",
            category: PostCategory(label: "Beach", icon: "sun.max"),
            likeCount: 445,
            commentCount: 31
        ),
        Post(
            id: "post-008",
            imageURL: URL(string: "https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&w=1200&q=80")!,
            title: "Morning Mist Valley",
            location: "Smoky Mountains, TN",
            latitude: 35.6118,
            longitude: -83.4895,
            username: "em.explores",
            authorId: "user-003",
            description: "The valley fills with fog every morning around 6am. By 8 it's gone. That two-hour window is pure magic -- the trees look like they're floating.",
            category: PostCategory(label: "Forest", icon: "leaf"),
            likeCount: 278,
            commentCount: 19
        ),
    ]

    static let all: [Post] = explore + friends
}
#endif
