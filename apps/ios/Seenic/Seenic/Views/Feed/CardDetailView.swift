import SwiftUI
import MapKit

struct CardDetailView: View {
    let post: Post
    @Environment(\.dismiss) private var dismiss
    @State private var showComments = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Post image
                    AsyncImage(url: post.imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 300)
                                .clipped()
                        case .failure, .empty:
                            SeenicColor.cardDark
                                .frame(height: 300)
                        @unknown default:
                            SeenicColor.cardDark
                                .frame(height: 300)
                        }
                    }

                    VStack(alignment: .leading, spacing: 16) {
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

                        // Location
                        HStack(spacing: 6) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 15))
                            Text(post.location)
                                .font(SeenicFont.body(16, weight: .semibold))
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
                                Text(post.createdAt.timeAgo)
                                    .font(SeenicFont.body(13))
                                    .foregroundStyle(SeenicColor.textMuted)
                            }
                            Spacer()
                        }

                        // Comments button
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
                    .padding(20)
                }
            }
            .scrollIndicators(.hidden)
            .background(SeenicColor.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(SeenicColor.textMuted)
                            .frame(width: 32, height: 32)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }
            }
            .sheet(isPresented: $showComments) {
                CommentsView(postId: post.id, postTitle: post.title)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }
}
