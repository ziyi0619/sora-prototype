import SwiftUI
import MapKit

// MARK: - Flow 14: a street light was out (14.5 and 14.6)

/// Where was the light out (14.5): a plain map on the block she's on, with no route. The pin stays
/// put at the top of the screen while she drags the map under it; the ring and the card follow the
/// nearest corner. Nothing is copied until she taps Continue to NYC 311, which copies the corner and,
/// in the prototype, only shows the 14.6 toast (`onDone`). No page opens.
struct StreetLightScreen: View {
    var onBack: () -> Void = {}
    var onDone: () -> Void
    /// For the demo: step the map to this corner, as if she had dragged it there.
    var demoCorner: Int? = nil

    @State private var position: MapCameraPosition = .region(StreetCorners.region(pinAt: StreetCorners.start))
    @State private var nearest = StreetCorners.startIndex
    @State private var copied = false

    /// The pin's tip on screen: the spot it marks.
    static let pinTip = CGPoint(x: 201, y: 347)

    var body: some View {
        ZStack(alignment: .top) {
            MapReader { proxy in
                Map(position: $position, interactionModes: [.pan, .zoom]) {
                    Annotation("", coordinate: StreetCorners.all[nearest].coordinate) {
                        CornerRing(halo: true)
                    }
                }
                .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll, showsTraffic: false))
                .onMapCameraChange(frequency: .continuous) { _ in
                    // The spot under the pin's tip decides the nearest corner.
                    if let spot = proxy.convert(Self.pinTip, from: .local) {
                        let n = StreetCorners.nearest(to: spot)
                        if n != nearest { withAnimation(.easeOut(duration: 0.15)) { nearest = n } }
                    }
                }
                // A tap moves that spot under the pin.
                .onTapGesture { point in
                    guard let tapped = proxy.convert(point, from: .local),
                          let pin = proxy.convert(Self.pinTip, from: .local),
                          let center = proxy.convert(CGPoint(x: 201, y: 437), from: .local) else { return }
                    let target = CLLocationCoordinate2D(latitude: tapped.latitude + (center.latitude - pin.latitude),
                                                        longitude: tapped.longitude + (center.longitude - pin.longitude))
                    withAnimation(.easeInOut(duration: 0.3)) {
                        position = .region(MKCoordinateRegion(center: target, latitudinalMeters: StreetCorners.spanMeters.height,
                                                              longitudinalMeters: StreetCorners.spanMeters.width))
                    }
                }
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)

            SpotPin()
                .position(x: 201, y: 318)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityElement()
                .accessibilityLabel("Pin at \(StreetCorners.all[nearest].name)")
                .accessibilityHint("Swipe up or down to step to the next corner.")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: step(to: nearest + 1)
                    case .decrement: step(to: nearest - 1)
                    @unknown default: break
                    }
                }

            topControls
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                HStack {
                    Spacer()
                    Button { step(to: StreetCorners.startIndex) } label: {
                        Icon(name: .locate, size: 20, color: Ink.navy, filled: true, lineWidth: 1.6)
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.tint(Color.white.opacity(0.45)).interactive(), in: Circle())
                    .accessibilityLabel("Back to where you are")
                    .padding(.trailing, 16)
                }
                .padding(.bottom, 16)
                spotSheet
            }
            .ignoresSafeArea()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(0xEEF0F4))
        .ignoresSafeArea()
        .environment(\.colorScheme, .light)
        .onChange(of: demoCorner) { _, corner in
            if let corner { step(to: corner) }
        }
    }

    private var topControls: some View {
        HStack(spacing: 8) {
            Button(action: onBack) {
                Icon(name: .chevron, size: 20, color: Ink.navy, lineWidth: 1.8)
                    .rotationEffect(.degrees(180))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.tint(Color.white.opacity(0.45)).interactive(), in: Circle())
            .accessibilityLabel("Back")
            Button { PrototypeNote.show() } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Ink.navy)
                    Text("Search a street").textStyle(.rowTitle, Ink.body)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 17)
                .frame(height: 44)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.tint(Color.white.opacity(0.45)).interactive(), in: Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.top, 58)
        .ignoresSafeArea()
    }

    // The spot sheet: the question, how to answer it, the corner under the pin, and Continue.
    private var spotSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color(0x1B2A5E, 0.20)).frame(width: 36, height: 5)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            Text("Where was the light out?").textStyle(.title.sized(22, 28), Ink.navy)
                .padding(.top, 20)
                .accessibilityAddTraits(.isHeader)
            Text("Drag the map to put the pin on the light.").textStyle(.cardLineMedium, Ink.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
            HStack(alignment: .top, spacing: 8) {
                CornerRing(halo: false).frame(width: 20, height: 20).padding(.top, 21)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Continue copies only this corner").textStyle(.spotLabel, Ink.meta)
                    Text(StreetCorners.all[nearest].name).textStyle(.rowTitle, Ink.navy)
                        .contentTransition(.opacity)
                    Text("Paste it in 311 and say which light.").textStyle(.metaTight, Ink.meta)
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, 2)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white))
            .accessibilityElement(children: .combine)
            .padding(.top, 16)
            PrimaryButton(title: "Continue to NYC 311", height: 54, hint: "Copies the corner. Submit the report in 311.") {
                continueTo311()
            }
            .environment(\.kitSurface, .inSheet)
            .padding(.top, 16)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 16)
        .glassEffect(.regular.tint(Color.white.opacity(0.82)), in: SheetShape())
        .padding(.horizontal, 16)
        .padding(.bottom, 20)
    }

    private func step(to index: Int) {
        let i = min(max(index, 0), StreetCorners.all.count - 1)
        withAnimation(.easeInOut(duration: 0.4)) {
            position = .region(StreetCorners.region(pinAt: StreetCorners.all[i].coordinate))
            nearest = i
        }
    }

    /// SORA copies the nearest corner with a light haptic. The prototype opens no page.
    private func continueTo311() {
        guard !copied else { return }
        copied = true
        #if os(iOS)
        UIPasteboard.general.string = StreetCorners.all[nearest].name
        #endif
        Haptic.tick()
        UIAccessibility.post(notification: .announcement, argument: "Corner copied")
        onDone()
    }
}

private extension TextStyle {
    static let spotLabel = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let cardLineMedium = TextStyle(manrope: false, weight: .medium, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let toastStrong = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
}

/// The corners along Amsterdam Ave on tonight's map (from the walk's own corners), nearest first.
enum StreetCorners {
    struct Corner { let name: String; let coordinate: CLLocationCoordinate2D }

    static let all: [Corner] = {
        let streets = ["W 72nd St", "W 73rd St", "W 74th St", "W 75th St", "W 76th St", "W 77th St", "W 78th St",
                       "W 79th St", "W 80th St", "W 81st St", "W 82nd St", "W 83rd St", "W 84th St"]
        return streets.enumerated().map { i, street in
            Corner(name: "Amsterdam Ave at \(street)", coordinate: Route.nightPoints[i])
        }
    }()

    /// She is on W 82nd St: the map opens with the pin just east of that corner.
    static let startIndex = 10
    static var start: CLLocationCoordinate2D {
        let c = all[startIndex].coordinate
        return .init(latitude: c.latitude + 0.00012, longitude: c.longitude + 0.00011)
    }

    /// About 1.3 m a point: the board's blocks.
    static let spanMeters = CGSize(width: 536, height: 1165)

    /// The region that puts `pin` under the pin's tip, 90 pt above the screen's middle.
    static func region(pinAt pin: CLLocationCoordinate2D) -> MKCoordinateRegion {
        let metersPerPoint = spanMeters.height / 874
        let south = (437 - StreetLightScreen.pinTip.y) * metersPerPoint / 111_000
        return MKCoordinateRegion(center: .init(latitude: pin.latitude - south, longitude: pin.longitude),
                                  latitudinalMeters: spanMeters.height, longitudinalMeters: spanMeters.width)
    }

    static func nearest(to spot: CLLocationCoordinate2D) -> Int {
        let k = cos(spot.latitude * .pi / 180)
        var best = 0
        var bestD = Double.infinity
        for (i, c) in all.enumerated() {
            let dy = c.coordinate.latitude - spot.latitude
            let dx = (c.coordinate.longitude - spot.longitude) * k
            let d = dx * dx + dy * dy
            if d < bestD { bestD = d; best = i }
        }
        return best
    }
}

/// The corner's ring: white with a navy edge, on a white halo on the map.
private struct CornerRing: View {
    var halo: Bool
    var body: some View {
        ZStack {
            if halo {
                Circle().fill(.white).frame(width: 26, height: 26)
                    .figmaShadow(Color(0x0B0D2E, 0.18), y: 2, blur: 6)
            }
            Circle().fill(.white).frame(width: halo ? 18 : 14, height: halo ? 18 : 14)
                .overlay(Circle().strokeBorder(Ink.navy, lineWidth: halo ? 4 : 3))
        }
        .accessibilityHidden(true)
    }
}

/// The spot pin, fixed over the map: a navy head with the street light, a stem and a tip.
private struct SpotPin: View {
    var body: some View {
        VStack(spacing: 0) {
            Circle().fill(Ink.navy).frame(width: 40, height: 40)
                .overlay(Circle().strokeBorder(.white, lineWidth: 3).padding(-3))
                .overlay(StreetLampGlyph(color: .white, size: 22))
                .floatShadow()
            Capsule().fill(Ink.navy).frame(width: 3, height: 20).padding(.top, -1)
            Circle().fill(Ink.navy).frame(width: 7, height: 7)
                .overlay(Circle().strokeBorder(.white, lineWidth: 1.5).padding(-1.5))
                .padding(.top, -1.5)
        }
        .frame(width: 40, height: 64.5, alignment: .top)
    }
}

/// The kit's street light glyph ("Icon / lamp", 20 pt grid): a post with its arm and the lamp,
/// 1.6 pt outline with round caps and joins, drawn from the kit's own path.
struct StreetLampGlyph: View {
    var color: Color
    var size: CGFloat = 20

    var body: some View {
        let k = size / 20
        Path { p in
            let o = CGPoint(x: 3.5417, y: 3.5417)
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: o.x + x, y: o.y + y) }
            p.move(to: pt(2.0833, 12.9167)); p.addLine(to: pt(2.0833, 2.9167))
            p.addCurve(to: pt(5.0, 0), control1: pt(2.0833, 1.3058), control2: pt(3.3892, 0))
            p.addLine(to: pt(6.6667, 0))
            p.move(to: pt(6.6667, 0)); p.addLine(to: pt(10.8333, 0)); p.addLine(to: pt(12.9167, 2.9167))
            p.addLine(to: pt(4.5833, 2.9167)); p.addLine(to: pt(6.6667, 0)); p.closeSubpath()
            p.move(to: pt(0, 12.9167)); p.addLine(to: pt(4.1667, 12.9167))
        }
        .applying(CGAffineTransform(scaleX: k, y: k))
        .stroke(color, style: StrokeStyle(lineWidth: 1.6 * k, lineCap: .round, lineJoin: .round))
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - 14.6 Opening NYC 311, street light

/// The 14.6 toast over Home safe: a check, Opening NYC 311, and Street light under it. The sheet
/// has dropped; in the app Safari would open after 2 s. The prototype shows only the toast.
struct StreetLightToastView: View {
    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(Color(0xE9EBF7)).frame(width: 28, height: 28)
                .overlay(Icon(name: .check, size: 16, color: Color(0x4558BF), lineWidth: 1.6))
            VStack(alignment: .leading, spacing: 0) {
                Text("Opening NYC 311").textStyle(.toastStrong, Ink.navy)
                Text("Street light").textStyle(.cardLineMedium, Ink.body)
            }
        }
        .padding(.leading, 9).padding(.trailing, 19)
        .frame(height: 56)
        .glassEffect(.regular.tint(Color.white.opacity(0.78)), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

/// Shows the 14.6 toast for 2 s over whatever screen is up. The app's root overlays
/// `StreetLightToastHost()` once; flows call `StreetLightToast.show()`.
@MainActor
@Observable
final class StreetLightToast {
    static let shared = StreetLightToast()
    var shown = false
    @ObservationIgnored private var hide: DispatchWorkItem?

    static func show() {
        let t = shared
        withAnimation(Motion.text) { t.shown = true }
        t.hide?.cancel()
        let w = DispatchWorkItem { withAnimation(Motion.text) { t.shown = false } }
        t.hide = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: w)
        UIAccessibility.post(notification: .announcement, argument: "Opening NYC 311, street light")
    }
}

struct StreetLightToastHost: View {
    var toast = StreetLightToast.shared
    var body: some View {
        ZStack {
            if toast.shown {
                StreetLightToastView()
                    .position(x: 201, y: 612)
                    .transition(.opacity)
            }
        }
        .frame(width: 402, height: 874)
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Demo

/// The street light demo's state: Home safe after a walk where she asked for help, the report
/// sheet (14.2), the map (14.5), then the toast (14.6).
@MainActor
@Observable
final class StreetLightModel {
    enum Phase { case homeSafe, map, toast }
    var phase: Phase = .homeSafe
    var corner: Int?
    let walk = WalkModel()
    let director = Director()

    func takeOver() { director.stop() }

    /// Home safe, as in flow 14's "report" demo.
    func prepare() {
        walk.helpRaised = true; walk.progress = 1; walk.arrival = .folded; walk.screen = .homeSafe
        walk.homeTextShown = true; walk.doorSheet = true; walk.momFace = .left; walk.liaFace = .left
    }

    func openMap(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.3)) { phase = .map }
    }

    func back(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.3)) { phase = .homeSafe }
    }

    /// Continue: the sheet drops in 300 ms, ease-in, and the toast holds 2 s.
    func done(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { phase = .toast; walk.report = .none }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.phase == .toast, !self.director.isRunning else { return }
            withAnimation(Motion.text) { self.phase = .homeSafe }
        }
    }
}

/// The demo's phone: Home safe with the report sheet, the street light map over it, and the toast.
struct StreetLightDemoHost: View {
    var model: StreetLightModel

    var body: some View {
        ZStack {
            WalkerScreen(model: model.walk)
                .simultaneousGesture(TapGesture().onEnded { model.takeOver() })
            if model.phase == .map {
                StreetLightScreen(onBack: { model.back() }, onDone: { model.done() }, demoCorner: model.corner)
                    .transition(.move(edge: .trailing))
                    .zIndex(2)
            }
            if model.phase == .toast {
                StreetLightToastView()
                    .position(x: 201, y: 612)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .zIndex(3)
            }
        }
    }
}

extension PhoneDemos {
    /// 14.2 with the street light row, 14.5 (dragged from W 82nd St to W 83rd St and back), then 14.6.
    static func streetlight(_ m: StreetLightModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        at(0) { d.time("10:44"); m.prepare() }
        at(0.8) { m.walk.openReport(fromUser: false) }
        shot(1.8, "14.2")
        at(2.6) { m.openMap(fromUser: false) }
        shot(3.8, "14.5")
        // The storyboard: the ring and card follow the nearest corner, then she settles on W 82nd St.
        at(4.6) { m.corner = StreetCorners.startIndex + 1 }
        at(5.8) { m.corner = StreetCorners.startIndex }
        at(7.0) { d.time("10:45"); m.done(fromUser: false) }
        shot(7.8, "14.6")
        at(9.4) { d.end() }
        return cues
    }
}
