import SwiftUI

struct FeedView: View {
    let posts: [Post]
    var onLoadMore: (() async -> Void)? = nil
    var onRefresh: (() async -> Void)? = nil

    var body: some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                ForEach(posts) { post in
                    CardView(post: post)
                        .containerRelativeFrame([.horizontal, .vertical])
                        .onAppear {
                            // Warm the cache for the next few cards so swiping
                            // never waits on the network.
                            if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                                let upcoming = posts.dropFirst(idx + 1).prefix(3)
                                ScenicImagePrefetcher.prefetch(Array(upcoming))
                            }
                            if post.id == posts.last?.id {
                                Task { await onLoadMore?() }
                            }
                        }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .ignoresSafeArea()
        .background(.black)
        .refreshable {
            await onRefresh?()
        }
    }
}
