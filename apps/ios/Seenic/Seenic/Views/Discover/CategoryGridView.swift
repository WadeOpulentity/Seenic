import SwiftUI

struct DiscoverCategory: Identifiable {
    let id: String
    let label: String
    let icon: String
    let imageURL: URL
    let color: Color
}

extension DiscoverCategory {
    static let all: [DiscoverCategory] = [
        DiscoverCategory(id: "trails", label: "Trails", icon: "figure.hiking",
            imageURL: URL(string: "https://images.unsplash.com/photo-1441974231531-c6227db76b6e?auto=format&fit=crop&w=400&q=80")!,
            color: SeenicColor.sage),
        DiscoverCategory(id: "mountains", label: "Mountains", icon: "mountain.2",
            imageURL: URL(string: "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=400&q=80")!,
            color: SeenicColor.skyDeep),
        DiscoverCategory(id: "beaches", label: "Beaches", icon: "water.waves",
            imageURL: URL(string: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=400&q=80")!,
            color: SeenicColor.sky),
        DiscoverCategory(id: "lakes", label: "Lakes", icon: "drop",
            imageURL: URL(string: "https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=400&q=80")!,
            color: SeenicColor.skyDeep),
        DiscoverCategory(id: "forests", label: "Forests", icon: "leaf",
            imageURL: URL(string: "https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&w=400&q=80")!,
            color: SeenicColor.sageDeep),
        DiscoverCategory(id: "desert", label: "Desert", icon: "sun.max",
            imageURL: URL(string: "https://images.unsplash.com/photo-1527549993586-dff825b37782?auto=format&fit=crop&w=400&q=80")!,
            color: SeenicColor.golden),
        DiscoverCategory(id: "nightsky", label: "Night Sky", icon: "sparkles",
            imageURL: URL(string: "https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&w=400&q=80")!,
            color: SeenicColor.lavender),
        DiscoverCategory(id: "hidden", label: "Hidden Gems", icon: "eye",
            imageURL: URL(string: "https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=400&q=80")!,
            color: SeenicColor.golden),
    ]
}

struct CategoryGridView: View {
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(DiscoverCategory.all) { category in
                NavigationLink {
                    CategoryDetailView(category: category)
                } label: {
                    categoryTile(category)
                }
            }
        }
    }

    private func categoryTile(_ category: DiscoverCategory) -> some View {
        ZStack {
            AsyncImage(url: category.imageURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure, .empty:
                    category.color.opacity(0.3)
                @unknown default:
                    category.color.opacity(0.3)
                }
            }
            .frame(height: 120)
            .clipped()

            // Dark overlay
            LinearGradient(
                colors: [.black.opacity(0.2), .black.opacity(0.55)],
                startPoint: .top,
                endPoint: .bottom
            )

            // Content
            VStack(spacing: 6) {
                Image(systemName: category.icon)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.white)
                Text(category.label)
                    .font(SeenicFont.body(14, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
        .frame(height: 120)
        .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.md))
    }
}
