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

    /// About 20 s before the corner: 80 ft, or 25 m.
    var inTapWindow: Bool { distance <= (metric ? 25 : 80) }
    var unit: String { metric ? "m" : "ft" }

    /// VoiceOver: "Right on W 84th St, in 300 feet".
    var spoken: String {
        let measure = metric ? (distance == 1 ? "metre" : "metres") : (distance == 1 ? "foot" : "feet")
        if kind == .home { return "Home, in \(distance) \(measure)" }
        return "\(lead) \(street), in \(distance) \(measure)"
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

/// Solid white, with a soft glow in the mode's colour (none in Always On). Left turns mirror it.
struct TurnArrow: View {
    var left: Bool
    var glow: Color
    var size: CGFloat
    var glowing = true

    var body: some View {
        let s = size / 50
        ZStack {
            if glowing {
                TurnArrowShape()
                    .stroke(glow.opacity(0.5), style: StrokeStyle(lineWidth: 13.5 * s, lineCap: .round, lineJoin: .round))
                    .blur(radius: 3 * s)
            }
            TurnArrowShape()
                .stroke(Color.white, style: StrokeStyle(lineWidth: 7.5 * s, lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
        .scaleEffect(x: left ? -1 : 1, y: 1)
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

    /// D2 (46 mm), D11 (42 mm), D12 (Larger Text), D14 (longest names), D27 (42 mm, largest text).
    static func pick(small: Bool, ax: Bool, longName: Bool) -> CardSpec {
        if small {
            if ax {
                return CardSpec(frame: CGRect(x: 13.5, y: 40, width: 160, height: 113), radius: 25,
                                arrow: CGRect(x: 3.5, y: 2, width: 40, height: 40), distance: CGPoint(x: 47.6, y: 0.8),
                                distanceSize: 30, unitSize: 17, unitDrop: 14.28, lead: CGPoint(x: 12.74, y: 41.01), leadSize: 18,
                                street: CGPoint(x: 11.67, y: 63.15), streetSize: 19, streetLines: 2)
            }
            if longName {
                return CardSpec(frame: CGRect(x: 13.5, y: 41.4, width: 160, height: 108), radius: 25,
                                arrow: CGRect(x: 4, y: 4, width: 36, height: 36), distance: CGPoint(x: 44.6, y: 2.5),
                                distanceSize: 28, unitSize: 16, unitDrop: 13.3, lead: CGPoint(x: 12.8, y: 40.5), leadSize: 17,
                                street: CGPoint(x: 11.8, y: 62), streetSize: 17, streetLines: 2)
            }
            return CardSpec(frame: CGRect(x: 13.5, y: 41.4, width: 160, height: 108), radius: 25,
                            arrow: CGRect(x: 2.31, y: 5, width: 45, height: 45), distance: CGPoint(x: 50.91, y: 5.66),
                            distanceSize: 31, unitSize: 17, unitDrop: 15.3, lead: CGPoint(x: 12.81, y: 52.31), leadSize: 17,
                            street: CGPoint(x: 12.8, y: 71.95), streetSize: 20, streetLines: 1)
        }
        if ax {
            if longName {
                return CardSpec(frame: CGRect(x: 15, y: 44, width: 178, height: 124), radius: 28,
                                arrow: CGRect(x: 4, y: 3, width: 42, height: 42), distance: CGPoint(x: 52, y: 1),
                                distanceSize: 34, unitSize: 19, unitDrop: 16.32, lead: CGPoint(x: 13.5, y: 46), leadSize: 19,
                                street: CGPoint(x: 13, y: 69), streetSize: 19, streetLines: 2)
            }
            return CardSpec(frame: CGRect(x: 15, y: 44, width: 178, height: 124), radius: 28,
                            arrow: CGRect(x: 3.07, y: 4, width: 46, height: 46), distance: CGPoint(x: 53.22, y: -1.6),
                            distanceSize: 40, unitSize: 22, unitDrop: 20.38, lead: CGPoint(x: 13.55, y: 50.16), leadSize: 21,
                            street: CGPoint(x: 13.74, y: 73.14), streetSize: 26, streetLines: 1)
        }
        if longName {
            return CardSpec(frame: CGRect(x: 15, y: 46, width: 178, height: 120), radius: 28,
                            arrow: CGRect(x: 4.5, y: 4, width: 40, height: 40), distance: CGPoint(x: 49.6, y: 2.8),
                            distanceSize: 30, unitSize: 17, unitDrop: 14.28, lead: CGPoint(x: 13.81, y: 44.31), leadSize: 17,
                            street: CGPoint(x: 12.74, y: 67.48), streetSize: 18, streetLines: 2)
        }
        return CardSpec(frame: CGRect(x: 15, y: 46, width: 178, height: 120), radius: 28,
                        arrow: CGRect(x: 2.13, y: 6, width: 50, height: 50), distance: CGPoint(x: 56.14, y: 7.24),
                        distanceSize: 34, unitSize: 19, unitDrop: 16.32, lead: CGPoint(x: 13.81, y: 59.31), leadSize: 17,
                        street: CGPoint(x: 13.78, y: 79.42), streetSize: 22, streetLines: 1)
    }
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
    var glow: Color
    /// watchOS 10 and 11, or Reduce Transparency: an opaque card (D26).
    var opaque: Bool
    var opaqueFill: Color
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
                    shape.fill(opaqueFill)
                        .overlay(shape.strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        .figmaShadow(Color(0x0B0D2E, 0.16), y: 8, blur: 24)
                } else {
                    Color.clear
                        .glassEffect(.regular.tint(Color.white.opacity(0.13)), in: shape)
                        .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.5), Color.white.opacity(0.06)],
                                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1))
                        .figmaShadow(Color(0x0B0D2E, 0.16), y: 8, blur: 24)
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
                TurnArrow(left: turn.kind == .left, glow: glow, size: spec.arrow.width, glowing: false)
                    .offset(x: spec.arrow.minX, y: spec.arrow.minY)
                Text(turn.lead)
                    .font(QType.dm(spec.leadSize + 2, .semibold))
                    .foregroundStyle(.white)
                    .fixedSize()
                    .offset(x: spec.distance.x, y: spec.arrow.minY + 10.66 * k)
                street(turn.street, y: spec.street.y - 18.25 * k)
            } else {
                TurnArrow(left: turn.kind == .left, glow: glow, size: spec.arrow.width)
                    .offset(x: spec.arrow.minX, y: spec.arrow.minY)
                distance(turn)
                    .offset(x: spec.distance.x, y: spec.distance.y)
                Text(turn.lead)
                    .font(QType.dm(spec.leadSize, .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(width: spec.frame.width - 2 * spec.lead.x, alignment: .leading)
                    .offset(x: spec.lead.x, y: spec.lead.y)
                street(turn.street, y: spec.street.y)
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

    private func distance(_ turn: WatchTurn) -> some View {
        HStack(alignment: .top, spacing: 0.9 * k) {
            Text("\(turn.distance)")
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

    /// D7: her door is the last card, a white disc with the house.
    @ViewBuilder private func homeContent(_ turn: WatchTurn) -> some View {
        let disc = 46 * k * spec.arrow.width / (spec.arrow.width < 46 ? 40 : 50)
        Circle().fill(Color.white)
            .frame(width: disc, height: disc)
            .overlay(Icon(name: .house, size: disc * 24 / 46, color: Color(0x1B2A5E), cut: .white, filled: true, lineWidth: 1.75 * disc / 46))
            .offset(x: 14 * k, y: 24 * k)
        if !dimmed {
            distance(turn)
                .offset(x: 14 * k + disc + 8.64 * k, y: 23.24 * k)
        }
        street(turn.street, y: 72.84 * k)
    }
}
