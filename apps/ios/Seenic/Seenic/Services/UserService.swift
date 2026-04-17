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

// MARK: - User Service Protocol

protocol UserServiceProtocol {
    func fetchUser(id: String) async throws -> User
    func fetchCurrentProfile() async throws -> User
    func updateProfile(_ updates: ProfileUpdate) async throws -> User
    func followUser(id: String) async throws
    func unfollowUser(id: String) async throws
    func fetchFollowers(userId: String) async throws -> [User]
    func fetchFollowing(userId: String) async throws -> [User]
    func searchUsers(query: String) async throws -> [User]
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

    func followUser(id: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        try await client.from("follows")
            .insert(["follower_id": userId, "following_id": id])
            .execute()
    }

    func unfollowUser(id: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        try await client.from("follows")
            .delete()
            .eq("follower_id", value: userId)
            .eq("following_id", value: id)
            .execute()
    }

    func fetchFollowers(userId: String) async throws -> [User] {
        struct FollowRow: Codable {
            let follower: User
            enum CodingKeys: String, CodingKey {
                case follower = "follower:profiles!follower_id"
            }
        }
        // This query approach may need adjustment based on supabase-swift version
        let rows: [FollowRow] = try await client.from("follows")
            .select("follower:profiles!follower_id(*)")
            .eq("following_id", value: userId)
            .execute()
            .value
        return rows.map(\.follower)
    }

    func fetchFollowing(userId: String) async throws -> [User] {
        struct FollowRow: Codable {
            let following: User
            enum CodingKeys: String, CodingKey {
                case following = "following:profiles!following_id"
            }
        }
        let rows: [FollowRow] = try await client.from("follows")
            .select("following:profiles!following_id(*)")
            .eq("follower_id", value: userId)
            .execute()
            .value
        return rows.map(\.following)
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

    func followUser(id: String) async throws {
        try await Task.sleep(for: .milliseconds(200))
    }

    func unfollowUser(id: String) async throws {
        try await Task.sleep(for: .milliseconds(200))
    }

    func fetchFollowers(userId: String) async throws -> [User] {
        try await Task.sleep(for: .milliseconds(300))
        return User.mockOthers
    }

    func fetchFollowing(userId: String) async throws -> [User] {
        try await Task.sleep(for: .milliseconds(300))
        return Array(User.mockOthers.prefix(2))
    }

    func searchUsers(query: String) async throws -> [User] {
        try await Task.sleep(for: .milliseconds(200))
        let lowered = query.lowercased()
        return User.mockOthers.filter {
            $0.username.lowercased().contains(lowered) ||
            $0.displayName.lowercased().contains(lowered)
        }
    }
}
