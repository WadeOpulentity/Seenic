import SwiftUI

struct FollowListView: View {
    let userId: String
    let mode: Mode

    @State private var users: [User] = []
    @State private var isLoading = true
    @Environment(\.services) private var services
    @Environment(\.dismiss) private var dismiss

    enum Mode {
        case followers
        case following

        var title: String {
            switch self {
            case .followers: return "Followers"
            case .following: return "Following"
            }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                        .tint(SeenicColor.golden)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if users.isEmpty {
                    EmptyStateView(
                        icon: "person.2",
                        title: "No \(mode.title.lowercased()) yet",
                        subtitle: mode == .followers ? "Share your scenics to get followers" : "Find people to follow"
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(users) { user in
                                userRow(user)
                            }
                        }
                    }
                }
            }
            .background(SeenicColor.dark)
            .navigationTitle(mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
            }
            .task {
                await loadUsers()
            }
        }
        .preferredColorScheme(.dark)
    }

    private func userRow(_ user: User) -> some View {
        HStack(spacing: 12) {
            AvatarView(imageURL: user.avatarURL, fallbackInitial: user.displayName, size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(user.displayName)
                    .font(SeenicFont.body(15, weight: .semibold))
                    .foregroundStyle(.white)
                Text("@\(user.username)")
                    .font(SeenicFont.body(13))
                    .foregroundStyle(.white.opacity(0.4))
            }

            Spacer()

            Text("\(user.postCount) seenics")
                .font(SeenicFont.body(12))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    private func loadUsers() async {
        isLoading = true
        do {
            switch mode {
            case .followers:
                users = try await services.users.fetchFollowers(userId: userId)
            case .following:
                users = try await services.users.fetchFollowing(userId: userId)
            }
        } catch {}
        isLoading = false
    }
}
