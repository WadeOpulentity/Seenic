import SwiftUI

struct MapAnnotationView: View {
    let post: Post
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                // Circular thumbnail
                AsyncImage(url: post.imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure, .empty:
                        SeenicColor.mist
                    @unknown default:
                        SeenicColor.mist
                    }
                }
                .frame(width: 36, height: 36)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(SeenicColor.golden, lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)

                // Pointer triangle
                Triangle()
                    .fill(SeenicColor.golden)
                    .frame(width: 10, height: 6)
                    .offset(y: -1)
            }
        }
    }
}

// Simple triangle shape for annotation pointer
struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
