import Foundation

struct TimeoutError: Error {}

/// Runs `operation` and throws `TimeoutError` if it doesn't complete in `seconds`.
/// Cancels the underlying task on timeout so URLSession requests stop.
func withTimeout<T: Sendable>(
    seconds: TimeInterval,
    operation: @escaping @Sendable () async throws -> T
) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask {
            try await operation()
        }
        group.addTask {
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            throw TimeoutError()
        }
        guard let first = try await group.next() else {
            throw TimeoutError()
        }
        group.cancelAll()
        return first
    }
}
