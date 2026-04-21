import Foundation

// Single source of truth mapping each Discover category id to the set of
// post category_label patterns (ILIKE) that should appear under it.
// Patterns use SQL LIKE wildcards; keep lowercase.
enum CategoryNormalizer {
    static let patterns: [String: [String]] = [
        "trails":   ["trail%", "hike%", "hiking%"],
        "mountains": ["mountain%", "summit%", "peak%", "alpine%", "landscape%"],
        "beaches":  ["beach%", "cove%", "shore%", "coast%"],
        "lakes":    ["lake%", "pond%", "reservoir%"],
        "forests":  ["forest%", "wood%", "tree%", "jungle%"],
        "desert":   ["desert%", "dune%", "canyon%", "mesa%"],
        "nightsky": ["night sky%", "stars%", "milky way%", "aurora%"],
        "hidden":   ["hidden%", "secret%", "off the beaten%"],
    ]

    static func patterns(for categoryId: String) -> [String] {
        patterns[categoryId] ?? [categoryId + "%"]
    }

    static func matchesClient(label: String, categoryId: String) -> Bool {
        let lower = label.lowercased()
        let pats = patterns(for: categoryId)
        for pat in pats {
            let stem = pat.replacingOccurrences(of: "%", with: "")
            if lower.hasPrefix(stem) { return true }
        }
        return false
    }
}
