import SwiftUI

struct ScenicSwipeCard: View {
    let post: Post
    var detourMinutes: Int = 0
    var onSwiped: (Bool) -> Void // true = accepted, false = rejected

    @State private var offset: CGSize = .zero
    @State private var opacity: Double = 1

    private var swipeProgress: Double {
        Double(offset.width) / 150.0
    }

    private var isAccepting: Bool { swipeProgress > 0.3 }
    private var isRejecting: Bool { swipeProgress < -0.3 }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // Full-bleed image
                AsyncImage(url: post.imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    case .failure, .empty:
                        SeenicColor.cardDark
                            .overlay(ProgressView().tint(.white.opacity(0.4)))
                    @unknown default:
                        SeenicColor.cardDark
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)

                // Bottom gradient
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black.opacity(0.3), location: 0.3),
                        .init(color: .black.opacity(0.85), location: 1.0),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: geo.size.height * 0.5)

                // Content overlay
                VStack(alignment: .leading, spacing: 8) {
                    Spacer()

                    // Category tag
                    if let category = post.category {
                        HStack(spacing: 5) {
                            Image(systemName: category.icon)
                                .font(.system(size: 9, weight: .bold))
                            Text(category.label.uppercased())
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.5)
                        }
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(.white.opacity(0.12)))
                    }

                    // Title
                    Text(post.title)
                        .font(SeenicFont.display(32, weight: .bold))
                        .italic()
                        .foregroundStyle(.white)
                        .lineLimit(2)

                    // Location
                    HStack(spacing: 5) {
                        Image(systemName: "mappin")
                            .font(.system(size: 11, weight: .semibold))
                        Text(post.location)
                            .font(SeenicFont.body(14, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.65))

                    // Stats row
                    HStack(spacing: 16) {
                        HStack(spacing: 4) {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 12))
                            Text("\(post.likeCount)")
                                .font(SeenicFont.body(13, weight: .medium))
                        }
                        .foregroundStyle(.white.opacity(0.5))

                        if detourMinutes > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "clock.arrow.circlepath")
                                    .font(.system(size: 12))
                                Text("+\(detourMinutes) min detour")
                                    .font(SeenicFont.body(13, weight: .medium))
                            }
                            .foregroundStyle(SeenicColor.golden)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 100)

                // Swipe indicators
                if isAccepting {
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(SeenicColor.sage, lineWidth: 4)
                        .overlay(
                            VStack {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 48))
                                    .foregroundStyle(SeenicColor.sage)
                                Text("ADD TO ROUTE")
                                    .font(.system(size: 14, weight: .bold))
                                    .tracking(2)
                                    .foregroundStyle(SeenicColor.sage)
                            }
                        )
                        .opacity(min(1, swipeProgress - 0.3) * 2)
                        .padding(20)
                }

                if isRejecting {
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(.red.opacity(0.6), lineWidth: 4)
                        .overlay(
                            VStack {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.red.opacity(0.6))
                                Text("SKIP")
                                    .font(.system(size: 14, weight: .bold))
                                    .tracking(2)
                                    .foregroundStyle(.red.opacity(0.6))
                            }
                        )
                        .opacity(min(1, abs(swipeProgress) - 0.3) * 2)
                        .padding(20)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.2), radius: 16, y: 8)
        }
        .offset(x: offset.width, y: offset.height * 0.1)
        .rotationEffect(.degrees(Double(offset.width) / 20))
        .opacity(opacity)
        .gesture(
            DragGesture()
                .onChanged { value in
                    offset = value.translation
                }
                .onEnded { value in
                    let threshold: CGFloat = 120
                    if value.translation.width > threshold {
                        // Accepted
                        withAnimation(.easeOut(duration: 0.3)) {
                            offset = CGSize(width: 500, height: 0)
                            opacity = 0
                        }
                        HapticEngine.success()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            onSwiped(true)
                        }
                    } else if value.translation.width < -threshold {
                        // Rejected
                        withAnimation(.easeOut(duration: 0.3)) {
                            offset = CGSize(width: -500, height: 0)
                            opacity = 0
                        }
                        HapticEngine.light()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            onSwiped(false)
                        }
                    } else {
                        // Snap back
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            offset = .zero
                        }
                    }
                }
        )
    }
}
