import Foundation
import CoreLocation
import MapKit
import UIKit
import Contacts

enum NavApp: String, CaseIterable, Identifiable {
    case apple
    case google

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .apple: return "Apple Maps"
        case .google: return "Google Maps"
        }
    }
}

struct NavigationLauncher {
    static let preferredKey = "preferredNavApp"

    static var preferred: NavApp? {
        get {
            guard let raw = UserDefaults.standard.string(forKey: preferredKey) else { return nil }
            return NavApp(rawValue: raw)
        }
        set {
            if let v = newValue {
                UserDefaults.standard.set(v.rawValue, forKey: preferredKey)
            } else {
                UserDefaults.standard.removeObject(forKey: preferredKey)
            }
        }
    }

    /// Apple Maps allows ~9 stops incl. destination. Google Maps URL supports 9 waypoints total.
    /// We cap at 8 waypoints + destination for both to stay safely under limits.
    private static let waypointCap = 8

    static var isGoogleMapsInstalled: Bool {
        guard let url = URL(string: "comgooglemaps://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// Launch turn-by-turn in the user's preferred nav app. Caller passes stops already ordered
    /// along the route (first = first unvisited, last = final stop before destination).
    static func launch(
        waypoints: [(coordinate: CLLocationCoordinate2D, name: String)],
        destination: (coordinate: CLLocationCoordinate2D, name: String),
        using app: NavApp
    ) {
        let trimmed = Array(waypoints.prefix(waypointCap))
        switch app {
        case .apple:
            launchApple(waypoints: trimmed, destination: destination)
        case .google:
            launchGoogle(waypoints: trimmed, destination: destination)
        }
    }

    // MARK: - Apple

    private static func launchApple(
        waypoints: [(coordinate: CLLocationCoordinate2D, name: String)],
        destination: (coordinate: CLLocationCoordinate2D, name: String)
    ) {
        var items: [MKMapItem] = []
        for stop in waypoints {
            let addressDict = [CNPostalAddressStreetKey: stop.name] as [String: Any]
            let placemark = MKPlacemark(coordinate: stop.coordinate, addressDictionary: addressDict)
            let item = MKMapItem(placemark: placemark)
            item.name = stop.name
            items.append(item)
        }
        let destItem = MKMapItem(placemark: MKPlacemark(coordinate: destination.coordinate))
        destItem.name = destination.name
        items.append(destItem)

        MKMapItem.openMaps(
            with: items,
            launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving]
        )
    }

    // MARK: - Google

    private static func launchGoogle(
        waypoints: [(coordinate: CLLocationCoordinate2D, name: String)],
        destination: (coordinate: CLLocationCoordinate2D, name: String)
    ) {
        // comgooglemaps://?saddr=&daddr=<dest>&waypoints=<lat,lng>|<lat,lng>&directionsmode=driving
        var components = URLComponents()
        components.scheme = "comgooglemaps"
        components.host = ""

        var items: [URLQueryItem] = [
            URLQueryItem(name: "saddr", value: ""),
            URLQueryItem(name: "daddr", value: "\(destination.coordinate.latitude),\(destination.coordinate.longitude)"),
            URLQueryItem(name: "directionsmode", value: "driving"),
            URLQueryItem(name: "travelmode", value: "driving")
        ]

        if !waypoints.isEmpty {
            let waypointStr = waypoints
                .map { "\($0.coordinate.latitude),\($0.coordinate.longitude)" }
                .joined(separator: "|")
            items.append(URLQueryItem(name: "waypoints", value: waypointStr))
        }

        components.queryItems = items

        guard let url = components.url else {
            // Fallback to web Google Maps URL
            var urlStr = "https://www.google.com/maps/dir/?api=1&destination=\(destination.coordinate.latitude),\(destination.coordinate.longitude)&travelmode=driving"
            if !waypoints.isEmpty {
                let wp = waypoints
                    .map { "\($0.coordinate.latitude),\($0.coordinate.longitude)" }
                    .joined(separator: "|")
                urlStr += "&waypoints=\(wp)"
            }
            if let fallback = URL(string: urlStr) {
                UIApplication.shared.open(fallback)
            }
            return
        }

        UIApplication.shared.open(url) { opened in
            if !opened {
                // Google Maps refused — fall back to Apple Maps.
                launchApple(waypoints: waypoints, destination: destination)
            }
        }
    }
}
