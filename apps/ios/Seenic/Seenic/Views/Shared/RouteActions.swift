import SwiftUI
import MapKit

/// Single "Plan Route from Here" button used on post surfaces.
/// Opens RouteSearchView pre-seeded with this post as a stop.
struct RouteActionsRow: View {
    let post: Post
    var compact: Bool = false

    @State private var showPlanRoute = false

    var body: some View {
        Button {
            showPlanRoute = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                    .font(.system(size: compact ? 12 : 14, weight: .semibold))
                Text("Plan Route from Here")
                    .font(SeenicFont.body(compact ? 13 : 14, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, compact ? 14 : 16)
            .padding(.vertical, compact ? 9 : 11)
            .background(
                Capsule().fill(SeenicColor.goldenGradient)
            )
        }
        .fullScreenCover(isPresented: $showPlanRoute) {
            RouteSearchView(initialPostStops: [post]) { _, _, _, _ in }
        }
    }
}

/// Dark variant for the card back (dark tinted bg).
struct RouteActionsRowDark: View {
    let post: Post
    @State private var showPlanRoute = false

    var body: some View {
        Button {
            showPlanRoute = true
        } label: {
            Label("Plan Route from Here", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                .font(SeenicFont.body(13, weight: .semibold))
                .foregroundStyle(SeenicColor.dark)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(SeenicColor.golden))
        }
        .fullScreenCover(isPresented: $showPlanRoute) {
            RouteSearchView(initialPostStops: [post]) { _, _, _, _ in }
        }
    }
}
