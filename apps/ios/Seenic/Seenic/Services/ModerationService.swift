import Foundation
import SwiftUI

// MARK: - Report Reason

enum ReportReason: String, CaseIterable, Identifiable {
    case inappropriate
    case spam
    case harassment
    case misinformation
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .inappropriate: return "Inappropriate content"
        case .spam: return "Spam"
        case .harassment: return "Harassment or bullying"
        case .misinformation: return "False information"
        case .other: return "Something else"
        }
    }
}

// MARK: - Moderation Service Protocol

protocol ModerationServiceProtocol {
    func reportPost(id: String, reason: ReportReason, details: String?) async throws
    func reportComment(id: String, reason: ReportReason, details: String?) async throws
    func reportUser(id: String, reason: ReportReason, details: String?) async throws
    func reportRoute(id: String, reason: ReportReason, details: String?) async throws
    func blockUser(id: String) async throws
    func unblockUser(id: String) async throws
    func fetchBlockedUsers() async throws -> [User]
    func deleteAccount() async throws
}

// MARK: - Block List Store (session-wide cache of blocked author ids)

@Observable
final class BlockListStore {
    static let shared = BlockListStore()

    var blockedUserIds: Set<String> = []

    func isBlocked(_ userId: String) -> Bool {
        blockedUserIds.contains(userId)
    }

    /// Drops posts authored by blocked users.
    func filter(_ posts: [Post]) -> [Post] {
        guard !blockedUserIds.isEmpty else { return posts }
        return posts.filter { !blockedUserIds.contains($0.authorId) }
    }

    func refresh() async {
        struct BlockRow: Decodable {
            let blockedId: String
            enum CodingKeys: String, CodingKey { case blockedId = "blocked_id" }
        }
        do {
            guard let session = try? await SupabaseClientManager.shared.client.auth.session else { return }
            let uid = session.user.id.uuidString
            let rows: [BlockRow] = try await SupabaseClientManager.shared.client
                .from("blocks")
                .select("blocked_id")
                .eq("blocker_id", value: uid)
                .execute()
                .value
            blockedUserIds = Set(rows.map { $0.blockedId.lowercased() })
        } catch {
            // Keep the previous set; blocking still works optimistically.
        }
    }
}

// MARK: - Supabase Implementation

final class SupabaseModerationService: ModerationServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    private struct ReportInsert: Encodable {
        let reporterId: String
        let targetType: String
        let postId: String?
        let commentId: String?
        let reportedUserId: String?
        let routeId: String?
        let reason: String
        let details: String?

        enum CodingKeys: String, CodingKey {
            case reporterId = "reporter_id"
            case targetType = "target_type"
            case postId = "post_id"
            case commentId = "comment_id"
            case reportedUserId = "reported_user_id"
            case routeId = "route_id"
            case reason, details
        }
    }

    private func submitReport(targetType: String, postId: String? = nil, commentId: String? = nil, reportedUserId: String? = nil, routeId: String? = nil, reason: ReportReason, details: String?) async throws {
        let session = try await client.auth.session
        let insert = ReportInsert(
            reporterId: session.user.id.uuidString,
            targetType: targetType,
            postId: postId,
            commentId: commentId,
            reportedUserId: reportedUserId,
            routeId: routeId,
            reason: reason.rawValue,
            details: details?.isEmpty == true ? nil : details
        )
        try await client.from("reports").insert(insert).execute()
    }

    func reportPost(id: String, reason: ReportReason, details: String?) async throws {
        try await submitReport(targetType: "post", postId: id, reason: reason, details: details)
    }

    func reportComment(id: String, reason: ReportReason, details: String?) async throws {
        try await submitReport(targetType: "comment", commentId: id, reason: reason, details: details)
    }

    func reportUser(id: String, reason: ReportReason, details: String?) async throws {
        try await submitReport(targetType: "user", reportedUserId: id, reason: reason, details: details)
    }

    func reportRoute(id: String, reason: ReportReason, details: String?) async throws {
        try await submitReport(targetType: "route", routeId: id, reason: reason, details: details)
    }

    func blockUser(id: String) async throws {
        let session = try await client.auth.session
        try await client.from("blocks")
            .upsert(["blocker_id": session.user.id.uuidString, "blocked_id": id])
            .execute()
        await MainActor.run {
            BlockListStore.shared.blockedUserIds.insert(id.lowercased())
        }
    }

    func unblockUser(id: String) async throws {
        let session = try await client.auth.session
        try await client.from("blocks")
            .delete()
            .eq("blocker_id", value: session.user.id.uuidString)
            .eq("blocked_id", value: id)
            .execute()
        await MainActor.run {
            BlockListStore.shared.blockedUserIds.remove(id.lowercased())
        }
    }

    func fetchBlockedUsers() async throws -> [User] {
        struct BlockedRow: Decodable {
            let profile: User
            enum CodingKeys: String, CodingKey { case profile = "blocked" }
        }
        let session = try await client.auth.session
        let rows: [BlockedRow] = try await client
            .from("blocks")
            .select("blocked:profiles!blocks_blocked_id_fkey(*)")
            .eq("blocker_id", value: session.user.id.uuidString)
            .execute()
            .value
        return rows.map { $0.profile }
    }

    func deleteAccount() async throws {
        try await client.rpc("delete_account").execute()
        try? await client.auth.signOut()
    }
}

// MARK: - Mock Implementation

final class MockModerationService: ModerationServiceProtocol {
    func reportPost(id: String, reason: ReportReason, details: String?) async throws {}
    func reportComment(id: String, reason: ReportReason, details: String?) async throws {}
    func reportUser(id: String, reason: ReportReason, details: String?) async throws {}
    func reportRoute(id: String, reason: ReportReason, details: String?) async throws {}
    func blockUser(id: String) async throws {}
    func unblockUser(id: String) async throws {}
    func fetchBlockedUsers() async throws -> [User] { [] }
    func deleteAccount() async throws {}
}
