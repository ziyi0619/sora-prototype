import SwiftUI

// Direction B, "Home in sight": a feasibility spike for its edge clock (board 574:2276).
// Launch with `-demo edge -edge <state> [-edgeShape explicit]`. States: full, half, empty, due,
// missed, sound, held, alert. Nothing here is wired into the walk yet: the full watch rebuild
// waits for Ziyi's pick.

/// The check-in clock on the screen's own edge: a 3.5 pt line 2.5 pt in from the display, starting
/// at a 12 o'clock tick and emptying clockwise. It's drawn on `ContainerRelativeShape`, so it takes
/// each watch's own corners; the sweep from 12 o'clock is a mask, because the shape's own path can't
/// be told where to start.
struct EdgeClock: View {
    enum Tint { case walking, night, commute, coral }

    /// What's left until the next check-in, 0 to 1, drawn clockwise from the tick.
    var fraction: Double
    var tint: Tint = .walking
    /// Due: the line thickens to 4 pt.
    var due = false
    /// Holding for help: the edge holds its walking state at 40 %.
    var held = false
    /// The display's corner radius, for the sweep's geometry only (the line itself follows the
    /// container shape).
    var cornerRadius: CGFloat = 50
    /// Draw the outline ourselves, as the display's own continuous corner, instead of on
    /// ContainerRelativeShape (which a watch app's window doesn't give a shape).
    var drawn = false

    var body: some View {
        GeometryReader { geo in
            let outline = ContainerRelativeShape().inset(by: 2.5)
            ZStack {
                if drawn {
                    let edge = TwelveOClockOutline(cornerRadius: cornerRadius, inset: 2.5)
                    edge.stroke(trackColor, lineWidth: 3.5)
                    if fraction > 0.0005 {
                        edge.trim(from: 0, to: min(fraction, 1))
                            .stroke(color, style: StrokeStyle(lineWidth: due ? 4 : 3.5, lineCap: .round))
                    }
                } else {
                    outline.stroke(trackColor, lineWidth: 3.5)
                    outline
                        .stroke(color, style: StrokeStyle(lineWidth: due ? 4 : 3.5, lineCap: .round))
                        .mask { Sweep(fraction: fraction, radius: cornerRadius - 2.5, inset: 2.5) }
                }
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(tickColor)
                    .frame(width: 2, height: 9)
                    .position(x: geo.size.width / 2, y: 4.5)
            }
            .opacity(held ? 0.4 : 1)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var color: Color {
        switch tint {
        case .walking: return Color(0x4F66BE)
        case .night: return Color(0x9FB0FF)
        case .commute: return Color(0x127A65)
        case .coral: return Color(0xC23D54)
        }
    }

    private var trackColor: Color { color.opacity(tint == .night ? 0.22 : 0.16) }

    private var tickColor: Color {
        switch tint {
        case .walking: return Color(0x1B2A5E, 0.85)
        case .night: return Color.white.opacity(0.85)
        case .commute: return Color(0x0F3D33, 0.85)
        case .coral: return Color(0x7E1A2D, 0.85)
        }
    }
}

/// The display's outline, drawn with Apple's continuous corner, starting at the top centre and
/// running clockwise, so `trim(from: 0, to: f)` draws f of it from the 12 o'clock tick with a round
/// end. `cornerRadius` is the display's own (measured from the Simulator's display mask: 51.5 pt on
/// 46 mm, 45.25 pt on 42 mm); the line runs `inset` in from it, concentric.
struct TwelveOClockOutline: Shape {
    var cornerRadius: CGFloat
    var inset: CGFloat = 2.5

    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: inset, dy: inset)
        let r = min(max(cornerRadius - inset, 0), min(box.width, box.height) / 2 / 1.52866483)
        let corners = [CGPoint(x: box.maxX, y: box.minY), CGPoint(x: box.maxX, y: box.maxY),
                       CGPoint(x: box.minX, y: box.maxY), CGPoint(x: box.minX, y: box.minY)]
        var p = Path()
        p.move(to: CGPoint(x: box.midX, y: box.minY))
        for (i, v) in corners.enumerated() {
            // A point of the top-right corner, relative to its vertex, turned a quarter clockwise per corner.
            func pt(_ a: CGFloat, _ b: CGFloat) -> CGPoint {
                var x = a * r, y = b * r
                for _ in 0..<i { (x, y) = (-y, x) }
                return CGPoint(x: v.x + x, y: v.y + y)
            }
            p.addLine(to: pt(-1.52866483, 0))
            p.addCurve(to: pt(-0.66993427, 0.06549600), control1: pt(-1.08849323, 0), control2: pt(-0.86840689, 0))
            p.addLine(to: pt(-0.63149399, 0.07491100))
            p.addCurve(to: pt(-0.07491100, 0.63149399), control1: pt(-0.37282392, 0.16905899), control2: pt(-0.16906013, 0.37282401))
            p.addLine(to: pt(-0.06549600, 0.66993427))
            p.addCurve(to: pt(0, 1.52866483), control1: pt(0, 0.86840701), control2: pt(0, 1.08849299))
        }
        p.addLine(to: CGPoint(x: box.midX, y: box.minY))
        return p
    }
}

/// The part of the screen swept clockwise from 12 o'clock to the point `fraction` of the way round
/// the display's outline, as a pie from the centre. The end angle comes from a rounded rectangle of
/// `radius`, so the time maps to the length of the outline, not to an angle.
struct Sweep: Shape {
    var fraction: Double
    var radius: CGFloat
    var inset: CGFloat

    var animatableData: Double {
        get { fraction }
        set { fraction = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let f = min(max(fraction, 0), 1)
        var p = Path()
        guard f > 0.0005 else { return p }
        guard f < 0.9995 else {
            p.addRect(rect.insetBy(dx: -40, dy: -40))
            return p
        }
        let outline = rect.insetBy(dx: inset, dy: inset)
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let end = Sweep.point(at: f, on: outline, radius: radius)
        let start = -CGFloat.pi / 2
        var sweep = atan2(end.y - c.y, end.x - c.x) - start
        while sweep <= 0 { sweep += 2 * .pi }
        let far = hypot(rect.width, rect.height)
        p.move(to: c)
        p.addArc(center: c, radius: far, startAngle: .radians(Double(start)), endAngle: .radians(Double(start + sweep)),
                 clockwise: false)
        p.closeSubpath()
        return p
    }

    /// The point `f` of the way round a rounded rectangle, clockwise from its top centre.
    static func point(at f: Double, on r: CGRect, radius: CGFloat) -> CGPoint {
        let rad = min(radius, r.width / 2, r.height / 2)
        let top = r.width - 2 * rad, side = r.height - 2 * rad, arc = CGFloat.pi / 2 * rad
        let total = 2 * (top + side) + 4 * arc
        var d = CGFloat(f) * total
        func corner(_ cx: CGFloat, _ cy: CGFloat, from a0: CGFloat) -> CGPoint {
            let a = a0 + d / rad
            return CGPoint(x: cx + rad * cos(a), y: cy + rad * sin(a))
        }
        if d <= top / 2 { return CGPoint(x: r.midX + d, y: r.minY) }
        d -= top / 2
        if d <= arc { return corner(r.maxX - rad, r.minY + rad, from: -.pi / 2) }
        d -= arc
        if d <= side { return CGPoint(x: r.maxX, y: r.minY + rad + d) }
        d -= side
        if d <= arc { return corner(r.maxX - rad, r.maxY - rad, from: 0) }
        d -= arc
        if d <= top { return CGPoint(x: r.maxX - rad - d, y: r.maxY) }
        d -= top
        if d <= arc { return corner(r.minX + rad, r.maxY - rad, from: .pi / 2) }
        d -= arc
        if d <= side { return CGPoint(x: r.minX, y: r.maxY - rad - d) }
        d -= side
        if d <= arc { return corner(r.minX + rad, r.minY + rad, from: .pi) }
        d -= arc
        return CGPoint(x: r.minX + rad + d, y: r.minY)
    }
}

/// The spike's screens: board B1 (walking), B2 (due), B3 (missed), B3b (sound), B5 (holding) and
/// B4 (alert sent, with 911 as the native top-trailing toolbar item).
struct EdgeSpike: View {
    enum Kind: String { case full, half, empty, due, missed, sound, held, alert }

    let state: Kind
    /// How the edge gets its shape: "system", ContainerRelativeShape as the app's window gives it;
    /// "inner", the screen's content names the display's shape with `containerShape` first;
    /// "drawn", the outline is drawn as the display's own continuous corner.
    let shapeMode: String

    init() {
        state = Kind(rawValue: UserDefaults.standard.string(forKey: "edge") ?? "full") ?? .full
        shapeMode = UserDefaults.standard.string(forKey: "edgeShape") ?? "system"
    }

    /// The display's corner, measured from the Simulator's display mask (a continuous corner).
    private func displayRadius(_ width: CGFloat) -> CGFloat { width < 200 ? 45.25 : 51.5 }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let s = geo.size.width / 208
                let screenView = screen(s: s, radius: displayRadius(geo.size.width))
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                if shapeMode == "inner" {
                    screenView.containerShape(RoundedRectangle(cornerRadius: displayRadius(geo.size.width), style: .continuous))
                } else {
                    screenView
                }
            }
            .ignoresSafeArea()
            .toolbar {
                if state == .alert {
                    // 911 is the native toolbar item, so watchOS places it and moves its own time.
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {} label: {
                            Text("911").font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(0x9E2238))
                        .accessibilityLabel("Call 911")
                    }
                }
            }
        }
    }

    private var coral: Bool { state == .missed || state == .sound || state == .alert }

    @ViewBuilder private func screen(s: CGFloat, radius: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: coral ? [Color(0xFBE4EC), Color(0xF7D7E2), Color(0xF2CBD9)]
                                         : [Color(0xD9D2FB), Color(0xCFD5FA), Color(0xC6CFF6)],
                           startPoint: .top, endPoint: .bottom)
            Circle()
                .fill(RadialGradient(colors: [Color.white.opacity(0.55), .clear], center: .center, startRadius: 0, endRadius: 146 * s))
                .frame(width: 291 * s, height: 291 * s)
                .position(x: (16.6 + 145.6) * s, y: (-76.2 + 145.6) * s)
            switch state {
            case .alert: alertSent(s: s)
            case .missed, .sound: missed(s: s)
            case .held: holding(s: s)
            case .due: due(s: s)
            default: walking(s: s)
            }
            if state != .alert {
                EdgeClock(fraction: fraction, tint: coral ? .coral : .walking, due: state == .due, held: state == .held,
                          cornerRadius: radius, drawn: shapeMode == "drawn")
            }
        }
    }

    private var fraction: Double {
        switch state {
        case .full, .sound: return 1
        case .half: return 0.5
        case .empty: return 0
        case .due: return 58 / 300
        case .missed: return 59 / 60
        case .held: return 0.5
        case .alert: return 0
        }
    }

    // MARK: B1 · walking: her face, one line with one turn, and the home disc

    private func walking(s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Icon(name: .moon, size: 16, color: Ink.periwinkle, filled: true, lineWidth: 1.17)
                .position(x: 24 * s, y: 25 * s)
            Text("8 min").font(.manrope(42 * s, extraBold: true)).foregroundStyle(Color(0x1B2A5E))
                .fixedSize()
                .offset(x: 15 * s, y: 26 * s)
            Text("home 10:42").font(.dmSans(15, .medium)).foregroundStyle(Color(0x3F4870))
                .fixedSize()
                .offset(x: 17 * s, y: 79 * s)
            Path { p in
                p.move(to: CGPoint(x: 102 * s, y: 146 * s))
                p.addLine(to: CGPoint(x: 154 * s, y: 146 * s))
                p.addQuadCurve(to: CGPoint(x: 168 * s, y: 132 * s), control: CGPoint(x: 168 * s, y: 146 * s))
                p.addLine(to: CGPoint(x: 168 * s, y: 70 * s))
            }
            .stroke(Ink.periwinkle, style: StrokeStyle(lineWidth: 6 * s, lineCap: .round, lineJoin: .round))
            Circle().fill(Ink.navy).frame(width: 36 * s, height: 36 * s)
                .overlay(Icon(name: .house, size: 18 * s, color: .white, cut: Ink.navy, filled: true, lineWidth: 1.45))
                .position(x: 168 * s, y: 70 * s)
            Circle()
                .fill(RadialGradient(colors: [Ink.periwinkle.opacity(0.35), .clear], center: .center, startRadius: 0, endRadius: 42 * s))
                .frame(width: 84 * s, height: 84 * s)
                .position(x: 102 * s, y: 146 * s)
            Face(name: "mom", size: 23 * s, ring: 2.5 * s, shadow: false).position(x: 30 * s, y: 146 * s)
            Face(name: "lia", size: 23 * s, ring: 2.5 * s, shadow: false).position(x: 62 * s, y: 146 * s)
            Face(name: "mei", size: 38 * s, ring: 3 * s, shadow: false).position(x: 102 * s, y: 146 * s)
            holdSlot(s: s, label: "Hold for help")
        }
    }

    // MARK: B2 · due: I'm OK as her own card

    private func due(s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Icon(name: .moon, size: 16, color: Ink.periwinkle, filled: true, lineWidth: 1.17)
                .position(x: 24 * s, y: 25 * s)
            okCard(s: s, y: 48, time: "0:58")
            holdSlot(s: s, label: "Hold for help")
        }
    }

    // MARK: B3 · missed at 10:36, B3b · the sound at 10:37 (the edge full and still)

    private func missed(s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Text("Are you okay?").font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(Color(0xA3283F))
                .fixedSize()
                .offset(x: 15 * s, y: 16 * s)
            okCard(s: s, y: 48, time: nil)
            HStack(spacing: 4) {
                Face(name: "mom", size: 20, ring: 2, ringColor: Color(0xF4A9B7), shadow: false)
                Face(name: "lia", size: 20, ring: 2, ringColor: Color(0xF4A9B7), shadow: false)
                Text(state == .sound ? "Sound on your phone" : "Sound 0:59").font(.dmSans(15, .semibold)).foregroundStyle(Color(0x7E1A2D))
                    .fixedSize()
                    .padding(.leading, 4)
            }
            .position(x: 104 * s, y: 157 * s)
            holdSlot(s: s, label: "Hold for help")
        }
    }

    // MARK: B5 · holding for help: only the slot fills; the edge holds at 40 %

    private func holding(s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 6) {
                Icon(name: .hand, size: 28, color: Ink.coralInk, lineWidth: 2)
                Text("Keep holding").font(.dmSans(15, .semibold)).foregroundStyle(Ink.coralInk)
            }
            .position(x: 104 * s, y: 92 * s)
            holdSlot(s: s, label: "Hold for help", filled: 0.55)
        }
    }

    // MARK: B4 · alert sent: no edge, the blush ground carries the state, 911 in the toolbar.
    // I'm OK is her card, held for 2 s (Double Tap off); Hold for help keeps its slot and re-sends.

    private func alertSent(s: CGFloat) -> some View {
        let small = s < 0.95
        return ZStack(alignment: .topLeading) {
            HoldForOKCard(small: small)
                .position(x: small ? 14 + 79.5 : 22 + 82, y: small ? 58 + 33 : 58 + 39)
            HStack(spacing: 3) {
                if !small {
                    // On 42 mm the faces drop, so the line fits on one line.
                    Face(name: "mom", size: 16, ring: 2, ringColor: Color(0xF4A9B7), shadow: false)
                    Face(name: "lia", size: 16, ring: 2, ringColor: Color(0xF4A9B7), shadow: false)
                        .padding(.trailing, 4)
                }
                Text("Alert sent · 10:34").font(.dmSans(15, .semibold)).foregroundStyle(Color(0x7E1A2D)).fixedSize()
            }
            .position(x: small ? 93.5 : 104, y: small ? 142 : 154)
            holdSlot(s: s, label: "Hold for help")
        }
    }

    private func okCard(s: CGFloat, y: CGFloat, time: String?) -> some View {
        HStack(spacing: 12) {
            Face(name: "mei", size: 43 * s, ring: 2.5 * s, shadow: false)
            VStack(alignment: .leading, spacing: 0) {
                Text("I'm OK").font(.manrope(24, extraBold: true)).foregroundStyle(.white).fixedSize()
                if let time { Text(time).font(.dmSans(15, .medium)).foregroundStyle(.white.opacity(0.9)).monospacedDigit() }
            }
        }
        .frame(width: 164 * s, height: 88 * s)
        .background(RoundedRectangle(cornerRadius: 30 * s, style: .continuous)
            .fill(LinearGradient(colors: [Color(0x5972C3), Color(0x4256A8)], startPoint: .top, endPoint: .bottom)))
        .position(x: 104 * s, y: (y + 44) * s)
    }

    private func holdSlot(s: CGFloat, label: String, filled: Double = 0) -> some View {
        let small = s < 0.95
        let w: CGFloat = small ? 161 : 178
        let h: CGFloat = small ? 44 : 48
        let y: CGFloat = small ? 158 : 174
        let x: CGFloat = small ? 13 : 15
        return ZStack(alignment: .leading) {
            Capsule().fill(Ink.coralWash)
            Rectangle().fill(Ink.coral.opacity(0.24)).frame(width: w * CGFloat(filled))
            HStack(spacing: 6) {
                Icon(name: .hand, size: 16, color: Color(0xB22E44), lineWidth: 1.5)
                Text(label).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(Color(0xB22E44))
            }
            .frame(width: w)
        }
        .frame(width: w, height: h)
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(Color(0xF0BCC6), lineWidth: 1))
        .position(x: x + w / 2, y: y + h / 2)
    }
}

/// Board B4: after an alert she raised, I'm OK is her own card, held rather than tapped. The ring
/// around her face fills over 2 s; letting go before it closes changes nothing.
private struct HoldForOKCard: View {
    var small: Bool
    @State private var held: Double = 0

    var body: some View {
        let ring: CGFloat = small ? 50 : 54
        let face: CGFloat = small ? 35 : 39
        HStack(spacing: small ? 4 : 5) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.3), lineWidth: 3).frame(width: ring - 3, height: ring - 3)
                Circle().trim(from: 0, to: held)
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: ring - 3, height: ring - 3)
                Face(name: "mei", size: face, ring: 2.5, shadow: false)
            }
            .frame(width: ring, height: ring)
            VStack(alignment: .leading, spacing: -2) {
                Text("Hold for").font(.dmSans(15, .semibold)).foregroundStyle(.white.opacity(0.92)).fixedSize()
                Text("I'm OK").font(.manrope(small ? 22 : 24, extraBold: true)).foregroundStyle(.white).fixedSize()
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, small ? 10 : 11)
        .frame(width: small ? 159 : 164, height: small ? 66 : 78)
        .background(RoundedRectangle(cornerRadius: small ? 27 : 30, style: .continuous)
            .fill(LinearGradient(colors: [Color(0x5468C4), Color(0x3F51A0)], startPoint: .top, endPoint: .bottom)))
        .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .onLongPressGesture(minimumDuration: 2) {
        } onPressingChanged: { pressing in
            if pressing {
                withAnimation(.linear(duration: 2)) { held = 1 }
            } else {
                withAnimation(.easeOut(duration: 0.25)) { held = 0 }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Hold for I'm OK")
        .accessibilityAddTraits(.isButton)
    }
}
