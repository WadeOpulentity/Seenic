import SwiftUI

struct ClusterBadgeView: View {
    let posts: [Post]
    let onTap: () -> Void

    private var size: CGFloat {
        switch posts.count {
        case ..<5: return 44
        case ..<15: return 52
        case ..<40: return 60
        default: return 68
        }
    }

    var body: some View {
        Button(action: onTap) {
            ZStack {
                AsyncImage(url: posts.first?.imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    case .failure, .empty:
                        SeenicColor.mist
                    @unknown default:
                        SeenicColor.mist
                    }
                }
                .frame(width: size, height: size)
                .clipShape(Circle())
                .overlay(Circle().fill(.black.opacity(0.35)))
                .overlay(
                    Circle()
                        .stroke(SeenicColor.golden, lineWidth: 2.5)
                )

                Text("\(posts.count)")
                    .font(SeenicFont.body(16, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.6), radius: 2, x: 0, y: 1)
            }
            .shadow(color: .black.opacity(0.25), radius: 5, x: 0, y: 2)
        }
    }
}
