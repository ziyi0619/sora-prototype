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

    typealias Anchors = (a: CLLocationCoordinate2D, sa: CGPoint, b: CLLocationCoordinate2D, sb: CGPoint)

    /// Two points of the map and where the board puts them, in points of the frame the map fills.
    var anchors: Anchors {
        switch Route.walk {
        case .commute: return commuteAnchors
        case .dating: return datingAnchors
        case .nightwalk: return nightAnchors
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
        }
    }
}

/// What the map shows. Mei's phone and Mom's phone both drive it.
@MainActor
protocol MapDriving: AnyObject {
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
}


extension MapDriving {
    /// Everything the map draws, in one value: the screen passes it to the map so a change redraws it.
    var mapSignature: String {
        "\(mapPreset) \(progress) \(routeDrawn) \(mapFolded) \(theme.midnight) \(pickRoutes) \(lastStretch) \(companionsLeft) \(facesLanded) \(wordsOnMap) \(showsRoute) \(showsBusStop) \(noSignal)"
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
            area.coordinate = ArrivalArea.center
            area.title = "Approximate arrival area"
            home.title = "Home"
            places = Route.places.map { p in
                let a = MKPointAnnotation(); a.coordinate = p.coordinate; a.title = p.name; return a
            }
            callout13.coordinate = Route.busyCallout; callout13.title = "13 min, busier"
            callout12.coordinate = Route.quietCallout; callout12.title = "\(Route.altTime), quiet stretch"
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
        func sync() {
            guard let map else { return }
            let theme = model.theme
            if lastTheme != theme {
                lastTheme = theme
                map.overrideUserInterfaceStyle = theme.midnight ? .dark : .light
                for o in map.overlays { (map.renderer(for: o) as? MKOverlayPathRenderer)?.setNeedsDisplay() }
                rebuildLines(force: true)
            }
            if model.progress != lastProgress {
                lastProgress = model.progress
                walker.coordinate = Route.coordinate(at: model.progress)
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
                && !(Route.walk == .commute && model.mapPreset == .pick)
            setPlaces(visible: wantPlaces)
            if let pin = map.view(for: busStop) {
                pin.centerOffset = model.mapPreset == .pick ? CGPoint(x: 34.4, y: 19) : CGPoint(x: 39, y: 35)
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
            let size = map.bounds.size
            let preset = model.mapFolded ? MapPreset.card : model.mapPreset
            // On the walking map her pin sits in the middle of the clear band between the top card
            // and the sheet; other framings keep the board's anchors.
            let clear = preset == .walking || preset == .walkingLate ? clearSpace : nil
            if size.width > 10, preset != fittedPreset || size != fittedSize {
                let animate = fittedPreset != nil && fittedSize == size
                fittedPreset = preset
                fittedSize = size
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
            let anchors = preset.anchors
            let a = anchors.a, b = anchors.b
            var sA = anchors.sa, sB = anchors.sb
            let lift = shift(preset, fittedClear)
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
            let key = "\(model.pickRoutes) \(model.mapFolded) \(model.showsRoute)"
            if key != lastStatic || force {
                lastStatic = key
                map.removeOverlays(staticOverlays)
                var add: [MKPolyline] = []
                if model.pickRoutes { add.append(line("alt", Route.alternative)) }
                if model.mapFolded && model.showsRoute { add.append(line("past", Route.points)) }
                staticOverlays = add
                map.addOverlays(add, level: .aboveLabels)
            }
            updateAhead()
        }

        private var lastNoSignal = false

        private static func same(_ a: ClosedRange<CGFloat>?, _ b: ClosedRange<CGFloat>?) -> Bool {
            switch (a, b) {
            case (nil, nil): return true
            case let (x?, y?): return abs(x.lowerBound - y.lowerBound) < 0.5 && abs(x.upperBound - y.upperBound) < 0.5
            default: return false
            }
        }

        private func updateAhead() {
            let on = model.showsRoute && !model.mapFolded
            let p = model.progress
            let noSignal = model.noSignal
            for (name, r) in aheadRenderers {
                // The kit draws the route ahead as one solid line, the last stretch included.
                let visible = on && name == "line"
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
                r.set(from: model.progress, visible: on && name == "line")
                return r
            }
            let r = ScreenPolylineRenderer(polyline: l)
            r.pointsPerMapPoint = pointsPerMapPoint()
            switch name {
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
                return Hosted(annotation: a, size: CGSize(width: 110, height: 51), anchor: CGPoint(x: 0.5, y: 0.5), label: a.title ?? "",
                              content: AnyView(RouteCallout(time: busy ? "13 min" : Route.altTime, note: busy ? "Busier" : "Quiet stretch", selected: busy)))
            }
            if a === busStop {
                let v = Hosted(annotation: a, size: CGSize(width: 40, height: 40), label: "Bus stop", content: AnyView(BusStopPin()))
                // Beside her face, so nothing clips her ring (10.1, 10.2).
                v.centerOffset = model.mapPreset == .pick ? CGPoint(x: 34.4, y: 19) : CGPoint(x: 39, y: 35)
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

    init(route: MKPolyline) { super.init(overlay: route) }

    func set(from: Double, visible: Bool) {
        guard from != self.from || visible != self.visible else { return }
        self.from = from
        self.visible = visible
        invalidatePath()
    }

    override func createPath() {
        guard visible, from < 0.9995 else { path = nil; return }
        let coords = Route.slice(max(0, from), 1)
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
        ZStack {
            if model.haloMint || model.haloRose || (mom && model.walkerPhoto != "mei") || model.mapPreset == .homeCard {
                let glow = model.haloMint ? Color(0x2FB489, 0.42) : (model.haloRose ? Color(0xF29BBB, 0.56) : Ink.periwinkle.opacity(0.18))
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
