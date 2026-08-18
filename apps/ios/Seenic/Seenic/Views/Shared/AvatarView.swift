import SwiftUI
import NukeUI
import Nuke

struct AvatarView: View {
    let imageURL: URL?
    let fallbackInitial: String
    var size: CGFloat = 40

    var body: some View {
        if let url = imageURL {
            LazyImage(url: url) { state in
                if let image = state.image {
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    fallbackView
                }
            }
            .processors([ImageProcessors.Resize(size: CGSize(width: 200, height: 200),
                                                contentMode: .aspectFill)])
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
