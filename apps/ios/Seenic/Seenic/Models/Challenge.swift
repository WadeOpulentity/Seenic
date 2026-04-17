import Foundation

struct Challenge: Identifiable, Codable {
    let id: String
    let name: String
    let description: String?
    let categoryLabel: String?
    let dayOfWeek: Int?
    let icon: String?
    let isActive: Bool
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name, description, icon
        case categoryLabel = "category_label"
        case dayOfWeek = "day_of_week"
        case isActive = "is_active"
        case createdAt = "created_at"
    }

    var isActiveToday: Bool {
        guard isActive else { return false }
        guard let dayOfWeek else { return true }
        let today = Calendar.current.component(.weekday, from: Date()) - 1 // 0=Sun
        return today == dayOfWeek
    }
}
