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
    // Per-post optimistic delta against the server-provided likeCount.
    // +1 when user liked since fetch, -1 when unliked, 0 otherwise. Resets on reload.
    var likeDeltaByPostId: [String: Int] = [:]

    private var postService: PostServiceProtocol

    init(postService: PostServiceProtocol = SupabasePostService()) {
        self.postService = postService
    }

    func loadExploreFeed() async {
        isLoading = true
        error = nil
        currentExplorePage = 0
        do {
            let service = postService
            let size = pageSize
            explorePosts = BlockListStore.shared.filter(try await withTimeout(seconds: 15) {
                try await service.fetchExploreFeed(page: 0, limit: size)
            })
            hasMoreExplore = explorePosts.count >= pageSize
        } catch is TimeoutError {
            self.error = "Couldn't load. Tap to retry."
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
            explorePosts.append(contentsOf: BlockListStore.shared.filter(newPosts))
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
            let service = postService
            let size = pageSize
            friendsPosts = BlockListStore.shared.filter(try await withTimeout(seconds: 15) {
                try await service.fetchFriendsFeed(page: 0, limit: size)
            })
            hasMoreFriends = friendsPosts.count >= pageSize
        } catch is TimeoutError {
            self.error = "Couldn't load. Tap to retry."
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
            friendsPosts.append(contentsOf: BlockListStore.shared.filter(newPosts))
            hasMoreFriends = newPosts.count >= pageSize
        } catch {
            currentFriendsPage -= 1
        }
    }

    func loadInteractionState() async {
        do {
            likedPostIds = try await postService.fetchLikedPostIds()
            savedPostIds = try await postService.fetchSavedPostIds()
            likeDeltaByPostId.removeAll()
        } catch {}
    }

    func toggleLike(postId: String) {
        if likedPostIds.contains(postId) {
            likedPostIds.remove(postId)
            likeDeltaByPostId[postId, default: 0] -= 1
            Task { try? await postService.unlikePost(id: postId) }
        } else {
            likedPostIds.insert(postId)
            likeDeltaByPostId[postId, default: 0] += 1
            Task { try? await postService.likePost(id: postId) }
        }
    }

    func displayedLikeCount(for post: Post) -> Int {
        max(0, post.likeCount + (likeDeltaByPostId[post.id] ?? 0))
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

    /// Drops all loaded posts by an author (used right after blocking them).
    func removePosts(byAuthor authorId: String) {
        explorePosts.removeAll { $0.authorId == authorId }
        friendsPosts.removeAll { $0.authorId == authorId }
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
