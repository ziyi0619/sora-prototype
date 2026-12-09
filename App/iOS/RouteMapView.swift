import SwiftUI
import MapKit
import UIKit

/// Tonight's route on UIKit's map view.
/// It can hide 3D buildings and landmarks (`showsBuildings = false`), and its line renderers can
/// trim along their length (`strokeStart`, `strokeEnd`), so the walked part fades and the arrival
/// trim runs smoothly without rebuilding the line.
struct RouteMap: UIViewRepresentable {
    var progress: Double
    var trim: Double
    var ended: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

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
        map.camera = MKMapCamera(lookingAtCenter: Route.cameraCenter,
                                 fromDistance: Route.cameraDistance,
                                 pitch: 0,
                                 heading: Route.cameraHeading)
        context.coordinator.install(on: map)
        context.coordinator.update(progress: progress, trim: trim, ended: ended)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        context.coordinator.update(progress: progress, trim: trim, ended: ended)
    }

    @MainActor
    final class Coordinator: NSObject, MKMapViewDelegate {
        // One polyline per look; the renderers trim them.
        private let walked = Coordinator.line("walked")
        private let casing = Coordinator.line("casing")
        private let ahead = Coordinator.line("ahead")
        private var renderers: [String: MKPolylineRenderer] = [:]

        private let walker = MKPointAnnotation()
        private let home = MKPointAnnotation()
        private var places: [MKPointAnnotation] = []
        private weak var walkerView: MKAnnotationView?

        private var progress = 0.0
        private var trim = 0.0
        private var ended = false

        private static func line(_ name: String) -> MKPolyline {
            var points = Route.points
            let line = MKPolyline(coordinates: &points, count: points.count)
            line.title = name
            return line
        }

        func install(on map: MKMapView) {
            map.addOverlays([walked, casing, ahead], level: .aboveRoads)
            home.coordinate = Route.home
            home.title = "Home"
            places = Route.places.map { place in
                let pin = MKPointAnnotation()
                pin.coordinate = place.coordinate
                pin.title = place.name
                return pin
            }
            walker.coordinate = Route.coordinate(at: 0)
            walker.title = "Mei"
            map.addAnnotations(places + [home, walker])
        }

        func update(progress: Double, trim: Double, ended: Bool) {
            let moved = progress != self.progress
            let changed = moved || trim != self.trim || ended != self.ended
            self.progress = progress
            self.trim = trim
            self.ended = ended
            if moved { walker.coordinate = Route.coordinate(at: progress) }
            walkerView?.isHidden = ended
            let heading = (Route.bearing(at: progress) - Route.cameraHeading) * .pi / 180
            walkerView?.transform = CGAffineTransform(rotationAngle: heading)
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
                let view = HostedAnnotationView(annotation: pin, content: AnyView(WalkerDot(heading: 0)),
                                                size: CGSize(width: 44, height: 44))
                view.isHidden = ended
                walkerView = view
                return view
            }
            if pin === home {
                // The house circle sits on the point; the word Home hangs below it.
                return HostedAnnotationView(annotation: pin, content: AnyView(HomeMarker()),
                                            size: CGSize(width: 64, height: 52),
                                            anchor: CGPoint(x: 0.5, y: 14.0 / 52.0))
            }
            let name = pin.title ?? ""
            return HostedAnnotationView(annotation: pin,
                                        content: AnyView(PlaceLabel(name: name)
                                            .frame(width: 140, alignment: .leading)),
                                        size: CGSize(width: 140, height: 20),
                                        anchor: CGPoint(x: 3.0 / 140.0, y: 0.5))
        }
    }
}

/// An annotation view that shows a SwiftUI view, pinned at `anchor` (a unit point in the view).
final class HostedAnnotationView: MKAnnotationView {
    private let host: UIHostingController<AnyView>

    init(annotation: MKAnnotation?, content: AnyView, size: CGSize,
         anchor: CGPoint = CGPoint(x: 0.5, y: 0.5)) {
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
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }
}
