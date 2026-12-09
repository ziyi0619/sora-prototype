import SwiftUI
import MapKit
import UIKit

/// Tonight's route on UIKit's map view.
/// It can hide 3D buildings and landmarks (`showsBuildings = false`), and its line renderers can
/// trim along their length (`strokeStart`, `strokeEnd`), so the walked part fades and the arrival
/// trim runs smoothly without rebuilding the line.
struct RouteMap: UIViewRepresentable {
    var path: WalkPath = Route.mei
    var progress: Double
    var trim: Double
    var ended: Bool
    /// Show the walker as her photo (a friend's walk) instead of the "you" dot.
    var walkerPhoto: String?
    var walkerName = "You"

    func makeCoordinator() -> Coordinator {
        Coordinator(path: path, walkerPhoto: walkerPhoto, walkerName: walkerName)
    }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView(frame: .zero)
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
        map.isRotateEnabled = false
        map.overrideUserInterfaceStyle = .light
        map.delegate = context.coordinator
        map.camera = MKMapCamera(lookingAtCenter: path.cameraCenter,
                                 fromDistance: path.cameraDistance,
                                 pitch: 0,
                                 heading: path.cameraHeading)
        context.coordinator.install(on: map)
        context.coordinator.update(progress: progress, trim: trim, ended: ended)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        context.coordinator.update(progress: progress, trim: trim, ended: ended)
    }

    @MainActor
    final class Coordinator: NSObject, MKMapViewDelegate {
        private let path: WalkPath
        private let walkerPhoto: String?
        private let walkerName: String
        // One polyline per look; the renderers trim them.
        private let walked: MKPolyline
        private let casing: MKPolyline
        private let ahead: MKPolyline
        private var renderers: [String: MKPolylineRenderer] = [:]

        private let walker = MKPointAnnotation()
        private let home = MKPointAnnotation()
        private var places: [MKPointAnnotation] = []
        private weak var walkerView: MKAnnotationView?

        private var progress = 0.0
        private var trim = 0.0
        private var ended = false

        init(path: WalkPath, walkerPhoto: String?, walkerName: String) {
            self.path = path
            self.walkerPhoto = walkerPhoto
            self.walkerName = walkerName
            walked = Coordinator.line("walked", path)
            casing = Coordinator.line("casing", path)
            ahead = Coordinator.line("ahead", path)
            super.init()
        }

        private static func line(_ name: String, _ path: WalkPath) -> MKPolyline {
            var points = path.points
            let line = MKPolyline(coordinates: &points, count: points.count)
            line.title = name
            return line
        }

        func install(on map: MKMapView) {
            var block = Route.museumBlock
            let museum = MKPolygon(coordinates: &block, count: block.count)
            museum.title = "museum"
            map.addOverlay(museum, level: .aboveRoads)
            map.addOverlays([walked, casing, ahead], level: .aboveRoads)
            home.coordinate = path.home
            home.title = "Home"
            places = path.places.map { place in
                let pin = MKPointAnnotation()
                pin.coordinate = place.coordinate
                pin.title = place.name
                return pin
            }
            walker.coordinate = path.coordinate(at: 0)
            walker.title = walkerName
            map.addAnnotations(places + [home, walker])
        }

        func update(progress: Double, trim: Double, ended: Bool) {
            let moved = progress != self.progress
            let changed = moved || trim != self.trim || ended != self.ended
            self.progress = progress
            self.trim = trim
            self.ended = ended
            if moved { walker.coordinate = path.coordinate(at: progress) }
            walkerView?.isHidden = ended
            if walkerPhoto == nil {
                let heading = (path.bearing(at: progress) - path.cameraHeading) * .pi / 180
                walkerView?.transform = CGAffineTransform(rotationAngle: heading)
            }
            if changed { applyStrokes() }
        }

        private func applyStrokes() {
            let start = CGFloat(ended ? 1 : progress)
            for name in ["casing", "ahead"] {
                guard let r = renderers[name] else { continue }
                r.strokeStart = start
                r.strokeEnd = 1
                r.setNeedsDisplay()
            }
            if let r = renderers["walked"] {
                // The part behind her, faded. At the door it trims away from the start to home.
                r.strokeStart = CGFloat(trim)
                r.strokeEnd = CGFloat(ended ? 1 : progress)
                r.setNeedsDisplay()
            }
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let block = overlay as? MKPolygon {
                let r = MKPolygonRenderer(polygon: block)
                r.fillColor = UIColor(red: 229 / 255, green: 243 / 255, blue: 224 / 255, alpha: 1) // the map's park green
                r.strokeColor = .clear
                return r
            }
            guard let line = overlay as? MKPolyline else { return MKOverlayRenderer(overlay: overlay) }
            let r = MKPolylineRenderer(polyline: line)
            r.lineCap = .round
            r.lineJoin = .round
            switch line.title {
            case "casing":
                r.strokeColor = .white
                r.lineWidth = 10
            case "ahead":
                r.strokeColor = UIColor(Palette.indigo)
                r.lineWidth = 6
            default:
                r.strokeColor = UIColor(Palette.indigo).withAlphaComponent(0.3)
                r.lineWidth = 6
            }
            renderers[line.title ?? ""] = r
            applyStrokes()
            return r
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard let pin = annotation as? MKPointAnnotation else { return nil }
            if pin === walker {
                let content = walkerPhoto.map { AnyView(PhotoPin(name: $0)) } ?? AnyView(WalkerDot(heading: 0))
                let view = HostedAnnotationView(annotation: pin, content: content,
                                                size: CGSize(width: 44, height: 44),
                                                label: walkerName)
                view.isHidden = ended
                walkerView = view
                return view
            }
            if pin === home {
                // The house circle sits on the point; the word Home hangs below it.
                return HostedAnnotationView(annotation: pin, content: AnyView(HomeMarker()),
                                            size: CGSize(width: 64, height: 52),
                                            anchor: CGPoint(x: 0.5, y: 14.0 / 52.0),
                                            label: "Home")
            }
            let name = pin.title ?? ""
            return HostedAnnotationView(annotation: pin,
                                        content: AnyView(PlaceLabel(name: name)
                                            .frame(width: 140, alignment: .leading)),
                                        size: CGSize(width: 140, height: 20),
                                        anchor: CGPoint(x: 3.0 / 140.0, y: 0.5),
                                        label: "\(name), open now")
        }
    }
}

/// An annotation view that shows a SwiftUI view, pinned at `anchor` (a unit point in the view).
final class HostedAnnotationView: MKAnnotationView {
    private let host: UIHostingController<AnyView>

    init(annotation: MKAnnotation?, content: AnyView, size: CGSize,
         anchor: CGPoint = CGPoint(x: 0.5, y: 0.5), label: String) {
        host = UIHostingController(rootView: content)
        super.init(annotation: annotation, reuseIdentifier: nil)
        host.view.backgroundColor = .clear
        host.view.isUserInteractionEnabled = false
        host.view.frame = CGRect(origin: .zero, size: size)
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
