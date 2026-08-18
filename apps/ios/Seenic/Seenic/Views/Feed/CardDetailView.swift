import SwiftUI
import MapKit

struct CardDetailView: View {
    let post: Post
    @Environment(\.dismiss) private var dismiss
    @Environment(\.feedState) private var feedState
    @Environment(\.appState) private var appState
    @Environment(\.services) private var services
    @State private var showComments = false
    @State private var showReportSheet = false
    @State private var showBlockConfirm = false

    private var isSaved: Bool { feedState.isSaved(post.id) }
    private var isOwnPost: Bool { post.authorId == appState.currentUser?.id }

    var body: some View {
        NavigationStack {
            ScrollView {
                // Single uniform padded column — every child gets the same
                // horizontal inset so nothing can shift off the edge.
                VStack(alignment: .leading, spacing: 16) {
                    // Hero image — fixed-size container owns the frame so the
                    // image's intrinsic (often panoramic) width can't widen the
                    // parent VStack and push everything off-screen.
                    Rectangle()
                        .fill(SeenicColor.cardDark)
                        .frame(maxWidth: .infinity)
                        .frame(height: 300)
                        .overlay {
                            AsyncImage(url: post.imageURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image.resizable().aspectRatio(contentMode: .fill)
                                case .failure, .empty:
                                    SeenicColor.cardDark
                                @unknown default:
                                    SeenicColor.cardDark
                                }
                            }
                        }
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.md))

                    // Category
                    if let category = post.category {
                        HStack(spacing: 5) {
                            Image(systemName: category.icon)
                                .font(.system(size: 10, weight: .bold))
                            Text(category.label.uppercased())
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.5)
                        }
                        .foregroundStyle(SeenicColor.textMuted)
                    }

                    // Title
                    Text(post.title)
                        .font(SeenicFont.display(32, weight: .bold))
                        .italic()
                        .foregroundStyle(SeenicColor.text)
                        .lineLimit(3)
                        .minimumScaleFactor(0.55)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    // Location
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 15))
                        Text(post.location)
                            .font(SeenicFont.body(16, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(SeenicColor.textSoft)

                    Rectangle()
                        .fill(SeenicColor.mist)
                        .frame(height: 1)

                    // Description
                    Text(post.description)
                        .font(SeenicFont.body(17))
                        .foregroundStyle(SeenicColor.textSoft)
                        .lineSpacing(8)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    // Map snapshot
                    if let lat = post.latitude, let lng = post.longitude {
                        Map(initialPosition: .region(MKCoordinateRegion(
                            center: CLLocationCoordinate2D(latitude: lat, longitude: lng),
                            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                        ))) {
                            Marker(post.title, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng))
                                .tint(SeenicColor.golden)
                        }
                        .frame(height: 200)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.md))
                        .allowsHitTesting(false)
                    }

                    // Author
                    HStack(spacing: 12) {
                        AvatarView(imageURL: nil, fallbackInitial: post.username, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("@\(post.username)")
                                .font(SeenicFont.body(15, weight: .semibold))
                                .foregroundStyle(SeenicColor.text)
                                .lineLimit(1)
                            Text(post.createdAt.timeAgo)
                                .font(SeenicFont.body(13))
                                .foregroundStyle(SeenicColor.textMuted)
                        }
                        Spacer(minLength: 0)
                    }

                    // Route action
                    RouteActionsRow(post: post)
                        .padding(.top, 4)

                    // Comments
                    Button {
                        showComments = true
                    } label: {
                        HStack {
                            Image(systemName: "bubble.left")
                            Text("\(post.commentCount) Comments")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .font(SeenicFont.body(15, weight: .medium))
                        .foregroundStyle(SeenicColor.textSoft)
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .fill(SeenicColor.mist.opacity(0.3))
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(SeenicColor.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            feedState.toggleSave(postId: post.id)
                        }
                        HapticEngine.light()
                    } label: {
                        Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(isSaved ? SeenicColor.golden : SeenicColor.textMuted)
                            .frame(width: 32, height: 32)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .sensoryFeedback(.impact(weight: .medium), trigger: isSaved)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 8) {
                        if !isOwnPost {
                            Menu {
                                Button(role: .destructive) {
                                    showReportSheet = true
                                } label: {
                                    Label("Report Post", systemImage: "flag")
                                }
                                Button(role: .destructive) {
                                    showBlockConfirm = true
                                } label: {
                                    Label("Block @\(post.username)", systemImage: "hand.raised")
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(SeenicColor.textMuted)
                                    .frame(width: 32, height: 32)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                        }
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(SeenicColor.textMuted)
                                .frame(width: 32, height: 32)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                }
            }
            .sheet(isPresented: $showReportSheet) {
                ReportSheet(target: .post(id: post.id))
            }
            .confirmationDialog(
                "Block @\(post.username)?",
                isPresented: $showBlockConfirm,
                titleVisibility: .visible
            ) {
                Button("Block", role: .destructive) {
                    Task {
                        try? await services.moderation.blockUser(id: post.authorId)
                        feedState.removePosts(byAuthor: post.authorId)
                        dismiss()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You won't see their posts or comments anymore, and any connection between you will be removed.")
            }
            .sheet(isPresented: $showComments) {
                CommentsView(postId: post.id, postTitle: post.title)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }
}
