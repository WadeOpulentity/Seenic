import SwiftUI

enum FeedTab: Equatable {
    case explore
    case friends
}

struct FeedContainerView: View {
    @State private var selectedFeed: FeedTab = .explore
    @State private var showNotifications = false
    @Environment(\.feedState) private var feedState

    var body: some View {
        ZStack(alignment: .top) {
            // Feed content
            Group {
                switch selectedFeed {
                case .explore:
                    if feedState.error != nil && feedState.explorePosts.isEmpty {
                        errorView
                    } else if feedState.explorePosts.isEmpty && !feedState.isLoading {
                        emptyFeedView
                    } else {
                        FeedView(
                            posts: feedState.explorePosts,
                            onLoadMore: { await feedState.loadMoreExploreFeed() },
                            onRefresh: { await feedState.loadExploreFeed() }
                        )
                    }
                case .friends:
                    if feedState.friendsPosts.isEmpty && !feedState.isLoading {
                        // Fall back to explore feed with banner
                        ZStack(alignment: .top) {
                            FeedView(
                                posts: feedState.explorePosts,
                                onLoadMore: { await feedState.loadMoreExploreFeed() },
                                onRefresh: { await feedState.loadExploreFeed() }
                            )
                            // Banner
                            VStack {
                                Spacer().frame(height: 110)
                                HStack(spacing: 8) {
                                    Image(systemName: "person.2")
                                        .font(.system(size: 14, weight: .medium))
                                    Text("Follow people to see their posts here")
                                        .font(SeenicFont.body(13, weight: .medium))
                                }
                                .foregroundStyle(.white.opacity(0.8))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(
                                    Capsule()
                                        .fill(SeenicColor.golden.opacity(0.85))
                                )
                                .padding(.horizontal, 40)
                            }
                        }
                    } else {
                        FeedView(
                            posts: feedState.friendsPosts,
                            onLoadMore: { await feedState.loadMoreFriendsFeed() },
                            onRefresh: { await feedState.loadFriendsFeed() }
                        )
                    }
                }
            }

            if feedState.isLoading && feedState.explorePosts.isEmpty {
                LoadingView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.black)
            }

            // Floating top bar
            HStack(alignment: .center) {
                // Seenic wordmark
                Text("Seenic")
                    .font(SeenicFont.display(22, weight: .light))
                    .italic()
                    .foregroundStyle(.white)

                Spacer()

                // Feed toggle
                HStack(spacing: 0) {
                    feedTabButton("Explore", tab: .explore)
                    feedTabButton("Friends", tab: .friends)
                }
                .padding(3)
                .background(Capsule().fill(.white.opacity(0.08)))

                Spacer()

                // Manual refresh
                Button {
                    Task { await feedState.loadExploreFeed() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                        .rotationEffect(.degrees(feedState.isLoading ? 360 : 0))
                        .animation(
                            feedState.isLoading
                                ? .linear(duration: 1).repeatForever(autoreverses: false)
                                : .default,
                            value: feedState.isLoading
                        )
                }
                .disabled(feedState.isLoading)
                .padding(.trailing, 14)

                // Notifications
                Button { showNotifications = true } label: {
                    Image(systemName: "bell")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 54)
            .padding(.bottom, 10)
            .background(
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.55), location: 0),
                        .init(color: .black.opacity(0.25), location: 0.7),
                        .init(color: .clear, location: 1.0),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea(edges: .top)
            )
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showNotifications) {
            NotificationsView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private var emptyFeedView: some View {
        ZStack {
            Color.black
            VStack(spacing: 16) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 48, weight: .thin))
                    .foregroundStyle(SeenicColor.golden)
                Text("No scenics yet")
                    .font(SeenicFont.display(24, weight: .medium))
                    .italic()
                    .foregroundStyle(.white)
                Text("Be the first to share a view")
                    .font(SeenicFont.body(15))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    private var errorView: some View {
        ZStack {
            Color.black
            VStack(spacing: 18) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 44, weight: .thin))
                    .foregroundStyle(SeenicColor.golden)
                Text(feedState.error ?? "Couldn't load")
                    .font(SeenicFont.body(15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                Button {
                    Task { await feedState.loadExploreFeed() }
                } label: {
                    Text("Try again")
                        .font(SeenicFont.body(14, weight: .semibold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(SeenicColor.golden))
                }
                .disabled(feedState.isLoading)
            }
        }
    }

    private func feedTabButton(_ title: String, tab: FeedTab) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedFeed = tab
            }
        } label: {
            Text(title)
                .font(SeenicFont.body(14, weight: selectedFeed == tab ? .semibold : .regular))
                .foregroundStyle(selectedFeed == tab ? .white : .white.opacity(0.4))
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(
                    selectedFeed == tab
                        ? Capsule().fill(.white.opacity(0.12))
                        : Capsule().fill(.clear)
                )
        }
    }
}
