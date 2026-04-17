import SwiftUI

// MARK: - Colors

enum SeenicColor {
    // Backgrounds
    static let bg = Color(hex: "f5f2ec")
    static let bgWarm = Color(hex: "ede8df")
    static let cream = Color(hex: "f0ead8")

    // Text
    static let text = Color(hex: "1c2b3a")
    static let textSoft = Color(hex: "3d5167")
    static let textMuted = Color(hex: "7a8a9a")

    // Accent — Golden
    static let golden = Color(hex: "c9965a")
    static let goldenWarm = Color(hex: "b87a4a")

    // Nature palette
    static let sky = Color(hex: "b0c8dd")
    static let skyDeep = Color(hex: "6a9bc0")
    static let sage = Color(hex: "89ab95")
    static let sageDeep = Color(hex: "5d8a6b")
    static let lavender = Color(hex: "b5a5cc")
    static let mist = Color(hex: "d8e2e8")
    static let peach = Color(hex: "deb896")

    // Dark surfaces
    static let dark = Color(hex: "1c2b3a")
    static let cardDark = Color(hex: "0f1a24")
    static let gridDark = Color(hex: "2a3f54")

    // Gradients
    static let goldenGradient = LinearGradient(
        colors: [golden, goldenWarm],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let darkFadeBottom = LinearGradient(
        stops: [
            .init(color: .clear, location: 0),
            .init(color: .black.opacity(0.4), location: 0.4),
            .init(color: .black.opacity(0.85), location: 1.0),
        ],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - Typography

enum SeenicFont {
    /// Display / heading font — system serif, italic
    static func display(_ size: CGFloat, weight: Font.Weight = .light) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Body / UI font — system default
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    // When bundling custom fonts:
    // static func display(_ size: CGFloat, weight: Font.Weight = .light) -> Font {
    //     .custom("Cormorant-LightItalic", size: size)
    // }
    // static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    //     .custom("Outfit-Regular", size: size)
    // }
}

// MARK: - Spacing

enum SeenicSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
}

// MARK: - Corner Radius

enum SeenicRadius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 14
    static let lg: CGFloat = 20
    static let pill: CGFloat = 100
}
