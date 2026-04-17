import Foundation
import Supabase

// MARK: - Notification Service Protocol

protocol NotificationServiceProtocol {
    func fetchNotifications(page: Int, limit: Int) async throws -> [SeenicNotification]
    func markAsRead(id: String) async throws
    func markAllAsRead() async throws
    func unreadCount() async throws -> Int
}

// MARK: - Supabase Implementation

final class SupabaseNotificationService: NotificationServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    func fetchNotifications(page: Int, limit: Int) async throws -> [SeenicNotification] {
        let from = page * limit
        let to = from + limit - 1
        let notifications: [SeenicNotification] = try await client.from("notifications")
            .select("*, actor:profiles!actor_id(username, avatar_url), post:posts!post_id(title, image_url)")
            .order("created_at", ascending: false)
            .range(from: from, to: to)
            .execute()
            .value
        return notifications
    }

    func markAsRead(id: String) async throws {
        try await client.from("notifications")
            .update(["is_read": true])
            .eq("id", value: id)
            .execute()
    }

    func markAllAsRead() async throws {
        let userId = try await client.auth.session.user.id.uuidString
        try await client.from("notifications")
            .update(["is_read": true])
            .eq("recipient_id", value: userId)
            .eq("is_read", value: false)
            .execute()
    }

    func unreadCount() async throws -> Int {
        let userId = try await client.auth.session.user.id.uuidString
        struct CountResult: Codable { let count: Int }
        let result: [CountResult] = try await client.from("notifications")
            .select("*", head: true, count: .exact)
            .eq("recipient_id", value: userId)
            .eq("is_read", value: false)
            .execute()
            .value
        return result.first?.count ?? 0
    }
}

// MARK: - Mock Implementation

final class MockNotificationService: NotificationServiceProtocol {
    func fetchNotifications(page: Int, limit: Int) async throws -> [SeenicNotification] {
        try await Task.sleep(for: .milliseconds(300))
        return [
            SeenicNotification(id: "n1", recipientId: "user-001", actorId: "user-002", type: .like,
                             postId: "post-001", commentId: nil, message: nil, isRead: false,
                             createdAt: Date().addingTimeInterval(-300),
                             actorUsername: "maya_r", actorAvatarURL: nil,
                             postTitle: "Hidden Falls Trail", postImageURL: nil),
            SeenicNotification(id: "n2", recipientId: "user-001", actorId: "user-003", type: .follow,
                             postId: nil, commentId: nil, message: nil, isRead: false,
                             createdAt: Date().addingTimeInterval(-3600),
                             actorUsername: "trail.alex", actorAvatarURL: nil,
                             postTitle: nil, postImageURL: nil),
            SeenicNotification(id: "n3", recipientId: "user-001", actorId: "user-004", type: .comment,
                             postId: "post-001", commentId: "c1", message: nil, isRead: true,
                             createdAt: Date().addingTimeInterval(-7200),
                             actorUsername: "ryan.peaks", actorAvatarURL: nil,
                             postTitle: "Hidden Falls Trail", postImageURL: nil),
        ]
    }

    func markAsRead(id: String) async throws {}
    func markAllAsRead() async throws {}
    func unreadCount() async throws -> Int { 2 }
}
