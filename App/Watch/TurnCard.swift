import SwiftUI
import WatchKit

// Watch C with directions (Figma 805:11083, D1 to D28). Minutes home lead; about one block before a
// turn a clear glass card takes the numeral's place without a sound; about 20 s before the corner
// the watch taps the direction once; after the turn the numeral comes back.

/// The watch's own walk modes. The phone's model knows Nightwalk and Commute; Night out and Tokyo
/// live here until the shared model has them.
enum WatchWalk: Equatable {
    case nightwalk, commute, nightOut, tokyo

    var icon: IconName {
        switch self {
        case .nightwalk: return .moon
        case .commute: return .train
        case .nightOut: return .glass
        case .tokyo: return .suitcase
        }
    }
    /// Tokyo measures in metres.
    var metric: Bool { self == .tokyo }
}

/// The next turn, once she is within about one block of it.
struct WatchTurn: Equatable {
    enum Kind: Equatable { case right, left, home }
    /// One tap per turn: a turn keeps its id while she walks toward it.
    var id: Int
    var kind: Kind
    /// "Right on", "Left on", "Right at the".
    var lead: String
    /// "W 84th St", "next corner", "Home".
    var street: String
    /// Feet, or metres in Tokyo.
    var distance: Int
    var metric = false
    /// A distance in miles ("0.3"), for the walking demo's turn page; nil for feet and metres.
    var miles: String? = nil

    /// About 20 s before the corner: 80 ft, or 25 m.
    var inTapWindow: Bool { miles == nil && distance <= (metric ? 25 : 80) }
    var unit: String { miles != nil ? "mi" : (metric ? "m" : "ft") }
    var distanceText: String { miles ?? "\(distance)" }

    /// VoiceOver: "Right on W 84th St, in 300 feet".
    var spoken: String {
        let measure: String
        if let miles { measure = "\(miles) miles" } else if metric {
            measure = "\(distance) " + (distance == 1 ? "metre" : "metres")
        } else {
            measure = "\(distance) " + (distance == 1 ? "foot" : "feet")
        }
        if kind == .home { return "Home, in \(measure)" }
        return "\(lead) \(street), in \(measure)"
    }

    static func right(_ id: Int, _ street: String, _ distance: Int, metric: Bool = false) -> WatchTurn {
        WatchTurn(id: id, kind: .right, lead: metric ? "Right at the" : "Right on", street: street, distance: distance, metric: metric)
    }
    static func left(_ id: Int, _ street: String, _ distance: Int) -> WatchTurn {
        WatchTurn(id: id, kind: .left, lead: "Left on", street: street, distance: distance)
    }
    static func home(_ id: Int, _ distance: Int) -> WatchTurn {
        WatchTurn(id: id, kind: .home, lead: "", street: "Home", distance: distance)
    }
    /// The walking demo's turn page, from the phone's "Right on W 84th St" and "0.3 mi".
    static func page(_ words: String, _ distance: String) -> WatchTurn {
        let left = words.hasPrefix("Left")
        let parts = words.split(separator: " ", maxSplits: 2).map(String.init)
        let lead = parts.count > 2 ? parts[0] + " " + parts[1] : (left ? "Left on" : "Right on")
        let street = parts.count > 2 ? parts[2] : words
        let miles = distance.replacingOccurrences(of: " mi", with: "")
        return WatchTurn(id: -1, kind: left ? .left : .right, lead: lead, street: street, distance: 0, miles: miles)
    }
}

// MARK: - The arrow

/// The board's turn arrow (right), drawn in a 50 pt box: up, round the corner, and the head.
struct TurnArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 50
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (15.63 + x) * s, y: rect.minY + (6.25 + y) * s)
        }
        var path = Path()
        path.move(to: p(0, 39.58))
        path.addLine(to: p(0, 20.83))
        path.addCurve(to: p(12.5, 8.33), control1: p(0, 12.497), control2: p(4.167, 8.33))
        path.addLine(to: p(23.95, 8.33))
        path.move(to: p(16.66, 0))
        path.addLine(to: p(26.04, 8.33))
        path.addLine(to: p(16.66, 16.67))
        return path
    }
}

/// Solid white with the boards' small dark shadow (0 1 6, #0B0D2E at 40 %), so it keeps its light on
/// every ground. Left turns mirror it.
struct TurnArrow: View {
    var left: Bool
    var size: CGFloat

    /// A mirrored arrow's box moves right by this much, so its ink starts where the right arrow's does
    /// (D18, D19: the left arrow's box sits 7.3 pt right of the right arrow's).
    static func leftShift(_ size: CGFloat) -> CGFloat { 7.3 * size / 50 }

    var body: some View {
        let s = size / 50
        TurnArrowShape()
            .stroke(Color.white, style: StrokeStyle(lineWidth: 7.5 * s, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .scaleEffect(x: left ? -1 : 1, y: 1)
            .figmaShadow(Color(0x0B0D2E, 0.4), y: 1, blur: 6)
            .accessibilityHidden(true)
    }
}

/// D9: the numeral's glass becomes the card. At p 0 the card is squeezed onto the numeral's ink and
/// clear; at 1 it is the card.
struct CardMorph: ViewModifier, Animatable {
    var p: CGFloat
    var from: CGRect
    var to: CGRect

    var animatableData: CGFloat {
        get { p }
        set { p = newValue }
    }

    func body(content: Content) -> some View {
        let t = min(1, max(0, p))
        let r = QMath.lerp(from, to, t)
        content
            .scaleEffect(x: r.width / max(1, to.width), y: r.height / max(1, to.height), anchor: .topLeading)
            .offset(x: r.minX, y: r.minY)
            .opacity(Double(min(1, t * 2)))
    }
}

// MARK: - The card's grid

/// Where everything sits on the card, relative to its top-left corner.
struct CardSpec {
    var frame: CGRect
    var radius: CGFloat
    var arrow: CGRect
    var distance: CGPoint
    var distanceSize: CGFloat
    var unitSize: CGFloat
    /// The unit's box top, below the distance's box top.
    var unitDrop: CGFloat
    var lead: CGPoint
    var leadSize: CGFloat
    var street: CGPoint
    var streetSize: CGFloat
    var streetLines: Int
    /// The header naming the mode ("Nightwalk"), DM Sans SemiBold 15, beside the arrow; nil where the
    /// board leaves it out (Larger Text, the longest names).
    var mode: CGPoint? = nil
    /// Her door (D7): the mode, the distance and "Home" beside a 46 pt white disc.
    var home = CardHome()

    /// D2 (46 mm), D11 (42 mm), D12 and D13 (Larger Text), D14 (longest names), D27 (42 mm, largest
    /// text). Every card fills the main area of the grid (15, 46, 178 x 120; 42 mm 13.5, 41, 160 x 108).
    static func pick(small: Bool, ax: Bool, longName: Bool, mediumName: Bool) -> CardSpec {
        if small {
            if ax {
                return CardSpec(frame: CGRect(x: 13.5, y: 41, width: 160, height: 112), radius: 25,
                                arrow: CGRect(x: 3.5, y: 1, width: 40, height: 40), distance: CGPoint(x: 47.6, y: -0.2),
                                distanceSize: 30, unitSize: 17, unitDrop: 14.3, lead: CGPoint(x: 12.7, y: 40), leadSize: 18,
                                street: CGPoint(x: 11.7, y: 62.2), streetSize: 19, streetLines: 2,
                                home: CardHome(scale: 187.0 / 208.0))
            }
            if longName {
                return CardSpec(frame: CGRect(x: 13.5, y: 41, width: 160, height: 108), radius: 25,
                                arrow: CGRect(x: 4, y: 4, width: 36, height: 36), distance: CGPoint(x: 44.6, y: 2.5),
                                distanceSize: 28, unitSize: 16, unitDrop: 13.3, lead: CGPoint(x: 12.8, y: 40.5), leadSize: 17,
                                street: CGPoint(x: 11.8, y: 62), streetSize: 17, streetLines: 2,
                                home: CardHome(scale: 187.0 / 208.0))
            }
            return CardSpec(frame: CGRect(x: 13.5, y: 41, width: 160, height: 108), radius: 25,
                            arrow: CGRect(x: 2.3, y: 5, width: 45, height: 45), distance: CGPoint(x: 50.9, y: 16.2),
                            distanceSize: 31, unitSize: 17, unitDrop: 15.3, lead: CGPoint(x: 12.8, y: 52.3), leadSize: 17,
                            street: CGPoint(x: 12.8, y: 72), streetSize: 20, streetLines: 1,
                            mode: CGPoint(x: 51.1, y: 3.9), home: CardHome(scale: 187.0 / 208.0))
        }
        if ax {
            if longName {
                return CardSpec(frame: CGRect(x: 15, y: 46, width: 178, height: 122), radius: 28,
                                arrow: CGRect(x: 4, y: 3, width: 42, height: 42), distance: CGPoint(x: 52, y: 1),
                                distanceSize: 34, unitSize: 19, unitDrop: 16.32, lead: CGPoint(x: 13.5, y: 46), leadSize: 19,
                                street: CGPoint(x: 13, y: 69), streetSize: 19, streetLines: 2)
            }
            // D13: a name like Columbus Ave drops to 22 pt and still fits on one line.
            return CardSpec(frame: CGRect(x: 15, y: 46, width: 178, height: 122), radius: 28,
                            arrow: CGRect(x: 3.1, y: 4, width: 46, height: 46), distance: CGPoint(x: 53.2, y: -1.6),
                            distanceSize: 40, unitSize: 22, unitDrop: 20.4, lead: CGPoint(x: 13.6, y: 50.2), leadSize: 21,
                            street: CGPoint(x: mediumName ? 13.3 : 13.7, y: mediumName ? 75.2 : 73.1),
                            streetSize: mediumName ? 22 : 26, streetLines: 1)
        }
        if longName {
            return CardSpec(frame: CGRect(x: 15, y: 46, width: 178, height: 120), radius: 28,
                            arrow: CGRect(x: 4.5, y: 4, width: 40, height: 40), distance: CGPoint(x: 49.6, y: 2.8),
                            distanceSize: 30, unitSize: 17, unitDrop: 14.3, lead: CGPoint(x: 13.8, y: 44.3), leadSize: 17,
                            street: CGPoint(x: 12.7, y: 67.5), streetSize: 18, streetLines: 2)
        }
        return CardSpec(frame: CGRect(x: 15, y: 46, width: 178, height: 120), radius: 28,
                        arrow: CGRect(x: 2.1, y: 6, width: 50, height: 50), distance: CGPoint(x: 56.1, y: 19.1),
                        distanceSize: 34, unitSize: 19, unitDrop: 16.3, lead: CGPoint(x: 13.8, y: 59.3), leadSize: 17,
                        street: CGPoint(x: 13.8, y: 79.4), streetSize: 22, streetLines: 1,
                        mode: CGPoint(x: 56.5, y: 4.4))
    }
}

/// D7, her door, relative to the card (46 mm; 42 mm scales it).
struct CardHome {
    var scale: CGFloat = 1
    var disc: CGRect { CGRect(x: 14 * scale, y: 24 * scale, width: 46 * scale, height: 46 * scale) }
    var mode: CGPoint { CGPoint(x: 68.9 * scale, y: 19.9 * scale) }
    var distance: CGPoint { CGPoint(x: 68.6 * scale, y: 33.5 * scale) }
    var street: CGPoint { CGPoint(x: 12.5 * scale, y: 72.8 * scale) }
}

// MARK: - The card

/// The turn card: clear glass with the arrow, the distance, "Right on" and the street; her door as
/// the last card; or "Directions paused" while her spot is uncertain. Information, not a button.
struct TurnCard: View {
    /// The turn, or nil while directions are paused.
    var turn: WatchTurn?
    var lastShared: String
    var spec: CardSpec
    var k: CGFloat
    /// The mode: its name in the header, and its opaque fill.
    var tint: QuietTint
    /// watchOS 10 and 11, or Reduce Transparency: an opaque card (D26).
    var opaque: Bool
    /// Always On (D25): the arrow and street stay; the distance waits until it is current.
    var dimmed: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: spec.radius, style: .circular)
        ZStack(alignment: .topLeading) {
            Group {
                if dimmed {
                    shape.fill(Color.white.opacity(0.05))
                        .overlay(shape.strokeBorder(Color.white.opacity(0.3), lineWidth: 1))
                } else if opaque {
                    shape.fill(tint.opaqueCard)
                        .overlay(shape.strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        .figmaShadow(Color(0x0B0D2E, 0.16), y: 8, blur: 24)
                } else {
                    // Clear glass: information, not a button.
                    GlassShape(shape: shape, tint: Color.white.opacity(0.12), clear: true)
                }
            }
            .frame(width: spec.frame.width, height: spec.frame.height)
            content
        }
        .frame(width: spec.frame.width, height: spec.frame.height, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(turn?.spoken ?? "Directions paused. Last shared at \(lastShared)")
    }

    @ViewBuilder private var content: some View {
        if let turn {
            if turn.kind == .home {
                homeContent(turn)
            } else if dimmed {
                // D25: the arrow and the words stay; no distance until it is current again.
                arrow(turn)
                Text(turn.lead)
                    .font(QType.dm(spec.leadSize + 2, .semibold))
                    .foregroundStyle(.white)
                    .fixedSize()
                    .offset(x: spec.distance.x, y: spec.arrow.minY + 10.66 * k)
                street(turn.street, y: spec.street.y - 18.25 * k)
            } else {
                arrow(turn)
                if let at = spec.mode { modeName(at) }
                distance(turn)
                    .offset(x: spec.distance.x, y: spec.distance.y)
                Text(turn.lead)
                    .font(QType.dm(spec.leadSize, .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(width: spec.frame.width - 2 * spec.lead.x, alignment: .leading)
                    .offset(x: spec.lead.x, y: spec.lead.y)
                street(turn.street, y: spec.street.y + streetLift(turn))
            }
        } else {
            // D15: no arrow and no tap until her spot is sure again.
            VStack(alignment: .leading, spacing: -9.6 * k) {
                Text("Directions")
                Text("paused")
            }
            .font(QType.manrope(24 * k))
            .tracking(-0.3)
            .foregroundStyle(.white)
            .fixedSize()
            .offset(x: 12.32 * k, y: 3.64 * k)
            Text("Last shared at \(lastShared)")
                .font(QType.dm(17, .semibold))
                .foregroundStyle(.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: min(150 * k, spec.frame.width - 28 * k), alignment: .leading)
                .offset(x: 14.49 * k, y: 70.28 * k)
        }
    }

    /// Where the board sets the street a little higher (on the cards with the mode header): left
    /// turns 3.8 pt (D18, D19, D21: y 75.6 against 79.4), "next corner" in Tokyo 1 pt (D22, D23).
    private func streetLift(_ turn: WatchTurn) -> CGFloat {
        guard spec.mode != nil else { return 0 }
        if turn.kind == .left { return -3.8 * k }
        if turn.metric { return -1 * k }
        return 0
    }

    private func arrow(_ turn: WatchTurn) -> some View {
        let left = turn.kind == .left
        return TurnArrow(left: left, size: spec.arrow.width)
            .offset(x: spec.arrow.minX + (left ? TurnArrow.leftShift(spec.arrow.width) : 0), y: spec.arrow.minY)
    }

    /// The header: "Nightwalk", "Commute", "Night out" or "Traveling".
    private func modeName(_ at: CGPoint) -> some View {
        Text(tint.modeName)
            .font(QType.dm(15, .semibold))
            .foregroundStyle(tint.modeInk)
            .lineLimit(1)
            .fixedSize()
            .offset(x: at.x, y: at.y)
    }

    private func distance(_ turn: WatchTurn) -> some View {
        HStack(alignment: .top, spacing: 0.9 * k) {
            Text(turn.distanceText)
                .font(QType.manrope(spec.distanceSize))
                .tracking(-0.03 * spec.distanceSize)
                .monospacedDigit()
                .foregroundStyle(.white)
            Text(turn.unit)
                .font(QType.manrope(spec.unitSize, extraBold: false))
                .foregroundStyle(.white.opacity(0.92))
                .padding(.top, spec.unitDrop)
        }
        .fixedSize()
    }

    private func street(_ name: String, y: CGFloat) -> some View {
        Text(name)
            .font(QType.manrope(spec.streetSize))
            .tracking(-0.3)
            .foregroundStyle(.white)
            .lineLimit(spec.streetLines)
            .minimumScaleFactor(spec.streetLines > 1 ? 1 : 0.8)
            .lineSpacing(spec.streetLines > 1 ? max(0, spec.streetSize * 1.11 - spec.streetSize * 1.366) : 0)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: spec.frame.width - spec.street.x - 12 * k, alignment: .leading)
            .offset(x: spec.street.x, y: y)
    }

    /// D7: her door is the last card, a white disc with the house, the mode and the distance beside it.
    @ViewBuilder private func homeContent(_ turn: WatchTurn) -> some View {
        let h = spec.home
        let disc = h.disc.width
        Circle().fill(Color.white)
            .frame(width: disc, height: disc)
            .overlay(Icon(name: .house, size: disc * 24 / 46, color: Color(0x1B2A5E), cut: .white, filled: true, lineWidth: 1.75 * disc / 46))
            .offset(x: h.disc.minX, y: h.disc.minY)
        if !dimmed {
            if spec.mode != nil { modeName(h.mode) }
            distance(turn)
                .offset(x: h.distance.x, y: h.distance.y)
        }
        Text(turn.street)
            .font(QType.manrope(spec.streetSize))
            .tracking(-0.3)
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
            .offset(x: h.street.x, y: h.street.y)
    }
}
