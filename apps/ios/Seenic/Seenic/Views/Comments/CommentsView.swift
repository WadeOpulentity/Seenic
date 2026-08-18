import SwiftUI

struct CommentsView: View {
    let postId: String
    let postTitle: String
    @State private var comments: [Comment] = []
    @State private var newCommentText = ""
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var postError: String?
    @State private var reportedComment: Comment?
    @State private var commentToBlock: Comment?
    @Environment(\.services) private var services
    @Environment(\.appState) private var appState

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 4) {
                Text("Comments")
                    .font(SeenicFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                Text(postTitle)
                    .font(SeenicFont.body(13))
                    .foregroundStyle(.white.opacity(0.4))
                    .lineLimit(1)
            }
            .padding(.top, 16)
            .padding(.bottom, 12)

            Rectangle()
                .fill(.white.opacity(0.1))
                .frame(height: 1)

            // Comments list
            if isLoading {
                Spacer()
                ProgressView()
                    .tint(SeenicColor.golden)
                Spacer()
            } else if let loadError {
                Spacer()
                VStack(spacing: 8) {
                    Text("Couldn't load comments")
                        .font(SeenicFont.body(15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(loadError)
                        .font(SeenicFont.body(13))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Button("Retry") {
                        Task { await loadComments() }
                    }
                    .font(SeenicFont.body(14, weight: .semibold))
                    .foregroundStyle(SeenicColor.golden)
                    .padding(.top, 4)
                }
                Spacer()
            } else if comments.isEmpty {
                Spacer()
                EmptyStateView(
                    icon: "bubble.left",
                    title: "No comments yet",
                    subtitle: "Be the first to share your thoughts"
                )
                .foregroundStyle(.white)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(comments) { comment in
                            if comment.authorId == appState.currentUser?.id {
                                CommentRowView(comment: comment)
                            } else {
                                CommentRowView(
                                    comment: comment,
                                    onReport: { reportedComment = comment },
                                    onBlockAuthor: { commentToBlock = comment }
                                )
                            }
                        }
                    }
                    .padding(.top, 8)
                }
                .scrollIndicators(.hidden)
            }

            Rectangle()
                .fill(.white.opacity(0.1))
                .frame(height: 1)

            // Inline post error
            if let postError {
                Text(postError)
                    .font(SeenicFont.body(12))
                    .foregroundStyle(.red.opacity(0.8))
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
            }

            // Input
            HStack(spacing: 12) {
                TextField("Add a comment...", text: $newCommentText)
                    .font(SeenicFont.body(15))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(.white.opacity(0.08))
                    )

                if !newCommentText.isEmpty {
                    Button {
                        postComment()
                    } label: {
                        Text("Post")
                            .font(SeenicFont.body(15, weight: .semibold))
                            .foregroundStyle(SeenicColor.golden)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(SeenicColor.dark)
        .preferredColorScheme(.dark)
        .task {
            await loadComments()
        }
        .sheet(item: $reportedComment) { comment in
            ReportSheet(target: .comment(id: comment.id))
        }
        .confirmationDialog(
            "Block @\(commentToBlock?.authorUsername ?? "")?",
            isPresented: .init(
                get: { commentToBlock != nil },
                set: { if !$0 { commentToBlock = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Block", role: .destructive) {
                if let target = commentToBlock {
                    Task {
                        try? await services.moderation.blockUser(id: target.authorId)
                        comments.removeAll { $0.authorId == target.authorId }
                    }
                }
                commentToBlock = nil
            }
            Button("Cancel", role: .cancel) { commentToBlock = nil }
        } message: {
            Text("You won't see their posts or comments anymore.")
        }
    }

    private func loadComments() async {
        isLoading = true
        loadError = nil
        do {
            let fetched = try await services.comments.fetchComments(postId: postId)
            let blocked = BlockListStore.shared.blockedUserIds
            comments = blocked.isEmpty ? fetched : fetched.filter { !blocked.contains($0.authorId) }
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    private func postComment() {
        let text = newCommentText
        newCommentText = ""
        postError = nil
        Task {
            do {
                let comment = try await services.comments.addComment(postId: postId, text: text)
                comments.insert(comment, at: 0)
            } catch {
                postError = error.localizedDescription
                // Restore the text so the user can retry without retyping.
                newCommentText = text
            }
        }
    }
}
