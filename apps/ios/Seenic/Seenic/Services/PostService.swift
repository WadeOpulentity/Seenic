import Foundation
import ImageIO
import UIKit
import Supabase

// MARK: - Post Service Protocol

protocol PostServiceProtocol {
    func fetchExploreFeed(page: Int, limit: Int) async throws -> [Post]
    func fetchFriendsFeed(page: Int, limit: Int) async throws -> [Post]
    func fetchPost(id: String) async throws -> Post
    func createPost(title: String, description: String, locationName: String,
                    latitude: Double, longitude: Double, categoryLabel: String?,
                    categoryIcon: String?, imageData: Data) async throws -> Post
    func likePost(id: String) async throws
    func unlikePost(id: String) async throws
    func savePost(id: String) async throws
    func unsavePost(id: String) async throws
    func fetchSavedPosts() async throws -> [Post]
    func fetchUserPosts(userId: String) async throws -> [Post]
    func fetchLikedPostIds() async throws -> Set<String>
    func fetchSavedPostIds() async throws -> Set<String>
    func fetchPostsByIds(_ ids: [String]) async throws -> [Post]
    func fetchPostsInViewport(minLat: Double, minLng: Double, maxLat: Double, maxLng: Double, limit: Int) async throws -> [Post]
}

// MARK: - Supabase Implementation

final class SupabasePostService: PostServiceProtocol {
    private let client = SupabaseClientManager.shared.client
    private let postSelect = "*, author:profiles!author_id(username, display_name, avatar_url)"

    /// ImageIO-based downscale (no full decode of the original) to ~800px.
    static func makeThumbnail(from data: Data, maxDimension: CGFloat = 800) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage).jpegData(compressionQuality: 0.75)
    }

    func fetchExploreFeed(page: Int, limit: Int) async throws -> [Post] {
        let from = page * limit
        let to = from + limit - 1
        let posts: [Post] = try await client.from("posts")
            .select(postSelect)
            .order("created_at", ascending: false)
            .range(from: from, to: to)
            .execute()
            .value
        return posts
    }

    func fetchPostsInViewport(minLat: Double, minLng: Double, maxLat: Double, maxLng: Double, limit: Int) async throws -> [Post] {
        struct Args: Encodable {
            let minLat: Double
            let minLng: Double
            let maxLat: Double
            let maxLng: Double
            let maxResults: Int
            enum CodingKeys: String, CodingKey {
                case minLat = "min_lat"
                case minLng = "min_lng"
                case maxLat = "max_lat"
                case maxLng = "max_lng"
                case maxResults = "max_results"
            }
        }
        return try await client.rpc(
            "posts_in_viewport",
            params: Args(minLat: minLat, minLng: minLng, maxLat: maxLat, maxLng: maxLng, maxResults: limit)
        ).execute().value
    }

    func fetchFriendsFeed(page: Int, limit: Int) async throws -> [Post] {
        guard let userId = try? await client.auth.session.user.id.uuidString else {
            return []
        }

        // Get accepted connections in either direction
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

        let from = page * limit
        let to = from + limit - 1
        let posts: [Post] = try await client.from("posts")
            .select(postSelect)
            .in("author_id", values: Array(friendIds))
            .order("created_at", ascending: false)
            .range(from: from, to: to)
            .execute()
            .value
        return posts
    }

    func fetchPost(id: String) async throws -> Post {
        let post: Post = try await client.from("posts")
            .select(postSelect)
            .eq("id", value: id)
            .single()
            .execute()
            .value
        return post
    }

    func createPost(title: String, description: String, locationName: String,
                    latitude: Double, longitude: Double, categoryLabel: String?,
                    categoryIcon: String?, imageData: Data) async throws -> Post {
        let userId = try await client.auth.session.user.id.uuidString

        // Upload image + a downscaled thumb alongside it. The grid/map UIs
        // request "<name>_thumb.jpg" first, so this keeps scrolling fast.
        let baseName = UUID().uuidString
        let fileName = "\(userId)/\(baseName).jpg"
        try await client.storage.from("posts").upload(
            fileName,
            data: imageData,
            options: .init(contentType: "image/jpeg")
        )
        if let thumbData = Self.makeThumbnail(from: imageData) {
            // Non-fatal: viewers fall back to the original if the thumb is missing.
            try? await client.storage.from("posts").upload(
                "\(userId)/\(baseName)_thumb.jpg",
                data: thumbData,
                options: .init(contentType: "image/jpeg")
            )
        }
        let imageURL = try client.storage.from("posts").getPublicURL(path: fileName)

        // Insert post
        struct NewPost: Encodable {
            let authorId: String
            let imageUrl: String
            let title: String
            let description: String
            let locationName: String
            let latitude: Double
            let longitude: Double
            let categoryLabel: String?
            let categoryIcon: String?

            enum CodingKeys: String, CodingKey {
                case authorId = "author_id"
                case imageUrl = "image_url"
                case title, description
                case locationName = "location_name"
                case latitude, longitude
                case categoryLabel = "category_label"
                case categoryIcon = "category_icon"
            }
        }

        let newPost = NewPost(
            authorId: userId,
            imageUrl: imageURL.absoluteString,
            title: title,
            description: description,
            locationName: locationName,
            latitude: latitude,
            longitude: longitude,
            categoryLabel: categoryLabel,
            categoryIcon: categoryIcon
        )

        let post: Post = try await client.from("posts")
            .insert(newPost)
            .select(postSelect)
            .single()
            .execute()
            .value
        return post
    }

    func likePost(id: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        try await client.from("likes")
            .insert(["user_id": userId, "post_id": id])
            .execute()
    }

    func unlikePost(id: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        try await client.from("likes")
            .delete()
            .eq("user_id", value: userId)
            .eq("post_id", value: id)
            .execute()
    }

    func savePost(id: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        try await client.from("saves")
            .insert(["user_id": userId, "post_id": id])
            .execute()
    }

    func unsavePost(id: String) async throws {
        let userId = try await client.auth.session.user.id.uuidString
        try await client.from("saves")
            .delete()
            .eq("user_id", value: userId)
            .eq("post_id", value: id)
            .execute()
    }

    func fetchSavedPosts() async throws -> [Post] {
        let userId = try await client.auth.session.user.id.uuidString
        struct SaveRow: Codable {
            let postId: String
            enum CodingKeys: String, CodingKey {
                case postId = "post_id"
            }
        }
        let saves: [SaveRow] = try await client.from("saves")
            .select("post_id")
            .eq("user_id", value: userId)
            .execute()
            .value

        let postIds = saves.map(\.postId)
        if postIds.isEmpty { return [] }

        let posts: [Post] = try await client.from("posts")
            .select(postSelect)
            .in("id", values: postIds)
            .order("created_at", ascending: false)
            .execute()
            .value
        return posts
    }

    func fetchUserPosts(userId: String) async throws -> [Post] {
        let posts: [Post] = try await client.from("posts")
            .select(postSelect)
            .eq("author_id", value: userId)
            .order("created_at", ascending: false)
            .execute()
            .value
        return posts
    }

    func fetchLikedPostIds() async throws -> Set<String> {
        let userId = try await client.auth.session.user.id.uuidString
        struct LikeRow: Codable {
            let postId: String
            enum CodingKeys: String, CodingKey {
                case postId = "post_id"
            }
        }
        let likes: [LikeRow] = try await client.from("likes")
            .select("post_id")
            .eq("user_id", value: userId)
            .execute()
            .value
        return Set(likes.map(\.postId))
    }

    func fetchSavedPostIds() async throws -> Set<String> {
        let userId = try await client.auth.session.user.id.uuidString
        struct SaveRow: Codable {
            let postId: String
            enum CodingKeys: String, CodingKey {
                case postId = "post_id"
            }
        }
        let saves: [SaveRow] = try await client.from("saves")
            .select("post_id")
            .eq("user_id", value: userId)
            .execute()
            .value
        return Set(saves.map(\.postId))
    }

    func fetchPostsByIds(_ ids: [String]) async throws -> [Post] {
        if ids.isEmpty { return [] }
        let posts: [Post] = try await client.from("posts")
            .select(postSelect)
            .in("id", values: ids)
            .execute()
            .value
        let byId = Dictionary(uniqueKeysWithValues: posts.map { ($0.id, $0) })
        return ids.compactMap { byId[$0] }
    }
}

// MARK: - Mock Implementation

final class MockPostService: PostServiceProtocol {
    func fetchPostsInViewport(minLat: Double, minLng: Double, maxLat: Double, maxLng: Double, limit: Int) async throws -> [Post] {
        #if DEBUG
        return Post.all.filter { post in
            guard let lat = post.latitude, let lng = post.longitude else { return false }
            return lat >= minLat && lat <= maxLat && lng >= minLng && lng <= maxLng
        }
        #else
        return []
        #endif
    }

    func fetchExploreFeed(page: Int, limit: Int) async throws -> [Post] {
        try await Task.sleep(for: .milliseconds(300))
        #if DEBUG
        return Post.explore
        #else
        return []
        #endif
    }

    func fetchFriendsFeed(page: Int, limit: Int) async throws -> [Post] {
        try await Task.sleep(for: .milliseconds(300))
        #if DEBUG
        return Post.friends
        #else
        return []
        #endif
    }

    func fetchPost(id: String) async throws -> Post {
        #if DEBUG
        if let post = Post.all.first(where: { $0.id == id }) {
            return post
        }
        #endif
        throw ServiceError.notFound
    }

    func createPost(title: String, description: String, locationName: String,
                    latitude: Double, longitude: Double, categoryLabel: String?,
                    categoryIcon: String?, imageData: Data) async throws -> Post {
        try await Task.sleep(for: .milliseconds(500))
        return Post(
            imageURL: URL(string: "https://images.unsplash.com/photo-1441974231531-c6227db76b6e?auto=format&fit=crop&w=1200&q=80")!,
            title: title, location: locationName, latitude: latitude, longitude: longitude,
            username: "wade", description: description,
            category: categoryLabel.map { PostCategory(label: $0, icon: categoryIcon ?? "eye") }
        )
    }

    func likePost(id: String) async throws {
        try await Task.sleep(for: .milliseconds(100))
    }

    func unlikePost(id: String) async throws {
        try await Task.sleep(for: .milliseconds(100))
    }

    func savePost(id: String) async throws {
        try await Task.sleep(for: .milliseconds(100))
    }

    func unsavePost(id: String) async throws {
        try await Task.sleep(for: .milliseconds(100))
    }

    func fetchSavedPosts() async throws -> [Post] {
        try await Task.sleep(for: .milliseconds(300))
        #if DEBUG
        return Array(Post.explore.prefix(2))
        #else
        return []
        #endif
    }

    func fetchUserPosts(userId: String) async throws -> [Post] {
        try await Task.sleep(for: .milliseconds(300))
        #if DEBUG
        return Post.all
        #else
        return []
        #endif
    }

    func fetchLikedPostIds() async throws -> Set<String> { [] }
    func fetchSavedPostIds() async throws -> Set<String> { [] }

    func fetchPostsByIds(_ ids: [String]) async throws -> [Post] {
        try await Task.sleep(for: .milliseconds(150))
        #if DEBUG
        let byId = Dictionary(uniqueKeysWithValues: Post.all.map { ($0.id, $0) })
        return ids.compactMap { byId[$0] }
        #else
        return []
        #endif
    }
}
