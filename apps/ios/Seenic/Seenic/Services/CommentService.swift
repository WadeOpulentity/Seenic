import Foundation
import Supabase

// MARK: - Comment Service Protocol

protocol CommentServiceProtocol {
    func fetchComments(postId: String) async throws -> [Comment]
    func addComment(postId: String, text: String) async throws -> Comment
    func deleteComment(id: String) async throws
}

// MARK: - Supabase Implementation

final class SupabaseCommentService: CommentServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    func fetchComments(postId: String) async throws -> [Comment] {
        let comments: [Comment] = try await client.from("comments")
            .select("*, author:profiles!author_id(username, avatar_url)")
            .eq("post_id", value: postId)
            .order("created_at", ascending: false)
            .execute()
            .value
        return comments
    }

    func addComment(postId: String, text: String) async throws -> Comment {
        let userId = try await client.auth.session.user.id.uuidString

        struct NewComment: Encodable {
            let postId: String
            let authorId: String
            let text: String

            enum CodingKeys: String, CodingKey {
                case postId = "post_id"
                case authorId = "author_id"
                case text
            }
        }

        let comment: Comment = try await client.from("comments")
            .insert(NewComment(postId: postId, authorId: userId, text: text))
            .select("*, author:profiles!author_id(username, avatar_url)")
            .single()
            .execute()
            .value
        return comment
    }

    func deleteComment(id: String) async throws {
        try await client.from("comments")
            .delete()
            .eq("id", value: id)
            .execute()
    }
}

// MARK: - Mock Implementation

final class MockCommentService: CommentServiceProtocol {
    private var mockComments: [Comment] = Comment.mocks

    func fetchComments(postId: String) async throws -> [Comment] {
        try await Task.sleep(for: .milliseconds(300))
        return mockComments.filter { $0.postId == postId }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func addComment(postId: String, text: String) async throws -> Comment {
        try await Task.sleep(for: .milliseconds(200))
        let comment = Comment(
            id: "comment-\(UUID().uuidString.prefix(8))",
            postId: postId,
            authorId: User.mock.id,
            authorUsername: User.mock.username,
            authorAvatarURL: nil,
            text: text,
            createdAt: Date()
        )
        mockComments.append(comment)
        return comment
    }

    func deleteComment(id: String) async throws {
        try await Task.sleep(for: .milliseconds(200))
        mockComments.removeAll { $0.id == id }
    }
}
