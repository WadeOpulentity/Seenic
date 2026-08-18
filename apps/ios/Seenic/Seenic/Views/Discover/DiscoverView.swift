import SwiftUI

struct DiscoverView: View {
    @State private var searchText = ""
    @State private var searchResults: [Post] = []
    @State private var isSearching = false
    @State private var isLoaded = false

    @State private var todaysChallenge: Challenge? = nil
    @State private var nearbyPosts: [Post] = []
    @State private var forYouPosts: [Post] = []
    @State private var trendingRoutes: [SavedRoute] = []
    @State private var nearbyRoutes: [SavedRoute] = []
    @State private var friendsRoutes: [SavedRoute] = []
    @State private var selectedRouteRail: RouteRail = .trending
    @State private var suggestedUsers: [User] = []
    @State private var selectedPost: Post? = nil

    @Environment(\.services) private var services
    @Environment(\.locationManager) private var locationManager
    @Environment(\.appState) private var appState

    enum RouteRail: String, CaseIterable {
        case trending = "Trending"
        case nearby = "Nearby"
        case friends = "Friends"
    }

    private var communityRoutes: [SavedRoute] {
        switch selectedRouteRail {
        case .trending: return trendingRoutes
        case .nearby: return nearbyRoutes
        case .friends: return friendsRoutes
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack {
                        Text("Discover")
                            .font(SeenicFont.display(34, weight: .medium))
                            .italic()
                            .foregroundStyle(SeenicColor.text)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                    if searchText.isEmpty {
                        idleContent
                    } else {
                        searchResultsContent
                    }
                }
                .padding(.vertical, 8)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(SeenicColor.bg)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(SeenicColor.bg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .searchable(text: $searchText, prompt: "Search scenics, places...")
            .onChange(of: searchText) { _, newValue in
                performSearch(query: newValue)
            }
            .refreshable {
                await loadContent(force: true)
            }
            .task {
                if !isLoaded {
                    await loadContent(force: false)
                    isLoaded = true
                }
            }
            .sheet(item: $selectedPost) { post in
                CardDetailView(post: post)
            }
        }
    }

    // MARK: - Idle Content

    private var idleContent: some View {
        VStack(alignment: .leading, spacing: 28) {
            if let challenge = todaysChallenge {
                challengeBanner(challenge)
                    .padding(.horizontal, 16)
            }

            if !nearbyPosts.isEmpty {
                sectionHeader("Near You", subtitle: "Scenics close by")
                nearbyGrid
            }

            if !forYouPosts.isEmpty {
                sectionHeader("For You", subtitle: "Trending this week")
                forYouRail
            }

            sectionHeader("Browse", subtitle: "Pick a category")
            CategoryGridView()
                .padding(.horizontal, 16)

            if !(trendingRoutes.isEmpty && nearbyRoutes.isEmpty && friendsRoutes.isEmpty) {
                sectionHeader("Community Routes", subtitle: "Save-a-copy road trips")
                routeRailPicker
                if communityRoutes.isEmpty {
                    Text(emptyRailMessage)
                        .font(SeenicFont.body(13))
                        .foregroundStyle(SeenicColor.textMuted)
                        .padding(.horizontal, 20)
                } else {
                    communityRoutesRail
                }
            }

            if !suggestedUsers.isEmpty {
                sectionHeader("People to Follow", subtitle: "Based on what you like")
                peopleRail
            }
        }
    }

    // MARK: - Section header

    private func sectionHeader(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(SeenicFont.display(22, weight: .medium))
                .italic()
                .foregroundStyle(SeenicColor.text)
            Text(subtitle)
                .font(SeenicFont.body(12))
                .foregroundStyle(SeenicColor.textMuted)
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Challenge banner

    private func challengeBanner(_ challenge: Challenge) -> some View {
        HStack(spacing: 14) {
            Image(systemName: challenge.icon ?? "sparkles")
                .font(.system(size: 28))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(SeenicColor.goldenGradient)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text("#\(challenge.name.replacingOccurrences(of: " ", with: ""))")
                    .font(SeenicFont.body(11, weight: .bold))
                    .foregroundStyle(SeenicColor.golden)
                    .tracking(1)
                Text(challenge.name)
                    .font(SeenicFont.body(16, weight: .semibold))
                    .foregroundStyle(SeenicColor.text)
                if let desc = challenge.description {
                    Text(desc)
                        .font(SeenicFont.body(12))
                        .foregroundStyle(SeenicColor.textMuted)
                        .lineLimit(2)
                }
            }

            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(SeenicColor.bgWarm)
        )
    }

    // MARK: - Near You

    private var nearbyGrid: some View {
        let columns = [
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8),
        ]
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(nearbyPosts.prefix(6)) { post in
                postCard(post, height: 160)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - For You rail

    private var forYouRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(forYouPosts) { post in
                    Button { selectedPost = post } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Rectangle()
                                .fill(SeenicColor.mist)
                                .frame(width: 200, height: 240)
                                .overlay {
                                    ScenicImage(url: post.imageURL, variant: .thumb)
                                }
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.md))

                            Text(post.title)
                                .font(SeenicFont.body(13, weight: .semibold))
                                .foregroundStyle(SeenicColor.text)
                                .lineLimit(1)
                            HStack(spacing: 3) {
                                Image(systemName: "mappin").font(.system(size: 9))
                                Text(post.location)
                                    .font(SeenicFont.body(11))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(SeenicColor.textMuted)
                        }
                        .frame(width: 200)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Community routes rail

    private var emptyRailMessage: String {
        switch selectedRouteRail {
        case .trending: return "No trending routes yet — make one public and start the trend."
        case .nearby: return "No public routes start near you yet."
        case .friends: return "None of your friends have shared a route yet."
        }
    }

    private var routeRailPicker: some View {
        HStack(spacing: 8) {
            ForEach(RouteRail.allCases, id: \.self) { rail in
                let isSelected = selectedRouteRail == rail
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selectedRouteRail = rail }
                    HapticEngine.selection()
                } label: {
                    Text(rail.rawValue)
                        .font(SeenicFont.body(13, weight: .medium))
                        .foregroundStyle(isSelected ? .white : SeenicColor.textSoft)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(
                            Capsule().fill(isSelected ? SeenicColor.golden : SeenicColor.bgWarm)
                        )
                }
            }
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private var communityRoutesRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(communityRoutes) { route in
                    NavigationLink {
                        SavedRouteDetailView(routeId: route.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .fill(SeenicColor.sageDeep.opacity(0.25))
                                .frame(width: 220, height: 120)
                                .overlay(
                                    VStack(spacing: 6) {
                                        Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                                            .font(.system(size: 24))
                                            .foregroundStyle(SeenicColor.sageDeep)
                                        Text("\(route.scenicCount) scenics")
                                            .font(SeenicFont.body(11, weight: .semibold))
                                            .foregroundStyle(SeenicColor.textSoft)
                                    }
                                )

                            Text(route.name)
                                .font(SeenicFont.body(13, weight: .semibold))
                                .foregroundStyle(SeenicColor.text)
                                .lineLimit(1)
                            HStack(spacing: 8) {
                                if let destName = route.destinationName {
                                    Text(destName)
                                        .lineLimit(1)
                                }
                                if route.saveCount > 0 {
                                    HStack(spacing: 2) {
                                        Image(systemName: "square.and.arrow.down")
                                            .font(.system(size: 9))
                                        Text("\(route.saveCount)")
                                    }
                                }
                                if let meters = route.distanceMeters, meters > 0 {
                                    Text("\(Int(meters / 1609.34)) mi")
                                }
                            }
                            .font(SeenicFont.body(11))
                            .foregroundStyle(SeenicColor.textMuted)
                        }
                        .frame(width: 220)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - People rail

    private var peopleRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(suggestedUsers) { user in
                    NavigationLink {
                        ProfileView(userId: user.id)
                    } label: {
                        VStack(spacing: 8) {
                            AvatarView(imageURL: user.avatarURL, fallbackInitial: user.displayName, size: 56)
                            Text("@\(user.username)")
                                .font(SeenicFont.body(12, weight: .semibold))
                                .foregroundStyle(SeenicColor.text)
                                .lineLimit(1)
                            Text(user.displayName)
                                .font(SeenicFont.body(11))
                                .foregroundStyle(SeenicColor.textMuted)
                                .lineLimit(1)
                        }
                        .frame(width: 92)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .fill(SeenicColor.bgWarm)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Card used in Near You grid

    private func postCard(_ post: Post, height: CGFloat) -> some View {
        Button {
            selectedPost = post
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Rectangle()
                    .fill(SeenicColor.mist)
                    .frame(maxWidth: .infinity)
                    .frame(height: height)
                    .overlay {
                        ScenicImage(url: post.imageURL, variant: .thumb)
                    }
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.md))

                Text(post.title)
                    .font(SeenicFont.body(13, weight: .semibold))
                    .foregroundStyle(SeenicColor.text)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 4) {
                    Image(systemName: "mappin").font(.system(size: 9))
                    Text(post.location)
                        .font(SeenicFont.body(11))
                        .lineLimit(1)
                }
                .foregroundStyle(SeenicColor.textMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Search

    private var searchResultsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            if isSearching {
                LoadingView()
                    .frame(height: 200)
            } else if searchResults.isEmpty && !searchText.isEmpty {
                EmptyStateView(
                    icon: "magnifyingglass",
                    title: "No results",
                    subtitle: "Try a different search term"
                )
                .frame(height: 300)
            } else if !searchResults.isEmpty {
                Text("Scenics")
                    .font(SeenicFont.body(13, weight: .semibold))
                    .foregroundStyle(SeenicColor.textMuted)
                    .tracking(1)
                    .textCase(.uppercase)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                ForEach(searchResults) { post in
                    Button { selectedPost = post } label: {
                        searchResultRow(post)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func searchResultRow(_ post: Post) -> some View {
        HStack(spacing: 14) {
            ScenicImage(url: post.imageURL, variant: .thumb)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.sm))

            VStack(alignment: .leading, spacing: 3) {
                Text(post.title)
                    .font(SeenicFont.body(15, weight: .semibold))
                    .foregroundStyle(SeenicColor.text)
                HStack(spacing: 4) {
                    Image(systemName: "mappin").font(.system(size: 10))
                    Text(post.location).font(SeenicFont.body(13))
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

    private func loadContent(force: Bool) async {
        async let challengeTask: Challenge? = try? await services.challenges.fetchTodaysChallenge()
        async let nearbyTask: [Post] = loadNearby()
        async let forYouTask: [Post] = loadForYou()
        async let trendingTask: [SavedRoute] = (try? await services.routes.fetchTrendingPublic(sinceDays: 14, limit: 10)) ?? []
        async let nearbyRoutesTask: [SavedRoute] = loadNearbyRoutes()
        async let friendsRoutesTask: [SavedRoute] = loadFriendsRoutes()
        async let usersTask: [User] = loadSuggestedUsers()

        let (challenge, nearby, forYou, trending, nearRoutes, friendRoutes, users) =
            await (challengeTask, nearbyTask, forYouTask, trendingTask, nearbyRoutesTask, friendsRoutesTask, usersTask)

        todaysChallenge = challenge
        nearbyPosts = nearby
        forYouPosts = forYou
        trendingRoutes = trending
        nearbyRoutes = nearRoutes
        friendsRoutes = friendRoutes
        suggestedUsers = users
    }

    private func loadNearbyRoutes() async -> [SavedRoute] {
        guard let loc = locationManager.lastLocation?.coordinate else { return [] }
        return (try? await services.routes.fetchNearbyPublic(
            lat: loc.latitude, lng: loc.longitude, radiusKm: 240, limit: 10
        )) ?? []
    }

    private func loadFriendsRoutes() async -> [SavedRoute] {
        guard let userId = appState.currentUser?.id else { return [] }
        return (try? await services.routes.fetchFriendsPublic(userId: userId, limit: 10)) ?? []
    }

    private func loadNearby() async -> [Post] {
        guard let loc = locationManager.lastLocation?.coordinate else { return [] }
        do {
            return try await services.places.fetchNearbyPosts(
                latitude: loc.latitude,
                longitude: loc.longitude,
                radiusMeters: 80_000
            )
        } catch {
            return []
        }
    }

    private func loadForYou() async -> [Post] {
        do {
            let pool = try await services.posts.fetchExploreFeed(page: 0, limit: 60)
            let now = Date()
            let ranked = pool
                .map { post -> (Post, Double) in
                    let ageDays = max(1, now.timeIntervalSince(post.createdAt) / 86400)
                    let score = (Double(post.likeCount) * 1.0
                                 + Double(post.saveCount) * 2.0
                                 + Double(post.commentCount) * 1.5)
                                / pow(ageDays + 2, 1.5)
                    return (post, score)
                }
                .sorted { $0.1 > $1.1 }
            return Array(ranked.prefix(10).map(\.0))
        } catch {
            return []
        }
    }

    private func loadSuggestedUsers() async -> [User] {
        // Reuse search as a generic "explore users" until a proper suggestions RPC exists.
        do {
            return try await services.users.searchUsers(query: "")
        } catch {
            return []
        }
    }

    private func performSearch(query: String) {
        guard !query.isEmpty else {
            searchResults = []
            return
        }
        isSearching = true
        Task {
            let lowered = query.lowercased()
            if let posts = try? await services.posts.fetchExploreFeed(page: 0, limit: 100) {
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
