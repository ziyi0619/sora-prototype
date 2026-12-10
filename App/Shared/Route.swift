import CoreLocation

struct Place: Identifiable {
    let id: String
    let name: String
    let coordinate: CLLocationCoordinate2D
}

/// Tonight's walk: north on Amsterdam Ave from W 72nd St, right on W 84th St, home.
/// Street corners come from OpenStreetMap (© OpenStreetMap contributors). Home is a point on the
/// block, not a real address.
enum Route {
    static let points: [CLLocationCoordinate2D] = [
        .init(latitude: 40.7786010, longitude: -73.9816100), // W 72nd St
        .init(latitude: 40.7792840, longitude: -73.9811164), // W 73rd St
        .init(latitude: 40.7799206, longitude: -73.9806592), // W 74th St
        .init(latitude: 40.7805610, longitude: -73.9802100), // W 75th St
        .init(latitude: 40.7811846, longitude: -73.9797549), // W 76th St
        .init(latitude: 40.7818426, longitude: -73.9792740), // W 77th St
        .init(latitude: 40.7824641, longitude: -73.9788209), // W 78th St
        .init(latitude: 40.7831527, longitude: -73.9783277), // W 79th St
        .init(latitude: 40.7838280, longitude: -73.9778254), // W 80th St
        .init(latitude: 40.7844692, longitude: -73.9773536), // W 81st St
        .init(latitude: 40.7851032, longitude: -73.9768937), // W 82nd St
        .init(latitude: 40.7857321, longitude: -73.9764355), // W 83rd St
        .init(latitude: 40.7863627, longitude: -73.9759753), // W 84th St, the turn
        .init(latitude: 40.7858903, longitude: -73.9748450), // home
    ]

    /// The other way: Columbus Ave, quieter by the museum.
    static let alternative: [CLLocationCoordinate2D] = [
        .init(latitude: 40.7786010, longitude: -73.9816100), // W 72nd St & Amsterdam
        .init(latitude: 40.7773700, longitude: -73.9786800), // W 72nd St & Columbus
        .init(latitude: 40.7806719, longitude: -73.9764438), // W 77th St & Columbus
        .init(latitude: 40.7832589, longitude: -73.9745499), // W 81st St & Columbus
        .init(latitude: 40.7851818, longitude: -73.9731496), // W 84th St & Columbus
        .init(latitude: 40.7858903, longitude: -73.9748450), // home
    ]
    /// The quiet stretch along the museum, W 77th to W 81st St on Columbus.
    static let quietStretch = Array(alternative[2...3])

    static let places: [Place] = [
        // Placed along Amsterdam Ave where the boards draw them.
        Place(id: "hilife", name: "Hi Life", coordinate: .init(latitude: 40.7848800, longitude: -73.9770500)),
        Place(id: "ginmill", name: "The Gin Mill", coordinate: .init(latitude: 40.7841000, longitude: -73.9776200)),
    ]

    static var home: CLLocationCoordinate2D { points[points.count - 1] }
    static var start: CLLocationCoordinate2D { points[0] }

    // Where she is in each flow, as a share of the route walked.
    static let atStart = 0.0
    static let at1034 = 0.398   // 0.4 mi to go, 0.3 mi to the turn
    static let at1041 = 0.849   // 0.1 mi to go
    static let atDoor = 1.0

    private static func meters(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let dy = (b.latitude - a.latitude) * 110_574
        let dx = (b.longitude - a.longitude) * 111_320 * cos(a.latitude * .pi / 180)
        return (dx * dx + dy * dy).squareRoot()
    }

    static let cumulative: [Double] = {
        var out: [Double] = [0]
        for i in 1..<points.count { out.append(out[i - 1] + meters(points[i - 1], points[i])) }
        return out
    }()

    static var length: Double { cumulative[cumulative.count - 1] }

    /// The point on the route at a share of its length: her face always sits on the line.
    static func coordinate(at f: Double) -> CLLocationCoordinate2D {
        let d = min(max(f, 0), 1) * length
        for i in 1..<points.count where d <= cumulative[i] {
            let span = cumulative[i] - cumulative[i - 1]
            let u = span > 0 ? (d - cumulative[i - 1]) / span : 0
            let a = points[i - 1], b = points[i]
            return .init(latitude: a.latitude + (b.latitude - a.latitude) * u,
                         longitude: a.longitude + (b.longitude - a.longitude) * u)
        }
        return home
    }

    /// The route between two shares, for drawing the walked part and the part ahead.
    static func slice(_ from: Double, _ to: Double) -> [CLLocationCoordinate2D] {
        let a = min(max(from, 0), 1), b = min(max(to, 0), 1)
        guard b > a else { return [] }
        var out = [coordinate(at: a)]
        for i in 1..<(points.count - 1) {
            let f = cumulative[i] / length
            if f > a && f < b { out.append(points[i]) }
        }
        out.append(coordinate(at: b))
        return out
    }
}
