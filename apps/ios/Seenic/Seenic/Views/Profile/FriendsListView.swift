import SwiftUI

struct FriendsListView: View {
    let userId: String
    var isOwnList: Bool = false

    @State private var friends: [User] = []
    @State private var isLoading = true
    @State private var searchText = ""
    @Environment(\.services) private var services
    @Environment(\.dismiss) private var dismiss

    private var filteredFriends: [User] {
        if searchText.isEmpty { return friends }
        let q = searchText.lowercased()
        return friends.filter {
            $0.username.lowercased().contains(q) ||
            $0.displayName.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                        .tint(SeenicColor.golden)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if friends.isEmpty {
                    EmptyStateView(
                        icon: "person.2",
                        title: "No friends yet",
                        subtitle: isOwnList ? "Tap Find People to connect" : "This person has no friends yet"
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(filteredFriends) { friend in
                                friendRow(friend)
                            }
                        }
                    }
                    .searchable(text: $searchText, prompt: "Search friends")
                }
            }
            .background(SeenicColor.dark)
            .navigationTitle("Friends")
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
            .task { await loadFriends() }
        }
        .preferredColorScheme(.dark)
    }

    private func friendRow(_ friend: User) -> some View {
        HStack(spacing: 12) {
            AvatarView(imageURL: friend.avatarURL, fallbackInitial: friend.displayName, size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(friend.displayName)
                    .font(SeenicFont.body(15, weight: .semibold))
                    .foregroundStyle(.white)
                Text("@\(friend.username)")
                    .font(SeenicFont.body(13))
                    .foregroundStyle(.white.opacity(0.4))
            }

            Spacer()

            if isOwnList {
                Menu {
                    Button(role: .destructive) {
                        Task {
                            try? await services.users.removeFriend(userId: friend.id)
                            friends.removeAll { $0.id == friend.id }
                        }
                    } label: {
                        Label("Remove Friend", systemImage: "person.badge.minus")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                        .frame(width: 32, height: 32)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    private func loadFriends() async {
        isLoading = true
        do {
            friends = try await services.users.fetchFriends(userId: userId)
        } catch {}
        isLoading = false
    }
}
