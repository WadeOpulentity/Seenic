import SwiftUI
import Nuke

@main
struct SeenicApp: App {
    @State private var appState = AppState()
    @State private var services = ServiceContainer()
    @State private var feedState: FeedState
    @State private var locationManager = LocationManager()

    init() {
        Self.configureImagePipeline()
        let container = ServiceContainer()
        _services = State(initialValue: container)
        _feedState = State(initialValue: FeedState(postService: container.posts))
    }

    // 50 MB memory / 250 MB on-disk cache — enough for ~500 thumbs without
    // bloating the app's footprint. Survives launches.
    private static func configureImagePipeline() {
        ImagePipeline.shared = ImagePipeline {
            let urlConfig = URLSessionConfiguration.default
            urlConfig.urlCache = URLCache(
                memoryCapacity: 50 * 1024 * 1024,
                diskCapacity: 250 * 1024 * 1024,
                diskPath: "com.seenic.urlcache"
            )
            $0.dataLoader = DataLoader(configuration: urlConfig)
            // Configure the concrete ImageCache before assigning to the pipeline
            // (the protocol type any ImageCaching exposes neither costLimit nor
            // countLimit directly).
            let cache = ImageCache()
            cache.costLimit = 100 * 1024 * 1024
            $0.imageCache = cache
            $0.dataCache = try? DataCache(name: "com.seenic.imagecache")
            $0.isProgressiveDecodingEnabled = true
        }
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                switch appState.flowState {
                case .splash:
                    SplashView {
                        Task {
                            await appState.checkSession()
                            withAnimation(.easeInOut(duration: 0.6)) {
                                if appState.isAuthenticated {
                                    if appState.hasCompletedOnboarding {
                                        appState.flowState = .main
                                    } else {
                                        appState.flowState = .onboarding
                                    }
                                } else {
                                    appState.flowState = .auth
                                }
                            }
                        }
                    }
                    .transition(.opacity)

                case .auth:
                    AuthContainerView {
                        withAnimation(.easeInOut(duration: 0.6)) {
                            if appState.hasCompletedOnboarding {
                                appState.flowState = .main
                            } else {
                                appState.flowState = .onboarding
                            }
                        }
                    }
                    .transition(.opacity)

                case .onboarding:
                    OnboardingContainerView {
                        appState.completeOnboarding()
                        withAnimation(.easeInOut(duration: 0.6)) {
                            appState.flowState = .main
                        }
                    }
                    .transition(.opacity)

                case .main:
                    MainTabView()
                        .transition(.opacity)
                        .task { await BlockListStore.shared.refresh() }
                }
            }
            .animation(.easeInOut(duration: 0.6), value: appState.flowState)
            .environment(\.appState, appState)
            .environment(\.services, services)
            .environment(\.feedState, feedState)
            .environment(\.locationManager, locationManager)
        }
    }
}
