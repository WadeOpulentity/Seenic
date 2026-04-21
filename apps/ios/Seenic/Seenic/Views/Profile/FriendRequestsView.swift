import SwiftUI

struct FriendRequestsView: View {
    var onChange: (() -> Void)? = nil

    @State private var requests: [User] = []
    @State private var isLoading = true
    @State private var processingIds = Set<String>()
    @Environment(\.services) private var services
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                        .tint(SeenicColor.golden)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if requests.isEmpty {
                    EmptyStateView(
                        icon: "envelope",
                        title: "No pending requests",
                        subtitle: "Friend requests will appear here"
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(requests) { user in
                                requestRow(user)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                    }
                }
            }
            .background(SeenicColor.dark)
            .navigationTitle("Requests")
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
            .task { await loadRequests() }
        }
        .preferredColorScheme(.dark)
    }

    private func requestRow(_ user: User) -> some View {
        VStack(spacing: 12) {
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
            }

            HStack(spacing: 8) {
                Button {
                    accept(user)
                } label: {
                    Text("Accept")
                        .font(SeenicFont.body(14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: SeenicRadius.sm)
                                .fill(SeenicColor.goldenGradient)
                        )
                }
                .disabled(processingIds.contains(user.id))

                Button {
                    decline(user)
                } label: {
                    Text("Decline")
                        .font(SeenicFont.body(14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: SeenicRadius.sm)
                                .fill(.white.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: SeenicRadius.sm)
                                        .stroke(.white.opacity(0.15), lineWidth: 1)
                                )
                        )
                }
                .disabled(processingIds.contains(user.id))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .stroke(.white.opacity(0.08), lineWidth: 1)
                )
        )
        .opacity(processingIds.contains(user.id) ? 0.5 : 1)
    }

    private func accept(_ user: User) {
        processingIds.insert(user.id)
        Task {
            do {
                try await services.users.acceptFriendRequest(fromUserId: user.id)
                requests.removeAll { $0.id == user.id }
                HapticEngine.success()
                onChange?()
            } catch {}
            processingIds.remove(user.id)
        }
    }

    private func decline(_ user: User) {
        processingIds.insert(user.id)
        Task {
            do {
                try await services.users.declineFriendRequest(fromUserId: user.id)
                requests.removeAll { $0.id == user.id }
                onChange?()
            } catch {}
            processingIds.remove(user.id)
        }
    }

    private func loadRequests() async {
        isLoading = true
        do {
            requests = try await services.users.fetchPendingRequests()
        } catch {}
        isLoading = false
    }
}
