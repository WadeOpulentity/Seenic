import SwiftUI

struct NotificationsView: View {
    @State private var notifications: [SeenicNotification] = []
    @State private var isLoading = true
    @Environment(\.dismiss) private var dismiss
    @Environment(\.services) private var servicesContainer
    private var userService: UserServiceProtocol { servicesContainer.users }

    private let service: NotificationServiceProtocol = SupabaseNotificationService()

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                        .tint(SeenicColor.golden)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if notifications.isEmpty {
                    EmptyStateView(
                        icon: "bell",
                        title: "No notifications",
                        subtitle: "You're all caught up"
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(notifications) { notification in
                                notificationRow(notification)
                            }
                        }
                    }
                }
            }
            .background(SeenicColor.dark)
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !notifications.isEmpty {
                        Button {
                            Task {
                                try? await service.markAllAsRead()
                                for i in notifications.indices {
                                    notifications[i] = SeenicNotification(
                                        id: notifications[i].id,
                                        recipientId: notifications[i].recipientId,
                                        actorId: notifications[i].actorId,
                                        type: notifications[i].type,
                                        postId: notifications[i].postId,
                                        commentId: notifications[i].commentId,
                                        message: notifications[i].message,
                                        isRead: true,
                                        createdAt: notifications[i].createdAt,
                                        actorUsername: notifications[i].actorUsername,
                                        actorAvatarURL: notifications[i].actorAvatarURL,
                                        postTitle: notifications[i].postTitle,
                                        postImageURL: notifications[i].postImageURL
                                    )
                                }
                            }
                        } label: {
                            Text("Read All")
                                .font(SeenicFont.body(14, weight: .medium))
                                .foregroundStyle(SeenicColor.golden)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
            }
            .task {
                await loadNotifications()
            }
        }
        .preferredColorScheme(.dark)
    }

    private func notificationRow(_ notification: SeenicNotification) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                // Unread dot
                Circle()
                    .fill(notification.isRead ? .clear : SeenicColor.golden)
                    .frame(width: 8, height: 8)

                // Avatar
                AvatarView(
                    imageURL: notification.actorAvatarURL,
                    fallbackInitial: notification.actorUsername ?? "?",
                    size: 40
                )

                // Text
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 0) {
                        Text("@\(notification.actorUsername ?? "someone")")
                            .font(SeenicFont.body(14, weight: .semibold))
                        Text(" \(notification.actionText)")
                            .font(SeenicFont.body(14))
                    }
                    .foregroundStyle(.white)
                    .lineLimit(2)

                    if let postTitle = notification.postTitle {
                        Text(postTitle)
                            .font(SeenicFont.body(12))
                            .foregroundStyle(.white.opacity(0.4))
                            .lineLimit(1)
                    }

                    Text(notification.createdAt.timeAgo)
                        .font(SeenicFont.body(11))
                        .foregroundStyle(.white.opacity(0.3))
                }

                Spacer()

                // Type icon
                Image(systemName: notification.icon)
                    .font(.system(size: 14))
                    .foregroundStyle(iconColor(for: notification.type))
            }

            // Inline accept/decline for pending requests
            if notification.type == .connectionRequest, let actorId = notification.actorId {
                HStack(spacing: 8) {
                    Button {
                        acceptRequest(actorId: actorId, notificationId: notification.id)
                    } label: {
                        Text("Accept")
                            .font(SeenicFont.body(13, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(SeenicColor.goldenGradient))
                    }
                    Button {
                        declineRequest(actorId: actorId, notificationId: notification.id)
                    } label: {
                        Text("Decline")
                            .font(SeenicFont.body(13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .stroke(.white.opacity(0.2), lineWidth: 1)
                            )
                    }
                }
                .padding(.leading, 60) // align under text
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(notification.isRead ? .clear : .white.opacity(0.03))
    }

    private func iconColor(for type: NotificationType) -> Color {
        switch type {
        case .like: return .red
        case .comment: return SeenicColor.sky
        case .follow: return SeenicColor.golden
        case .mention: return SeenicColor.lavender
        case .challenge: return SeenicColor.sage
        case .connectionRequest: return SeenicColor.golden
        case .connectionAccepted: return SeenicColor.sage
        }
    }

    private func acceptRequest(actorId: String, notificationId: String) {
        Task {
            try? await userService.acceptFriendRequest(fromUserId: actorId)
            try? await service.markAsRead(id: notificationId)
            notifications.removeAll { $0.id == notificationId }
            HapticEngine.success()
        }
    }

    private func declineRequest(actorId: String, notificationId: String) {
        Task {
            try? await userService.declineFriendRequest(fromUserId: actorId)
            try? await service.markAsRead(id: notificationId)
            notifications.removeAll { $0.id == notificationId }
        }
    }

    private func loadNotifications() async {
        isLoading = true
        do {
            notifications = try await service.fetchNotifications(page: 0, limit: 50)
        } catch {}
        isLoading = false
    }
}
