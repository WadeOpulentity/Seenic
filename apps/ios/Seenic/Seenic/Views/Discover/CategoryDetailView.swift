import SwiftUI

struct CategoryDetailView: View {
    let category: DiscoverCategory

    @State private var posts: [Post] = []
    @State private var isLoading = true
    @Environment(\.services) private var services

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                HStack(spacing: 10) {
                    Image(systemName: category.icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(category.color)
                    Text("\(posts.count) posts")
                        .font(SeenicFont.body(15))
                        .foregroundStyle(SeenicColor.textMuted)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                if isLoading {
                    LoadingView()
                        .frame(maxWidth: .infinity)
                        .frame(height: 200)
                } else if posts.isEmpty {
                    EmptyStateView(
                        icon: category.icon,
                        title: "No \(category.label.lowercased()) yet",
                        subtitle: "Be the first to share a spot"
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 300)
                } else {
                    LazyVGrid(columns: columns, spacing: 2) {
                        ForEach(posts) { post in
                            AsyncImage(url: post.imageURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                case .failure, .empty:
                                    SeenicColor.mist
                                @unknown default:
                                    SeenicColor.mist
                                }
                            }
                            .aspectRatio(1, contentMode: .fill)
                            .clipped()
                        }
                    }
                }
            }
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .background(SeenicColor.bg)
        .navigationTitle(category.label)
        .navigationBarTitleDisplayMode(.large)
        .task {
            await loadPosts()
        }
    }

    private func loadPosts() async {
        isLoading = true
        do {
            // Fetch all explore posts and filter by category
            let allPosts = try await services.posts.fetchExploreFeed(page: 0, limit: 100)
            posts = allPosts.filter { $0.category?.label.lowercased() == category.label.lowercased() }
        } catch {}
        isLoading = false
    }
}
