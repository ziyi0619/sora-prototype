import SwiftUI

// MARK: - The 5.0 kit, in real iOS 26 Liquid Glass (parts kit 293:2524)

/// Tonight's mode, for the kit's tints: the primary button, I'm OK, the sheet's wash.
enum SoraMode: Equatable {
    case nightwalk, nightOut, commute, traveling
}

private struct ModeKey: EnvironmentKey { static let defaultValue = SoraMode.nightwalk }
extension EnvironmentValues {
    var soraMode: SoraMode {
        get { self[ModeKey.self] }
        set { self[ModeKey.self] = newValue }
    }
}

/// Every tint and label colour the kit gives its controls.
enum Kit {
    /// 5.0 / Button and 5.0 / I'm OK, Primary or Filled: the mode's own colour, white label.
    /// At Midnight the primary is periwinkle with a deep label.
    static func primary(_ mode: SoraMode, midnight: Bool) -> (fill: Color, ink: Color) {
        if midnight && mode == .nightwalk { return (Color(0x8FA2FF, 0.88), Color(0x0D1220)) }
        switch mode {
        case .nightwalk: return (Color(0x3F52A8, 0.85), .white)
        case .nightOut: return (Color(0x963667, 0.90), .white)
        case .commute: return (Color(0x17664F, 0.90), .white)
        case .traveling: return (Color(0x5B3FB5, 0.90), .white)
        }
    }

    /// Secondary and I'm OK Quiet.
    static func secondary(midnight: Bool) -> (fill: Color, ink: Color) {
        midnight ? (Color(0x2A3354, 0.90), Color(0xF2F4FF)) : (Color(0xEEF0FB, 0.92), Ink.navy)
    }

    /// Destructive: the secondary glass with a red label.
    static func destructive(midnight: Bool) -> (fill: Color, ink: Color) {
        midnight ? (Color(0x2A3354, 0.90), Color(0xFF9DB0)) : (Color(0xEEF0FB, 0.92), Color(0xB3263F))
    }

    /// Floating glass: icon buttons, the docked card, the mode pill, toasts, chips.
    static func float(midnight: Bool) -> Color { midnight ? Color(0x1A2238, 0.72) : Color.white.opacity(0.78) }

    /// 5.0 / Sheet: 82 %, washed with the mode's tint (10 %); coral for an alert.
    static func sheet(_ mode: SoraMode, midnight: Bool, alert: Bool = false) -> Color {
        if alert { return Color(0xFFF1F4, 0.82) }
        if midnight { return Color(0x1A2238, 0.82) }
        switch mode {
        case .nightwalk: return Color.white.opacity(0.82)
        case .nightOut: return Color(0xF7ECF2, 0.82)
        case .commute: return Color(0xE9F3F0, 0.82)
        case .traveling: return Color(0xEFECF8, 0.82)
        }
    }

    static func sheetGrabber(midnight: Bool) -> Color { midnight ? Color.white.opacity(0.30) : Color(0x1B2A5E, 0.18) }

    /// 5.0 / Hold for help: blush with a red label by day, coral with a white label at Midnight;
    /// it fills deeper coral while held.
    static func hold(midnight: Bool) -> (capsule: Color, ink: Color, fill: Color) {
        midnight ? (Color(0xC8384E, 0.88), .white, Color(0x9E2338)) : (Color(0xFBE0E5, 0.92), Color(0xB3263F), Color(0xC8384E))
    }
    static let holdRing = Color(0xC8384E, 0.18)
}

extension TextStyle {
    /// I'm OK: DM Sans SemiBold 17/22.
    static let kitImOK = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    /// Toast and docked card titles: DM Sans SemiBold 15/20.
    static let kitToast = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    /// Mode pill: DM Sans SemiBold 13/18 and Medium 13/18 for its timer.
    static let kitPill = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let kitPillTimer = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
}

/// A kit control's press: Liquid Glass answers the touch itself, so the label only dips a little.
struct KitPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// 5.0 / Icon button: a 44 pt glass circle for Back, Close, Locate and More.
struct KitIconButton: View {
    enum Glyph { case back, close, locate, more }
    var glyph: Glyph
    var theme: Theme = .day
    var label: String
    var action: () -> Void

    var body: some View {
        let ink = theme.midnight ? Color(0xF2F4FF) : Ink.navy
        Button(action: action) {
            Group {
                switch glyph {
                case .back: Icon(name: .chevron, size: 20, color: ink, lineWidth: 1.75).rotationEffect(.degrees(180))
                case .close: Icon(name: .xmark, size: 18, color: ink, lineWidth: 1.75)
                case .locate: Icon(name: .locate, size: 20, color: ink, filled: true, lineWidth: 1.6)
                case .more: Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).foregroundStyle(ink)
                }
            }
            .frame(width: 44, height: 44)
            .glass(Circle(), fill: Kit.float(midnight: theme.midnight), interactive: true)
            // Icon buttons keep full glass wherever they sit.
            .environment(\.kitSurface, .floating)
            .contentShape(Circle())
        }
        .buttonStyle(KitPress())
        .accessibilityLabel(label)
    }
}

/// 5.0 / I'm OK: a check and "I'm OK", filled in the mode's colour or quiet.
struct ImOKButton: View {
    var filled: Bool
    var height: CGFloat = 52
    var theme: Theme? = nil
    var hint = ""
    var action: () -> Void
    @Environment(\.soraMode) private var mode
    @Environment(\.soraTheme) private var envTheme

    var body: some View {
        let midnight = (theme ?? envTheme).midnight
        let c = filled ? Kit.primary(mode, midnight: midnight) : Kit.secondary(midnight: midnight)
        Button(action: action) {
            HStack(spacing: 8) {
                Icon(name: .check, size: 18, color: c.ink, lineWidth: 2)
                Text("I'm OK").textStyle(.kitImOK, c.ink)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: height)
            .glass(Capsule(), fill: c.fill, interactive: true)
            .contentShape(Capsule())
        }
        .buttonStyle(KitPress())
        .accessibilityHint(hint)
    }
}

/// 5.0 / Mode pill: the mode's glyph and name, and how long it's been running.
struct ModePill: View {
    var mode: SoraMode
    var name: String
    var timer: String
    var theme: Theme = .day

    var body: some View {
        let night = theme.midnight
        HStack(spacing: 8) {
            Group {
                switch mode {
                case .nightwalk: Icon(name: .moon, size: 16, color: night ? Color(0xF2F4FF) : Ink.navy, filled: true, lineWidth: 1.2)
                case .nightOut: Icon(name: .glass, size: 16, color: night ? Color(0xF2F4FF) : Ink.navy, filled: true, lineWidth: 1.2)
                case .commute: Image(systemName: "bus.fill").font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(night ? Color(0xF2F4FF) : Ink.navy).frame(width: 16, height: 16)
                case .traveling: Icon(name: .suitcase, size: 16, color: night ? Color(0xF2F4FF) : Ink.navy, filled: true, lineWidth: 1.2)
                }
            }
            Text(name).textStyle(.kitPill, night ? Color(0xF2F4FF) : Ink.navy)
            Text(timer).textStyle(.kitPillTimer, night ? Color(0xAEB4CC) : Color(0x5A6180)).monospacedDigit()
                .contentTransition(.numericText())
        }
        .padding(.leading, 13).padding(.trailing, 15)
        .frame(minHeight: 32)
        .glass(Capsule(), fill: Kit.float(midnight: night))
        .accessibilityElement(children: .combine)
    }
}

extension WalkModel {
    /// Tonight's mode: picked on Home, then the walk's own.
    var soraMode: SoraMode {
        if screen == .pick && homeB1 {
            switch tonight {
            case .nightwalk: return .nightwalk
            case .nightOut: return .nightOut
            case .commute: return .commute
            case .traveling: return .traveling
            }
        }
        if dating { return .nightOut }
        if commute { return .commute }
        if Route.walk == .tokyo { return .traveling }
        return .nightwalk
    }
}

extension WalkModel {
    /// The mode pill under the docked card: the mode, and how long it has been on ("1:12", night out
    /// since 9:28; "0:03", the bus at 11:28), or the trip's day in Tokyo. Nightwalk has none.
    var modePill: (name: String, timer: String)? {
        guard screen == .walking else { return nil }
        func since(_ h: Int, _ m: Int) -> String {
            let parts = clock.split(separator: ":").compactMap { Int($0) }
            guard parts.count == 2 else { return "0:00" }
            let mins = max(0, (parts[0] % 12) * 60 + parts[1] - ((h % 12) * 60 + m))
            return "\(mins / 60):" + String(format: "%02d", mins % 60)
        }
        switch soraMode {
        case .nightwalk: return nil
        case .nightOut: return ("Night out", since(9, 28))
        case .commute: return ("Commute", since(11, 28))
        case .traveling: return ("Tokyo", "Day 2")
        }
    }

    /// The map's wash in the mode's hue (10 %), under the lavender wash. Nightwalk has none.
    var modeWash: UIColor? {
        switch soraMode {
        case .nightwalk: return nil
        case .nightOut: return UIColor(red: 0xB4 / 255, green: 0x47 / 255, blue: 0x7F / 255, alpha: 0.10)
        case .commute: return UIColor(red: 0x1F / 255, green: 0x8A / 255, blue: 0x6A / 255, alpha: 0.10)
        case .traveling: return UIColor(red: 0x5B / 255, green: 0x3F / 255, blue: 0xB5 / 255, alpha: 0.10)
        }
    }
}
