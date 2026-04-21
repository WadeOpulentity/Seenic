import Foundation
import CoreLocation

// MARK: - Density Tier

enum DensityTier: String, CaseIterable, Identifiable, Codable {
    case light, scenic, epic

    var id: String { rawValue }

    var label: String {
        switch self {
        case .light: return "Light"
        case .scenic: return "Scenic"
        case .epic: return "Epic"
        }
    }

    var icon: String {
        switch self {
        case .light: return "leaf.fill"
        case .scenic: return "mountain.2.fill"
        case .epic: return "map.fill"
        }
    }

    var targetStops: Int {
        switch self {
        case .light: return 4
        case .scenic: return 8
        case .epic: return 15
        }
    }

    // Fraction of the route that must elapse between consecutive accepted stops.
    var gapFraction: Double {
        1.0 / Double(targetStops + 1)
    }

    static func auto(forMiles miles: Double) -> DensityTier {
        switch miles {
        case ..<300: return .light
        case ..<800: return .scenic
        default: return .epic
        }
    }
}

// MARK: - Anchor City

struct AnchorCity: Identifiable, Hashable {
    let id: String
    let name: String
    let state: String
    let lat: Double
    let lng: Double
    let population: Int

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }

    var shortLabel: String { name }
}

// MARK: - Route Segment

struct RouteSegment: Identifiable {
    let id: String
    let startAnchor: AnchorCity?      // nil for origin endpoint
    let endAnchor: AnchorCity?        // nil for destination endpoint
    let startProgress: Double         // 0..1 along the origin→dest line
    let endProgress: Double
    let endLabel: String              // display label for end ("Dallas", "Destination")
}

// MARK: - Anchor City Dataset
// Top ~90 US cities by population with lat/lng. Used to segment any US route.

enum AnchorCityDatabase {
    static let all: [AnchorCity] = [
        .init(id: "nyc",  name: "New York",      state: "NY", lat: 40.7128, lng: -74.0060, population: 8_336_000),
        .init(id: "la",   name: "Los Angeles",   state: "CA", lat: 34.0522, lng: -118.2437, population: 3_898_000),
        .init(id: "chi",  name: "Chicago",       state: "IL", lat: 41.8781, lng: -87.6298, population: 2_693_000),
        .init(id: "hou",  name: "Houston",       state: "TX", lat: 29.7604, lng: -95.3698, population: 2_320_000),
        .init(id: "phx",  name: "Phoenix",       state: "AZ", lat: 33.4484, lng: -112.0740, population: 1_680_000),
        .init(id: "phi",  name: "Philadelphia",  state: "PA", lat: 39.9526, lng: -75.1652, population: 1_603_000),
        .init(id: "sat",  name: "San Antonio",   state: "TX", lat: 29.4241, lng: -98.4936, population: 1_547_000),
        .init(id: "sd",   name: "San Diego",     state: "CA", lat: 32.7157, lng: -117.1611, population: 1_386_000),
        .init(id: "dal",  name: "Dallas",        state: "TX", lat: 32.7767, lng: -96.7970, population: 1_304_000),
        .init(id: "sj",   name: "San Jose",      state: "CA", lat: 37.3382, lng: -121.8863, population: 1_013_000),
        .init(id: "aus",  name: "Austin",        state: "TX", lat: 30.2672, lng: -97.7431, population: 978_000),
        .init(id: "jax",  name: "Jacksonville",  state: "FL", lat: 30.3322, lng: -81.6557, population: 911_000),
        .init(id: "fw",   name: "Fort Worth",    state: "TX", lat: 32.7555, lng: -97.3308, population: 927_000),
        .init(id: "col",  name: "Columbus",      state: "OH", lat: 39.9612, lng: -82.9988, population: 906_000),
        .init(id: "cha",  name: "Charlotte",     state: "NC", lat: 35.2271, lng: -80.8431, population: 885_000),
        .init(id: "ind",  name: "Indianapolis",  state: "IN", lat: 39.7684, lng: -86.1581, population: 867_000),
        .init(id: "sf",   name: "San Francisco", state: "CA", lat: 37.7749, lng: -122.4194, population: 874_000),
        .init(id: "sea",  name: "Seattle",       state: "WA", lat: 47.6062, lng: -122.3321, population: 738_000),
        .init(id: "den",  name: "Denver",        state: "CO", lat: 39.7392, lng: -104.9903, population: 727_000),
        .init(id: "okc",  name: "Oklahoma City", state: "OK", lat: 35.4676, lng: -97.5164, population: 681_000),
        .init(id: "nas",  name: "Nashville",     state: "TN", lat: 36.1627, lng: -86.7816, population: 689_000),
        .init(id: "elp",  name: "El Paso",       state: "TX", lat: 31.7619, lng: -106.4850, population: 678_000),
        .init(id: "was",  name: "Washington",    state: "DC", lat: 38.9072, lng: -77.0369, population: 689_000),
        .init(id: "bos",  name: "Boston",        state: "MA", lat: 42.3601, lng: -71.0589, population: 675_000),
        .init(id: "lv",   name: "Las Vegas",     state: "NV", lat: 36.1699, lng: -115.1398, population: 651_000),
        .init(id: "por",  name: "Portland",      state: "OR", lat: 45.5152, lng: -122.6784, population: 652_000),
        .init(id: "det",  name: "Detroit",       state: "MI", lat: 42.3314, lng: -83.0458, population: 639_000),
        .init(id: "mem",  name: "Memphis",       state: "TN", lat: 35.1495, lng: -90.0490, population: 633_000),
        .init(id: "lou",  name: "Louisville",    state: "KY", lat: 38.2527, lng: -85.7585, population: 617_000),
        .init(id: "bal",  name: "Baltimore",     state: "MD", lat: 39.2904, lng: -76.6122, population: 585_000),
        .init(id: "mil",  name: "Milwaukee",     state: "WI", lat: 43.0389, lng: -87.9065, population: 577_000),
        .init(id: "abq",  name: "Albuquerque",   state: "NM", lat: 35.0844, lng: -106.6504, population: 564_000),
        .init(id: "tuc",  name: "Tucson",        state: "AZ", lat: 32.2226, lng: -110.9747, population: 542_000),
        .init(id: "fre",  name: "Fresno",        state: "CA", lat: 36.7378, lng: -119.7871, population: 542_000),
        .init(id: "sac",  name: "Sacramento",    state: "CA", lat: 38.5816, lng: -121.4944, population: 524_000),
        .init(id: "kc",   name: "Kansas City",   state: "MO", lat: 39.0997, lng: -94.5786, population: 508_000),
        .init(id: "atl",  name: "Atlanta",       state: "GA", lat: 33.7490, lng: -84.3880, population: 498_000),
        .init(id: "mia",  name: "Miami",         state: "FL", lat: 25.7617, lng: -80.1918, population: 442_000),
        .init(id: "rl",   name: "Raleigh",       state: "NC", lat: 35.7796, lng: -78.6382, population: 467_000),
        .init(id: "oma",  name: "Omaha",         state: "NE", lat: 41.2565, lng: -95.9345, population: 486_000),
        .init(id: "vb",   name: "Virginia Beach",state: "VA", lat: 36.8529, lng: -75.9780, population: 459_000),
        .init(id: "oak",  name: "Oakland",       state: "CA", lat: 37.8044, lng: -122.2712, population: 440_000),
        .init(id: "min",  name: "Minneapolis",   state: "MN", lat: 44.9778, lng: -93.2650, population: 429_000),
        .init(id: "tul",  name: "Tulsa",         state: "OK", lat: 36.1539, lng: -95.9928, population: 413_000),
        .init(id: "arl",  name: "Arlington",     state: "TX", lat: 32.7357, lng: -97.1081, population: 394_000),
        .init(id: "tam",  name: "Tampa",         state: "FL", lat: 27.9506, lng: -82.4572, population: 399_000),
        .init(id: "nol",  name: "New Orleans",   state: "LA", lat: 29.9511, lng: -90.0715, population: 383_000),
        .init(id: "wic",  name: "Wichita",       state: "KS", lat: 37.6872, lng: -97.3301, population: 397_000),
        .init(id: "cle",  name: "Cleveland",     state: "OH", lat: 41.4993, lng: -81.6944, population: 372_000),
        .init(id: "bak",  name: "Bakersfield",   state: "CA", lat: 35.3733, lng: -119.0187, population: 384_000),
        .init(id: "aur",  name: "Aurora",        state: "CO", lat: 39.7294, lng: -104.8319, population: 386_000),
        .init(id: "ana",  name: "Anaheim",       state: "CA", lat: 33.8366, lng: -117.9143, population: 346_000),
        .init(id: "hon",  name: "Honolulu",      state: "HI", lat: 21.3099, lng: -157.8581, population: 345_000),
        .init(id: "san",  name: "Santa Ana",     state: "CA", lat: 33.7455, lng: -117.8677, population: 310_000),
        .init(id: "cc",   name: "Corpus Christi",state: "TX", lat: 27.8006, lng: -97.3964, population: 326_000),
        .init(id: "rvs",  name: "Riverside",     state: "CA", lat: 33.9806, lng: -117.3755, population: 314_000),
        .init(id: "lex",  name: "Lexington",     state: "KY", lat: 38.0406, lng: -84.5037, population: 323_000),
        .init(id: "hen",  name: "Henderson",     state: "NV", lat: 36.0395, lng: -114.9817, population: 317_000),
        .init(id: "stp",  name: "Saint Paul",    state: "MN", lat: 44.9537, lng: -93.0900, population: 311_000),
        .init(id: "stl",  name: "St. Louis",     state: "MO", lat: 38.6270, lng: -90.1994, population: 301_000),
        .init(id: "cin",  name: "Cincinnati",    state: "OH", lat: 39.1031, lng: -84.5120, population: 309_000),
        .init(id: "pit",  name: "Pittsburgh",    state: "PA", lat: 40.4406, lng: -79.9959, population: 302_000),
        .init(id: "gre",  name: "Greensboro",    state: "NC", lat: 36.0726, lng: -79.7920, population: 299_000),
        .init(id: "anc",  name: "Anchorage",     state: "AK", lat: 61.2181, lng: -149.9003, population: 288_000),
        .init(id: "pla",  name: "Plano",         state: "TX", lat: 33.0198, lng: -96.6989, population: 288_000),
        .init(id: "lin",  name: "Lincoln",       state: "NE", lat: 40.8136, lng: -96.7026, population: 295_000),
        .init(id: "ort",  name: "Orlando",       state: "FL", lat: 28.5383, lng: -81.3792, population: 307_000),
        .init(id: "ir",   name: "Irvine",        state: "CA", lat: 33.6846, lng: -117.8265, population: 308_000),
        .init(id: "ne",   name: "Newark",        state: "NJ", lat: 40.7357, lng: -74.1724, population: 282_000),
        .init(id: "dur",  name: "Durham",        state: "NC", lat: 35.9940, lng: -78.8986, population: 283_000),
        .init(id: "cho",  name: "Chula Vista",   state: "CA", lat: 32.6401, lng: -117.0842, population: 275_000),
        .init(id: "tol",  name: "Toledo",        state: "OH", lat: 41.6528, lng: -83.5379, population: 270_000),
        .init(id: "fd",   name: "Fort Wayne",    state: "IN", lat: 41.0793, lng: -85.1394, population: 270_000),
        .init(id: "slc",  name: "Salt Lake City",state: "UT", lat: 40.7608, lng: -111.8910, population: 200_000),
        .init(id: "stpete", name: "St. Petersburg", state: "FL", lat: 27.7676, lng: -82.6404, population: 258_000),
        .init(id: "ltr",  name: "Little Rock",   state: "AR", lat: 34.7465, lng: -92.2896, population: 202_000),
        .init(id: "sho",  name: "Shreveport",    state: "LA", lat: 32.5252, lng: -93.7502, population: 188_000),
        .init(id: "bir",  name: "Birmingham",    state: "AL", lat: 33.5207, lng: -86.8025, population: 200_000),
        .init(id: "mon",  name: "Montgomery",    state: "AL", lat: 32.3792, lng: -86.3077, population: 198_000),
        .init(id: "rch",  name: "Richmond",      state: "VA", lat: 37.5407, lng: -77.4360, population: 226_000),
        .init(id: "buf",  name: "Buffalo",       state: "NY", lat: 42.8864, lng: -78.8784, population: 256_000),
        .init(id: "roc",  name: "Rochester",     state: "NY", lat: 43.1566, lng: -77.6088, population: 211_000),
        .init(id: "alb",  name: "Albany",        state: "NY", lat: 42.6526, lng: -73.7562, population: 97_000),
        .init(id: "sav",  name: "Savannah",      state: "GA", lat: 32.0809, lng: -81.0912, population: 147_000),
        .init(id: "che",  name: "Chattanooga",   state: "TN", lat: 35.0456, lng: -85.3097, population: 181_000),
        .init(id: "kno",  name: "Knoxville",     state: "TN", lat: 35.9606, lng: -83.9207, population: 190_000),
        .init(id: "ash",  name: "Asheville",     state: "NC", lat: 35.5951, lng: -82.5515, population: 95_000),
        .init(id: "boi",  name: "Boise",         state: "ID", lat: 43.6150, lng: -116.2023, population: 235_000),
        .init(id: "spo",  name: "Spokane",       state: "WA", lat: 47.6588, lng: -117.4260, population: 229_000),
        .init(id: "des",  name: "Des Moines",    state: "IA", lat: 41.5868, lng: -93.6250, population: 214_000),
        .init(id: "jac",  name: "Jackson",       state: "MS", lat: 32.2988, lng: -90.1848, population: 153_000),
        .init(id: "spr",  name: "Springfield",   state: "MO", lat: 37.2090, lng: -93.2923, population: 169_000),
        .init(id: "fla",  name: "Flagstaff",     state: "AZ", lat: 35.1983, lng: -111.6513, population: 76_000),
        .init(id: "amr",  name: "Amarillo",      state: "TX", lat: 35.2220, lng: -101.8313, population: 201_000),
    ]
}
