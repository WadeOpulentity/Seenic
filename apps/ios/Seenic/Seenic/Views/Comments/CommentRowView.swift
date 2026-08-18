import SwiftUI

struct CommentRowView: View {
    let comment: Comment
    var onReport: (() -> Void)? = nil
    var onBlockAuthor: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarView(
                imageURL: comment.authorAvatarURL,
                fallbackInitial: comment.authorUsername,
                size: 28
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("@\(comment.authorUsername)")
                        .font(SeenicFont.body(13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(comment.createdAt.timeAgo)
                        .font(SeenicFont.body(12))
                        .foregroundStyle(.white.opacity(0.3))
                }

                Text(comment.text)
                    .font(SeenicFont.body(14))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineSpacing(4)
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .contextMenu {
            if let onReport {
                Button(role: .destructive) {
                    onReport()
                } label: {
                    Label("Report Comment", systemImage: "flag")
                }
            }
            if let onBlockAuthor {
                Button(role: .destructive) {
                    onBlockAuthor()
                } label: {
                    Label("Block @\(comment.authorUsername)", systemImage: "hand.raised")
                }
            }
        }
    }
}
