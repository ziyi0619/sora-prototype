import CoreLocation

struct Place: Identifiable {
    let id: String
    let name: String
    let coordinate: CLLocationCoordinate2D
    /// Food places carry a fork; shops (a pharmacy, a bodega) carry the store glyph.
    var store = false
}

/// The walks home, each on its own streets. Tokyo is Traveling's walk to the hotel.
enum Walk { case nightwalk, commute, dating, tokyo }

/// Tonight's walk: north on Amsterdam Ave from W 72nd St, right on W 84th St, home.
/// Street corners come from OpenStreetMap (© OpenStreetMap contributors). Home is a point on the
/// block, not a real address.
enum Route {
    /// Which walk the maps show. A demo sets it before any map is built.
    static var walk: Walk = .nightwalk {
        didSet { cumulativeCache = Route.measure(points) }
    }

    static var points: [CLLocationCoordinate2D] {
        switch walk {
        case .nightwalk: return nightPoints
        case .commute: return commutePoints
        case .dating: return datingPoints
        case .tokyo: return tokyoPoints
        }
    }

    static let nightPoints: [CLLocationCoordinate2D] = [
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

    /// Commute (flow 10): from the bus stop on Central Park West at W 74th St, right on Columbus
    /// Ave, up Columbus past the museum, then left on W 84th St. Corners read off the boards' map.
    static let commutePoints: [CLLocationCoordinate2D] = [
        .init(latitude: 40.7775414, longitude: -73.9750408), // the stop, Central Park West at W 74th St
        .init(latitude: 40.7787364, longitude: -73.9778698), // W 74th St & Columbus Ave
        .init(latitude: 40.7851790, longitude: -73.9731842), // Columbus Ave & W 84th St
        .init(latitude: 40.7854342, longitude: -73.9737967), // home
    ]

    /// Dating & Nights Out (flow 16): from a bar on W 88th St, left on Broadway, down Broadway,
    /// then left on W 84th St.
    static let datingPoints: [CLLocationCoordinate2D] = [
        .init(latitude: 40.7899512, longitude: -73.9744069), // the bar, W 88th St
        .init(latitude: 40.7902629, longitude: -73.9751437), // W 88th St & Broadway
        .init(latitude: 40.7870151, longitude: -73.9775287), // Broadway & W 84th St
        .init(latitude: 40.7854342, longitude: -73.9737967), // home
    ]

    /// C1 at 11:31: on the bus, on Central Park West at W 69th St, before her stop.
    static let onBus = CLLocationCoordinate2D(latitude: 40.7743164, longitude: -73.9773718)
    /// The bus route behind her, faded and dashed, as far as each frame draws it: on the bus (C1) it
    /// runs on past her, 1.6 times the way still ahead to the stop; at the stop (C2, D4) it runs back
    /// 1.6 times the stop-to-bus distance. Central Park West is straight here, so the line is too.
    static var busBehindOnBus: CLLocationCoordinate2D { along(2.6) }
    static var busBehindAtStop: CLLocationCoordinate2D { along(1.6) }
    private static func along(_ k: Double) -> CLLocationCoordinate2D {
        let s = commutePoints[0]
        return .init(latitude: s.latitude + k * (onBus.latitude - s.latitude),
                     longitude: s.longitude + k * (onBus.longitude - s.longitude))
    }
    /// C1b, MC1b at 11:33: off her usual way, at Columbus Ave and W 70th St.
    static let offWay = CLLocationCoordinate2D(latitude: 40.7761500, longitude: -73.9797400)
    /// From there home: up Columbus to W 84th St, then left to her door (0.7 mi, 14 min).
    static var offWayHome: [CLLocationCoordinate2D] {
        [offWay, .init(latitude: 40.7851790, longitude: -73.9731842), .init(latitude: 40.7854342, longitude: -73.9737967)]
    }
    /// C3 at 11:44: on Columbus Ave near W 75th St.
    static let commute1144 = 0.3072

    /// T1 at 9:12: five minutes into the 13-minute walk to the hotel.
    static let tokyo912 = 5.0 / 13.0

    /// Traveling (B1 · 4): from Ebisu Station in Tokyo to her hotel, about 13 minutes.
    static let tokyoPoints: [CLLocationCoordinate2D] = [
        .init(latitude: 35.6467000, longitude: 139.7101000), // Ebisu Sta., east exit
        .init(latitude: 35.6476000, longitude: 139.7118000),
        .init(latitude: 35.6518000, longitude: 139.7150000),
        .init(latitude: 35.6535000, longitude: 139.7173000), // the hotel
    ]

    /// The other way on the walk sheet's map.
    static var alternative: [CLLocationCoordinate2D] {
        switch walk {
        case .nightwalk: return nightAlternative
        case .commute: return commuteAlternative
        case .dating, .tokyo: return points
        }
    }

    /// Commute's other way: up Central Park West by the museum, then left on W 84th St.
    static let commuteAlternative: [CLLocationCoordinate2D] = [
        .init(latitude: 40.7775414, longitude: -73.9750408), // the stop
        .init(latitude: 40.7839846, longitude: -73.9703573), // Central Park West & W 84th St
        .init(latitude: 40.7854342, longitude: -73.9737967), // home
    ]

    /// The other way: Columbus Ave, quieter by the museum.
    static let nightAlternative: [CLLocationCoordinate2D] = [
        .init(latitude: 40.7786010, longitude: -73.9816100), // W 72nd St & Amsterdam
        .init(latitude: 40.7773700, longitude: -73.9786800), // W 72nd St & Columbus
        .init(latitude: 40.7806719, longitude: -73.9764438), // W 77th St & Columbus
        .init(latitude: 40.7832589, longitude: -73.9745499), // W 81st St & Columbus
        .init(latitude: 40.7851818, longitude: -73.9731496), // W 84th St & Columbus
        .init(latitude: 40.7858903, longitude: -73.9748450), // home
    ]
    /// The quiet stretch along the museum, W 77th to W 81st St on Columbus.
    static let quietStretch = Array(nightAlternative[2...3])

    static var places: [Place] {
        switch walk {
        case .nightwalk: return nightPlaces
        case .commute: return commutePlaces
        case .dating: return datingPlaces
        case .tokyo: return tokyoPlaces
        }
    }

    static let nightPlaces: [Place] = [
        // Placed along Amsterdam Ave where the boards draw them.
        Place(id: "hilife", name: "Hi Life", coordinate: .init(latitude: 40.7848800, longitude: -73.9770500)),
        Place(id: "ginmill", name: "The Gin Mill", coordinate: .init(latitude: 40.7841000, longitude: -73.9776200)),
    ]
    // Fixed spots, where the boards draw them: never more than two on one screen.
    static let commutePlaces: [Place] = [
        Place(id: "deli", name: "Deli", coordinate: .init(latitude: 40.7801173, longitude: -73.9773295)),
        Place(id: "diner", name: "Diner", coordinate: .init(latitude: 40.7820909, longitude: -73.9758259)),
        Place(id: "pharmacy", name: "Pharmacy", coordinate: .init(latitude: 40.7838850, longitude: -73.9745526), store: true),
    ]
    static let datingPlaces: [Place] = [
        Place(id: "diner", name: "Diner", coordinate: .init(latitude: 40.7892640, longitude: -73.9762855)),
        Place(id: "bodega", name: "Bodega", coordinate: .init(latitude: 40.7872189, longitude: -73.9742479), store: true),
    ]

    /// Tokyo's Safety Station (a koban): help, not a place that's open late, so it never says "open".
    static let tokyoPlaces: [Place] = [
        Place(id: "koban", name: "Safety Station", coordinate: .init(latitude: 35.6504600, longitude: 139.7136500), store: true),
    ]
    /// Tokyo's other Safety Stations, marked without a label: one on the way, one behind her (T1).
    static let tokyoKobans: [(coordinate: CLLocationCoordinate2D, behind: Bool)] = [
        (.init(latitude: 35.6525800, longitude: 139.7157700), false),
        (.init(latitude: 35.6476000, longitude: 139.7116000), true),
    ]
    /// Places that are help rather than open late carry no "· open".
    static func isHelpPoint(_ name: String) -> Bool { name == "Safety Station" }
    /// Ebisu Sta., labelled beside the station on Tokyo's map.
    static let tokyoStation = CLLocationCoordinate2D(latitude: 35.6467000, longitude: 139.7101000)

    /// Where the walk sheet's map puts its two time callouts.
    static var busyCallout: CLLocationCoordinate2D {
        walk == .commute ? .init(latitude: 40.7820872, longitude: -73.9777000) : coordinate(at: 0.42)
    }
    static var quietCallout: CLLocationCoordinate2D {
        walk == .commute ? .init(latitude: 40.7804381, longitude: -73.9701871) : nightAlternative[3]
    }
    /// The walk sheet's two ways home.
    static var via: String { walk == .commute ? "Via Columbus" : "Via Amsterdam" }
    static var altTime: String { walk == .commute ? "13 min" : "12 min" }
    static var altVia: String { walk == .commute ? "Via Central Park West" : "Via Columbus" }

    static var home: CLLocationCoordinate2D { points[points.count - 1] }
    static var start: CLLocationCoordinate2D { points[0] }

    // Where she is in each flow, as a share of the route walked.
    static let atStart = 0.0
    static let at1034 = 0.398   // 0.4 mi to go, 0.3 mi to the turn
    static let at1041 = 0.849   // 0.1 mi to go
    static let atDoor = 1.0
    // Commute: her last shared spot at 11:46, where she is at 11:47 with no signal, and 11:48.
    static let commute1146 = 0.4616
    static let commute1147 = 0.5385
    static let commute1148 = 0.6153
    static let commute1152 = 0.93
    // Dating & Nights Out: 11:10, the fake call; 11:14, 200 ft from W 84th St; 11:19, one minute out.
    static let dating1110 = 0.17
    static let dating1114 = 0.5000
    static let dating1119 = 0.92

    private static func meters(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let dy = (b.latitude - a.latitude) * 110_574
        let dx = (b.longitude - a.longitude) * 111_320 * cos(a.latitude * .pi / 180)
        return (dx * dx + dy * dy).squareRoot()
    }

    private static func measure(_ pts: [CLLocationCoordinate2D]) -> [Double] {
        var out: [Double] = [0]
        for i in 1..<pts.count { out.append(out[i - 1] + meters(pts[i - 1], pts[i])) }
        return out
    }

    private static var cumulativeCache: [Double] = measure(nightPoints)
    static var cumulative: [Double] { cumulativeCache }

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
