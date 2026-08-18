import SwiftUI

/// Floating bar shown above the tab bar whenever a route is active.
/// Shows live progress, the next stop, and quick actions (open detail / end).
struct ActiveRouteBarView: View {
    @State private var store = ActiveRouteStore.shared
    @State private var showDetail = false
    @State private var showEndConfirm = false

    var body: some View {
        if let route = store.activeRoute {
            HStack(spacing: 12) {
                // Progress ring
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.15), lineWidth: 3)
                    Circle()
                        .trim(from: 0, to: max(0.02, store.progressFraction))
                        .stroke(SeenicColor.golden, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(store.visitedCount)/\(store.totalCount)")
                        .font(SeenicFont.body(10, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(route.name)
                        .font(SeenicFont.body(14, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if let next = store.nextPost {
                        Text("Next: \(next.title)")
                            .font(SeenicFont.body(12))
                            .foregroundStyle(SeenicColor.golden)
                            .lineLimit(1)
                    } else {
                        Text("All stops visited 🎉")
                            .font(SeenicFont.body(12))
                            .foregroundStyle(SeenicColor.sage)
                    }
                }

                Spacer(minLength: 8)

                Button {
                    showEndConfirm = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(.white.opacity(0.12)))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(SeenicColor.dark.opacity(0.96))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(SeenicColor.golden.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
            )
            .padding(.horizontal, 12)
            .contentShape(Rectangle())
            .onTapGesture { showDetail = true }
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .sheet(isPresented: $showDetail) {
                NavigationStack {
                    SavedRouteDetailView(routeId: route.id)
                }
            }
            .confirmationDialog("End this route?", isPresented: $showEndConfirm, titleVisibility: .visible) {
                Button("End Route", role: .destructive) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        RouteTrackingManager.shared.stopTracking()
                    }
                }
                Button("Keep Going", role: .cancel) {}
            } message: {
                Text("Your visited stops are saved — you can continue any time from the route's page.")
            }
        }
    }
}
