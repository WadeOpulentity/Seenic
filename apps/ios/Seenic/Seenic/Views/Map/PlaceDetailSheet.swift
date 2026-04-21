import SwiftUI
import MapKit

struct PlaceDetailSheet: View {
    let post: Post
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Image
                    AsyncImage(url: post.imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 220)
                                .clipped()
                        case .failure, .empty:
                            SeenicColor.mist
                                .frame(height: 220)
                        @unknown default:
                            SeenicColor.mist
                                .frame(height: 220)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.lg))

                    VStack(alignment: .leading, spacing: 12) {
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
                            .font(SeenicFont.display(28, weight: .bold))
                            .italic()
                            .foregroundStyle(SeenicColor.text)

                        // Location
                        HStack(spacing: 6) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(SeenicColor.golden)
                            Text(post.location)
                                .font(SeenicFont.body(15, weight: .medium))
                                .foregroundStyle(SeenicColor.textSoft)
                        }

                        // Description
                        Text(post.description)
                            .font(SeenicFont.body(16))
                            .foregroundStyle(SeenicColor.textSoft)
                            .lineSpacing(6)

                        // Author
                        HStack(spacing: 10) {
                            AvatarView(imageURL: nil, fallbackInitial: post.username, size: 32)
                            Text("@\(post.username)")
                                .font(SeenicFont.body(14, weight: .medium))
                                .foregroundStyle(SeenicColor.textMuted)
                        }
                        .padding(.top, 4)

                        // Route actions (primary)
                        RouteActionsRow(post: post)
                            .padding(.top, 8)

                        // Directions (secondary)
                        if let lat = post.latitude, let lng = post.longitude {
                            Button {
                                let placemark = MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng))
                                let mapItem = MKMapItem(placemark: placemark)
                                mapItem.name = post.title
                                mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "arrow.triangle.turn.up.right.diamond")
                                        .font(.system(size: 14, weight: .medium))
                                    Text("Get Directions")
                                        .font(SeenicFont.body(14, weight: .semibold))
                                }
                                .foregroundStyle(SeenicColor.textSoft)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(
                                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                                        .fill(SeenicColor.mist.opacity(0.4))
                                )
                            }
                            .padding(.top, 2)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .padding(20)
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
        }
    }
}
