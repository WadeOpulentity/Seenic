import Foundation
import AuthenticationServices
import Supabase

// MARK: - Auth Service Protocol

protocol AuthServiceProtocol {
    func signIn(email: String, password: String) async throws -> User
    func signUp(email: String, password: String, displayName: String) async throws -> User
    func signInWithApple(credential: ASAuthorizationAppleIDCredential) async throws -> User
    func resetPassword(email: String) async throws
    func signOut() async throws
    func currentUser() async -> User?
    func refreshSession() async throws
}

// MARK: - Supabase Implementation

final class SupabaseAuthService: AuthServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    func signIn(email: String, password: String) async throws -> User {
        let session = try await client.auth.signIn(email: email, password: password)
        return try await fetchProfile(userId: session.user.id.uuidString)
    }

    func signUp(email: String, password: String, displayName: String) async throws -> User {
        let response = try await client.auth.signUp(
            email: email,
            password: password,
            data: ["display_name": .string(displayName)]
        )
        let userId = response.user.id.uuidString

        // If no session (email confirmation required), sign in immediately
        if response.session == nil {
            _ = try await client.auth.signIn(email: email, password: password)
        }

        // Small delay for the trigger to create the profile
        try await Task.sleep(for: .milliseconds(500))
        return try await fetchProfile(userId: userId)
    }

    func signInWithApple(credential: ASAuthorizationAppleIDCredential) async throws -> User {
        guard let identityToken = credential.identityToken,
              let tokenString = String(data: identityToken, encoding: .utf8) else {
            throw ServiceError.unauthorized
        }

        let session = try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: tokenString)
        )

        // If we got name from Apple (first sign-in), update the profile
        if let fullName = credential.fullName {
            let displayName = [fullName.givenName, fullName.familyName]
                .compactMap { $0 }
                .joined(separator: " ")
            if !displayName.isEmpty {
                try? await client.from("profiles")
                    .update(["display_name": displayName])
                    .eq("id", value: session.user.id.uuidString)
                    .execute()
            }
        }

        return try await fetchProfile(userId: session.user.id.uuidString)
    }

    func resetPassword(email: String) async throws {
        try await client.auth.resetPasswordForEmail(email)
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }

    func currentUser() async -> User? {
        guard let session = try? await client.auth.session else { return nil }
        return try? await fetchProfile(userId: session.user.id.uuidString)
    }

    func refreshSession() async throws {
        _ = try await client.auth.refreshSession()
    }

    private func fetchProfile(userId: String) async throws -> User {
        let profile: User = try await client.from("profiles")
            .select()
            .eq("id", value: userId)
            .single()
            .execute()
            .value
        return profile
    }
}

// MARK: - Mock Implementation

final class MockAuthService: AuthServiceProtocol {
    private var loggedInUser: User? = nil

    func signIn(email: String, password: String) async throws -> User {
        try await Task.sleep(for: .milliseconds(500))
        let user = User.mock
        loggedInUser = user
        return user
    }

    func signUp(email: String, password: String, displayName: String) async throws -> User {
        try await Task.sleep(for: .milliseconds(500))
        let user = User(
            id: "user-new",
            email: email,
            displayName: displayName,
            username: displayName.lowercased().replacingOccurrences(of: " ", with: "."),
            bio: nil,
            avatarURL: nil,
            interests: [],
            postCount: 0,
            followerCount: 0,
            followingCount: 0,
            isFollowing: false,
            hasCompletedOnboarding: false,
            createdAt: Date()
        )
        loggedInUser = user
        return user
    }

    func signInWithApple(credential: ASAuthorizationAppleIDCredential) async throws -> User {
        try await Task.sleep(for: .milliseconds(500))
        let user = User.mock
        loggedInUser = user
        return user
    }

    func resetPassword(email: String) async throws {
        try await Task.sleep(for: .milliseconds(300))
    }

    func signOut() async throws {
        try await Task.sleep(for: .milliseconds(200))
        loggedInUser = nil
    }

    func currentUser() async -> User? {
        loggedInUser
    }

    func refreshSession() async throws {}
}
