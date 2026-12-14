import SwiftUI
import MapKit
import UIKit

/// How the map is framed. Each frame matches where the boards put her face and her door.
enum MapPreset: Equatable {
    case pick       // 2.1: the whole route, small
    case start      // 2.2 to 2.4: the walk starts, close in
    case walking    // flows 3 to 6 at 10:34
    case walkingLate // Dating & Nights Out from 11:14, framed as on 16.3
    case arrival    // flow 1 at 10:41
    case card       // tonight's card: the whole route in the card's window
    case homeCard   // 9.1: the map card on Home, her face at her door
    case homeC      // Home C: the dark map window, her spot at its centre
    case door       // 1.2: at her door, home comes to rest mid-screen as the glass rises
    case homeB1     // Home, B1 "Choose tonight": the walk's own map, her dot and her door
    case homeB1Low  // the same with Ana's walk as a strip under the pill (B1 · 5): the map sits 22 pt lower
    case homeB1Back // back on Home after a walk, with Ana's small strip (B1 · 7): 12 pt lower
    case offRoute   // MC1b: Mom's map when Mei leaves her usual way, her spot and her home

    /// Home's B1 framings: her dot lower left, her door upper right, as on the boards.
    var isB1: Bool { self == .homeB1 || self == .homeB1Low || self == .homeB1Back }

    typealias Anchors = (a: CLLocationCoordinate2D, sa: CGPoint, b: CLLocationCoordinate2D, sb: CGPoint)

    /// Two points of the map and where the board puts them, in points of the frame the map fills.
    var anchors: Anchors {
        if isB1 { return b1Anchors }
        // MC1b: zoomed out so Mei and her home both show.
        if self == .offRoute { return (Route.offWay, CGPoint(x: 73, y: 700), Route.home, CGPoint(x: 275, y: 283.9)) }
        switch Route.walk {
        case .commute: return commuteAnchors
        case .dating: return datingAnchors
        case .nightwalk: return nightAnchors
        case .tokyo:
            // T1 at 9:12: her pin lower left, the hotel up and to the right.
            if self == .walking || self == .walkingLate {
                return (Route.coordinate(at: Route.tokyo912), CGPoint(x: 112, y: 348), Route.home, CGPoint(x: 247.5, y: 237.5))
            }
            return nightAnchors
        }
    }

    /// B1 at about 0.21 pt per metre, north up: tonight's start and her door, where each board puts
    /// them (B1 · 1 to 4). Night out's walk runs south, so its dot sits higher and home below it.
    private var b1Anchors: Anchors {
        let dy: CGFloat = self == .homeB1Low ? 22 : (self == .homeB1Back ? 12 : 0)
        let s = Route.start, h = Route.home
        switch Route.walk {
        case .nightwalk: return (s, CGPoint(x: 129.8, y: 434.2 + dy), h, CGPoint(x: 248.7, y: 265.2 + dy))
        case .commute: return (s, CGPoint(x: 130, y: 434 + dy), h, CGPoint(x: 152, y: 251.3 + dy))
        case .dating: return (s, CGPoint(x: 190, y: 300 + dy), h, CGPoint(x: 200.8, y: 404.5 + dy))
        case .tokyo: return (s, CGPoint(x: 130, y: 434 + dy), h, CGPoint(x: 267, y: 275.9 + dy))
        }
    }

    /// Commute (flow 10), read off its boards: the walk sheet (10.1), the start at the stop (10.2),
    /// the walk with her pin where 10.3 puts it at 11:47 (Mom's M10.3 shares the frame), and her door
    /// with home mid-screen. The first point is her pin, so the clear-band rule reads the right spot.
    private var commuteAnchors: Anchors {
        let s = Route.start, h = Route.home
        switch self {
        case .pick: return (s, CGPoint(x: 140.6, y: 370), h, CGPoint(x: 175.2, y: 75.2))
        case .start: return (s, CGPoint(x: 300, y: 560), h, CGPoint(x: 357.7, y: 68.7))
        case .door: return (s, CGPoint(x: 143.3, y: 961.3), h, CGPoint(x: 201, y: 470))
        // C3 at 11:44, on Columbus near W 75th St.
        case .walking: return (Route.coordinate(at: Route.commute1144), CGPoint(x: 136.3, y: 500), h, CGPoint(x: 266.7, y: 214))
        default: return (Route.coordinate(at: Route.commute1147), CGPoint(x: 110, y: 480), h, CGPoint(x: 208.6, y: 232.5))
        }
    }

    /// Dating & Nights Out (flow 16): leaving the bar (16.1), the walk at 11:14 (16.3), her door.
    private var datingAnchors: Anchors {
        let s = Route.start, h = Route.home
        switch self {
        case .pick, .start, .walking: return (s, CGPoint(x: 240, y: 250), h, CGPoint(x: 269.7, y: 531))
        case .door: return (s, CGPoint(x: 171.3, y: 189), h, CGPoint(x: 201, y: 470))
        default: return (Route.coordinate(at: Route.dating1114), CGPoint(x: 120, y: 380), h, CGPoint(x: 280.6, y: 508.1))
        }
    }

    private var nightAnchors: Anchors {
        switch self {
        case .pick: return (Route.coordinate(at: Route.atStart), CGPoint(x: 87.6, y: 385.4), Route.home, CGPoint(x: 309, y: 129))
        case .start: return (Route.coordinate(at: Route.atStart), CGPoint(x: 132.9, y: 481.6), Route.home, CGPoint(x: 502.5, y: 55.3))
        case .walking, .walkingLate: return (Route.coordinate(at: Route.at1034), CGPoint(x: 112, y: 442), Route.home, CGPoint(x: 348.7, y: 258.3))
        case .arrival: return (Route.coordinate(at: Route.at1041), CGPoint(x: 185, y: 350.9), Route.home, CGPoint(x: 288.7, y: 408.3))
        case .card: return (Route.start, CGPoint(x: 108.3, y: 146.5), Route.home, CGPoint(x: 217.7, y: 30.3))
        // Same scale and turn as the walking map, with her door where the board puts her face.
        case .homeCard: return (Route.home, CGPoint(x: 236, y: 132), Route.coordinate(at: Route.at1034), CGPoint(x: -0.7, y: 315.7))
        // The walking map's scale and turn, with her spot at the centre of the 354 x 236 window.
        case .homeC: return (Route.coordinate(at: Route.atStart), CGPoint(x: 177, y: 118), Route.home, CGPoint(x: 565.6, y: -242.2))
        // The arrival map's scale and turn, with home where the board puts her face at the door.
        case .door: return (Route.coordinate(at: Route.at1041), CGPoint(x: 97.3, y: 412.6), Route.home, CGPoint(x: 201, y: 470))
        case .homeB1, .homeB1Low, .homeB1Back: return b1Anchors
        case .offRoute: return (Route.offWay, CGPoint(x: 73, y: 700), Route.home, CGPoint(x: 275, y: 283.9))
        }
    }
}

/// What the map shows. Mei's phone and Mom's phone both drive it.
@MainActor
protocol MapDriving: AnyObject {
    /// Tonight's mode, for the map's wash (Mom's map has none).
    var soraMode: SoraMode { get }
    var modeWash: UIColor? { get }
    var mapPreset: MapPreset { get }
    var progress: Double { get }
    var theme: Theme { get }
    var routeDrawn: Double { get }
    var mapFolded: Bool { get }
    var isMomView: Bool { get }
    var showsCompanions: Bool { get }
    var companionsLeft: Bool { get }
    var facesLanded: Bool { get }
    var wordsOnMap: Bool { get }
    var homeLabel: String? { get }
    var pickRoutes: Bool { get }
    var lastStretch: Bool { get }
    /// The glow behind her face: periwinkle, or Commute's mint.
    var haloMint: Bool { get }
    /// Dating & Nights Out: a rose glow behind her face (16.3).
    var haloRose: Bool { get }
    /// Home privacy on a viewer's map (18.4): an area, not her door.
    var homeArea: Bool { get }
    /// N1: the bar she's at, under her pin.
    var venueShown: Bool { get }
    /// C1: quiet mode on the bus fades the route ahead to 35 %.
    var routeQuiet: Bool { get }
    /// C1, C1b, C2: the start framing moved for a taller sheet and her spot off the stop, in points.
    var startShift: CGPoint { get }
    /// C1b, MC1b: off her usual way, the way home from where she is.
    var offWayLine: Bool { get }
    /// C1b, MC1b: off her usual way, her pin is where she is, not on the route.
    var walkerOverride: CLLocationCoordinate2D? { get }
    /// C1, C1b, C2: the stop's name beside the bus pin, offset from the pin's centre.
    var stopLabel: CGPoint? { get }
    /// Where the bus pin sits from the stop: on it while she's away from the stop (C1, C1b), up and
    /// to the right of her at the stop (C2). Nil keeps flow 10's placement beside her face.
    var busPinOffset: CGPoint? { get }
    var showsBusStop: Bool { get }
    /// Who sits beside her face, in order.
    var circle: [String] { get }
    /// Lia lifts away and turns grey when she's taken out mid-walk (11.4b).
    var liaLeaving: Bool { get }
    var walkerPhoto: String { get }
    var showsRoute: Bool { get }
    /// Where the last stretch starts in flow 1: her spot at one minute out.
    var stretchFrom: Double { get }
    /// Mom's and Lia's faces beside hers: on their way in, landed, or lifted away at her door.
    func face(_ who: String) -> FaceStage
    /// No signal: her pin loses its colour and the route ahead turns dashed.
    var noSignal: Bool { get }
    /// The camera finished its move.
    func cameraSettled()
    /// Face `index` (0 Mom, 1 Lia) lands, timed from the camera's start.
    func faceLands(_ index: Int)
    /// Screen areas a place chip may not overlap (the turn card and status pill).
    var chipKeepOut: [CGRect] { get }
}

extension MapDriving {
    func cameraSettled() {}
    func faceLands(_ index: Int) {}
    var chipKeepOut: [CGRect] { [] }
    var haloRose: Bool { false }
    /// Home privacy on a viewer's map (18.4): an approximate arrival area instead of her door.
    var homeArea: Bool { false }
    var venueShown: Bool { false }
    var routeQuiet: Bool { false }
    var startShift: CGPoint { .zero }
    var offWayLine: Bool { false }
    var walkerOverride: CLLocationCoordinate2D? { nil }
    var stopLabel: CGPoint? { nil }
    var busPinOffset: CGPoint? { nil }
}


extension MapDriving {
    /// Everything the map draws, in one value: the screen passes it to the map so a change redraws it.
    var mapSignature: String {
        "\(mapPreset) \(progress) \(routeDrawn) \(mapFolded) \(theme.midnight) \(pickRoutes) \(lastStretch) \(companionsLeft) \(facesLanded) \(wordsOnMap) \(showsRoute) \(showsBusStop) \(noSignal) \(venueShown) \(routeQuiet) \(startShift.x),\(startShift.y) \(Route.walk) \(walkerOverride.map { "\($0.latitude)" } ?? "") \(stopLabel.map { "\($0.x),\($0.y)" } ?? "") \(busPinOffset.map { "\($0.x),\($0.y)" } ?? "")"
    }
}

/// Tonight's route on UIKit's map view: muted, no points of interest, no buildings. Faces, places
/// and the door are SwiftUI views hosted in annotations, so they follow the board's drawings.
struct MapStage: UIViewRepresentable {
    var model: any MapDriving
    var signature: String = ""
    /// Keeps a map that's built but not shown out of VoiceOver and the audit.
    var axHidden = false
    /// The clear band of screen between the top card's bottom edge and the sheet's top edge. On the
    /// walking map the board's framing stays while her pin is clear of both edges; when an edge would
    /// cover her, she moves to the middle of the band. nil keeps the board's framing.
    var clearSpace: ClosedRange<CGFloat>? = nil

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> StageMapView {
        let map = StageMapView(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        let config = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        config.pointOfInterestFilter = .excludingAll
        config.showsTraffic = false
        map.preferredConfiguration = config
        map.pointOfInterestFilter = .excludingAll
        map.showsBuildings = false
        map.showsCompass = false
        map.showsScale = false
        map.showsUserLocation = false
        map.isPitchEnabled = false
        map.delegate = context.coordinator
        map.overrideUserInterfaceStyle = model.theme.midnight ? .dark : .light
        context.coordinator.clearSpace = clearSpace
        context.coordinator.install(on: map)
        map.onLayout = { [weak coordinator = context.coordinator] in coordinator?.layoutChanged() }
        return map
    }

    func updateUIView(_ map: StageMapView, context: Context) {
        map.accessibilityElementsHidden = axHidden
        context.coordinator.clearSpace = clearSpace
        context.coordinator.sync()
    }

    @MainActor
    final class Coordinator: NSObject, MKMapViewDelegate {
        let model: any MapDriving
        weak var map: StageMapView?

        private let walker = MKPointAnnotation()
        private let home = MKPointAnnotation()
        private var places: [MKPointAnnotation] = []
        private let callout13 = MKPointAnnotation()
        private let callout12 = MKPointAnnotation()
        private let startDot = MKPointAnnotation()
        private let doorDot = MKPointAnnotation()
        private let busStop = MKPointAnnotation()
        private let area = MKPointAnnotation()
        private let station = MKPointAnnotation()
        private let venue = MKPointAnnotation()
        private let stopName = MKPointAnnotation()
        private var kobans: [MKPointAnnotation] = []
        /// The walk the map was built for; a new walk (a mode started from Home) rebuilds it.
        private var walkShown: Walk = Route.walk
        private var fittedLift: CGPoint = .zero
        private var lastOff: Double?
        /// A draw asked for before the route's renderers exist starts as soon as they do.
        private var pendingReveal = false
        /// Home's B1 look for the home pin and the place chips; a change remakes them.
        private var b1Style = false
        /// Home's label placement: which side of the house its label sits, which side of its place
        /// each chip opens, and the chips with no room.
        private var b1HomeSide: B1Side = .below
        private var b1HomeKey = ""
        private var b1ChipSide: [String: B1Side] = [:]
        private var b1Hidden: Set<String> = []
        /// B1's start draws the route from her dot to her door.
        private let reveal = RouteReveal()
        private var lastShowsRoute: Bool?

        private var lines: [String: MKPolyline] = [:]
        private var renderers: [String: MKPolylineRenderer] = [:]
        private var fittedPreset: MapPreset?
        private var fittedSize: CGSize = .zero
        private var lastProgress: Double = -1
        private var lastDrawn: Double = -1
        private var lastFolded = false
        private var lastShape = ""
        private var lastTheme: Theme?

        /// The screen's clear band between the top card and the sheet, set on every update.
        var clearSpace: ClosedRange<CGFloat>?
        private var fittedClear: ClosedRange<CGFloat>?
        /// How far the last fit moved the board's framing up or down to keep her pin clear.
        private var appliedShift: CGFloat = 0
        private var recentreWork: DispatchWorkItem?

        /// Her pin is clear when the 48 pt pin (ring included) and the faces stacked above-left of it
        /// sit at least 16 pt from the card's bottom edge and the sheet's top edge. Then the board's
        /// framing stays (no shift); otherwise her pin moves to the middle of the band.
        private func shift(_ preset: MapPreset, _ clear: ClosedRange<CGFloat>?) -> CGFloat {
            guard let clear else { return 0 }
            // Home: the house and her dot stay at least 12 pt clear of the header (and Ana's strip)
            // and of the sheet; the board's framing stays when they already are.
            if preset.isB1 {
                let a = preset.anchors
                let dotY = preset == .homeB1Back ? a.sb.y + 8 : a.sa.y
                let top = min(dotY - 20, a.sb.y - 22), bottom = max(dotY + 20, a.sb.y + 22)
                let lo = clear.lowerBound + 12, hi = clear.upperBound - 12
                if top >= lo && bottom <= hi { return 0 }
                if bottom - top > hi - lo { return (lo + hi) / 2 - (top + bottom) / 2 }
                return top < lo ? lo - top : hi - bottom
            }
            let pinY = preset.anchors.sa.y
            let top = pinY - 45.3      // the faces' 28 pt stack, centred 31.3 pt above her pin
            let bottom = pinY + 24     // her 48 pt pin
            if top - clear.lowerBound >= 16 && clear.upperBound - bottom >= 16 { return 0 }
            return (clear.lowerBound + clear.upperBound) / 2 - pinY
        }

        init(model: any MapDriving) { self.model = model }

        private func line(_ name: String, _ coords: [CLLocationCoordinate2D]) -> MKPolyline {
            var c = coords
            let l = MKPolyline(coordinates: &c, count: c.count)
            l.title = name
            return l
        }

        func install(on map: StageMapView) {
            self.map = map
            // Lavender wash over the whole region: the board's map tint.
            let wash = MKPolygon(coordinates: [
                .init(latitude: 40.80, longitude: -74.02), .init(latitude: 40.80, longitude: -73.94),
                .init(latitude: 40.75, longitude: -73.94), .init(latitude: 40.75, longitude: -74.02),
            ], count: 4)
            wash.title = "wash"
            // The mode's wash goes under the lavender one.
            let modeWash = MKPolygon(coordinates: [
                .init(latitude: 40.80, longitude: -74.02), .init(latitude: 40.80, longitude: -73.94),
                .init(latitude: 40.75, longitude: -73.94), .init(latitude: 40.75, longitude: -74.02),
            ], count: 4)
            modeWash.title = "modewash"
            map.addOverlay(modeWash, level: .aboveRoads)
            map.addOverlay(wash, level: .aboveRoads)
            // The museum block: MapKit draws it as a coloured 3D model even with buildings off.
            let museum = MKPolygon(coordinates: [
                .init(latitude: 40.7808, longitude: -73.9762), .init(latitude: 40.7831, longitude: -73.9746),
                .init(latitude: 40.7820, longitude: -73.9719), .init(latitude: 40.7797, longitude: -73.9735),
            ], count: 4)
            museum.title = "museum"
            map.addOverlay(museum, level: .aboveRoads)

            walker.coordinate = Route.coordinate(at: model.progress)
            walker.title = model.isMomView ? "Mei" : "You"
            home.coordinate = Route.home
            station.coordinate = Route.tokyoStation; station.title = "Ebisu Sta."
            venue.coordinate = Route.start; venue.title = "Dakota Bar"
            stopName.coordinate = Route.start; stopName.title = "W 74 St"
            kobans = Route.tokyoKobans.map { k in
                let a = MKPointAnnotation(); a.coordinate = k.coordinate; a.title = k.behind ? "koban-behind" : "koban"; return a
            }
            walkShown = Route.walk
            // Tokyo's map gets the same lavender wash.
            let tokyoWash = MKPolygon(coordinates: [
                .init(latitude: 35.68, longitude: 139.67), .init(latitude: 35.68, longitude: 139.75),
                .init(latitude: 35.62, longitude: 139.75), .init(latitude: 35.62, longitude: 139.67),
            ], count: 4)
            tokyoWash.title = "wash"
            let tokyoModeWash = MKPolygon(coordinates: [
                .init(latitude: 35.68, longitude: 139.67), .init(latitude: 35.68, longitude: 139.75),
                .init(latitude: 35.62, longitude: 139.75), .init(latitude: 35.62, longitude: 139.67),
            ], count: 4)
            tokyoModeWash.title = "modewash"
            map.addOverlay(tokyoModeWash, level: .aboveRoads)
            map.addOverlay(tokyoWash, level: .aboveRoads)
            area.coordinate = ArrivalArea.center
            area.title = "Approximate arrival area"
            home.title = "Home"
            places = Route.places.map { p in
                let a = MKPointAnnotation(); a.coordinate = p.coordinate; a.title = p.name; return a
            }
            callout13.coordinate = Route.busyCallout; callout13.title = "13 min, busier"
            callout12.coordinate = Route.quietCallout; callout12.title = "\(Route.altTime), fewer open places"
            startDot.coordinate = Route.start; startDot.title = "Start"
            doorDot.coordinate = Route.home; doorDot.title = "Door"
            busStop.coordinate = Route.start; busStop.title = "W 74 St stop"
            map.addAnnotations([home, walker])
            rebuildLines(force: true)
            sync()
        }

        private var placesShown = false
        private var chipSideRight = false

        /// Hides any chip that would leave the map's edge, or sit under her pin and the faces beside it.
        func hideClippedChips() {
            guard let map else { return }
            if model.mapPreset.isB1 { layoutB1Labels(); return }
            // Her 48 pt pin and the 28 pt faces stack above-left of it, with a little room.
            let her = map.convert(walker.coordinate, toPointTo: map)
            let marker = CGRect(x: her.x - 72, y: her.y - 52, width: 102, height: 82)
            for p in places {
                guard let v = map.view(for: p) else { continue }
                let pt = map.convert(p.coordinate, toPointTo: map)
                // The chip itself: a 20 pt icon disc and the name, beside its place.
                let name = (p.title ?? nil) ?? ""
                let w = 36 + 7.2 * CGFloat(name.count)
                let leading = v.centerOffset.x > 0
                let chip = CGRect(x: leading ? pt.x + 16 : pt.x - 16 - w, y: pt.y - 14, width: w, height: 28)
                let inside = chip.minX >= 4 && chip.maxX <= map.bounds.width - 4 && chip.minY >= 20 && chip.maxY <= map.bounds.height - 20
                // Commute and Dating keep chips off her marker (10.3); Nightwalk's boards never put one there.
                let clear = !model.chipKeepOut.contains { $0.intersects(chip) } && (Route.walk == .nightwalk || !marker.intersects(chip))
                v.isHidden = !(inside && clear)
            }
        }
        static func labelWidth(_ s: String) -> CGFloat {
            let base = UIFont(name: "DMSans-SemiBold", size: 13) ?? .systemFont(ofSize: 13, weight: .semibold)
            let font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: base)
            return ceil((s as NSString).size(withAttributes: [.font: font]).width)
        }

        /// Home (B1): the home label and the open places' chips never overlap one another, her dot,
        /// the house, the header (with Ana's strip) or the sheet. The home label tries below, right,
        /// left, then above; each chip opens right or left of its place. Of every way that fits, the
        /// one that shows the most chips wins; a chip with no room steps aside.
        private func layoutB1Labels() {
            guard let map else { return }
            let h = map.convert(home.coordinate, toPointTo: map)
            var d = map.convert(walker.coordinate, toPointTo: map)
            if model.mapPreset == .homeB1Back { d.x -= 40; d.y += 8 }
            var fixed = [CGRect(x: h.x - 18, y: h.y - 18, width: 36, height: 36),
                         CGRect(x: d.x - 16, y: d.y - 16, width: 32, height: 32)]
            if let c = clearSpace {
                fixed.append(CGRect(x: -2000, y: -2000, width: 5000, height: c.lowerBound + 2000))
                fixed.append(CGRect(x: -2000, y: c.upperBound, width: 5000, height: 5000))
            }
            for a in [busStop, station] where map.annotations.contains(where: { $0 === a }) {
                if let v = map.view(for: a) { fixed.append(map.convert(v.bounds, from: v)) }
            }
            let room = map.bounds.insetBy(dx: 6, dy: 6)
            func fits(_ r: CGRect, _ taken: [CGRect]) -> Bool {
                room.contains(r) && !taken.contains { $0.insetBy(dx: -3, dy: -3).intersects(r) }
            }
            let text = model.homeLabel ?? "Home"
            let lines = text.split(separator: "\n").map(String.init)
            let hw = (lines.map { Self.labelWidth($0) }.max() ?? 40) + 26
            let hh: CGFloat = lines.count > 1 ? 46 : 30
            let homeOptions: [(B1Side, CGRect)] = [
                (.right, CGRect(x: h.x + 24, y: h.y - hh / 2, width: hw, height: hh)),
                (.below, CGRect(x: h.x - hw / 2, y: h.y + 24, width: hw, height: hh)),
                (.left, CGRect(x: h.x - 24 - hw, y: h.y - hh / 2, width: hw, height: hh)),
                (.above, CGRect(x: h.x - hw / 2, y: h.y - 24 - hh, width: hw, height: hh)),
            ]
            var usable = Array(homeOptions.enumerated().filter { fits($0.element.1, fixed) })
            if usable.isEmpty { usable = [(offset: 0, element: homeOptions[0])] }
            let chips: [(name: String, p: CGPoint, w: CGFloat)] = places.map { a in
                let name = (a.title ?? nil) ?? ""
                let label = Route.isHelpPoint(name) ? name : "\(name) Open"
                return (name, map.convert(a.coordinate, toPointTo: map), Self.labelWidth(label) + 42)
            }
            func chipRect(_ i: Int, _ left: Bool) -> CGRect {
                let c = chips[i]
                return CGRect(x: left ? c.p.x + 14 - c.w : c.p.x - 14, y: c.p.y - 14, width: c.w, height: 28)
            }
            var best: (score: Int, home: B1Side, sides: [B1Side?]) = (Int.min, .below, Array(repeating: nil, count: chips.count))
            for (k, option) in usable {
                var sides = [B1Side?](repeating: nil, count: chips.count)
                func place(_ i: Int, _ taken: [CGRect], _ shown: Int, _ lefts: Int) {
                    if i == chips.count {
                        let score = shown * 100 - k * 10 - lefts
                        if score > best.score { best = (score, option.0, sides) }
                        return
                    }
                    for left in [false, true] where shown < 2 {
                        let r = chipRect(i, left)
                        if fits(r, taken) {
                            sides[i] = left ? .left : .right
                            place(i + 1, taken + [r], shown + 1, lefts + (left ? 1 : 0))
                        }
                    }
                    sides[i] = nil
                    place(i + 1, taken, shown, lefts)
                }
                place(0, fixed + [option.1], 0, 0)
            }
            b1HomeSide = best.home
            let key = "\(text)|\(best.home)"
            if key != b1HomeKey {
                b1HomeKey = key
                if map.annotations.contains(where: { $0 === home }) { map.removeAnnotation(home); map.addAnnotation(home) }
            }
            for (i, a) in places.enumerated() {
                let name = chips[i].name
                let side = best.sides[i]
                if side == nil { b1Hidden.insert(name) } else { b1Hidden.remove(name) }
                if let s = side, (b1ChipSide[name] ?? .right) != s {
                    b1ChipSide[name] = s
                    if placesShown { map.removeAnnotation(a); map.addAnnotation(a) }
                } else if let v = map.view(for: a) {
                    v.isHidden = side == nil
                }
            }
        }

        /// Place chips fade in and out over 200 ms rather than popping.
        private func setPlaces(visible: Bool) {
            guard let map, visible != placesShown else { return }
            placesShown = visible
            if visible {
                map.addAnnotations(places)
                for p in places {
                    if let v = map.view(for: p) {
                        v.alpha = 0
                        UIView.animate(withDuration: 0.2) { v.alpha = 1 }
                    }
                }
            } else {
                let views = places.compactMap { map.view(for: $0) }
                UIView.animate(withDuration: 0.2, animations: { views.forEach { $0.alpha = 0 } }) { [weak self] _ in
                    guard let self, !self.placesShown else { return }
                    map.removeAnnotations(self.places)
                }
            }
        }

        func layoutChanged() {
            fittedSize = .zero
            sync()
        }

        /// Called whenever the model changes.
        var lastWashMode: SoraMode?

        /// The stop chip: on the bus its badge (17 pt in) sits on the stop (C1); at the stop it moves
        /// to her lower right so her pin and the label above it stay clear (C2, D4).
        static func stopChipOffset(_ tools: WalkModel.Tools?) -> CGPoint {
            tools == .commuteStop ? CGPoint(x: 80.5, y: 19) : CGPoint(x: 105 / 2 - 17, y: 0)
        }
        var lastCommuteChrome: Bool?
        var lastHouseLeading: Bool?

        func sync() {
            guard let map else { return }
            // B1's start (M2): the route ahead draws itself from her dot to her door in about
            // 600 ms on the sheet's spring, or crossfades in with Reduce Motion.
            // A mode started from Home walks its own streets: the map rebuilds for them.
            if Route.walk != walkShown { rebuildForWalk() }
            let routeOn = model.showsRoute
            if lastShowsRoute == false && routeOn && model.mapPreset.isB1 { drawRoute() }
            lastShowsRoute = routeOn
            // The mode's wash follows the mode.
            let washMode = model.soraMode
            if lastWashMode != washMode {
                lastWashMode = washMode
                for o in map.overlays where (o as? MKPolygon)?.title == "modewash" {
                    if let r = map.renderer(for: o) as? MKPolygonRenderer {
                        r.fillColor = model.modeWash ?? .clear
                        r.setNeedsDisplay()
                    }
                }
            }
            let theme = model.theme
            if lastTheme != theme {
                lastTheme = theme
                map.overrideUserInterfaceStyle = theme.midnight ? .dark : .light
                for o in map.overlays { (map.renderer(for: o) as? MKOverlayPathRenderer)?.setNeedsDisplay() }
                rebuildLines(force: true)
            }
            let off = model.walkerOverride
            if model.progress != lastProgress || off?.latitude != lastOff {
                lastProgress = model.progress
                lastOff = off?.latitude
                walker.coordinate = off ?? Route.coordinate(at: model.progress)
                // A chip she walks onto steps aside, and one she leaves comes back.
                hideClippedChips()
            }
            rebuildLines(force: false)
            // Annotations that come and go.
            let wantCallouts = model.pickRoutes
            let hasCallouts = map.annotations.contains { $0 === callout13 }
            if wantCallouts && !hasCallouts { map.addAnnotations([callout13, callout12]) }
            if !wantCallouts && hasCallouts { map.removeAnnotations([callout13, callout12]) }
            let wantBus = model.showsBusStop
            let hasBus = map.annotations.contains { $0 === busStop }
            if wantBus && !hasBus { map.addAnnotation(busStop) }
            if !wantBus && hasBus { map.removeAnnotation(busStop) }
            let folded = model.mapFolded
            // On Home's dark window her face is drawn over the map, where the board puts it.
            let wantWalker = !folded && model.mapPreset != .homeC
            let hasWalker = map.annotations.contains { $0 === walker }
            if wantWalker && !hasWalker { map.addAnnotation(walker) }
            if !wantWalker && hasWalker { map.removeAnnotation(walker) }
            // At her door the glass's own overlay carries her face and the faces beside it (1.2), so
            // the map's marker fades out under it rather than doubling it.
            if let v = map.view(for: walker) {
                let shown: CGFloat = model.mapPreset == .door ? 0 : 1
                // It leaves a beat after the overlay arrives, so there's never a moment with no face.
                if v.alpha != shown { UIView.animate(withDuration: 0.15, delay: shown == 0 ? 0.25 : 0) { v.alpha = shown } }
            }
            let doorNow = model.lastStretch && model.progress >= 0.999
            // Open places show on her own map (Home, planning, walking), never on a viewer's map,
            // and fade at the moment she arrives.
            // On Home's small card the chips are drawn over the map where the board puts them.
            // Commute's walk sheet map shows only the two ways home (10.1).
            let wantPlaces = !folded && !doorNow && !model.isMomView && model.mapPreset != .homeCard && model.mapPreset != .homeC
                && !(Route.walk == .commute && model.mapPreset == .pick) && !model.venueShown
                // The commute's own screens (C1 to C3) show no open places, as their frames don't.
                && !commuteMap
            setPlaces(visible: wantPlaces)
            let pinOffset = model.busPinOffset ?? (model.mapPreset == .pick ? CGPoint(x: 34.4, y: 19) : CGPoint(x: 39, y: 35))
            if let pin = map.view(for: busStop) { pin.centerOffset = pinOffset }
            // The stop's name beside its pin; on the commute's own screens (C1, C2) the stop is the
            // chip itself, its bus badge on the stop.
            let walkTools: WalkModel.Tools = (model as? WalkModel).map { $0.commute ? $0.tools : WalkModel.Tools.none } ?? WalkModel.Tools.none
            let commuteChrome = walkTools != WalkModel.Tools.none
            // Home's mint pill keeps its house away from her route: leading on the bus and at the stop,
            // trailing off her way and on foot.
            let houseLeading = walkTools == .commuteBus || walkTools == .commuteStop
            if lastCommuteChrome != commuteChrome || (commuteChrome && lastHouseLeading != houseLeading) {
                // Home's mint pill and the stop chip are different views: ask MapKit for them again.
                if lastCommuteChrome != commuteChrome,
                   map.annotations.contains(where: { $0 === stopName }) { map.removeAnnotation(stopName) }
                lastCommuteChrome = commuteChrome
                lastHouseLeading = houseLeading
                if map.annotations.contains(where: { $0 === home }) { map.removeAnnotation(home); map.addAnnotation(home) }
            }
            let chipStop = walkTools == .commuteBus || walkTools == .commuteStop
            let wantStopName = (wantBus && model.stopLabel != nil) || chipStop
            let hasStopName = map.annotations.contains { $0 === stopName }
            if wantStopName && !hasStopName { map.addAnnotation(stopName) }
            if !wantStopName && hasStopName { map.removeAnnotation(stopName) }
            if let v = map.view(for: stopName) {
                if chipStop {
                    v.centerOffset = Self.stopChipOffset(walkTools)
                } else if let o = model.stopLabel {
                    v.centerOffset = CGPoint(x: pinOffset.x + o.x, y: pinOffset.y + o.y)
                }
            }
            // At her door her own face marks home, so the house pin steps aside.
            let atDoor = model.lastStretch && model.progress >= 0.999
            // With Home privacy on, a viewer sees an area, not her door (18.4).
            let wantArea = model.homeArea && !folded
            let hasArea = map.annotations.contains { $0 === area }
            if wantArea && !hasArea { map.addAnnotation(area) }
            if !wantArea && hasArea { map.removeAnnotation(area) }
            let wantHome = model.mapPreset != .homeCard && model.mapPreset != .homeC && !folded && !atDoor && !model.homeArea
            let hasHome = map.annotations.contains { $0 === home }
            if wantHome && !hasHome { map.addAnnotation(home) }
            if !wantHome && hasHome { map.removeAnnotation(home) }

            // Chips are made for the map they're on; a new framing remakes them.
            let chipsRight = model.mapPreset == .arrival
            if chipsRight != chipSideRight {
                chipSideRight = chipsRight
                if placesShown { map.removeAnnotations(places); map.addAnnotations(places) }
            }
            // Home (B1) lights her door with a porch light and labels it below, and lights the open
            // places; the walk's own pins come back once she starts.
            let b1 = model.mapPreset.isB1
            if b1 != b1Style {
                b1Style = b1
                if placesShown { map.removeAnnotations(places); map.addAnnotations(places) }
                if map.annotations.contains(where: { $0 === home }) { map.removeAnnotation(home); map.addAnnotation(home) }
            }
            let wantStation = Route.walk == .tokyo && !folded
            let hasStation = map.annotations.contains { $0 === station }
            if wantStation && !hasStation { map.addAnnotation(station) }
            if !wantStation && hasStation { map.removeAnnotation(station) }
            // Tokyo's other Safety Stations, on her own map while she walks.
            let wantKobans = wantStation && !model.isMomView && !model.mapPreset.isB1
            let hasKobans = kobans.first.map { k in map.annotations.contains { $0 === k } } ?? false
            if wantKobans && !hasKobans { map.addAnnotations(kobans) }
            if !wantKobans && hasKobans { map.removeAnnotations(kobans) }
            // N1: the bar, under her pin.
            let wantVenue = model.venueShown && !folded
            let hasVenue = map.annotations.contains { $0 === venue }
            if wantVenue && !hasVenue { map.addAnnotation(venue) }
            if !wantVenue && hasVenue { map.removeAnnotation(venue) }
            let size = map.bounds.size
            let preset = model.mapFolded ? MapPreset.card : model.mapPreset
            // On the walking map her pin sits in the middle of the clear band between the top card
            // and the sheet; other framings keep the board's anchors.
            let clear = preset == .walking || preset == .walkingLate || preset.isB1 ? clearSpace : nil
            if size.width > 10, preset != fittedPreset || size != fittedSize || model.startShift != fittedLift {
                let animate = fittedPreset != nil && fittedSize == size
                fittedPreset = preset
                fittedSize = size
                fittedLift = model.startShift
                fittedClear = clear
                recentreWork?.cancel()
                fit(preset, animated: animate)
            } else if size.width > 10, !Self.same(clear, fittedClear) {
                // The card or the sheet changed height. If her pin is still clear, nothing moves;
                // otherwise the map moves with the sheet's spring. A height that's still settling
                // arrives several times; only the last one moves the map.
                fittedClear = clear
                recentreWork?.cancel()
                if abs(shift(preset, clear) - appliedShift) >= 0.5 {
                    let work = DispatchWorkItem { [weak self] in
                        guard let self, self.fittedPreset == preset else { return }
                        self.fit(preset, animated: false, recentre: true)
                    }
                    recentreWork = work
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05, execute: work)
                }
            }
        }

        /// Frames the map so her point lands on the board's face and home on the board's door. When an
        /// edge would cover her pin, both anchors move together so it sits in the middle of the clear
        /// band (same scale and turn).
        private func fit(_ preset: MapPreset, animated: Bool, recentre: Bool = false) {
            guard let map else { return }
            // The commute's own framings (C1, C1b, C2 and D4) come straight from their frames.
            let framing = preset == .start ? (model as? WalkModel)?.commuteFraming : nil
            let anchors = framing ?? preset.anchors
            let a = anchors.a, b = anchors.b
            var sA = anchors.sa, sB = anchors.sb
            // C1, C2: the start framing rises with the taller sheet.
            if preset == .start && framing == nil {
                let m = model.startShift
                sA.x += m.x; sA.y += m.y; sB.x += m.x; sB.y += m.y
            }
            // C3 keeps her pin low, where its frame puts it, rather than in the middle of the clear band.
            let lift = (model as? WalkModel).map { $0.commute && $0.tools == WalkModel.Tools.commuteFoot } == true ? 0 : shift(preset, fittedClear)
            appliedShift = lift
            sA.y += lift
            sB.y += lift
            let mA = MKMapPoint(a), mB = MKMapPoint(b)
            let vm = CGVector(dx: mB.x - mA.x, dy: mB.y - mA.y)
            let vs = CGVector(dx: sB.x - sA.x, dy: sB.y - sA.y)
            let angleMap: Double = atan2(Double(vm.dy), Double(vm.dx))
            let angleScreen: Double = atan2(Double(vs.dy), Double(vs.dx))
            let heading: Double = (angleMap - angleScreen) * 180 / Double.pi
            let screenLength: Double = hypot(Double(vs.dx), Double(vs.dy))
            let scale: Double = screenLength / hypot(Double(vm.dx), Double(vm.dy)) // screen points per map point
            // The map point at the view's centre.
            let cx = Double(map.bounds.midX), cy = Double(map.bounds.midY)
            let dx: Double = (cx - Double(sA.x)) / scale
            let dy: Double = (cy - Double(sA.y)) / scale
            let h: Double = heading * Double.pi / 180
            let px: Double = mA.x + dx * cos(h) - dy * sin(h)
            let py: Double = mA.y + dx * sin(h) + dy * cos(h)
            let center = MKMapPoint(x: px, y: py)
            let old = map.camera.copy() as! MKMapCamera
            var distance: CLLocationDistance = 1500
            let camera = MKMapCamera(lookingAtCenter: center.coordinate, fromDistance: distance, pitch: 0, heading: heading)
            map.camera = camera
            // Measure and correct the distance until the two anchors sit the right way apart.
            for _ in 0..<4 {
                let pA = map.convert(a, toPointTo: map), pB = map.convert(b, toPointTo: map)
                let got: Double = hypot(Double(pB.x - pA.x), Double(pB.y - pA.y))
                guard got > 1 else { break }
                distance *= got / screenLength
                map.camera = MKMapCamera(lookingAtCenter: center.coordinate, fromDistance: distance, pitch: 0, heading: heading)
            }
            // MapKit centres the camera inside the safe area, and its projection isn't exactly ours:
            // measure where the anchors landed, correct the turn, then shift by the first anchor's error.
            var head = heading
            var centre = center.coordinate
            for _ in 0..<3 {
                let pA = map.convert(a, toPointTo: map), pB = map.convert(b, toPointTo: map)
                var turn = atan2(Double(pB.y - pA.y), Double(pB.x - pA.x)) - angleScreen
                while turn > Double.pi { turn -= 2 * Double.pi }
                while turn < -Double.pi { turn += 2 * Double.pi }
                head += turn * 180 / Double.pi
                map.camera = MKMapCamera(lookingAtCenter: centre, fromDistance: distance, pitch: 0, heading: head)
                let qA = map.convert(a, toPointTo: map)
                let cNow = map.convert(centre, toPointTo: map)
                let target = CGPoint(x: cNow.x + (qA.x - sA.x), y: cNow.y + (qA.y - sA.y))
                centre = map.convert(target, toCoordinateFrom: map)
                map.camera = MKMapCamera(lookingAtCenter: centre, fromDistance: distance, pitch: 0, heading: head)
                let rA = map.convert(a, toPointTo: map)
                if hypot(Double(rA.x - sA.x), Double(rA.y - sA.y)) < 0.5 { break }
            }
            let final = MKMapCamera(lookingAtCenter: centre, fromDistance: distance, pitch: 0, heading: head)
            if recentre {
                // The sheet's spring: 0.35 s, a little bounce (Motion.sheet).
                map.camera = old
                UIView.animate(springDuration: 0.35, bounce: 0.1, initialSpringVelocity: 0, delay: 0,
                               options: [.beginFromCurrentState, .allowUserInteraction], animations: {
                    map.camera = final
                    self.updateStrokeScale()
                }, completion: { [weak self] _ in
                    self?.hideClippedChips()
                })
            } else if animated {
                map.camera = old
                BeatLog.shared.write("event camera start \(preset)")
                UIView.animate(withDuration: Motion.camera, delay: 0, options: [.curveEaseInOut, .beginFromCurrentState], animations: {
                    map.camera = final
                    self.updateStrokeScale()
                }, completion: { [weak self] _ in
                    BeatLog.shared.write("event camera end \(preset)")
                    self?.hideClippedChips(); self?.model.cameraSettled()
                })
                // Mom lands 0.65 s after the camera starts, Lia 80 ms after her. Both timers start
                // now, so a busy moment after Mom's landing can't push Lia back.
                let t0 = DispatchTime.now()
                DispatchQueue.main.asyncAfter(deadline: t0 + 0.65) { [weak self] in self?.model.faceLands(0) }
                DispatchQueue.main.asyncAfter(deadline: t0 + 0.73) { [weak self] in self?.model.faceLands(1) }
            } else {
                map.camera = final
                updateStrokeScale()
                hideClippedChips()
            }
        }

        // MARK: Lines

        // The route always runs from her pin to home; no walked trail is drawn. Its layers (glow,
        // casing, line, and the dotted last stretch) each have one renderer over the whole route,
        // so moving her pin redraws them in place instead of swapping overlays.
        private var aheadOverlays: [MKPolyline] = []
        private var aheadRenderers: [String: RouteAheadRenderer] = [:]
        private var staticOverlays: [MKOverlay] = []
        private var lastStatic = ""

        private func rebuildLines(force: Bool) {
            guard let map else { return }
            if aheadOverlays.isEmpty && !model.mapFolded {
                aheadOverlays = ["line", "dots"].map { line($0, Route.points) }
                // Routes draw above MapKit's street names, so no lettering crosses them.
                map.addOverlays(aheadOverlays, level: .aboveLabels)
            }
            let ct = commuteTools
            let commuteKey = commuteMap ? "\(ct) \(ct == WalkModel.Tools.commuteFoot ? String(format: "%.4f", model.progress) : "")" : ""
            let key = "\(model.pickRoutes) \(model.mapFolded) \(model.showsRoute) \(model.routeQuiet) \(model.offWayLine) \(Route.walk) \(commuteKey)"
            if key != lastStatic || force {
                lastStatic = key
                map.removeOverlays(staticOverlays)
                var add: [MKPolyline] = []
                if model.pickRoutes { add.append(line("alt", Route.alternative)) }
                if commuteMap && !model.mapFolded {
                    // Her commute as the frames draw it: the bus behind her faded and dashed, the bus
                    // ahead solid transit blue (on the bus), her usual way faint (off it), and her walk
                    // a dotted mint line to her door, drawn last so it sits on top.
                    switch ct {
                    case .commuteBus:
                        add.append(line("cBusBehind", [Route.onBus, Route.busBehindOnBus]))
                        add.append(line("cBusAhead", [Route.onBus, Route.start]))
                        add.append(line("cWalk", Route.commutePoints))
                    case .commuteOff:
                        add.append(line("cUsual", [Route.onBus] + Route.commutePoints))
                        add.append(line("cWalk", Route.offWayHome))
                    case .commuteStop:
                        add.append(line("cBusBehind", [Route.start, Route.busBehindAtStop]))
                        add.append(line("cWalk", Route.commutePoints))
                    default:
                        // On foot (C3): from her to her door.
                        add.append(line("cWalk", Route.slice(model.progress, 1)))
                    }
                } else {
                    // On the bus, her usual way starts where she is: up Central Park West to the stop.
                    if model.routeQuiet && Route.walk == .commute && !model.mapFolded { add.append(line("bus", [Route.onBus, Route.start])) }
                    // Off her usual way, the way home from Columbus and W 70th (MC1b on Mom's map).
                    if model.offWayLine && !model.mapFolded { add.append(line("offway", Route.offWayHome)) }
                }
                if model.mapFolded && model.showsRoute { add.append(line("past", Route.points)) }
                staticOverlays = add
                map.addOverlays(add, level: .aboveLabels)
            }
            updateAhead()
        }

        private var lastNoSignal = false

        /// A mode started from Home walks its own streets (Night out on Broadway, Commute from the
        /// W 74 St stop, Traveling in Tokyo): the route, the places, home and the pins move to them.
        private func rebuildForWalk() {
            guard let map else { return }
            walkShown = Route.walk
            reveal.stop()
            map.removeOverlays(aheadOverlays + staticOverlays)
            aheadOverlays = []; aheadRenderers = [:]; staticOverlays = []; lastStatic = ""
            if placesShown { map.removeAnnotations(places); placesShown = false }
            places = Route.places.map { p in
                let a = MKPointAnnotation(); a.coordinate = p.coordinate; a.title = p.name; return a
            }
            home.coordinate = Route.home
            startDot.coordinate = Route.start; doorDot.coordinate = Route.home
            busStop.coordinate = Route.start; venue.coordinate = Route.start; stopName.coordinate = Route.start
            area.coordinate = ArrivalArea.center
            walker.coordinate = model.walkerOverride ?? Route.coordinate(at: model.progress)
            lastProgress = model.progress
            fittedPreset = nil
            rebuildLines(force: true)
        }

        private func drawRoute() {
            let still = Launch.reduceMotion || UIAccessibility.isReduceMotionEnabled
            let renderers = Array(aheadRenderers.values)
            guard !renderers.isEmpty else { pendingReveal = true; return }
            pendingReveal = false
            let full: CGFloat = model.routeQuiet ? 0.35 : 1
            if still {
                for r in renderers { r.reveal = 1; r.alpha = 0; r.setNeedsDisplay() }
                reveal.run(duration: 0.3, spring: false) { v in
                    for r in renderers { r.alpha = CGFloat(v) * full; r.setNeedsDisplay() }
                }
            } else {
                for r in renderers { r.alpha = 1; r.reveal = 0; r.invalidatePath() }
                reveal.run(duration: 0.6, spring: true) { v in
                    for r in renderers { r.reveal = v; r.invalidatePath() }
                }
            }
        }

        private static func same(_ a: ClosedRange<CGFloat>?, _ b: ClosedRange<CGFloat>?) -> Bool {
            switch (a, b) {
            case (nil, nil): return true
            case let (x?, y?): return abs(x.lowerBound - y.lowerBound) < 0.5 && abs(x.upperBound - y.upperBound) < 0.5
            default: return false
            }
        }

        /// The commute's own screens (C1, C1b, C2, C3 and D4) draw their own lines.
        private var commuteTools: WalkModel.Tools {
            guard let w = model as? WalkModel, w.commute else { return WalkModel.Tools.none }
            return w.tools
        }
        private var commuteMap: Bool {
            let t = commuteTools
            return t == .commuteBus || t == .commuteOff || t == .commuteStop || t == .commuteFoot
        }

        private func updateAhead() {
            let on = model.showsRoute && !model.mapFolded && !commuteMap
            let p = model.progress
            let noSignal = model.noSignal
            for (name, r) in aheadRenderers {
                // The kit draws the route ahead as one solid line, the last stretch included.
                let visible = on && name == "line"
                // Quiet mode on the bus: the route ahead at 35 % (C1).
                let alpha: CGFloat = model.routeQuiet ? 0.35 : 1
                if name == "line" && r.alpha != alpha && !reveal.isRunning { r.alpha = alpha; r.setNeedsDisplay() }
                if name == "line" && noSignal != lastNoSignal {
                    // No signal: the route ahead dashes 4/6 at 60 %.
                    let accent = UIColor(model.theme.midnight ? Ink.midAccent : Ink.periwinkle)
                    r.strokeColor = noSignal ? accent.withAlphaComponent(0.6) : accent
                    // No signal: the kit's stale route, 6 pt dashed 4/6 at 60 % with round caps, which
                    // board 10.3 draws as a chain of beads.
                    r.lineWidth = 6
                    r.lineDashPattern = noSignal ? [4, 6] : nil
                    r.lineCap = .round
                    r.setNeedsDisplay()
                }
                r.set(from: p, visible: visible)
            }
            lastNoSignal = noSignal
        }

        /// The map's points per map point at its current (or just-set) camera, measured along a
        /// 100 pt line through the centre, so a rotated camera can't skew it (the visible map rect
        /// of a turned map is its bounding box, which is wider than the screen).
        private func pointsPerMapPoint() -> Double {
            guard let map, map.bounds.width > 0 else { return 0 }
            let c = CGPoint(x: map.bounds.midX, y: map.bounds.midY)
            let a = MKMapPoint(map.convert(c, toCoordinateFrom: map))
            let b = MKMapPoint(map.convert(CGPoint(x: c.x + 100, y: c.y), toCoordinateFrom: map))
            let d = hypot(b.x - a.x, b.y - a.y)
            return d > 0 ? 100 / d : 0
        }

        /// Tells every route renderer the map's scale and redraws it, so strokes stay exact in points.
        func updateStrokeScale() {
            guard let map else { return }
            let ppm = pointsPerMapPoint()
            guard ppm > 0 else { return }
            for o in map.overlays {
                guard let r = map.renderer(for: o) as? (MKOverlayPathRenderer & ScreenStroked) else { continue }
                if abs(r.pointsPerMapPoint - ppm) > ppm * 1e-6 {
                    r.pointsPerMapPoint = ppm
                    r.setNeedsDisplay()
                }
            }
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            updateStrokeScale()
        }

        func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView]) {
            if views.contains(where: { v in places.contains { $0 === v.annotation } }) {
                DispatchQueue.main.async { [weak self] in self?.hideClippedChips() }
            }
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            let night = model.theme.midnight
            if let poly = overlay as? MKPolygon {
                let r = MKPolygonRenderer(polygon: poly)
                if poly.title == "modewash" {
                    r.fillColor = model.modeWash ?? .clear
                    return r
                }
                if poly.title == "wash" {
                    r.fillColor = night ? UIColor(Ink.midGround).withAlphaComponent(0.18) : UIColor(red: 0xEE / 255, green: 0xF0 / 255, blue: 0xF8 / 255, alpha: 0.42)
                } else {
                    r.fillColor = night ? UIColor(red: 0.10, green: 0.16, blue: 0.16, alpha: 1) : UIColor(red: 229 / 255, green: 243 / 255, blue: 224 / 255, alpha: 1)
                }
                return r
            }
            guard let l = overlay as? MKPolyline else { return MKOverlayRenderer(overlay: overlay) }
            let accent = UIColor(night ? Ink.midAccent : Ink.periwinkle)
            let casing = night ? UIColor(Ink.midGround).withAlphaComponent(0.7) : UIColor.white
            let name = l.title ?? ""
            _ = casing
            if ["line", "dots"].contains(name) {
                let r = RouteAheadRenderer(route: l)
                r.pointsPerMapPoint = pointsPerMapPoint()
                switch name {
                case "line":
                    r.strokeColor = model.noSignal ? accent.withAlphaComponent(0.6) : accent
                    r.lineWidth = 6
                    if model.noSignal { r.lineDashPattern = [4, 6] }
                    lastNoSignal = model.noSignal
                default: r.strokeColor = accent.withAlphaComponent(0.55); r.lineWidth = 4; r.lineDashPattern = [0.1, 8]
                }
                r.lineCap = .round
                r.lineJoin = .round
                aheadRenderers[name] = r
                let on = model.showsRoute && !model.mapFolded
                r.alpha = model.routeQuiet ? 0.35 : 1
                r.set(from: model.progress, visible: on && name == "line")
                if pendingReveal && aheadRenderers.count == 2 {
                    r.reveal = 0
                    DispatchQueue.main.async { [weak self] in self?.drawRoute() }
                }
                return r
            }
            let r = ScreenPolylineRenderer(polyline: l)
            r.pointsPerMapPoint = pointsPerMapPoint()
            switch name {
            case "cWalk":
                // Her walk: a dotted mint line, 5 pt dots 10 pt apart.
                r.strokeColor = UIColor(night ? Color(0x5FD3A8) : Color(0x1F8A6A)); r.lineWidth = 5; r.lineDashPattern = [0.01, 10]
            case "cBusAhead":
                r.strokeColor = UIColor(night ? Color(0x8DB4FF) : Color(0x2F6FDB)); r.lineWidth = 6
            case "cBusBehind":
                r.strokeColor = UIColor(night ? Color(0x8DB4FF) : Color(0x2F6FDB)).withAlphaComponent(0.45); r.lineWidth = 5
                r.lineDashPattern = [8, 8]
            case "cUsual":
                // Her usual way, faint, once she has left it (C1b): butt ends, mitred corners.
                r.strokeColor = UIColor(Color(0x5972C3)).withAlphaComponent(0.35); r.lineWidth = 2.87
                r.lineCap = .butt; r.lineJoin = .miter
                return r
            case "bus":
                // Her usual way, faint, like the route ahead on the bus.
                r.strokeColor = accent.withAlphaComponent(0.35); r.lineWidth = 6; r.lineCap = .round; r.lineJoin = .round
            case "offway":
                r.strokeColor = accent; r.lineWidth = 6; r.lineCap = .round; r.lineJoin = .round
            case "past":
                // Tonight's walk, in a quiet past style: no pins, nothing live.
                r.strokeColor = UIColor(Color(0x6B7290)).withAlphaComponent(0.6); r.lineWidth = 2
            case "alt":
                // Planning: the other way, dashed 2/6 at 40 %.
                r.strokeColor = UIColor(Ink.periwinkle).withAlphaComponent(0.4); r.lineWidth = 4
                r.lineDashPattern = [2, 6]
            default: break
            }
            r.lineCap = .round
            r.lineJoin = .round
            return r
        }

        // MARK: Annotations

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard let a = annotation as? MKPointAnnotation else { return nil }
            if a === walker {
                let v = Hosted(annotation: a, size: CGSize(width: 260, height: 220), label: a.title ?? "",
                               content: AnyView(WalkerMarker(model: model)))
                v.zPriority = .max
                return v
            }
            if a === home && model.mapPreset.isB1 {
                let v = Hosted(annotation: a, size: CGSize(width: 280, height: 280), label: model.homeLabel ?? "Home",
                               content: AnyView(B1HomeMarker(label: model.homeLabel ?? "Home", theme: model.theme, side: b1HomeSide)))
                v.zPriority = .min
                return v
            }
            if a === venue {
                // Its card sits under her pin, centred 61 pt below it (N1).
                let v = Hosted(annotation: a, size: CGSize(width: 260, height: 60), anchor: CGPoint(x: 0.5, y: -31.0 / 60),
                               label: "Dakota Bar, you're here, open till 2 AM", content: AnyView(VenueChip()))
                v.zPriority = .min
                return v
            }
            if kobans.contains(where: { $0 === a }) {
                let v = Hosted(annotation: a, size: CGSize(width: 28, height: 28), label: "Safety Station",
                               content: AnyView(KobanMarker(behind: a.title == "koban-behind")))
                v.zPriority = .min
                return v
            }
            if a === station {
                let v = Hosted(annotation: a, size: CGSize(width: 140, height: 20), anchor: CGPoint(x: -18 / 140, y: 0.5),
                               label: "Ebisu Station", content: AnyView(StationLabel(name: "Ebisu Sta.")))
                v.zPriority = .min
                return v
            }
            if a === home, let walk = model as? WalkModel, walk.commute, walk.tools != WalkModel.Tools.none {
                // The commute's home is a mint glass pill (C1 to C3). The house sits away from her route:
                // leading on the bus and at the stop, trailing off the bus and on foot.
                let leading = walk.tools == .commuteBus || walk.tools == .commuteStop
                return Hosted(annotation: a, size: CGSize(width: 124, height: 46),
                              anchor: CGPoint(x: leading ? 32 / 124 : 92 / 124, y: 0.5),
                              label: "Home", content: AnyView(CommuteHomePin(houseLeading: leading)))
            }
            if a === home {
                return Hosted(annotation: a, size: CGSize(width: 160, height: 40), anchor: CGPoint(x: 20 / 160, y: 0.5),
                              label: model.homeLabel ?? "Home", content: AnyView(HomeMarkerHost(model: model).padding(.leading, 2).frame(width: 160, height: 40, alignment: .leading)))
            }
            if a === area {
                let v = Hosted(annotation: a, size: ArrivalArea.size, anchor: ArrivalArea.anchor,
                               label: "Approximate arrival area", content: AnyView(ArrivalArea()))
                v.zPriority = .min
                return v
            }
            if a === callout13 || a === callout12 {
                let busy = a === callout13
                // Wide enough for "Fewer open places" on one line.
                return Hosted(annotation: a, size: CGSize(width: 140, height: 51), anchor: CGPoint(x: 0.5, y: 0.5), label: a.title ?? "",
                              content: AnyView(RouteCallout(time: busy ? "13 min" : Route.altTime, note: busy ? "Busier" : "Fewer open places", selected: busy)))
            }
            if a === stopName {
                let onWalk = (model as? WalkModel).map { $0.commute && $0.tools != WalkModel.Tools.none } ?? false
                let v = Hosted(annotation: a, size: CGSize(width: onWalk ? 105 : 90, height: onWalk ? 34 : 26), label: "W 74 St",
                               content: onWalk ? AnyView(CommuteStopChip(name: "W 74 St", midnight: model.theme.midnight))
                                               : AnyView(StopNameChip(name: "W 74 St")))
                if onWalk {
                    v.centerOffset = Self.stopChipOffset((model as? WalkModel)?.tools)
                    return v
                }
                let pin = model.busPinOffset ?? (model.mapPreset == .pick ? CGPoint(x: 34.4, y: 19) : CGPoint(x: 39, y: 35))
                let o = model.stopLabel ?? .zero
                v.centerOffset = CGPoint(x: pin.x + o.x, y: pin.y + o.y)
                return v
            }
            if a === busStop {
                let v = Hosted(annotation: a, size: CGSize(width: 40, height: 40), label: "Bus stop", content: AnyView(BusStopPin()))
                // Beside her face, so nothing clips her ring (10.1, 10.2); the modes place it themselves.
                v.centerOffset = model.busPinOffset ?? (model.mapPreset == .pick ? CGPoint(x: 34.4, y: 19) : CGPoint(x: 39, y: 35))
                return v
            }
            if a === startDot || a === doorDot {
                let door = a === doorDot
                let v = Hosted(annotation: a, size: CGSize(width: 16, height: 16), label: door ? "Home" : "Start",
                               content: AnyView(KeepsakeDot(door: door)))
                v.isAccessibilityElement = false   // the card's words say where the walk began and ended
                return v
            }
            let name = a.title ?? ""
            if model.mapPreset.isB1 {
                // B1: only open places, each lit warm, the chip opening to the right of its place.
                let label = name
                let left = b1ChipSide[name] == .left
                let v = Hosted(annotation: a, size: CGSize(width: 240, height: 96), anchor: CGPoint(x: (left ? 192 : 48) / 240, y: 0.5),
                               label: Route.isHelpPoint(name) ? name : "\(name), open now",
                               content: AnyView(B1PlaceChip(label: label, open: !Route.isHelpPoint(name),
                                                            store: Route.places.first { $0.name == name }?.store ?? false,
                                                            theme: model.theme, left: left)))
                v.isHidden = b1Hidden.contains(name)
                return v
            }
            if model.mapPreset == .arrival {
                // The final approach runs near the left edge: chips open to the right of their place.
                return Hosted(annotation: a, size: CGSize(width: 166, height: 28), anchor: CGPoint(x: 0, y: 0.5),
                              label: "\(name), open now", content: AnyView(PlaceChipHost(name: name, model: model).frame(width: 150, alignment: .leading).padding(.leading, 16)))
            }
            return Hosted(annotation: a, size: CGSize(width: 166, height: 28), anchor: CGPoint(x: 1, y: 0.5),
                          label: "\(name), open now", content: AnyView(PlaceChipHost(name: name, model: model).frame(width: 150, alignment: .trailing).padding(.trailing, 16)))
        }
    }
}

/// Draws the route from her pin (`from`, a share of the route) to home. Moving her pin only
/// rebuilds this path, so the line never flickers.
/// MapKit widens overlay strokes like roads as the map zooms in, and draws them into tiles at fixed
/// zoom levels that are then scaled to the map's real zoom, so a stroke's on-screen width drifts
/// with zoom (about 2.85x at street level, about 0.55x on Mom's whole-route map). These renderers
/// stroke in map points worked out from the map's own points-per-map-point, which the map sets
/// whenever its camera lands, so routes draw at the kit's widths in screen points at any zoom.
protocol ScreenStroked: AnyObject { var pointsPerMapPoint: Double { get set } }

private func strokeInScreenPoints(_ r: MKOverlayPathRenderer & ScreenStroked, _ context: CGContext, _ zoomScale: MKZoomScale) {
    let s = r.pointsPerMapPoint > 0 ? CGFloat(r.pointsPerMapPoint) : zoomScale
    context.setLineWidth(r.lineWidth / s)
    if let d = r.lineDashPattern, !d.isEmpty {
        context.setLineDash(phase: r.lineDashPhase / s, lengths: d.map { CGFloat($0.doubleValue) / s })
    }
}

/// A polyline stroked at its kit width in screen points.
final class ScreenPolylineRenderer: MKPolylineRenderer, ScreenStroked {
    var pointsPerMapPoint: Double = 0
    override func applyStrokeProperties(to context: CGContext, atZoomScale zoomScale: MKZoomScale) {
        super.applyStrokeProperties(to: context, atZoomScale: zoomScale)
        strokeInScreenPoints(self, context, zoomScale)
    }
}

final class RouteAheadRenderer: MKOverlayPathRenderer, ScreenStroked {
    var pointsPerMapPoint: Double = 0
    override func applyStrokeProperties(to context: CGContext, atZoomScale zoomScale: MKZoomScale) {
        super.applyStrokeProperties(to: context, atZoomScale: zoomScale)
        strokeInScreenPoints(self, context, zoomScale)
    }

    private(set) var from: Double = -1
    private var visible = true
    /// How much of the route ahead is drawn, from her pin: 1 is all the way to her door.
    var reveal: Double = 1

    init(route: MKPolyline) { super.init(overlay: route) }

    func set(from: Double, visible: Bool) {
        guard from != self.from || visible != self.visible else { return }
        self.from = from
        self.visible = visible
        invalidatePath()
    }

    override func createPath() {
        guard visible, from < 0.9995, reveal > 0.001 else { path = nil; return }
        let start = max(0, from)
        let coords = Route.slice(start, reveal >= 1 ? 1 : start + (1 - start) * reveal)
        guard coords.count > 1 else { path = nil; return }
        let p = CGMutablePath()
        for (i, c) in coords.enumerated() {
            let pt = point(for: MKMapPoint(c))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        path = p
    }
}

/// An MKMapView that reports layout changes, so the camera can be fitted to its new size.
final class StageMapView: MKMapView {
    var onLayout: (() -> Void)?
    private var lastSize: CGSize = .zero
    override func layoutSubviews() {
        super.layoutSubviews()
        if bounds.size != lastSize { lastSize = bounds.size; onLayout?() }
    }
}

/// A SwiftUI view in an annotation, pinned at `anchor` (a unit point in the view).
final class Hosted: MKAnnotationView {
    private let host: UIHostingController<AnyView>

    init(annotation: MKAnnotation?, size: CGSize, anchor: CGPoint = CGPoint(x: 0.5, y: 0.5), label: String, content: AnyView) {
        host = UIHostingController(rootView: content)
        super.init(annotation: annotation, reuseIdentifier: nil)
        host.view.backgroundColor = .clear
        host.view.isUserInteractionEnabled = false
        host.view.frame = CGRect(origin: .zero, size: size)
        host.sizingOptions = []
        addSubview(host.view)
        frame = CGRect(origin: .zero, size: size)
        centerOffset = CGPoint(x: (0.5 - anchor.x) * size.width, y: (0.5 - anchor.y) * size.height)
        collisionMode = .none
        displayPriority = .required
        canShowCallout = false
        isAccessibilityElement = true
        accessibilityLabel = label
        host.view.accessibilityElementsHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }
}

// MARK: - Map furniture, drawn as on the boards

/// Her face on the route, the halo behind it, Mom and Lia beside her, and Mom's words.
struct WalkerMarker: View {
    var model: any MapDriving

    var body: some View {
        let mom = model.isMomView
        let idle = model.mapPreset == .pick || model.mapPreset == .homeCard
        // Stages are read here, in the body, so a change redraws the marker.
        let stages = ["mom": model.face("mom"), "lia": model.liaLeaving ? FaceStage.left : model.face("lia")]
        let circle = model.circle
        let liaLeaving = model.liaLeaving
        let still = Launch.reduceMotion || UIAccessibility.isReduceMotionEnabled
        // On Home her dot stands in for her face until Mom and Lia land beside her (B1, M3).
        let dot = model.mapPreset.isB1 && stages["mom"] != .landed && stages["lia"] != .landed
        ZStack {
            walkerBody(mom: mom, idle: idle, stages: stages, circle: circle, liaLeaving: liaLeaving, still: still)
                .opacity(model.mapPreset.isB1 && dot ? 0 : 1)
            // On the commute, a label over her pin: On the bus (C1), Off the bus (C2, D4).
            if let label = (model as? WalkModel)?.commutePinLabel {
                CommutePinLabel(text: label, midnight: model.theme.midnight)
                    .offset(y: -46)
                    .transition(.opacity)
            }
            if model.mapPreset.isB1 {
                B1Dot(midnight: model.theme.midnight)
                    .offset(x: model.mapPreset == .homeB1Back ? -40 : 0, y: model.mapPreset == .homeB1Back ? 8 : 0)
                    .opacity(dot ? 1 : 0)
                    .scaleEffect(dot || still ? 1 : 0.7)
            }
        }
        .animation(still ? .easeOut(duration: 0.2) : Motion.land, value: dot)
        .frame(width: 260, height: 220)
        .animation(Motion.text, value: model.wordsOnMap)
    }

    @ViewBuilder private func walkerBody(mom: Bool, idle: Bool, stages: [String: FaceStage], circle: [String],
                                         liaLeaving: Bool, still: Bool) -> some View {
        ZStack {
            // Each mode's halo: mint for Commute, rose for Night out, lilac in Tokyo.
            let lilac = Route.walk == .tokyo && !mom
            if model.haloMint || model.haloRose || lilac || (mom && model.walkerPhoto != "mei") || model.mapPreset == .homeCard {
                let glow = model.haloMint ? Color(0x2FB489, 0.42) : (model.haloRose ? Color(0xF29BBB, 0.56)
                    : (lilac ? Color(0x9B74C0, 0.42) : Ink.periwinkle.opacity(0.18)))
                // Rose is wider: 136 pt at 56 % (16.1); the others are 112 pt.
                let d: CGFloat = model.haloRose ? 136 : 112
                Circle()
                    .fill(RadialGradient(colors: [glow, .clear], center: .center, startRadius: 0, endRadius: d / 2))
                    .frame(width: d, height: d)
            }
            if model.showsCompanions && !mom {
                // Mom and Lia, a 28 pt stack at the top left of her pin. They land with a spring
                // and at her door lift 12 pt and fade. Never grey.
                ForEach(["mom", "lia"], id: \.self) { who in
                    if circle.contains(who) || (who == "lia" && liaLeaving) {
                        let stage = stages[who] ?? .landed
                        let x: CGFloat = who == "mom" ? -51.3 : -31.3
                        Face(name: who, size: 24, ring: 2, shadow: false)
                            .figmaShadow(Color(0x10183F, 0.18), y: 2, blur: 6)
                            .scaleEffect(stage == .away && !still ? 0.6 : 1)
                            .offset(x: x, y: -31.3 + (still ? 0 : (stage == .away ? 18 : (stage == .left ? -12 : 0))))
                            .opacity(stage == .landed ? 1 : 0)
                            // Lia follows Mom by 80 ms as they land and 60 ms as they lift. The stagger is
                            // in the animation itself, so a busy main thread can't squeeze it.
                            .animation(stage == .left
                                       ? .easeOut(duration: Launch.slowLift ? 4 : 0.3).delay(who == "lia" ? 0.06 : 0)
                                       : Motion.land.delay(who == "lia" && stage == .landed ? 0.08 : 0), value: stage)
                            .zIndex(who == "lia" ? 1 : 0)
                    }
                }
            }
            WalkerPin(photo: model.walkerPhoto, idle: idle, noSignal: model.noSignal)
                .animation(.spring(duration: 0.45), value: idle)
                .animation(Motion.text, value: model.noSignal)
            if model.wordsOnMap {
                WordsBubble()
                    .offset(x: -96 + 68, y: -94 + 20.5)
                    .transition(.textBlock)
            }
        }
        .frame(width: 260, height: 220)
        .animation(Motion.text, value: model.wordsOnMap)
    }
}

/// Mom's words beside her face for about four seconds.
struct WordsBubble: View {
    var body: some View {
        Text("I'm with you 💜")
            .textStyle(.bodyMedium, Ink.navy)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 13)
            .frame(height: 41)
            .glass(Corners(tl: 14, tr: 14, br: 4, bl: 14), fill: Color.white.opacity(0.9))
    }
}

struct HomeMarkerHost: View {
    var model: any MapDriving
    var body: some View { HomeMarkerKit(label: model.homeLabel, theme: model.theme) }
}

struct PlaceChipHost: View {
    var name: String
    var model: any MapDriving
    var body: some View {
        PlaceChipKit(name: name, theme: model.theme, store: Route.places.first { $0.name == name }?.store ?? false)
    }
}

struct HomeMarker: View {
    var model: any MapDriving

    var body: some View {
        let night = model.theme.midnight
        if let label = model.homeLabel {
            HStack(spacing: 8) {
                Circle().fill(.white).frame(width: 26, height: 26)
                    .overlay(Icon(name: .house, size: 16, color: Ink.navy, cut: .white, filled: true, lineWidth: 1.5))
                Text(label).textStyle(.meta, .white).fixedSize()
            }
            .padding(.leading, 4)
            .padding(.trailing, 14)
            .frame(height: 34)
            .background(Capsule().fill(Ink.navy))
            .markerShadow()
        } else {
            Circle()
                .fill(night ? Ink.midAccent : Ink.navy)
                .frame(width: 34, height: 34)
                .overlay(Icon(name: .house, size: 18, color: night ? Ink.midGround : .white, cut: night ? Ink.midAccent : Ink.navy, filled: true, lineWidth: 1.5))
                .overlay(Circle().strokeBorder(night ? Ink.midGround : .white, lineWidth: 2.5).padding(-2.5))
                .markerShadow()
        }
    }
}

struct PlaceChip: View {
    var name: String
    var model: any MapDriving

    var body: some View {
        let night = model.theme.midnight
        HStack(spacing: 6) {
            Circle().fill(night ? Color(0x163A33) : Ink.placeDisc).frame(width: 20, height: 20)
                .overlay(Icon(name: .fork, size: 15, color: night ? Color(0x7FE0C4) : Ink.placeInk, lineWidth: 1.5))
            Text(name).textStyle(.meta, night ? Ink.midText : Ink.navy).fixedSize()
        }
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(Capsule().fill(night ? Color(0x1A2238, 0.9) : .white))
        .markerShadow()
    }
}

struct RouteCallout: View {
    var time: String
    var note: String
    var selected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(time).textStyle(.pillTitle, selected ? .white : Ink.navy)
            Text(note).textStyle(.meta, selected ? Color.white.opacity(0.8) : Ink.meta)
        }
        .fixedSize()
        .padding(.horizontal, 12)
        .frame(height: 51)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(selected ? Ink.navy : .white))
        .markerShadow()
    }
}

struct KeepsakeDot: View {
    var door: Bool
    var body: some View {
        Circle()
            .fill(door ? Ink.love : .white)
            .frame(width: door ? 11 : 10, height: door ? 11 : 10)
            .overlay {
                if door { Circle().strokeBorder(.white, lineWidth: 2.5).padding(-2.5) }
                else { Circle().strokeBorder(Color(0x8C7CF0, 0.6), lineWidth: 2) }
            }
    }
}

/// The bus-stop pin where a commute walk begins: the Home pin's navy disc with a bus.
struct BusStopPin: View {
    var body: some View {
        Circle().fill(Ink.navy).frame(width: 34, height: 34)
            .overlay(Image(systemName: "bus.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white))
            .overlay(Circle().strokeBorder(.white, lineWidth: 2.5).padding(-2.5))
            .markerShadow()
    }
}

/// A place as its icon only (Home's small map card).
struct PlaceDot: View {
    var model: any MapDriving
    var body: some View {
        Circle().fill(.white).frame(width: 28, height: 28)
            .overlay(Circle().fill(Ink.placeDisc).frame(width: 20, height: 20)
                .overlay(Icon(name: .fork, size: 15, color: Ink.placeInk, lineWidth: 1.5)))
            .markerShadow()
    }
}

// MARK: - Home B1's map pieces

/// Her location before a walk: a plain blue dot with a soft halo, never her face (B1).
struct B1Dot: View {
    var midnight = false
    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color(0x5D72D6, midnight ? 0.42 : 0.30), Color(0x5D72D6, 0)], center: .center,
                                     startRadius: 0, endRadius: 48))
                .frame(width: 96, height: 96)
            Circle().fill(Color(0x4D61B4)).frame(width: 24, height: 24)
                .padding(4)
                .background(Circle().fill(.white))
                .shadow(color: Color(0x10183F, 0.28), radius: 3, y: 2)
        }
        .accessibilityHidden(true)
    }
}

/// Her door on Home: the house pin with a warm porch light, its label below ("Home · 13 min").
struct B1HomeMarker: View {
    var label: String
    var theme: Theme = .day
    var side: B1Side = .below

    @ViewBuilder private var homeLabel: some View {
        let lines = label.split(separator: "\n").map(String.init)
        VStack(alignment: .leading, spacing: 0) {
            Text(lines.first ?? label).textStyle(.homeLabelTitle, Ink.navy).fixedSize()
            if lines.count > 1 {
                Text(lines[1]).textStyle(.homeLabelMinutes, Color(0x6B7290)).fixedSize()
            }
        }
        .padding(.horizontal, 13).padding(.vertical, 7)
    }

    var body: some View {
        let night = theme.midnight
        ZStack {
            Circle()
                .fill(RadialGradient(stops: [.init(color: Color(0xFFB062, night ? 0.60 : 0.66), location: 0),
                                             .init(color: Color(0xFFC27E, night ? 0.30 : 0.34), location: 0.4),
                                             .init(color: Color(0xFFC98A, 0), location: 1)],
                                     center: .center, startRadius: 0, endRadius: 140))
                .frame(width: 280, height: 280)
            Circle()
                .fill(RadialGradient(colors: [Color(0xFFF4E4, 0.95), Color(0xFFF1DC, 0)], center: .center, startRadius: 0, endRadius: 42))
                .frame(width: 84, height: 84)
                .offset(y: -6)
            Circle().fill(.white).frame(width: 36, height: 36)
                .overlay(Circle().fill(Ink.navy).frame(width: 32, height: 32))
                .overlay(Icon(name: Route.walk == .tokyo ? .suitcase : .house, size: 18, color: .white, cut: Ink.navy,
                              filled: true, lineWidth: 1.45))
                .markerShadow()
            // The porch light stays brightest at Midnight: home keeps its white label (B1 6). The
            // label sits 6 pt off the house, on whichever side the map has room for: "Home", then
            // the minutes on a second line.
            homeLabel
                .glass(RoundedRectangle(cornerRadius: 14, style: .continuous), fill: Color.white.opacity(0.78))
                .padding(side.edge, side == .below || side == .above ? 164 : 164)
                .frame(width: 280, height: 280, alignment: side.alignment)
        }
        .frame(width: 280, height: 280)
        .accessibilityHidden(true)
    }
}

/// An open place on Home, lit warm: "The Gin Mill · open". Help points carry no "open".
struct B1PlaceChip: View {
    var label: String
    /// Open late: "Open" follows the name in green. Help points carry none.
    var open = true
    var store = false
    var theme: Theme = .day
    /// The chip opens to the left of its place when the right has no room.
    var left = false

    var body: some View {
        let night = theme.midnight
        let disc = Circle().fill(Color(0xFFC98A)).frame(width: 20, height: 20)
            .overlay(Icon(name: store ? .store : .fork, size: 12, color: Color(0x5A3410), lineWidth: 1.3))
        let text = Text("\(Text(label))\(Text(open ? " Open" : "").foregroundStyle(night ? Color(0x7FD9B0) : Color(0x1A8565)))")
            .textStyle(.chipLabel, night ? Ink.midText : Ink.navy).fixedSize()
        ZStack(alignment: left ? .trailing : .leading) {
            Circle()
                .fill(RadialGradient(colors: [Color(0xFFD9A8, night ? 0.35 : 0.50), Color(0xFFD9A8, 0)], center: .center,
                                     startRadius: 0, endRadius: 48))
                .frame(width: 96, height: 96)
            HStack(spacing: 6) {
                if left { text; disc } else { disc; text }
            }
            .padding(.leading, left ? 12 : 4).padding(.trailing, left ? 4 : 12)
            .frame(height: 28)
            .glass(Capsule(), fill: night ? Color(0x1A2238, 0.88) : Color.white.opacity(0.8))
            .offset(x: left ? -34 : 34)
        }
        .frame(width: 240, height: 96, alignment: left ? .trailing : .leading)
        .accessibilityHidden(true)
    }
}

/// A station's name on Tokyo's map, with a white outline so it reads on any tile.
struct StationLabel: View {
    var name: String
    var body: some View {
        HStack(spacing: 4) {
            Icon(name: .train, size: 14, color: Ink.body, filled: true, lineWidth: 1.2)
            Text(name).textStyle(.chipLabel, Ink.body)
                .shadow(color: .white, radius: 0, x: 1, y: 0).shadow(color: .white, radius: 0, x: -1, y: 0)
                .shadow(color: .white, radius: 0, x: 0, y: 1).shadow(color: .white, radius: 0, x: 0, y: -1)
        }
        .frame(width: 140, height: 20, alignment: .leading)
        .accessibilityHidden(true)
    }
}

/// Steps a value from 0 to 1 once per screen frame: on a spring (response 0.6 s, damping 0.9,
/// the sheet's feel stretched to about 600 ms), or linearly for a crossfade.
final class RouteReveal: NSObject {
    private var link: CADisplayLink?
    private var began: CFTimeInterval = 0
    private var duration = 0.6
    private var spring = true
    private var step: ((Double) -> Void)?

    func run(duration: Double, spring: Bool, step: @escaping (Double) -> Void) {
        stop()
        self.duration = duration
        self.spring = spring
        self.step = step
        began = CACurrentMediaTime()
        step(0)
        let l = CADisplayLink(target: self, selector: #selector(tick))
        l.add(to: .main, forMode: .common)
        link = l
    }

    var isRunning: Bool { link != nil }

    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func tick() {
        let t = CACurrentMediaTime() - began
        if t >= duration {
            step?(1)
            stop()
            return
        }
        step?(spring ? Self.spring(t) : t / duration)
    }

    static func spring(_ t: Double) -> Double {
        let zeta = 0.9, w = 2 * Double.pi / 0.6
        let wd = w * (1 - zeta * zeta).squareRoot()
        let x = 1 - exp(-zeta * w * t) * (cos(wd * t) + zeta * w / wd * sin(wd * t))
        return min(1, max(0, x))
    }
}

/// Where a label sits beside its marker on Home.
enum B1Side: Equatable {
    case below, right, left, above

    var edge: Edge.Set {
        switch self {
        case .below: return .top
        case .right: return .leading
        case .left: return .trailing
        case .above: return .bottom
        }
    }

    var alignment: Alignment {
        switch self {
        case .below: return .top
        case .right: return .leading
        case .left: return .trailing
        case .above: return .bottom
        }
    }
}

/// A stop's name beside its bus pin: "W 74 St" (C1, C1b, C2).
struct StopNameChip: View {
    var name: String
    var body: some View {
        Text(name).textStyle(.stopName, Ink.navy).fixedSize()
            .padding(.horizontal, 11).frame(height: 26)
            .background(Capsule().fill(Color.white.opacity(0.9)))
            .frame(width: 90, height: 26)
            .accessibilityHidden(true)
    }
}

private extension TextStyle {
    static let homeLabelTitle = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
    static let homeLabelMinutes = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
    static let stopName = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
}

extension MapDriving {
    var soraMode: SoraMode { .nightwalk }
    var modeWash: UIColor? { nil }
}
