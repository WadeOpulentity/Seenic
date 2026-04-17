import SwiftUI

struct AvatarView: View {
    let imageURL: URL?
    let fallbackInitial: String
    var size: CGFloat = 40

    var body: some View {
        if let url = imageURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure, .empty:
                    fallbackView
                @unknown default:
                    fallbackView
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
        } else {
            fallbackView
        }
    }

    private var fallbackView: some View {
        Circle()
            .fill(SeenicColor.goldenGradient)
            .frame(width: size, height: size)
            .overlay(
                Text(String(fallbackInitial.prefix(1)).uppercased())
                    .font(SeenicFont.display(size * 0.4, weight: .light))
                    .foregroundStyle(.white)
            )
    }
}
