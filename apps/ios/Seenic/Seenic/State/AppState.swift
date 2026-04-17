import SwiftUI
import Supabase

enum AppFlow: Equatable {
    case splash
    case onboarding
    case auth
    case main
}

@Observable
final class AppState {
    var flowState: AppFlow = .splash
    var currentUser: User? = nil
    var isAuthenticated: Bool = false

    var hasCompletedOnboarding: Bool {
        currentUser?.hasCompletedOnboarding ?? UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    }

    func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
    }

    func handleAuthSuccess(_ user: User) {
        currentUser = user
        isAuthenticated = true
    }

    func signOut() {
        currentUser = nil
        isAuthenticated = false
        flowState = .auth
    }

    func checkSession() async {
        do {
            let session = try await SupabaseClientManager.shared.client.auth.session
            let profile: User = try await SupabaseClientManager.shared.client
                .from("profiles")
                .select()
                .eq("id", value: session.user.id.uuidString)
                .single()
                .execute()
                .value
            currentUser = profile
            isAuthenticated = true
        } catch {
            currentUser = nil
            isAuthenticated = false
        }
    }
}

// MARK: - Environment Key

private struct AppStateKey: EnvironmentKey {
    static let defaultValue = AppState()
}

extension EnvironmentValues {
    var appState: AppState {
        get { self[AppStateKey.self] }
        set { self[AppStateKey.self] = newValue }
    }
}
