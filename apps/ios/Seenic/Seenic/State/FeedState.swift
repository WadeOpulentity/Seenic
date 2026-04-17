import SwiftUI

@Observable
final class FeedState {
    var explorePosts: [Post] = []
    var friendsPosts: [Post] = []
    var isLoading: Bool = false
    var error: String? = nil

    // Pagination
    var currentExplorePage: Int = 0
    var currentFriendsPage: Int = 0
    var hasMoreExplore: Bool = true
    var hasMoreFriends: Bool = true
    private let pageSize = 20

    // Track like/save state by post ID
    var likedPostIds: Set<String> = []
    var savedPostIds: Set<String> = []

    private var postService: PostServiceProtocol

    init(postService: PostServiceProtocol = SupabasePostService()) {
        self.postService = postService
    }

    func loadExploreFeed() async {
        isLoading = true
        error = nil
        currentExplorePage = 0
        do {
            explorePosts = try await postService.fetchExploreFeed(page: 0, limit: pageSize)
            hasMoreExplore = explorePosts.count >= pageSize
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    func loadMoreExploreFeed() async {
        guard hasMoreExplore, !isLoading else { return }
        currentExplorePage += 1
        do {
            let newPosts = try await postService.fetchExploreFeed(page: currentExplorePage, limit: pageSize)
            explorePosts.append(contentsOf: newPosts)
            hasMoreExplore = newPosts.count >= pageSize
        } catch {
            currentExplorePage -= 1
        }
    }

    func loadFriendsFeed() async {
        isLoading = true
        error = nil
        currentFriendsPage = 0
        do {
            friendsPosts = try await postService.fetchFriendsFeed(page: 0, limit: pageSize)
            hasMoreFriends = friendsPosts.count >= pageSize
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    func loadMoreFriendsFeed() async {
        guard hasMoreFriends, !isLoading else { return }
        currentFriendsPage += 1
        do {
            let newPosts = try await postService.fetchFriendsFeed(page: currentFriendsPage, limit: pageSize)
            friendsPosts.append(contentsOf: newPosts)
            hasMoreFriends = newPosts.count >= pageSize
        } catch {
            currentFriendsPage -= 1
        }
    }

    func loadInteractionState() async {
        do {
            likedPostIds = try await postService.fetchLikedPostIds()
            savedPostIds = try await postService.fetchSavedPostIds()
        } catch {}
    }

    func toggleLike(postId: String) {
        if likedPostIds.contains(postId) {
            likedPostIds.remove(postId)
            Task { try? await postService.unlikePost(id: postId) }
        } else {
            likedPostIds.insert(postId)
            Task { try? await postService.likePost(id: postId) }
        }
    }

    func toggleSave(postId: String) {
        if savedPostIds.contains(postId) {
            savedPostIds.remove(postId)
            Task { try? await postService.unsavePost(id: postId) }
        } else {
            savedPostIds.insert(postId)
            Task { try? await postService.savePost(id: postId) }
        }
    }

    func isLiked(_ postId: String) -> Bool {
        likedPostIds.contains(postId)
    }

    func isSaved(_ postId: String) -> Bool {
        savedPostIds.contains(postId)
    }
}

// MARK: - Environment Key

private struct FeedStateKey: EnvironmentKey {
    static let defaultValue = FeedState()
}

extension EnvironmentValues {
    var feedState: FeedState {
        get { self[FeedStateKey.self] }
        set { self[FeedStateKey.self] = newValue }
    }
}
