import SwiftUI

struct FindPeopleView: View {
    @State private var searchText = ""
    @State private var results: [User] = []
    @State private var isSearching = false
    @State private var statusByUser: [String: ConnectionStatus] = [:]
    @State private var processingIds = Set<String>()
    @FocusState private var searchFocused: Bool
    @Environment(\.services) private var services
    @Environment(\.appState) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search field
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.white.opacity(0.4))
                    TextField("Search by name or username", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(SeenicFont.body(15))
                        .foregroundStyle(.white)
                        .textInputAutocapitalization(.never)
                        .focused($searchFocused)

                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                            results = []
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.4))
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .fill(.white.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .stroke(.white.opacity(0.1), lineWidth: 1)
                        )
                )
                .padding(.horizontal, 20)
                .padding(.top, 16)

                // Results
                if isSearching {
                    Spacer()
                    ProgressView().tint(SeenicColor.golden)
                    Spacer()
                } else if results.isEmpty && !searchText.isEmpty {
                    Spacer()
                    EmptyStateView(icon: "magnifyingglass", title: "No results", subtitle: "Try a different search")
                        .foregroundStyle(.white)
                    Spacer()
                } else if results.isEmpty {
                    Spacer()
                    VStack(spacing: 10) {
                        Image(systemName: "person.2.circle")
                            .font(.system(size: 40, weight: .thin))
                            .foregroundStyle(SeenicColor.golden.opacity(0.5))
                        Text("Search for people to connect with")
                            .font(SeenicFont.body(14))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(results) { user in
                                userRow(user)
                            }
                        }
                        .padding(.top, 12)
                    }
                }
            }
            .background(SeenicColor.dark)
            .navigationTitle("Find People")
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
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    searchFocused = true
                }
            }
            .onChange(of: searchText) { _, value in
                performSearch(query: value)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func userRow(_ user: User) -> some View {
        let status = statusByUser[user.id] ?? .none
        let isProcessing = processingIds.contains(user.id)

        return HStack(spacing: 12) {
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

            actionButton(for: user, status: status, isProcessing: isProcessing)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private func actionButton(for user: User, status: ConnectionStatus, isProcessing: Bool) -> some View {
        switch status {
        case .none:
            Button {
                sendRequest(user)
            } label: {
                Text("Add Friend")
                    .font(SeenicFont.body(13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(SeenicColor.goldenGradient))
            }
            .disabled(isProcessing)
            .opacity(isProcessing ? 0.5 : 1)
        case .sent:
            Text("Requested")
                .font(SeenicFont.body(12, weight: .medium))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().stroke(.white.opacity(0.15), lineWidth: 1))
        case .received:
            Button {
                accept(user)
            } label: {
                Text("Accept")
                    .font(SeenicFont.body(13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(SeenicColor.sage))
            }
            .disabled(isProcessing)
        case .friends:
            HStack(spacing: 4) {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                Text("Friends")
                    .font(SeenicFont.body(12, weight: .medium))
            }
            .foregroundStyle(SeenicColor.sage)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().stroke(SeenicColor.sage.opacity(0.5), lineWidth: 1))
        }
    }

    private func sendRequest(_ user: User) {
        processingIds.insert(user.id)
        Task {
            do {
                try await services.users.sendFriendRequest(toUserId: user.id)
                statusByUser[user.id] = .sent
                HapticEngine.success()
            } catch {}
            processingIds.remove(user.id)
        }
    }

    private func accept(_ user: User) {
        processingIds.insert(user.id)
        Task {
            do {
                try await services.users.acceptFriendRequest(fromUserId: user.id)
                statusByUser[user.id] = .friends
                HapticEngine.success()
            } catch {}
            processingIds.remove(user.id)
        }
    }

    private func performSearch(query: String) {
        guard !query.isEmpty else {
            results = []
            return
        }
        isSearching = true
        Task {
            do {
                var users = try await services.users.searchUsers(query: query)
                users = users.filter { $0.id != appState.currentUser?.id }
                results = users

                // Fetch connection status for each result
                for user in users {
                    if let status = try? await services.users.connectionStatus(withUserId: user.id) {
                        statusByUser[user.id] = status
                    }
                }
            } catch {}
            isSearching = false
        }
    }
}
