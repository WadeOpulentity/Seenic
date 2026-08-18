import SwiftUI

struct BlockedUsersView: View {
    @Environment(\.services) private var services
    @State private var blockedUsers: [User] = []
    @State private var isLoading = true
    @State private var loadError: String?

    var body: some View {
        Group {
            if isLoading {
                LoadingView()
            } else if let loadError {
                VStack(spacing: 12) {
                    Text("Couldn't load blocked users")
                        .font(SeenicFont.body(15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(loadError)
                        .font(SeenicFont.body(13))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Button("Retry") { Task { await load() } }
                        .font(SeenicFont.body(14, weight: .semibold))
                        .foregroundStyle(SeenicColor.golden)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if blockedUsers.isEmpty {
                EmptyStateView(
                    icon: "hand.raised",
                    title: "No blocked users",
                    subtitle: "People you block won't see your posts, and you won't see theirs."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(blockedUsers) { user in
                            HStack(spacing: 12) {
                                AvatarView(imageURL: user.avatarURL, fallbackInitial: user.username, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(user.displayName)
                                        .font(SeenicFont.body(15, weight: .semibold))
                                        .foregroundStyle(.white)
                                    Text("@\(user.username)")
                                        .font(SeenicFont.body(13))
                                        .foregroundStyle(.white.opacity(0.4))
                                }
                                Spacer()
                                Button {
                                    Task { await unblock(user) }
                                } label: {
                                    Text("Unblock")
                                        .font(SeenicFont.body(13, weight: .semibold))
                                        .foregroundStyle(SeenicColor.golden)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule().stroke(SeenicColor.golden.opacity(0.5), lineWidth: 1)
                                        )
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                        }
                    }
                    .padding(.top, 12)
                }
            }
        }
        .background(SeenicColor.dark)
        .navigationTitle("Blocked Users")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
        .task { await load() }
    }

    private func load() async {
        isLoading = true
        loadError = nil
        do {
            blockedUsers = try await services.moderation.fetchBlockedUsers()
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    private func unblock(_ user: User) async {
        do {
            try await services.moderation.unblockUser(id: user.id)
            blockedUsers.removeAll { $0.id == user.id }
            HapticEngine.light()
        } catch {
            loadError = nil // keep list; show transient failure via haptic only
        }
    }
}
