import SwiftUI

@Observable
final class ServiceContainer {
    let auth: AuthServiceProtocol
    let posts: PostServiceProtocol
    let users: UserServiceProtocol
    let comments: CommentServiceProtocol
    let places: PlaceServiceProtocol
    let images: ImageServiceProtocol
    let notifications: NotificationServiceProtocol
    let routes: RouteServiceProtocol
    let challenges: ChallengeServiceProtocol

    init(
        auth: AuthServiceProtocol = SupabaseAuthService(),
        posts: PostServiceProtocol = SupabasePostService(),
        users: UserServiceProtocol = SupabaseUserService(),
        comments: CommentServiceProtocol = SupabaseCommentService(),
        places: PlaceServiceProtocol = SupabasePlaceService(),
        images: ImageServiceProtocol = SupabaseImageService(),
        notifications: NotificationServiceProtocol = SupabaseNotificationService(),
        routes: RouteServiceProtocol = SupabaseRouteService(),
        challenges: ChallengeServiceProtocol = SupabaseChallengeService()
    ) {
        self.auth = auth
        self.posts = posts
        self.users = users
        self.comments = comments
        self.places = places
        self.images = images
        self.notifications = notifications
        self.routes = routes
        self.challenges = challenges
    }

    static func mock() -> ServiceContainer {
        ServiceContainer(
            auth: MockAuthService(),
            posts: MockPostService(),
            users: MockUserService(),
            comments: MockCommentService(),
            places: MockPlaceService(),
            images: MockImageService(),
            notifications: MockNotificationService(),
            routes: MockRouteService(),
            challenges: MockChallengeService()
        )
    }
}

// MARK: - Environment Key

private struct ServiceContainerKey: EnvironmentKey {
    static let defaultValue = ServiceContainer()
}

extension EnvironmentValues {
    var services: ServiceContainer {
        get { self[ServiceContainerKey.self] }
        set { self[ServiceContainerKey.self] = newValue }
    }
}
