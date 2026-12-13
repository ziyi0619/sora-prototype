import SwiftUI

/// The check-in ring: one ring in the same place everywhere (sheet, Lock Screen, Island, watch).
enum RingState: Equatable {
    /// Counting down. `fraction` of the five minutes left.
    case running(fraction: Double, time: String)
    /// The last minute: the ring brightens in place.
    case due(fraction: Double, time: String)
    /// She checked in: the ring closes with a check.
    case checked
    /// The check-in ran out: coral, counting down to the sound.
    case missed(fraction: Double, time: String)
    /// The sound is playing.
    case sound
    /// Help was sent.
    case help
}

struct RingPalette {
    var accent: Color = Ink.periwinkle
    var label: Color = Ink.navy
    var time: Color = Ink.navy
    static let day = RingPalette()
    static let night = RingPalette(accent: Ink.periwinkle, label: Ink.midRingLabel, time: Ink.midText)
    static let commute = RingPalette(accent: Color(0x1F8A6A), label: Color(0x17664F), time: Color(0x17664F))
    static let islandDark = RingPalette(accent: Ink.periwinkle, label: .white, time: .white)
}

struct CheckInRing: View {
    var state: RingState
    var size: CGFloat = 64
    var label: String = "I'm OK"
    var palette: RingPalette = .day
    var showsText = true
    /// On a night out the one-minute step vibrates instead of sounding (16.3).
    var vibrates = false
    /// The ring grows with Dynamic Type as one graphic, so its 11 pt label and 17 pt time grow with it.
    @ScaledMetric(relativeTo: .caption2) private var grow: CGFloat = 1

    private var drawn: CGFloat {
        #if os(watchOS)
        return size   // the watch keeps its one grid
        #else
        return size * min(max(grow, 1), 1.6)
        #endif
    }
    private var k: CGFloat { drawn / 64 }
    private var thickness: CGFloat { max(2, 4 * k) }

    var body: some View {
        ZStack {
            switch state {
            case .running(let f, let t):
                ring(track: palette.accent.opacity(0.15), progress: palette.accent, fraction: f, glow: true)
                if showsText { texts(label, t, palette.label, palette.time) }
            case .due(let f, let t):
                Circle().fill(palette.accent == Ink.periwinkle ? Ink.action : palette.accent).frame(width: drawn * 56 / 64, height: drawn * 56 / 64)
                ring(track: palette.accent.opacity(0.25), progress: palette.accent, fraction: f, glow: true)
                if showsText { texts(label, t, .white, .white) }
            case .checked:
                ring(track: palette.accent.opacity(0.15), progress: palette.accent, fraction: 1, glow: false)
                Icon(name: .check, size: 24 * k, color: palette.accent, lineWidth: 1.8 * k)
                    .transition(.scale(scale: 1.06).combined(with: .opacity))
            case .missed(let f, let t):
                Circle().fill(Ink.coral.opacity(0.1)).frame(width: drawn * 56 / 64, height: drawn * 56 / 64)
                ring(track: Ink.coral.opacity(0.18), progress: Ink.coral, fraction: f, glow: false)
                if showsText { texts(label, t, Ink.coralInk, Ink.coralDeep) }
            case .sound:
                Circle().fill(Ink.coral.opacity(0.1)).frame(width: drawn * 56 / 64, height: drawn * 56 / 64)
                ring(track: Ink.coral.opacity(0.18), progress: Ink.coral, fraction: 1, glow: false)
                if vibrates {
                    VibrateGlyph(color: Ink.coralInk, size: 24 * k)
                } else {
                    Icon(name: .sound, size: 24 * k, color: Ink.coralInk, lineWidth: 1.8 * k)
                }
            case .help:
                Circle().fill(Ink.coral.opacity(0.1)).frame(width: drawn * 56 / 64, height: drawn * 56 / 64)
                ring(track: Ink.coral.opacity(0.18), progress: Ink.coral, fraction: 1, glow: false)
                // The alert has gone: the sent glyph (4.4).
                Icon(name: .sent, size: 24 * k, color: Color(0xB22E44), lineWidth: 1.75 * k)
            }
        }
        .frame(width: drawn, height: drawn)
        .figmaShadow(isDue ? Ink.periwinkle.opacity(0.4) : .clear, y: 0, blur: 14 * k)
        .animation(.easeOut(duration: 0.3), value: state)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var isDue: Bool { if case .due = state { return true } else { return false } }

    /// One rule everywhere: what's left runs clockwise up to 12 o'clock, so the gap opens at 12 and
    /// grows clockwise, like a clock hand sweeping. The glow sits on the hand.
    private func ring(track: Color, progress: Color, fraction: Double, glow: Bool) -> some View {
        let r = drawn / 2 - thickness / 2
        let f = min(1, max(0, fraction))
        let end = Angle.degrees(-90 + 360 * (1 - f))
        return ZStack {
            Circle().stroke(track, lineWidth: thickness).frame(width: r * 2, height: r * 2)
            Circle()
                .trim(from: 1 - f, to: 1)
                .stroke(progress, style: StrokeStyle(lineWidth: thickness, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: r * 2, height: r * 2)
            if glow && f > 0.01 && f < 0.999 {
                Circle()
                    .fill(progress)
                    .frame(width: thickness, height: thickness)
                    .figmaShadow(progress.opacity(0.55), y: 0, blur: 6 * k)
                    .offset(x: r * cos(end.radians), y: r * sin(end.radians))
            }
        }
    }

    private func texts(_ label: String, _ time: String, _ labelColor: Color, _ timeColor: Color) -> some View {
        VStack(spacing: 0) {
            if !label.isEmpty {
                Text(label).textStyle(TextStyle.ringLabel.fixedSized(11 * k, 13 * k), labelColor)
            }
            Text(time).textStyle(TextStyle.ringTime.fixedSized(17 * k, 22 * k), timeColor)
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
        }
        .lineLimit(1)
        .fixedSize()
    }

    private var accessibilityText: String {
        switch state {
        case .running(_, let t), .due(_, let t): return "Check-in in \(spoken(t))"
        case .checked: return "Checked in"
        case .missed(_, let t): return "Sound in \(spoken(t))"
        case .sound: return vibrates ? "Your phone vibrates" : "Playing a sound"
        case .help: return "Help sent"
        }
    }

    private func spoken(_ t: String) -> String {
        let parts = t.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return t }
        return parts[0] > 0 ? "\(parts[0]) minutes \(parts[1]) seconds" : "\(parts[1]) seconds"
    }
}

/// A face from her circle: the photo, a white ring drawn outside it, and the marker shadow.
struct Face: View {
    var name: String
    /// Photo diameter.
    var size: CGFloat
    var ring: CGFloat = 2.5
    var ringColor: Color = .white
    var shadow = true
    var grey = false

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .saturation(grey ? 0 : 1)
            .padding(ring)
            .background(Circle().fill(ringColor))
            .markerShadow(shadow)
            .accessibilityHidden(true)
    }
}

extension View {
    @ViewBuilder func markerShadow(_ on: Bool) -> some View {
        if on { self.markerShadow() } else { self }
    }
}

/// The phone's vibrate glyph, for the one-minute step on a quiet night out (16.3).
struct VibrateGlyph: View {
    var color: Color
    var size: CGFloat = 24

    var body: some View {
        let k = size / 24
        ZStack {
            RoundedRectangle(cornerRadius: 2 * k, style: .continuous)
                .strokeBorder(color, lineWidth: 1.75 * k)
                .frame(width: 8 * k, height: 14 * k)
            Capsule().fill(color).frame(width: 1.75 * k, height: 6 * k).offset(x: -8 * k)
            Capsule().fill(color).frame(width: 1.75 * k, height: 6 * k).offset(x: 8 * k)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
