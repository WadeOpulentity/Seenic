import Foundation

struct Place: Identifiable, Codable {
    let id: String
    let name: String
    let description: String?
    let latitude: Double
    let longitude: Double
    let category: String
    let imageURL: URL?
    let postCount: Int

    enum CodingKeys: String, CodingKey {
        case id, name, description, latitude, longitude, category
        case imageURL = "image_url"
        case postCount = "post_count"
    }
}

extension Place {
    static let mocks: [Place] = [
        Place(id: "place-001", name: "Hidden Falls Trail", description: "A secluded waterfall hike through old-growth forest",
              latitude: 43.7904, longitude: -110.6627, category: "Trails",
              imageURL: URL(string: "https://images.unsplash.com/photo-1441974231531-c6227db76b6e?auto=format&fit=crop&w=600&q=80"),
              postCount: 14),
        Place(id: "place-002", name: "Cathedral Rock", description: "Iconic red rock formation with panoramic views",
              latitude: 34.8289, longitude: -111.7892, category: "Mountains",
              imageURL: URL(string: "https://images.unsplash.com/photo-1527549993586-dff825b37782?auto=format&fit=crop&w=600&q=80"),
              postCount: 32),
        Place(id: "place-003", name: "Lake Wakatipu", description: "Pristine alpine lake surrounded by peaks",
              latitude: -45.0312, longitude: 168.6626, category: "Lakes",
              imageURL: URL(string: "https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=600&q=80"),
              postCount: 21),
        Place(id: "place-004", name: "Tulum Beach Cove", description: "Hidden cove below the ancient ruins",
              latitude: 20.2145, longitude: -87.4291, category: "Beaches",
              imageURL: URL(string: "https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=600&q=80"),
              postCount: 8),
    ]
}
