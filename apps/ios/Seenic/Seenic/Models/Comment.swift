import Foundation

struct Comment: Identifiable, Codable {
    let id: String
    let postId: String
    let authorId: String
    let authorUsername: String
    let authorAvatarURL: URL?
    let text: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, text
        case postId = "post_id"
        case authorId = "author_id"
        case authorUsername = "author_username"
        case authorAvatarURL = "author_avatar_url"
        case createdAt = "created_at"
        case author
    }

    private struct AuthorInfo: Codable {
        let username: String?
        let avatarUrl: String?
        enum CodingKeys: String, CodingKey {
            case username
            case avatarUrl = "avatar_url"
        }
    }

    init(id: String, postId: String, authorId: String, authorUsername: String, authorAvatarURL: URL?, text: String, createdAt: Date) {
        self.id = id
        self.postId = postId
        self.authorId = authorId
        self.authorUsername = authorUsername
        self.authorAvatarURL = authorAvatarURL
        self.text = text
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        postId = try container.decodeIfPresent(String.self, forKey: .postId) ?? ""
        authorId = try container.decodeIfPresent(String.self, forKey: .authorId) ?? ""
        text = try container.decode(String.self, forKey: .text)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()

        if let authorInfo = try container.decodeIfPresent(AuthorInfo.self, forKey: .author) {
            authorUsername = authorInfo.username ?? ""
            authorAvatarURL = authorInfo.avatarUrl.flatMap { URL(string: $0) }
        } else {
            authorUsername = try container.decodeIfPresent(String.self, forKey: .authorUsername) ?? ""
            authorAvatarURL = try container.decodeIfPresent(URL.self, forKey: .authorAvatarURL)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(postId, forKey: .postId)
        try container.encode(authorId, forKey: .authorId)
        try container.encode(text, forKey: .text)
        try container.encode(createdAt, forKey: .createdAt)
    }
}

extension Comment {
    static let mocks: [Comment] = [
        Comment(
            id: "comment-001", postId: "post-001", authorId: "user-002",
            authorUsername: "maya_r", authorAvatarURL: nil,
            text: "This trail is incredible in the fall. The colors are unreal.",
            createdAt: Date().addingTimeInterval(-3600)
        ),
        Comment(
            id: "comment-002", postId: "post-001", authorId: "user-003",
            authorUsername: "trail.alex", authorAvatarURL: nil,
            text: "How long is the hike to the falls?",
            createdAt: Date().addingTimeInterval(-7200)
        ),
        Comment(
            id: "comment-003", postId: "post-001", authorId: "user-004",
            authorUsername: "ryan.peaks", authorAvatarURL: nil,
            text: "Went last weekend. About 3.5 miles round trip. Worth every step.",
            createdAt: Date().addingTimeInterval(-5400)
        ),
    ]
}
