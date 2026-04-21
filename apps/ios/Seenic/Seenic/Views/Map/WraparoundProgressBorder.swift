import SwiftUI

// A route progress indicator that traces the perimeter of the screen.
// Starts at the top-left corner and runs clockwise. A gold "snake" grows
// as the user commits stops — the line body and the glowing head move
// together with a single animation on `trailProgress`.
struct WraparoundProgressBorder: View {
    let segments: [RouteSegment]
    let currentProgress: Double?
    let trailProgress: Double
    let cornerRadius: CGFloat = 26
    let inset: CGFloat = 4

    private var snakeAnimation: Animation {
        .interpolatingSpring(mass: 1.0, stiffness: 60, damping: 14, initialVelocity: 0)
    }

    var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size).insetBy(dx: inset, dy: inset)

            ZStack {
                // Dim base track — always visible around the full perimeter
                PerimeterPath(cornerRadius: cornerRadius, insetRect: rect)
                    .stroke(.white.opacity(0.08), style: StrokeStyle(lineWidth: 2.5, lineCap: .butt))

                // Golden snake body — always rendered so trim can animate
                // from 0 on the very first pick instead of popping in.
                PerimeterPath(cornerRadius: cornerRadius, insetRect: rect)
                    .trim(from: 0, to: max(0, trailProgress))
                    .stroke(
                        SeenicColor.goldenGradient,
                        style: StrokeStyle(lineWidth: 4, lineCap: .butt)
                    )
                    .shadow(color: SeenicColor.golden.opacity(0.45), radius: 5)
                    .animation(snakeAnimation, value: trailProgress)

                // Snake head — a single glowing dot glued to the trail tip.
                // Uses the exact same animation value so the line and head move
                // together; no disconnected jumps.
                let tipPoint = pointOnPerimeter(progress: trailProgress, in: rect)
                Circle()
                    .fill(SeenicColor.golden)
                    .frame(width: 12, height: 12)
                    .shadow(color: SeenicColor.golden.opacity(0.9), radius: 8)
                    .opacity(trailProgress > 0.001 ? 1 : 0)
                    .position(x: tipPoint.x, y: tipPoint.y)
                    .animation(snakeAnimation, value: trailProgress)

                // Anchor city markers at segment boundaries.
                // Reached anchors flip to gold filled; unreached stay white.
                ForEach(segments) { segment in
                    if segment.endAnchor != nil {
                        let point = pointOnPerimeter(progress: segment.endProgress, in: rect)
                        let reached = segment.endProgress <= trailProgress + 0.001
                        Circle()
                            .fill(reached ? SeenicColor.golden : .white)
                            .frame(width: 7, height: 7)
                            .overlay(Circle().stroke(SeenicColor.golden.opacity(0.8), lineWidth: 1.2))
                            .position(x: point.x, y: point.y)
                            .animation(.easeInOut(duration: 0.3), value: reached)
                    }
                }

                // Subtle hint of where the current card sits (only if clearly
                // ahead of the trail). A pale ring, not competing with the head.
                if let progress = currentProgress, progress > trailProgress + 0.01 {
                    let point = pointOnPerimeter(progress: progress, in: rect)
                    Circle()
                        .stroke(.white.opacity(0.35), lineWidth: 1.5)
                        .frame(width: 10, height: 10)
                        .position(x: point.x, y: point.y)
                        .animation(.easeInOut(duration: 0.35), value: progress)
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }

    // Approximate point on the rounded rectangle at the given progress (0..1).
    // Rounded corners are tiny relative to full perimeter — good enough for markers.
    private func pointOnPerimeter(progress: Double, in rect: CGRect) -> CGPoint {
        let w = rect.width
        let h = rect.height
        let perimeter = 2 * (w + h)
        var d = max(0, min(1, progress)) * perimeter

        if d <= w { return CGPoint(x: rect.minX + d, y: rect.minY) }          // top edge
        d -= w
        if d <= h { return CGPoint(x: rect.maxX, y: rect.minY + d) }          // right edge
        d -= h
        if d <= w { return CGPoint(x: rect.maxX - d, y: rect.maxY) }          // bottom edge
        d -= w
        return CGPoint(x: rect.minX, y: rect.maxY - d)                         // left edge
    }
}

// Custom path that starts at top-left corner and traces clockwise.
// The .trim(from:to:) operator maps progress 0..1 to perimeter position.
struct PerimeterPath: Shape {
    let cornerRadius: CGFloat
    let insetRect: CGRect

    init(cornerRadius: CGFloat, insetRect: CGRect) {
        self.cornerRadius = cornerRadius
        self.insetRect = insetRect
    }

    func path(in rect: CGRect) -> Path {
        let r = cornerRadius
        let x0 = insetRect.minX
        let y0 = insetRect.minY
        let x1 = insetRect.maxX
        let y1 = insetRect.maxY

        var p = Path()
        p.move(to: CGPoint(x: x0 + r, y: y0))
        p.addLine(to: CGPoint(x: x1 - r, y: y0))
        p.addArc(center: CGPoint(x: x1 - r, y: y0 + r), radius: r,
                 startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: x1, y: y1 - r))
        p.addArc(center: CGPoint(x: x1 - r, y: y1 - r), radius: r,
                 startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: x0 + r, y: y1))
        p.addArc(center: CGPoint(x: x0 + r, y: y1 - r), radius: r,
                 startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: x0, y: y0 + r))
        p.addArc(center: CGPoint(x: x0 + r, y: y0 + r), radius: r,
                 startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        return p
    }
}
