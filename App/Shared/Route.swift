import CoreLocation

struct Place: Identifiable {
    let id: String
    let name: String
    let coordinate: CLLocationCoordinate2D
}

/// One walk on the map: the line, the places along it and how the camera frames it.
struct WalkPath {
    let points: [CLLocationCoordinate2D]
    let places: [Place]
    let turnIndex: Int
    let turnText: String
    let cameraCenter: CLLocationCoordinate2D
    let cameraDistance: Double
    /// The map is turned so Manhattan's avenues run straight up the screen.
    let cameraHeading: Double = 29
    /// Distance walked at each point, in meters.
    let cumulative: [Double]

    init(points: [CLLocationCoordinate2D], places: [Place], turnIndex: Int, turnText: String,
         cameraCenter: CLLocationCoordinate2D, cameraDistance: Double) {
        self.points = points
        self.places = places
        self.turnIndex = turnIndex
        self.turnText = turnText
        self.cameraCenter = cameraCenter
        self.cameraDistance = cameraDistance
        var out: [Double] = [0]
        for i in 1..<points.count { out.append(out[i - 1] + WalkPath.meters(points[i - 1], points[i])) }
        cumulative = out
    }

    private static func meters(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let dy = (b.latitude - a.latitude) * 110_574
        let dx = (b.longitude - a.longitude) * 111_320 * cos(a.latitude * .pi / 180)
        return (dx * dx + dy * dy).squareRoot()
    }

    var home: CLLocationCoordinate2D { points[points.count - 1] }
    var length: Double { cumulative[cumulative.count - 1] }

    func fraction(atPoint index: Int) -> Double { cumulative[index] / length }

    func coordinate(at f: Double) -> CLLocationCoordinate2D {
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

    /// Compass bearing of the line at a fraction, in degrees.
    func bearing(at f: Double) -> Double {
        let d = min(max(f, 0), 0.9999) * length
        var i = 1
        while i < points.count - 1 && d > cumulative[i] { i += 1 }
        let a = points[i - 1], b = points[i]
        let dy = b.latitude - a.latitude
        let dx = (b.longitude - a.longitude) * cos(a.latitude * .pi / 180)
        return atan2(dx, dy) * 180 / .pi
    }

    func milesToTurn(from f: Double) -> Double { max(0, fraction(atPoint: turnIndex) - f) * length / 1609.344 }
    func milesToHome(from f: Double) -> Double { max(0, 1 - f) * length / 1609.344 }
    func isPastTurn(_ f: Double) -> Bool { f >= fraction(atPoint: turnIndex) - 0.0005 }
}

/// The walks in the story. Street corners come from OpenStreetMap (© OpenStreetMap contributors).
/// Each home is a point on its block, not a real address.
enum Route {
    /// Mei: north on Amsterdam Ave from W 72nd St, right on W 84th St, home.
    static let mei = WalkPath(
        points: [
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
            .init(latitude: 40.7858903, longitude: -73.9748450), // home, part way to Columbus Ave
        ],
        places: [
            Place(id: "ginmill", name: "The Gin Mill",
                  coordinate: .init(latitude: 40.7847131, longitude: -73.9774249)),
            Place(id: "hilife", name: "Hi Life",
                  coordinate: .init(latitude: 40.7856700, longitude: -73.9762700)), // at W 83rd St
        ],
        turnIndex: 12,
        turnText: "Right on W 84th St",
        // Framed so the walk from W 75th St (10:32) to Home sits between the top card and the sheet.
        cameraCenter: .init(latitude: 40.7810585, longitude: -73.9799804),
        cameraDistance: 4100)

    /// Ana, later that night: north on Columbus Ave from W 77th St, right on W 85th St, home.
    static let ana = WalkPath(
        points: [
            .init(latitude: 40.7806719, longitude: -73.9764438), // W 77th St
            .init(latitude: 40.7812798, longitude: -73.9759984), // W 78th St
            .init(latitude: 40.7819606, longitude: -73.9754991), // W 79th St
            .init(latitude: 40.7826383, longitude: -73.9750067), // W 80th St
            .init(latitude: 40.7832589, longitude: -73.9745499), // W 81st St
            .init(latitude: 40.7839166, longitude: -73.9740729), // W 82nd St
            .init(latitude: 40.7845451, longitude: -73.9736127), // W 83rd St
            .init(latitude: 40.7851818, longitude: -73.9731496), // W 84th St
            .init(latitude: 40.7858123, longitude: -73.9726868), // W 85th St, the turn
            .init(latitude: 40.7852771, longitude: -73.9714100), // home, toward Central Park West
        ],
        places: [],
        turnIndex: 8,
        turnText: "Right on W 85th St",
        cameraCenter: .init(latitude: 40.7818455, longitude: -73.9764537),
        cameraDistance: 3300)

    /// The American Museum of Natural History block (W 77th to W 81st St, Columbus Ave to
    /// Central Park West). MapKit draws the museum as a coloured 3D model even on a flat,
    /// muted map with buildings off, so the map covers it in the park's own green.
    static let museumBlock: [CLLocationCoordinate2D] = {
        let corners: [CLLocationCoordinate2D] = [
            .init(latitude: 40.7806719, longitude: -73.9764438), // W 77th St & Columbus Ave
            .init(latitude: 40.7832589, longitude: -73.9745499), // W 81st St & Columbus Ave
            .init(latitude: 40.7820696, longitude: -73.9717126), // W 81st St & Central Park West
            .init(latitude: 40.7794826, longitude: -73.9736065), // W 77th St & Central Park West
        ]
        // Pull each corner a little toward the middle so the streets around it stay visible.
        let lat = corners.map(\.latitude).reduce(0, +) / 4
        let lon = corners.map(\.longitude).reduce(0, +) / 4
        return corners.map { .init(latitude: $0.latitude + (lat - $0.latitude) * 0.07,
                                   longitude: $0.longitude + (lon - $0.longitude) * 0.07) }
    }()

    // Mei's walk, used across the app.
    static var points: [CLLocationCoordinate2D] { mei.points }
    static var home: CLLocationCoordinate2D { mei.home }
    static var places: [Place] { mei.places }
    static var cameraHeading: Double { mei.cameraHeading }
    static var cameraCenter: CLLocationCoordinate2D { mei.cameraCenter }
    static var cameraDistance: Double { mei.cameraDistance }
    static func fraction(atPoint index: Int) -> Double { mei.fraction(atPoint: index) }
    static func coordinate(at f: Double) -> CLLocationCoordinate2D { mei.coordinate(at: f) }
    static func bearing(at f: Double) -> Double { mei.bearing(at: f) }
    static func milesToTurn(from f: Double) -> Double { mei.milesToTurn(from: f) }
    static func milesToHome(from f: Double) -> Double { mei.milesToHome(from: f) }
    static func isPastTurn(_ f: Double) -> Bool { mei.isPastTurn(f) }

    /// Where Mei is at a story time.
    static func progress(at clock: Double) -> Double {
        let keys: [(Double, Double)] = [
            (Story.walkStart, 0),                       // W 72nd St
            (Story.walking, fraction(atPoint: 3)),      // W 75th St at 10:32
            (Story.due, fraction(atPoint: 7)),          // W 79th St at 10:36
            (Story.t(22, 38, 5), fraction(atPoint: 7)), // she stopped
            (Story.arrival, 1),
        ]
        if clock <= keys[0].0 { return 0 }
        for i in 1..<keys.count where clock <= keys[i].0 {
            let (t0, f0) = keys[i - 1], (t1, f1) = keys[i]
            return f0 + (f1 - f0) * (clock - t0) / (t1 - t0)
        }
        return 1
    }

    /// Seconds of walking for the whole route, used when the prototype runs freely.
    static let walkSeconds: Double = 13 * 60
}

/// Distance text for the turn header: "0.3 mi" or "400 ft".
func distanceText(miles: Double) -> String {
    if miles >= 0.095 { return String(format: "%.1f mi", miles) }
    let feet = max(50, Int((miles * 5280 / 50).rounded()) * 50)
    return "\(feet) ft"
}
