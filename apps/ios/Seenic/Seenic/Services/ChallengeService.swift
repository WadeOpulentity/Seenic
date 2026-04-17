import Foundation
import Supabase

// MARK: - Challenge Service Protocol

protocol ChallengeServiceProtocol {
    func fetchActiveChallenges() async throws -> [Challenge]
    func fetchTodaysChallenge() async throws -> Challenge?
}

// MARK: - Supabase Implementation

final class SupabaseChallengeService: ChallengeServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    func fetchActiveChallenges() async throws -> [Challenge] {
        let challenges: [Challenge] = try await client.from("challenges")
            .select()
            .eq("is_active", value: true)
            .execute()
            .value
        return challenges
    }

    func fetchTodaysChallenge() async throws -> Challenge? {
        let today = Calendar.current.component(.weekday, from: Date()) - 1
        let challenges: [Challenge] = try await client.from("challenges")
            .select()
            .eq("is_active", value: true)
            .eq("day_of_week", value: today)
            .limit(1)
            .execute()
            .value
        return challenges.first
    }
}

// MARK: - Mock Implementation

final class MockChallengeService: ChallengeServiceProtocol {
    func fetchActiveChallenges() async throws -> [Challenge] {
        [
            Challenge(id: "c1", name: "Sunset Saturday", description: "Share your best sunset view",
                     categoryLabel: "Sunset", dayOfWeek: 6, icon: "sunset", isActive: true, createdAt: Date()),
            Challenge(id: "c2", name: "Trail Tuesday", description: "Hit the trails and share the view",
                     categoryLabel: "Trail", dayOfWeek: 2, icon: "figure.hiking", isActive: true, createdAt: Date()),
        ]
    }

    func fetchTodaysChallenge() async throws -> Challenge? {
        Challenge(id: "c1", name: "Sunset Saturday", description: "Share your best sunset view",
                 categoryLabel: "Sunset", dayOfWeek: 6, icon: "sunset", isActive: true, createdAt: Date())
    }
}
