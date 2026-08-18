import SwiftUI

enum MainTab: Int, CaseIterable {
    case home = 0
    case discover = 1
    case create = 2
    case map = 3
    case profile = 4
}

struct MainTabView: View {
    @State private var selectedTab: MainTab = .home
    @State private var showCreatePost = false
    @Environment(\.feedState) private var feedState

    init() {
        // Style the native tab bar
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.backgroundColor = UIColor(SeenicColor.dark).withAlphaComponent(0.95)
        appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)

        let normalAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor.white.withAlphaComponent(0.35)
        ]
        let selectedAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(SeenicColor.golden)
        ]

        appearance.stackedLayoutAppearance.normal.iconColor = UIColor.white.withAlphaComponent(0.35)
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = normalAttrs
        appearance.stackedLayoutAppearance.selected.iconColor = UIColor(SeenicColor.golden)
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = selectedAttrs

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            tabs

            // Floating active-route bar hovers above the tab bar.
            ActiveRouteBarView()
                .padding(.bottom, 56)
        }
    }

    private var tabs: some View {
        TabView(selection: $selectedTab) {
            FeedContainerView()
                .tabItem {
                    Image(systemName: selectedTab == .home ? "house.fill" : "house")
                    Text("Home")
                }
                .tag(MainTab.home)

            DiscoverView()
                .tabItem {
                    Image(systemName: "magnifyingglass")
                    Text("Discover")
                }
                .tag(MainTab.discover)

            // Center create tab — just a placeholder that triggers the sheet
            Color.clear
                .tabItem {
                    Image(systemName: "plus.circle.fill")
                        .environment(\.symbolVariants, .none)
                    Text("")
                }
                .tag(MainTab.create)

            SeenicMapView()
                .tabItem {
                    Image(systemName: selectedTab == .map ? "map.fill" : "map")
                    Text("Map")
                }
                .tag(MainTab.map)

            ProfileView()
                .tabItem {
                    Image(systemName: selectedTab == .profile ? "person.fill" : "person")
                    Text("Profile")
                }
                .tag(MainTab.profile)
        }
        .onChange(of: selectedTab) { _, newTab in
            if newTab == .create {
                selectedTab = .home // Reset tab — don't actually go to empty view
                showCreatePost = true
            }
        }
        .fullScreenCover(isPresented: $showCreatePost) {
            CreatePostView {
                // On post created, refresh explore feed
                Task { await feedState.loadExploreFeed() }
            }
        }
        .task {
            await feedState.loadExploreFeed()
            await feedState.loadFriendsFeed()
            await feedState.loadInteractionState()
        }
    }
}
