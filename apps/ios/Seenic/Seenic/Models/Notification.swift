import Foundation

enum NotificationType: String, Codable {
    case like
    case comment
    case follow
    case mention
    case challenge
    case connectionRequest = "connection_request"
    case connectionAccepted = "connection_accepted"
}

struct SeenicNotification: Identifiable, Codable {
    let id: String
    let recipientId: String
    let actorId: String?
    let type: NotificationType
    let postId: String?
    let commentId: String?
    let message: String?
    let isRead: Bool
    let createdAt: Date

    // Joined data
    let actorUsername: String?
    let actorAvatarURL: URL?
    let postTitle: String?
    let postImageURL: URL?

    enum CodingKeys: String, CodingKey {
        case id, type, message
        case recipientId = "recipient_id"
        case actorId = "actor_id"
        case postId = "post_id"
        case commentId = "comment_id"
        case isRead = "is_read"
        case createdAt = "created_at"
        case actorUsername = "actor_username"
        case actorAvatarURL = "actor_avatar_url"
        case postTitle = "post_title"
        case postImageURL = "post_image_url"
        case actor
        case post
    }

    private struct ActorInfo: Codable {
        let username: String?
        let avatarUrl: String?
        enum CodingKeys: String, CodingKey {
            case username
            case avatarUrl = "avatar_url"
        }
    }

    private struct PostInfo: Codable {
        let title: String?
        let imageUrl: String?
        enum CodingKeys: String, CodingKey {
            case title
            case imageUrl = "image_url"
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        recipientId = try container.decodeIfPresent(String.self, forKey: .recipientId) ?? ""
        actorId = try container.decodeIfPresent(String.self, forKey: .actorId)
        type = try container.decode(NotificationType.self, forKey: .type)
        postId = try container.decodeIfPresent(String.self, forKey: .postId)
        commentId = try container.decodeIfPresent(String.self, forKey: .commentId)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        isRead = try container.decodeIfPresent(Bool.self, forKey: .isRead) ?? false
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()

        if let actor = try container.decodeIfPresent(ActorInfo.self, forKey: .actor) {
            actorUsername = actor.username
            actorAvatarURL = actor.avatarUrl.flatMap { URL(string: $0) }
        } else {
            actorUsername = try container.decodeIfPresent(String.self, forKey: .actorUsername)
            actorAvatarURL = try container.decodeIfPresent(URL.self, forKey: .actorAvatarURL)
        }

        if let post = try container.decodeIfPresent(PostInfo.self, forKey: .post) {
            postTitle = post.title
            postImageURL = post.imageUrl.flatMap { URL(string: $0) }
        } else {
            postTitle = try container.decodeIfPresent(String.self, forKey: .postTitle)
            postImageURL = try container.decodeIfPresent(URL.self, forKey: .postImageURL)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encodeIfPresent(isRead, forKey: .isRead)
        try container.encode(createdAt, forKey: .createdAt)
    }

    init(id: String, recipientId: String, actorId: String?, type: NotificationType,
         postId: String?, commentId: String?, message: String?, isRead: Bool,
         createdAt: Date, actorUsername: String?, actorAvatarURL: URL?,
         postTitle: String?, postImageURL: URL?) {
        self.id = id
        self.recipientId = recipientId
        self.actorId = actorId
        self.type = type
        self.postId = postId
        self.commentId = commentId
        self.message = message
        self.isRead = isRead
        self.createdAt = createdAt
        self.actorUsername = actorUsername
        self.actorAvatarURL = actorAvatarURL
        self.postTitle = postTitle
        self.postImageURL = postImageURL
    }
}

extension SeenicNotification {
    var actionText: String {
        switch type {
        case .like: return "liked your scenic"
        case .comment: return "commented on your scenic"
        case .follow: return "started following you"
        case .mention: return "mentioned you"
        case .challenge: return message ?? "New challenge available"
        case .connectionRequest: return "wants to connect"
        case .connectionAccepted: return "accepted your request"
        }
    }

    var icon: String {
        switch type {
        case .like: return "heart.fill"
        case .comment: return "bubble.left.fill"
        case .follow: return "person.badge.plus"
        case .mention: return "at"
        case .challenge: return "flag.fill"
        case .connectionRequest: return "person.crop.circle.badge.plus"
        case .connectionAccepted: return "checkmark.circle.fill"
        }
    }
}
