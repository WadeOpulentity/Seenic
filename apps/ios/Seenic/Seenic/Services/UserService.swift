import Foundation
import Supabase

// MARK: - Profile Update

struct ProfileUpdate: Encodable {
    var displayName: String?
    var username: String?
    var bio: String?
    var interests: [String]?
    var avatarUrl: String?

    enum CodingKeys: String, CodingKey {
        case displayName = "display_name"
        case username
        case bio
        case interests
        case avatarUrl = "avatar_url"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(displayName, forKey: .displayName)
        try container.encodeIfPresent(username, forKey: .username)
        try container.encodeIfPresent(bio, forKey: .bio)
        try container.encodeIfPresent(interests, forKey: .interests)
        try container.encodeIfPresent(avatarUrl, forKey: .avatarUrl)
    }
}

// MARK: - Connection Status

enum ConnectionStatus: Equatable {
    case none          // No relationship
    case sent          // Current user sent a request, pending
    case received      // Current user has an incoming request from this user
    case friends       // Mutual accepted
}

// MARK: - User Service Protocol

protocol UserServiceProtocol {
    func fetchUser(id: String) async throws -> User
    func fetchCurrentProfile() async throws -> User
    func updateProfile(_ updates: ProfileUpdate) async throws -> User
    func searchUsers(query: String) async throws -> [User]

    // Connections (LinkedIn-style mutual friends)
    func sendFriendRequest(toUserId: String) async throws
    func acceptFriendRequest(fromUserId: String) async throws
    func declineFriendRequest(fromUserId: String) async throws
    func removeFriend(userId: String) async throws
    func fetchFriends(userId: String) async throws -> [User]
    func fetchPendingRequests() async throws -> [User]  // incoming, pending
    func connectionStatus(withUserId: String) async throws -> ConnectionStatus
    func fetchFriendIds() async throws -> Set<String>  // accepted-friend IDs for current user
}

// MARK: - Supabase Implementation

final class SupabaseUserService: UserServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    func fetchUser(id: String) async throws -> User {
        let user: User = try await client.from("profiles")
            .select()
            .eq("id", value: id)
            .single()
            .execute()
            .value
        return user
    }

    func fetchCurrentProfile() async throws -> User {
        let userId = try await client.auth.session.user.id.uuidString
        return try await fetchUser(id: userId)
    }

    func updateProfile(_ updates: ProfileUpdate) async throws -> User {
        let userId = try await client.auth.session.user.id.uuidString
        let user: User = try await client.from("profiles")
            .update(updates)
            .eq("id", value: userId)
            .select()
            .single()
            .execute()
            .value
        return user
    }

    func searchUsers(query: String) async throws -> [User] {
        let users: [User] = try await client.from("profiles")
            .select()
            .or("username.ilike.%\(query)%,display_name.ilike.%\(query)%")
            .limit(20)
            .execute()
            .value
        return users
    }

    // MARK: - Connections

    func sendFriendRequest(toUserId: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        struct NewRequest: Encodable {
            let followerId: String
            let followingId: String
            let status: String
            enum CodingKeys: String, CodingKey {
                case followerId = "follower_id"
                case followingId = "following_id"
                case status
            }
        }
        try await client.from("follows")
            .insert(NewRequest(followerId: userId, followingId: toUserId, status: "pending"))
            .execute()
    }

    func acceptFriendRequest(fromUserId: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        struct AcceptUpdate: Encodable {
            let status: String
            let acceptedAt: String
            enum CodingKeys: String, CodingKey {
                case status
                case acceptedAt = "accepted_at"
            }
        }
        let formatter = ISO8601DateFormatter()
        let update = AcceptUpdate(status: "accepted", acceptedAt: formatter.string(from: Date()))
        try await client.from("follows")
            .update(update)
            .eq("follower_id", value: fromUserId)
            .eq("following_id", value: userId)
            .execute()
    }

    func declineFriendRequest(fromUserId: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        try await client.from("follows")
            .delete()
            .eq("follower_id", value: fromUserId)
            .eq("following_id", value: userId)
            .execute()
    }

    func removeFriend(userId friendId: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        // Delete either direction of the connection
        try await client.from("follows")
            .delete()
            .or("and(follower_id.eq.\(userId),following_id.eq.\(friendId)),and(follower_id.eq.\(friendId),following_id.eq.\(userId))")
            .execute()
    }

    func fetchFriends(userId: String) async throws -> [User] {
        struct RPCParams: Encodable {
            let targetUser: String
            enum CodingKeys: String, CodingKey { case targetUser = "target_user" }
        }
        let users: [User] = try await client.rpc("friends_of", params: RPCParams(targetUser: userId))
            .execute()
            .value
        return users
    }

    func fetchPendingRequests() async throws -> [User] {
        let userId = try await client.auth.session.user.id.uuidString
        struct Row: Codable {
            let follower: User
            enum CodingKeys: String, CodingKey {
                case follower = "follower:profiles!follower_id"
            }
        }
        let rows: [Row] = try await client.from("follows")
            .select("follower:profiles!follower_id(*)")
            .eq("following_id", value: userId)
            .eq("status", value: "pending")
            .execute()
            .value
        return rows.map(\.follower)
    }

    func connectionStatus(withUserId otherId: String) async throws -> ConnectionStatus {
        let userId = try await client.auth.session.user.id.uuidString
        if userId == otherId { return .none }

        struct Row: Codable {
            let followerId: String
            let followingId: String
            let status: String
            enum CodingKeys: String, CodingKey {
                case followerId = "follower_id"
                case followingId = "following_id"
                case status
            }
        }

        let rows: [Row] = try await client.from("follows")
            .select("follower_id, following_id, status")
            .or("and(follower_id.eq.\(userId),following_id.eq.\(otherId)),and(follower_id.eq.\(otherId),following_id.eq.\(userId))")
            .execute()
            .value

        guard let row = rows.first else { return .none }
        if row.status == "accepted" { return .friends }
        // pending
        if row.followerId == userId { return .sent }
        return .received
    }

    func fetchFriendIds() async throws -> Set<String> {
        let userId = try await client.auth.session.user.id.uuidString
        struct Row: Codable {
            let followerId: String
            let followingId: String
            enum CodingKeys: String, CodingKey {
                case followerId = "follower_id"
                case followingId = "following_id"
            }
        }
        let rows: [Row] = try await client.from("follows")
            .select("follower_id, following_id")
            .or("follower_id.eq.\(userId),following_id.eq.\(userId)")
            .eq("status", value: "accepted")
            .execute()
            .value
        var ids = Set<String>()
        for r in rows {
            if r.followerId != userId { ids.insert(r.followerId) }
            if r.followingId != userId { ids.insert(r.followingId) }
        }
        return ids
    }
}

// MARK: - Mock Implementation

final class MockUserService: UserServiceProtocol {
    func fetchUser(id: String) async throws -> User {
        try await Task.sleep(for: .milliseconds(300))
        if id == User.mock.id { return User.mock }
        if let user = User.mockOthers.first(where: { $0.id == id }) { return user }
        throw ServiceError.notFound
    }

    func fetchCurrentProfile() async throws -> User {
        try await Task.sleep(for: .milliseconds(200))
        return User.mock
    }

    func updateProfile(_ updates: ProfileUpdate) async throws -> User {
        try await Task.sleep(for: .milliseconds(400))
        return User.mock
    }

    func searchUsers(query: String) async throws -> [User] {
        try await Task.sleep(for: .milliseconds(200))
        let lowered = query.lowercased()
        return User.mockOthers.filter {
            $0.username.lowercased().contains(lowered) ||
            $0.displayName.lowercased().contains(lowered)
        }
    }

    func sendFriendRequest(toUserId: String) async throws {
        try await Task.sleep(for: .milliseconds(200))
    }
    func acceptFriendRequest(fromUserId: String) async throws {
        try await Task.sleep(for: .milliseconds(200))
    }
    func declineFriendRequest(fromUserId: String) async throws {
        try await Task.sleep(for: .milliseconds(200))
    }
    func removeFriend(userId: String) async throws {
        try await Task.sleep(for: .milliseconds(200))
    }
    func fetchFriends(userId: String) async throws -> [User] {
        try await Task.sleep(for: .milliseconds(200))
        return User.mockOthers
    }
    func fetchPendingRequests() async throws -> [User] {
        try await Task.sleep(for: .milliseconds(200))
        return Array(User.mockOthers.prefix(1))
    }
    func connectionStatus(withUserId: String) async throws -> ConnectionStatus {
        .none
    }
    func fetchFriendIds() async throws -> Set<String> {
        Set(User.mockOthers.map(\.id))
    }
}
