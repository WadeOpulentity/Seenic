import SwiftUI
import Supabase

enum ProfileTab: String, CaseIterable {
    case posts = "Seenics"
    case saved = "Must-See"
    case routes = "Routes"
}

struct SavedRoute: Identifiable, Codable {
    let id: String
    let userId: String
    let name: String
    let destinationName: String?
    let distanceMeters: Double?
    let durationSeconds: Double?
    let scenicCount: Int
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name
        case userId = "user_id"
        case destinationName = "destination_name"
        case distanceMeters = "distance_meters"
        case durationSeconds = "duration_seconds"
        case scenicCount = "scenic_count"
        case createdAt = "created_at"
    }
}

struct ProfileView: View {
    var userId: String? = nil
    var dismiss: (() -> Void)? = nil

    @State private var selectedTab: ProfileTab = .posts
    @State private var showEditProfile = false
    @State private var showSettings = false
    @State private var showFollowers = false
    @State private var showFollowing = false
    @State private var isFollowing = false
    @State private var user: User? = nil
    @State private var userPosts: [Post] = []
    @State private var savedPosts: [Post] = []
    @State private var savedRoutes: [SavedRoute] = []
    @State private var isLoading = true
    @Environment(\.appState) private var appState
    @Environment(\.services) private var services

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
                                Button { if isOwnProfile { showFollowers = true } } label: {
                                    stat(value: "\(user.followerCount)", label: "Followers")
                                }
                                Button { if isOwnProfile { showFollowing = true } } label: {
                                    stat(value: "\(user.followingCount)", label: "Following")
                                }
                            }
                            .padding(.top, 24)

                            // Action button
                            if isOwnProfile {
                                Button { showEditProfile = true } label: {
                                    Text("Edit Profile")
                                        .font(SeenicFont.body(14, weight: .medium))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 24)
                                        .padding(.vertical, 8)
                                        .background(Capsule().stroke(.white.opacity(0.3), lineWidth: 1))
                                }
                                .padding(.top, 20)
                            } else {
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        isFollowing.toggle()
                                    }
                                    HapticEngine.medium()
                                    Task {
                                        if isFollowing {
                                            try? await services.users.followUser(id: user.id)
                                        } else {
                                            try? await services.users.unfollowUser(id: user.id)
                                        }
                                    }
                                } label: {
                                    Text(isFollowing ? "Following" : "Follow")
                                        .font(SeenicFont.body(14, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 24)
                                        .padding(.vertical, 8)
                                        .background {
                                            if isFollowing {
                                                Capsule().stroke(.white.opacity(0.3), lineWidth: 1)
                                            } else {
                                                Capsule().fill(SeenicColor.goldenGradient)
                                            }
                                        }
                                }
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
                                        routeRow(route)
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
                                LazyVGrid(columns: columns, spacing: 2) {
                                    ForEach(gridPosts) { post in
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
            .sheet(isPresented: $showFollowers) {
                FollowListView(userId: displayUser?.id ?? "", mode: .followers)
            }
            .sheet(isPresented: $showFollowing) {
                FollowListView(userId: displayUser?.id ?? "", mode: .following)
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
                isFollowing = user?.isFollowing ?? false
            }

            if let uid = displayUser?.id {
                userPosts = try await services.posts.fetchUserPosts(userId: uid)
            }
            if isOwnProfile {
                savedPosts = try await services.posts.fetchSavedPosts()

                // Load saved routes
                let routes: [SavedRoute] = try await SupabaseClientManager.shared.client
                    .from("routes")
                    .select()
                    .eq("user_id", value: displayUser?.id ?? "")
                    .order("created_at", ascending: false)
                    .execute()
                    .value
                savedRoutes = routes
            }
        } catch {}
        isLoading = false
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
