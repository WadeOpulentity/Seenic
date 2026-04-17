import Foundation
import Supabase

// MARK: - Image Service Protocol

protocol ImageServiceProtocol {
    func uploadImage(_ data: Data, bucket: String, path: String) async throws -> URL
    func getPublicURL(bucket: String, path: String) -> URL
    func deleteImage(bucket: String, path: String) async throws
}

// MARK: - Supabase Implementation

final class SupabaseImageService: ImageServiceProtocol {
    private let client = SupabaseClientManager.shared.client

    func uploadImage(_ data: Data, bucket: String, path: String) async throws -> URL {
        try await client.storage.from(bucket).upload(
            path,
            data: data,
            options: .init(contentType: "image/jpeg")
        )
        return try client.storage.from(bucket).getPublicURL(path: path)
    }

    func getPublicURL(bucket: String, path: String) -> URL {
        (try? client.storage.from(bucket).getPublicURL(path: path))
            ?? URL(string: "https://placeholder.com")!
    }

    func deleteImage(bucket: String, path: String) async throws {
        try await client.storage.from(bucket).remove(paths: [path])
    }
}

// MARK: - Mock Implementation

final class MockImageService: ImageServiceProtocol {
    func uploadImage(_ data: Data, bucket: String, path: String) async throws -> URL {
        try await Task.sleep(for: .milliseconds(800))
        return URL(string: "https://images.unsplash.com/photo-1441974231531-c6227db76b6e?auto=format&fit=crop&w=1200&q=80")!
    }

    func getPublicURL(bucket: String, path: String) -> URL {
        URL(string: "https://images.unsplash.com/photo-1441974231531-c6227db76b6e?auto=format&fit=crop&w=1200&q=80")!
    }

    func deleteImage(bucket: String, path: String) async throws {
        try await Task.sleep(for: .milliseconds(200))
    }
}
