import SwiftUI

struct DiscoverView: View {
    @State private var searchText = ""
    @State private var trendingPlaces: [Place] = []
    @State private var searchResults: [Post] = []
    @State private var userSearchResults: [User] = []
    @State private var suggestedUsers: [User] = []
    @State private var isSearching = false
    @State private var isLoaded = false
    @Environment(\.services) private var services
    @Environment(\.appState) private var appState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if searchText.isEmpty {
                        idleContent
                    } else {
                        searchResultsContent
                    }
                }
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .background(SeenicColor.bg)
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search places, people...")
            .onChange(of: searchText) { _, newValue in
                performSearch(query: newValue)
            }
            .refreshable {
                await loadContent()
            }
            .task {
                if !isLoaded {
                    await loadContent()
                    isLoaded = true
                }
            }
        }
    }

    // MARK: - Idle Content

    private var idleContent: some View {
        VStack(alignment: .leading, spacing: 32) {
            // People to follow
            if !suggestedUsers.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text("People")
                        .font(SeenicFont.display(28, weight: .medium))
                        .italic()
                        .foregroundStyle(SeenicColor.text)
                        .padding(.horizontal, 20)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(suggestedUsers) { user in
                                userCard(user)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }
                .padding(.top, 8)
            }

            // Trending places
            if !trendingPlaces.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Trending")
                        .font(SeenicFont.display(28, weight: .medium))
                        .italic()
                        .foregroundStyle(SeenicColor.text)
                        .padding(.horizontal, 20)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(trendingPlaces) { place in
                                trendingCard(place)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }
            }

            // Browse categories
            VStack(alignment: .leading, spacing: 14) {
                Text("Browse")
                    .font(SeenicFont.display(28, weight: .medium))
                    .italic()
                    .foregroundStyle(SeenicColor.text)
                    .padding(.horizontal, 20)

                CategoryGridView()
                    .padding(.horizontal, 20)
            }
        }
    }

    // MARK: - Search Results

    private var searchResultsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            if isSearching {
                LoadingView()
                    .frame(height: 200)
            } else {
                // People results
                if !userSearchResults.isEmpty {
                    Text("People")
                        .font(SeenicFont.body(13, weight: .semibold))
                        .foregroundStyle(SeenicColor.textMuted)
                        .tracking(1)
                        .textCase(.uppercase)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    ForEach(userSearchResults) { user in
                        userSearchRow(user)
                    }
                }

                // Places results
                if searchResults.isEmpty && userSearchResults.isEmpty && !searchText.isEmpty {
                    EmptyStateView(
                        icon: "magnifyingglass",
                        title: "No results",
                        subtitle: "Try a different search term"
                    )
                    .frame(height: 300)
                } else if !searchResults.isEmpty {
                    Text("Places")
                        .font(SeenicFont.body(13, weight: .semibold))
                        .foregroundStyle(SeenicColor.textMuted)
                        .tracking(1)
                        .textCase(.uppercase)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    ForEach(searchResults) { post in
                        searchResultRow(post)
                    }
                }
            }
        }
    }

    // MARK: - User Card (horizontal scroll)

    private func userCard(_ user: User) -> some View {
        VStack(spacing: 10) {
            AvatarView(imageURL: user.avatarURL, fallbackInitial: user.displayName, size: 64)

            Text(user.displayName)
                .font(SeenicFont.body(13, weight: .semibold))
                .foregroundStyle(SeenicColor.text)
                .lineLimit(1)

            Text("@\(user.username)")
                .font(SeenicFont.body(11))
                .foregroundStyle(SeenicColor.textMuted)
                .lineLimit(1)

            Text("\(user.postCount) seenics")
                .font(SeenicFont.body(10))
                .foregroundStyle(SeenicColor.textMuted)

            Button {
                Task { try? await services.users.followUser(id: user.id) }
            } label: {
                Text("Follow")
                    .font(SeenicFont.body(12, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(SeenicColor.goldenGradient))
            }
        }
        .frame(width: 120)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(SeenicColor.bgWarm)
                .overlay(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .stroke(SeenicColor.mist.opacity(0.5), lineWidth: 1)
                )
        )
    }

    // MARK: - User Search Row

    private func userSearchRow(_ user: User) -> some View {
        HStack(spacing: 12) {
            AvatarView(imageURL: user.avatarURL, fallbackInitial: user.displayName, size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(user.displayName)
                    .font(SeenicFont.body(15, weight: .semibold))
                    .foregroundStyle(SeenicColor.text)
                Text("@\(user.username)")
                    .font(SeenicFont.body(13))
                    .foregroundStyle(SeenicColor.textMuted)
            }

            Spacer()

            Button {
                Task { try? await services.users.followUser(id: user.id) }
            } label: {
                Text("Follow")
                    .font(SeenicFont.body(13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(SeenicColor.goldenGradient))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
    }

    // MARK: - Components

    private func trendingCard(_ place: Place) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: place.imageURL) { phase in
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
            .frame(width: 180, height: 220)
            .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.lg))
            .photoCardShadow()

            Text(place.name)
                .font(SeenicFont.body(14, weight: .semibold))
                .foregroundStyle(SeenicColor.text)
                .lineLimit(1)

            HStack(spacing: 4) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 10))
                Text("\(place.postCount) posts")
                    .font(SeenicFont.body(12))
            }
            .foregroundStyle(SeenicColor.textMuted)
        }
        .frame(width: 180)
    }

    private func searchResultRow(_ post: Post) -> some View {
        HStack(spacing: 14) {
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
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.sm))

            VStack(alignment: .leading, spacing: 3) {
                Text(post.title)
                    .font(SeenicFont.body(15, weight: .semibold))
                    .foregroundStyle(SeenicColor.text)
                HStack(spacing: 4) {
                    Image(systemName: "mappin")
                        .font(.system(size: 10))
                    Text(post.location)
                        .font(SeenicFont.body(13))
                }
                .foregroundStyle(SeenicColor.textMuted)
            }

            Spacer()

            if let category = post.category {
                Text(category.label)
                    .font(SeenicFont.body(11, weight: .medium))
                    .foregroundStyle(SeenicColor.textSoft)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(SeenicColor.mist.opacity(0.5)))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
    }

    // MARK: - Data

    private func loadContent() async {
        do {
            trendingPlaces = try await services.places.fetchTrendingPlaces()
        } catch {
            trendingPlaces = Place.mocks
        }

        // Load suggested users (everyone except current user)
        do {
            let allUsers = try await services.users.searchUsers(query: "")
            suggestedUsers = allUsers.filter { $0.id != appState.currentUser?.id }
        } catch {}
    }

    private func performSearch(query: String) {
        guard !query.isEmpty else {
            searchResults = []
            userSearchResults = []
            return
        }
        isSearching = true
        Task {
            // Search users
            userSearchResults = (try? await services.users.searchUsers(query: query)) ?? []

            // Search posts
            let lowered = query.lowercased()
            if let posts = try? await services.posts.fetchExploreFeed(page: 0, limit: 50) {
                searchResults = posts.filter {
                    $0.title.lowercased().contains(lowered) ||
                    $0.location.lowercased().contains(lowered) ||
                    ($0.category?.label.lowercased().contains(lowered) ?? false)
                }
            }
            isSearching = false
        }
    }
}
