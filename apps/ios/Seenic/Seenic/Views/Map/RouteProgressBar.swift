import SwiftUI

// Horizontal segmented trail using anchor cities as waypoints. Fills golden
// as the user accepts scenics within each segment. Shows the current card's
// progress as a pulsing dot.
struct RouteProgressBar: View {
    let segments: [RouteSegment]
    let currentProgress: Double?
    let acceptedCountPerSegment: [String: Int]
    let originLabel: String
    let destinationLabel: String
    let onTapSegment: (RouteSegment) -> Void

    private let trackHeight: CGFloat = 4
    private let chipWidth: CGFloat = 64

    // Middle labels = the anchor ends of segments whose endAnchor is not nil.
    private var middleLabels: [(label: String, progress: Double, segment: RouteSegment)] {
        segments.compactMap { segment in
            guard segment.endAnchor != nil else { return nil }
            return (segment.endLabel, segment.endProgress, segment)
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    // Base track
                    Capsule()
                        .fill(.white.opacity(0.1))
                        .frame(height: trackHeight)

                    // Golden fill per segment with commits
                    ForEach(segments) { segment in
                        let count = acceptedCountPerSegment[segment.id] ?? 0
                        if count > 0 {
                            let startX = CGFloat(segment.startProgress) * geo.size.width
                            let width = CGFloat(segment.endProgress - segment.startProgress) * geo.size.width
                            Capsule()
                                .fill(SeenicColor.goldenGradient)
                                .frame(width: max(0, width), height: trackHeight)
                                .offset(x: startX)
                        }
                    }

                    // Anchor dots at each internal segment boundary
                    ForEach(middleLabels, id: \.progress) { item in
                        let x = CGFloat(item.progress) * geo.size.width
                        Circle()
                            .fill(.white)
                            .frame(width: 8, height: 8)
                            .overlay(Circle().stroke(SeenicColor.golden, lineWidth: 1.5))
                            .offset(x: x - 4, y: -2)
                    }

                    // Current-card indicator
                    if let progress = currentProgress {
                        let x = CGFloat(progress) * geo.size.width
                        Circle()
                            .fill(SeenicColor.golden)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 2))
                            .shadow(color: SeenicColor.golden.opacity(0.6), radius: 4)
                            .offset(x: x - 6, y: -4)
                    }
                }
                .frame(height: trackHeight)
            }
            .frame(height: 14)

            // Label row
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    // Start
                    Text(originLabel)
                        .font(SeenicFont.body(10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                        .frame(maxWidth: chipWidth, alignment: .leading)
                        .offset(x: 0)

                    // Middle anchors (only render if there's room)
                    ForEach(placedMiddleLabels(in: geo.size.width), id: \.0.progress) { item, xPos in
                        Text(item.label)
                            .font(SeenicFont.body(10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                            .frame(width: chipWidth, alignment: .center)
                            .offset(x: xPos)
                            .onTapGesture { onTapSegment(item.segment) }
                    }

                    // Destination
                    Text(destinationLabel)
                        .font(SeenicFont.body(10, weight: .semibold))
                        .foregroundStyle(SeenicColor.golden.opacity(0.9))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: chipWidth, alignment: .trailing)
                        .offset(x: max(0, geo.size.width - chipWidth))
                }
            }
            .frame(height: 14)
        }
    }

    // Returns middle labels with x-positions that fit and don't collide with
    // the start/destination labels or each other.
    private func placedMiddleLabels(in width: CGFloat) -> [((label: String, progress: Double, segment: RouteSegment), CGFloat)] {
        var placed: [((String, Double, RouteSegment), CGFloat)] = []
        let leftEdge: CGFloat = chipWidth + 4
        let rightEdge: CGFloat = width - chipWidth - 4

        for item in middleLabels {
            let xCenter = CGFloat(item.progress) * width
            var x = xCenter - chipWidth / 2
            x = max(leftEdge, min(x, rightEdge - chipWidth))
            // Skip if collides with a previously-placed label
            let collides = placed.contains { other in
                abs((other.1 + chipWidth / 2) - (x + chipWidth / 2)) < chipWidth + 6
            }
            if !collides {
                placed.append((item, x))
            }
        }
        return placed
    }
}
