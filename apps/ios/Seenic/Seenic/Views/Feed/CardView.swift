import SwiftUI
import MapKit

struct CardView: View {
    let post: Post
    @Environment(\.feedState) private var feedState
    @State private var isFlipped = false
    @State private var showComments = false

    private var isLiked: Bool { feedState.isLiked(post.id) }
    private var isSaved: Bool { feedState.isSaved(post.id) }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size

            ZStack {
                frontSide(size: size)
                    .opacity(isFlipped ? 0 : 1)

                backSide(size: size)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .opacity(isFlipped ? 1 : 0)
            }
            .frame(width: size.width, height: size.height)
            .rotation3DEffect(
                .degrees(isFlipped ? 180 : 0),
                axis: (x: 0, y: 1, z: 0),
                perspective: 0.5
            )
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                isFlipped.toggle()
            }
        }
        .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.6), trigger: isFlipped)
        .sheet(isPresented: $showComments) {
            CommentsView(postId: post.id, postTitle: post.title)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Front

    private func frontSide(size: CGSize) -> some View {
        ZStack(alignment: .bottom) {
            // Image
            AsyncImage(url: post.imageURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: size.width, height: size.height)
                        .clipped()
                case .failure:
                    SeenicColor.cardDark
                case .empty:
                    SeenicColor.cardDark
                        .overlay(ProgressView().tint(.white.opacity(0.4)))
                @unknown default:
                    SeenicColor.cardDark
                }
            }
            .frame(width: size.width, height: size.height)

            // Bottom gradient
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black.opacity(0.3), location: 0.35),
                    .init(color: .black.opacity(0.8), location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: size.height * 0.45)

            // Content: info left, actions right
            HStack(alignment: .bottom, spacing: 12) {
                // Left: post info
                VStack(alignment: .leading, spacing: 6) {
                    // Category tag
                    if let category = post.category {
                        HStack(spacing: 5) {
                            Image(systemName: category.icon)
                                .font(.system(size: 9, weight: .bold))
                            Text(category.label.uppercased())
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.5)
                        }
                        .foregroundStyle(.white.opacity(0.55))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(.white.opacity(0.12)))
                    }

                    Text(post.title)
                        .font(SeenicFont.display(26, weight: .bold))
                        .italic()
                        .foregroundStyle(.white)
                        .lineLimit(2)

                    HStack(spacing: 5) {
                        Image(systemName: "mappin")
                            .font(.system(size: 10, weight: .semibold))
                        Text(post.location)
                            .font(SeenicFont.body(13, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.6))

                    // Username
                    Text("@\(post.username)")
                        .font(SeenicFont.body(12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }

                Spacer(minLength: 8)

                // Right: action buttons -- tight column
                VStack(spacing: 18) {
                    // Like
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            feedState.toggleLike(postId: post.id)
                        }
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: isLiked ? "heart.fill" : "heart")
                                .font(.system(size: 26))
                                .foregroundStyle(isLiked ? .red : .white)
                                .scaleEffect(isLiked ? 1.1 : 1.0)
                            Text("\(post.likeCount)")
                                .font(SeenicFont.body(10))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .sensoryFeedback(.impact(weight: .medium), trigger: isLiked)

                    // Comment
                    Button {
                        showComments = true
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: "bubble.left")
                                .font(.system(size: 24))
                                .foregroundStyle(.white)
                            Text("\(post.commentCount)")
                                .font(SeenicFont.body(10))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }

                    // Save / Must See
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            feedState.toggleSave(postId: post.id)
                        }
                    } label: {
                        Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 23))
                            .foregroundStyle(isSaved ? SeenicColor.golden : .white)
                            .scaleEffect(isSaved ? 1.1 : 1.0)
                    }
                    .sensoryFeedback(.impact(weight: .medium), trigger: isSaved)

                    // Share
                    ShareLink(item: post.title) {
                        Image(systemName: "paperplane")
                            .font(.system(size: 22))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 120)
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Back

    private func backSide(size: CGSize) -> some View {
        ZStack {
            // Blurred background
            AsyncImage(url: post.imageURL) { phase in
                if case .success(let image) = phase {
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: size.width, height: size.height)
                        .clipped()
                        .blur(radius: 50)
                        .scaleEffect(1.3)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()

            Color.black.opacity(0.65)
                .frame(width: size.width, height: size.height)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Spacer().frame(height: 110)

                    // Category
                    if let category = post.category {
                        HStack(spacing: 5) {
                            Image(systemName: category.icon)
                                .font(.system(size: 10, weight: .bold))
                            Text(category.label.uppercased())
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.5)
                        }
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.bottom, 12)
                    }

                    Text(post.title)
                        .font(SeenicFont.display(34, weight: .bold))
                        .italic()
                        .foregroundStyle(.white)
                        .padding(.bottom, 12)

                    HStack(spacing: 6) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 14))
                        Text(post.location)
                            .font(SeenicFont.body(15, weight: .semibold))
                            .tracking(0.3)
                    }
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(.bottom, 20)

                    Rectangle()
                        .fill(.white.opacity(0.1))
                        .frame(height: 1)
                        .padding(.bottom, 20)

                    Text(post.description)
                        .font(SeenicFont.body(17))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineSpacing(7)
                        .padding(.bottom, 24)

                    // Author
                    HStack(spacing: 10) {
                        AvatarView(imageURL: post.authorAvatarURL, fallbackInitial: post.username, size: 32)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("@\(post.username)")
                                .font(SeenicFont.body(14, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.7))
                            Text(post.createdAt.timeAgo)
                                .font(SeenicFont.body(12))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                    }
                    .padding(.bottom, 24)

                    // Route actions (primary)
                    RouteActionsRowDark(post: post)
                        .padding(.bottom, 10)

                    // Secondary actions
                    HStack(spacing: 10) {
                        if let lat = post.latitude, let lng = post.longitude {
                            Button {
                                let placemark = MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng))
                                let mapItem = MKMapItem(placemark: placemark)
                                mapItem.name = post.title
                                mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
                            } label: {
                                Label("Directions", systemImage: "location.circle")
                                    .font(SeenicFont.body(12, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.75))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Capsule().fill(.white.opacity(0.08)))
                            }
                        }

                        Button { showComments = true } label: {
                            Label("Comments", systemImage: "bubble.left")
                                .font(SeenicFont.body(12, weight: .medium))
                                .foregroundStyle(.white.opacity(0.75))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(.white.opacity(0.08)))
                        }
                    }

                    Spacer().frame(height: 40)

                    HStack {
                        Spacer()
                        Text("TAP TO FLIP")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(2.5)
                            .foregroundStyle(.white.opacity(0.2))
                        Spacer()
                    }
                    .padding(.bottom, 100)
                }
                .padding(.horizontal, 28)
            }
            .scrollIndicators(.hidden)
            .frame(width: size.width, height: size.height)
        }
    }
}
