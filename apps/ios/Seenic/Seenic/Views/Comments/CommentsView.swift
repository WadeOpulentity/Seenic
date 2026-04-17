import SwiftUI

struct CommentsView: View {
    let postId: String
    let postTitle: String
    @State private var comments: [Comment] = []
    @State private var newCommentText = ""
    @State private var isLoading = true
    @Environment(\.services) private var services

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
                            CommentRowView(comment: comment)
                        }
                    }
                    .padding(.top, 8)
                }
                .scrollIndicators(.hidden)
            }

            Rectangle()
                .fill(.white.opacity(0.1))
                .frame(height: 1)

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
    }

    private func loadComments() async {
        isLoading = true
        do {
            comments = try await services.comments.fetchComments(postId: postId)
        } catch {
            comments = Comment.mocks
        }
        isLoading = false
    }

    private func postComment() {
        let text = newCommentText
        newCommentText = ""
        Task {
            do {
                let comment = try await services.comments.addComment(postId: postId, text: text)
                comments.insert(comment, at: 0)
            } catch {}
        }
    }
}
