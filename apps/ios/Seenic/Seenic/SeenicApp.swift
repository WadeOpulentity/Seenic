import SwiftUI

@main
struct SeenicApp: App {
    @State private var appState = AppState()
    @State private var services = ServiceContainer()
    @State private var feedState: FeedState
    @State private var locationManager = LocationManager()

    init() {
        let container = ServiceContainer()
        _services = State(initialValue: container)
        _feedState = State(initialValue: FeedState(postService: container.posts))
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
