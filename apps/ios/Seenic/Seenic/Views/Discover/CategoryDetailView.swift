import SwiftUI

struct CategoryDetailView: View {
    let category: DiscoverCategory

    @State private var posts: [Post] = []
    @State private var isLoading = true
    @State private var page = 0
    @State private var hasMore = true
    @State private var sort: PostCategorySort = .trending
    @State private var selectMode = false
    @State private var selected: Set<String> = []
    @State private var selectedPost: Post? = nil
    @State private var showPlanFromSelected = false
    @State private var selectedPosts: [Post] = []
    @Environment(\.services) private var services
    @Environment(\.locationManager) private var locationManager

    private let pageSize = 30

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header

                    sortPills

                    if isLoading && posts.isEmpty {
                        LoadingView()
                            .frame(maxWidth: .infinity)
                            .frame(height: 200)
                    } else if posts.isEmpty {
                        EmptyStateView(
                            icon: category.icon,
                            title: "No \(category.label.lowercased()) yet",
                            subtitle: "Be the first to share a spot"
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: 300)
                    } else {
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(posts) { post in
                                tile(post)
                                    .onAppear {
                                        if post.id == posts.last?.id, hasMore, !isLoading {
                                            Task { await loadMore() }
                                        }
                                    }
                            }
                        }
                        .padding(.horizontal, 16)

                        if hasMore {
                            HStack { Spacer(); ProgressView().tint(SeenicColor.golden); Spacer() }
                                .padding(.vertical, 16)
                        }
                    }
                }
                .padding(.bottom, selectMode && !selected.isEmpty ? 90 : 40)
            }
            .scrollIndicators(.hidden)

            if selectMode && !selected.isEmpty {
                buildRouteFooter
            }
        }
        .background(SeenicColor.bg)
        .navigationTitle(category.label)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation {
                        selectMode.toggle()
                        if !selectMode { selected.removeAll() }
                    }
                } label: {
                    Text(selectMode ? "Done" : "Select")
                        .font(SeenicFont.body(14, weight: .semibold))
                        .foregroundStyle(SeenicColor.golden)
                }
            }
        }
        .sheet(item: $selectedPost) { post in
            CardDetailView(post: post)
        }
        .fullScreenCover(isPresented: $showPlanFromSelected) {
            RouteSearchView(initialPostStops: selectedPosts) { _, _, _, _ in
                selected.removeAll()
                selectMode = false
            }
        }
        .task {
            if posts.isEmpty { await reload() }
        }
        .onChange(of: sort) { _, _ in
            Task { await reload() }
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: category.icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(category.color)
            Text(posts.isEmpty ? " " : "\(posts.count)\(hasMore ? "+" : "") posts")
                .font(SeenicFont.body(14))
                .foregroundStyle(SeenicColor.textMuted)
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    private var sortPills: some View {
        HStack(spacing: 8) {
            sortPill("Trending", value: .trending)
            sortPill("Nearby", value: .nearby)
            sortPill("Recent", value: .recent)
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private func sortPill(_ label: String, value: PostCategorySort) -> some View {
        let isActive = sort == value
        return Button {
            sort = value
        } label: {
            Text(label)
                .font(SeenicFont.body(13, weight: isActive ? .semibold : .medium))
                .foregroundStyle(isActive ? .white : SeenicColor.textSoft)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isActive ? SeenicColor.golden : SeenicColor.mist.opacity(0.5))
                )
        }
    }

    @ViewBuilder
    private func tile(_ post: Post) -> some View {
        let isSelected = selected.contains(post.id)

        Button {
            if selectMode {
                toggleSelect(post)
            } else {
                selectedPost = post
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    Rectangle()
                        .fill(SeenicColor.mist)
                        .frame(maxWidth: .infinity)
                        .frame(height: 170)
                        .overlay {
                            AsyncImage(url: post.imageURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image.resizable().aspectRatio(contentMode: .fill)
                                case .failure, .empty:
                                    SeenicColor.mist
                                @unknown default:
                                    SeenicColor.mist
                                }
                            }
                        }
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.md))
                        .overlay(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .stroke(isSelected ? SeenicColor.golden : .clear, lineWidth: 3)
                        )

                    if selectMode {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22))
                            .foregroundStyle(isSelected ? SeenicColor.golden : .white.opacity(0.85))
                            .background(Circle().fill(.black.opacity(0.25)))
                            .padding(8)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(post.title)
                        .font(SeenicFont.body(13, weight: .semibold))
                        .foregroundStyle(SeenicColor.text)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Image(systemName: "mappin")
                            .font(.system(size: 9))
                        Text(post.location)
                            .font(SeenicFont.body(11))
                            .lineLimit(1)
                    }
                    .foregroundStyle(SeenicColor.textMuted)
                }
                .padding(.horizontal, 4)
            }
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                selectedPosts = [post]
                showPlanFromSelected = true
            } label: {
                Label("Plan Route from Here", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
            }
        }
    }

    private var buildRouteFooter: some View {
        HStack(spacing: 12) {
            Text("\(selected.count) selected")
                .font(SeenicFont.body(14, weight: .semibold))
                .foregroundStyle(.white)

            Spacer()

            Button {
                let picks = posts.filter { selected.contains($0.id) }
                selectedPosts = picks
                showPlanFromSelected = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                    Text("Build Route")
                }
                .font(SeenicFont.body(14, weight: .semibold))
                .foregroundStyle(SeenicColor.dark)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(SeenicColor.golden))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Capsule().fill(SeenicColor.dark.opacity(0.95))
                .overlay(Capsule().stroke(.white.opacity(0.08), lineWidth: 1))
                .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    // MARK: - Data

    private func reload() async {
        isLoading = true
        page = 0
        hasMore = true
        posts = []
        await loadPage(reset: true)
        isLoading = false
    }

    private func loadMore() async {
        guard !isLoading, hasMore else { return }
        page += 1
        await loadPage(reset: false)
    }

    private func loadPage(reset: Bool) async {
        do {
            let loc = locationManager.lastLocation?.coordinate
            let batch = try await services.places.fetchPostsByCategory(
                categoryId: category.id,
                sort: sort,
                userLat: loc?.latitude,
                userLng: loc?.longitude,
                page: page,
                limit: pageSize
            )
            if reset {
                posts = batch
            } else {
                posts.append(contentsOf: batch)
            }
            if batch.count < pageSize { hasMore = false }
        } catch {
            hasMore = false
        }
    }

    private func toggleSelect(_ post: Post) {
        if selected.contains(post.id) {
            selected.remove(post.id)
        } else {
            selected.insert(post.id)
        }
    }
}
