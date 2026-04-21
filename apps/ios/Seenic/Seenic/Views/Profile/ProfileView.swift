import SwiftUI

enum ProfileTab: String, CaseIterable {
    case posts = "Seenics"
    case saved = "Must-See"
    case routes = "Routes"
}

struct ProfileView: View {
    var userId: String? = nil
    var dismiss: (() -> Void)? = nil

    @State private var selectedTab: ProfileTab = .posts
    @State private var showEditProfile = false
    @State private var showSettings = false
    @State private var showFriends = false
    @State private var showRequests = false
    @State private var showFindPeople = false
    @State private var connectionStatus: ConnectionStatus = .none
    @State private var friendCount = 0
    @State private var pendingRequestCount = 0
    @State private var user: User? = nil
    @State private var userPosts: [Post] = []
    @State private var savedPosts: [Post] = []
    @State private var savedRoutes: [SavedRoute] = []
    @State private var allStops: [RouteStop] = []
    @State private var isLoading = true
    @State private var selectedPost: Post? = nil
    @Environment(\.appState) private var appState
    @Environment(\.services) private var services

    private var postsInRoute: Set<String> {
        Set(allStops.map(\.postId))
    }

    private var postsVisited: Set<String> {
        Set(allStops.filter { $0.isVisited }.map(\.postId))
    }

    private var displayUser: User? { user ?? appState.currentUser }
    private var isOwnProfile: Bool { userId == nil || userId == appState.currentUser?.id }

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
    ]

    var body: some View {
        NavigationStack {
            ZStack(alignment: .topLeading) {
                ScrollView {
                    VStack(spacing: 0) {
                        Spacer().frame(height: dismiss != nil ? 100 : 70)

                        if let user = displayUser {
                            // Avatar
                            AvatarView(imageURL: user.avatarURL, fallbackInitial: user.displayName, size: 90)

                            Text("@\(user.username)")
                                .font(SeenicFont.body(18, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.top, 12)

                            if let bio = user.bio, !bio.isEmpty {
                                Text(bio)
                                    .font(SeenicFont.body(14))
                                    .foregroundStyle(.white.opacity(0.5))
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 40)
                                    .padding(.top, 4)
                            }

                            // Interest chips
                            if !user.interests.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(user.interests, id: \.self) { interest in
                                            if let option = InterestOption.all.first(where: { $0.id == interest }) {
                                                HStack(spacing: 4) {
                                                    Image(systemName: option.icon)
                                                        .font(.system(size: 10))
                                                    Text(option.label)
                                                        .font(SeenicFont.body(11, weight: .medium))
                                                }
                                                .foregroundStyle(.white.opacity(0.6))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 5)
                                                .background(Capsule().fill(.white.opacity(0.08)))
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 40)
                                }
                                .padding(.top, 10)
                            }

                            // Stats
                            HStack(spacing: 40) {
                                stat(value: "\(user.postCount)", label: "Seenics")
                                Button { showFriends = true } label: {
                                    stat(value: "\(friendCount)", label: "Friends")
                                }
                                if isOwnProfile {
                                    Button { showRequests = true } label: {
                                        ZStack(alignment: .topTrailing) {
                                            stat(value: "\(pendingRequestCount)", label: "Requests")
                                            if pendingRequestCount > 0 {
                                                Circle()
                                                    .fill(SeenicColor.golden)
                                                    .frame(width: 8, height: 8)
                                                    .offset(x: 8, y: -4)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.top, 24)

                            // Action button
                            if isOwnProfile {
                                HStack(spacing: 10) {
                                    Button { showEditProfile = true } label: {
                                        Text("Edit Profile")
                                            .font(SeenicFont.body(14, weight: .medium))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 20)
                                            .padding(.vertical, 8)
                                            .background(Capsule().stroke(.white.opacity(0.3), lineWidth: 1))
                                    }

                                    Button { showFindPeople = true } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "person.badge.plus")
                                                .font(.system(size: 12, weight: .medium))
                                            Text("Find People")
                                                .font(SeenicFont.body(14, weight: .medium))
                                        }
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(Capsule().fill(SeenicColor.goldenGradient))
                                    }
                                }
                                .padding(.top, 20)
                            } else {
                                connectionButton(for: user)
                                    .padding(.top, 20)
                            }
                        }

                        // Tab selector
                        if isOwnProfile {
                            HStack(spacing: 0) {
                                ForEach(ProfileTab.allCases, id: \.self) { tab in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            selectedTab = tab
                                        }
                                    } label: {
                                        VStack(spacing: 8) {
                                            Text(tab.rawValue)
                                                .font(SeenicFont.body(14, weight: selectedTab == tab ? .semibold : .regular))
                                                .foregroundStyle(selectedTab == tab ? .white : .white.opacity(0.4))
                                            Rectangle()
                                                .fill(selectedTab == tab ? .white : .clear)
                                                .frame(height: 1)
                                        }
                                        .frame(maxWidth: .infinity)
                                    }
                                }
                            }
                            .padding(.top, 28)
                        } else {
                            Rectangle()
                                .fill(.white.opacity(0.1))
                                .frame(height: 1)
                                .padding(.top, 28)
                        }

                        // Content
                        if selectedTab == .routes {
                            // Routes list
                            if savedRoutes.isEmpty && !isLoading {
                                EmptyStateView(
                                    icon: "map",
                                    title: "No saved routes",
                                    subtitle: "Plan a route from the Map tab"
                                )
                                .foregroundStyle(.white)
                                .frame(height: 200)
                                .padding(.top, 20)
                            } else {
                                VStack(spacing: 8) {
                                    ForEach(savedRoutes) { route in
                                        NavigationLink {
                                            SavedRouteDetailView(routeId: route.id) {
                                                Task { await loadProfile() }
                                            }
                                        } label: {
                                            routeRow(route)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.top, 8)
                                .padding(.bottom, 16)
                            }
                        } else {
                            // Post grid
                            let gridPosts = selectedTab == .posts ? userPosts : savedPosts

                            if gridPosts.isEmpty && !isLoading {
                                EmptyStateView(
                                    icon: selectedTab == .posts ? "camera" : "bookmark",
                                    title: selectedTab == .posts ? "No scenics yet" : "No saved views",
                                    subtitle: selectedTab == .posts ? "Share your first view" : "Save views from the feed"
                                )
                                .foregroundStyle(.white)
                                .frame(height: 200)
                                .padding(.top, 20)
                            } else {
                                // Must-See legend: in-route + visited badges
                                if selectedTab == .saved && isOwnProfile && !savedPosts.isEmpty {
                                    HStack(spacing: 14) {
                                        legendBadge(
                                            icon: "point.topleft.down.to.point.bottomright.curvepath",
                                            color: SeenicColor.golden,
                                            text: "In a route"
                                        )
                                        legendBadge(
                                            icon: "checkmark",
                                            color: SeenicColor.sage,
                                            text: "Visited"
                                        )
                                        Spacer()
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                }

                                LazyVGrid(columns: columns, spacing: 2) {
                                    ForEach(gridPosts) { post in
                                        Button {
                                            selectedPost = post
                                        } label: {
                                            Color.clear
                                                .aspectRatio(1, contentMode: .fit)
                                                .overlay {
                                                    AsyncImage(url: post.imageURL) { phase in
                                                        switch phase {
                                                        case .success(let image):
                                                            image
                                                                .resizable()
                                                                .aspectRatio(contentMode: .fill)
                                                        case .failure:
                                                            SeenicColor.gridDark
                                                        case .empty:
                                                            SeenicColor.gridDark
                                                                .overlay(ProgressView().tint(.white))
                                                        @unknown default:
                                                            SeenicColor.gridDark
                                                        }
                                                    }
                                                }
                                                .clipped()
                                                .overlay(alignment: .topTrailing) {
                                                    if selectedTab == .saved {
                                                        mustSeeBadge(for: post)
                                                    }
                                                }
                                                .overlay {
                                                    if selectedTab == .saved, postsVisited.contains(post.id) {
                                                        SeenicColor.sage.opacity(0.22)
                                                    }
                                                }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.bottom, 16)
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .refreshable {
                    await loadProfile()
                }

                // Top bar
                HStack {
                    if let dismiss {
                        Button(action: dismiss) {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }

                    Spacer()

                    if isOwnProfile {
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                                .frame(width: 36, height: 36)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 58)
            }
            .background(SeenicColor.dark)
            .ignoresSafeArea()
            .preferredColorScheme(.dark)
            .sheet(isPresented: $showEditProfile) {
                EditProfileView {
                    await loadProfile()
                }
            }
            .sheet(isPresented: $showFriends) {
                FriendsListView(userId: displayUser?.id ?? "", isOwnList: isOwnProfile)
            }
            .sheet(isPresented: $showRequests) {
                FriendRequestsView {
                    Task { await loadProfile() }
                }
            }
            .sheet(isPresented: $showFindPeople) {
                FindPeopleView()
            }
            .sheet(item: $selectedPost, onDismiss: {
                // Rehydrate Must-See grid after the user may have toggled a save
                Task { await loadProfile() }
            }) { post in
                CardDetailView(post: post)
            }
            .navigationDestination(isPresented: $showSettings) {
                SettingsView()
            }
            .task {
                await loadProfile()
            }
        }
    }

    private func loadProfile() async {
        isLoading = true
        do {
            if isOwnProfile {
                user = try await services.users.fetchCurrentProfile()
                appState.currentUser = user
            } else if let id = userId {
                user = try await services.users.fetchUser(id: id)
                connectionStatus = (try? await services.users.connectionStatus(withUserId: id)) ?? .none
            }

            if let uid = displayUser?.id {
                userPosts = try await services.posts.fetchUserPosts(userId: uid)
                // Load friend count from actual friends list
                let friends = (try? await services.users.fetchFriends(userId: uid)) ?? []
                friendCount = friends.count
            }
            if isOwnProfile {
                savedPosts = try await services.posts.fetchSavedPosts()
                let requests = (try? await services.users.fetchPendingRequests()) ?? []
                pendingRequestCount = requests.count

                // Load saved routes + all stops across those routes (drives Must-See badges)
                if let uid = displayUser?.id {
                    savedRoutes = (try? await services.routes.fetchUserRoutes(userId: uid)) ?? []
                    allStops = (try? await services.routes.fetchAllUserStops(userId: uid)) ?? []
                }
            }
        } catch {}
        isLoading = false
    }

    // MARK: - Must-See badges

    @ViewBuilder
    private func mustSeeBadge(for post: Post) -> some View {
        if postsVisited.contains(post.id) {
            badgeChip(icon: "checkmark", color: SeenicColor.sage)
        } else if postsInRoute.contains(post.id) {
            badgeChip(icon: "point.topleft.down.to.point.bottomright.curvepath", color: SeenicColor.golden)
        }
    }

    private func badgeChip(icon: String, color: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 20, height: 20)
            .background(Circle().fill(color))
            .overlay(Circle().stroke(.black.opacity(0.25), lineWidth: 0.5))
            .padding(4)
    }

    private func legendBadge(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 16, height: 16)
                .background(Circle().fill(color))
            Text(text)
                .font(SeenicFont.body(11, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    @ViewBuilder
    private func connectionButton(for otherUser: User) -> some View {
        switch connectionStatus {
        case .none:
            Button {
                Task {
                    try? await services.users.sendFriendRequest(toUserId: otherUser.id)
                    connectionStatus = .sent
                    HapticEngine.success()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 12, weight: .medium))
                    Text("Add Friend")
                        .font(SeenicFont.body(14, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(Capsule().fill(SeenicColor.goldenGradient))
            }
        case .sent:
            Text("Request Sent")
                .font(SeenicFont.body(14, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(Capsule().stroke(.white.opacity(0.2), lineWidth: 1))
        case .received:
            Button {
                Task {
                    try? await services.users.acceptFriendRequest(fromUserId: otherUser.id)
                    connectionStatus = .friends
                    friendCount += 1
                    HapticEngine.success()
                }
            } label: {
                Text("Accept Request")
                    .font(SeenicFont.body(14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(SeenicColor.sage))
            }
        case .friends:
            Menu {
                Button(role: .destructive) {
                    Task {
                        try? await services.users.removeFriend(userId: otherUser.id)
                        connectionStatus = .none
                        friendCount = max(0, friendCount - 1)
                    }
                } label: {
                    Label("Remove Friend", systemImage: "person.badge.minus")
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                    Text("Friends")
                        .font(SeenicFont.body(14, weight: .semibold))
                }
                .foregroundStyle(SeenicColor.sage)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(Capsule().stroke(SeenicColor.sage.opacity(0.5), lineWidth: 1))
            }
        }
    }

    private func routeRow(_ route: SavedRoute) -> some View {
        HStack(spacing: 14) {
            // Route icon
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(SeenicColor.golden.opacity(0.15))
                    .frame(width: 48, height: 48)
                Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(SeenicColor.golden)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(route.name)
                    .font(SeenicFont.body(14, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                HStack(spacing: 12) {
                    if let dist = route.distanceMeters {
                        HStack(spacing: 3) {
                            Image(systemName: "road.lanes")
                                .font(.system(size: 9))
                            Text(dist >= 160934 ? "\(Int(dist / 1609.34)) mi" : String(format: "%.0f mi", dist / 1609.34))
                                .font(SeenicFont.body(11))
                        }
                    }
                    if let dur = route.durationSeconds {
                        HStack(spacing: 3) {
                            Image(systemName: "clock")
                                .font(.system(size: 9))
                            let h = Int(dur) / 3600
                            let m = (Int(dur) % 3600) / 60
                            Text(h > 0 ? "\(h)h \(m)m" : "\(m) min")
                                .font(SeenicFont.body(11))
                        }
                    }
                    HStack(spacing: 3) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 9))
                        Text("\(route.scenicCount)")
                            .font(SeenicFont.body(11))
                    }
                }
                .foregroundStyle(.white.opacity(0.4))
            }

            Spacer()

            Text(route.createdAt.timeAgo)
                .font(SeenicFont.body(11))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .stroke(.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func stat(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(SeenicFont.body(20, weight: .semibold))
                .foregroundStyle(.white)
            Text(label)
                .font(SeenicFont.body(13))
                .foregroundStyle(.white.opacity(0.5))
        }
    }
}
