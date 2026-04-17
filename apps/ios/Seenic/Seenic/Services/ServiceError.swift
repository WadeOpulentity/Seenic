import Foundation

enum ServiceError: LocalizedError {
    case notFound
    case unauthorized
    case networkError
    case serverError(String)
    case invalidInput(String)
    case unknown

    var errorDescription: String? {
        switch self {
        case .notFound: return "Not found"
        case .unauthorized: return "Please sign in to continue"
        case .networkError: return "Network error — please check your connection"
        case .serverError(let message): return message
        case .invalidInput(let message): return message
        case .unknown: return "Something went wrong"
        }
    }
}
