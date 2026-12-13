import SwiftUI
#if os(iOS)
import ActivityKit

/// The walk's Live Activity, shared by the app and its widget extension.
struct WalkActivity: ActivityAttributes {
    typealias ContentState = ActivityStatus
    var walker: String = "Mei"
}
#endif

/// What the Live Activity shows: one status row (Mom and Lia, the title and line, the ring) and, when
/// a check-in needs her, one button.
struct ActivityStatus: Codable, Hashable {
    enum Kind: String, Codable { case walking, due, checked, missed, sound, call, home }
    var kind: Kind
    var eta: String = "8 min"
    var homeAt: String = "Home at 10:42"
    var ringTime: String = "4:59"
    var ringFraction: Double = 299 / 300
    var missedAt: String = "10:36"
    /// Mom's words on the status line, as on board 7.2.
    var lineOverride: String? = nil

    var coral: Bool { kind == .missed || kind == .sound || kind == .call }

    var title: String {
        switch kind {
        case .due: return "Check-in \(ringTime)"
        case .walking, .checked: return "\(eta), \(homeAt.replacingOccurrences(of: "Home at ", with: "home "))"
        case .missed, .sound, .call: return "Are you okay?"
        case .home: return "Home safe!"
        }
    }

    var line: String {
        if let lineOverride { return lineOverride }
        switch kind {
        case .walking, .due, .checked: return "Mom & Lia can see you"
        case .missed: return "Alert sent to Mom & Lia at \(missedAt)"
        case .sound, .call: return "Playing a sound"
        case .home: return "Mom & Lia can't see you now"
        }
    }

    var ring: RingState {
        switch kind {
        case .walking: return .running(fraction: ringFraction, time: ringTime)
        case .due: return .due(fraction: ringFraction, time: ringTime)
        case .checked, .home: return .checked
        case .missed: return .missed(fraction: ringFraction, time: ringTime)
        case .sound, .call: return .sound
        }
    }

    var button: String? {
        switch kind {
        case .due, .missed, .sound: return "Open SORA"
        case .call: return "Open SORA to call"
        default: return nil
        }
    }
}

/// Text in the Live Activity is fixed in size: the card and the Island have fixed heights.
extension Font {
    static func dmFixed(_ size: CGFloat, _ weight: DMWeight) -> Font { .custom("DMSans-" + weight.rawValue, fixedSize: size) }
}

/// SORA's check-in ring in the Live Activity: a 2.5 pt line on a faint track, round ends. What's
/// left runs clockwise up to 12 o'clock, so the gap opens at 12 and grows clockwise, like a clock
/// hand sweeping.
struct ActivityRing: View {
    var fraction: Double
    var color: Color
    var track: Color
    var size: CGFloat
    var lineWidth: CGFloat = 2.5

    var body: some View {
        let f = min(1, max(0, fraction))
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle().trim(from: 1 - f, to: 1)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .frame(width: size, height: size)
    }
}

/// Mom and Lia, leading: two faces overlapping by `overlap`, each with a ring in the card's colour.
/// Mei's own face isn't shown: she knows who she is, and anyone glancing at her phone would see it.
struct ActivityFaces: View {
    var size: CGFloat = 32
    var ring: CGFloat = 2
    var ringColor: Color = .white
    var overlap: CGFloat = 10

    var body: some View {
        ZStack(alignment: .leading) {
            face("mom")
            face("lia").offset(x: size - overlap)
        }
        .frame(width: size * 2 - overlap, height: size, alignment: .leading)
        .accessibilityHidden(true)
    }

    private func face(_ name: String) -> some View {
        Image(name).resizable().scaledToFill()
            .frame(width: size - ring * 2, height: size - ring * 2)
            .clipShape(Circle())
            .padding(ring)
            .background(Circle().fill(ringColor))
    }
}

/// The Lock Screen card (board 7, Live Activity kit): 380 wide, 84 tall, or 140 with a button.
/// One status row on a centre line at y 42 with 14 pt margins: Mom and Lia, the title and line, the
/// 56 pt ring. The button is a 352 x 44 capsule, 14 pt in from the card's edges. On a locked phone it
/// opens SORA; nothing is confirmed without the app.
struct LiveActivityCard: View {
    var status: ActivityStatus
    var openURL: URL? = URL(string: "sora://open")

    private var titleColor: Color { status.coral ? Ink.coralDeep : Ink.navy }
    private var lineColor: Color { status.coral ? Ink.coralDeep : Ink.body }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                ActivityFaces()
                VStack(alignment: .leading, spacing: 2) {
                    Text(status.title).font(.dmFixed(17, .semibold)).foregroundStyle(titleColor)
                        .lineLimit(1).frame(height: 22)
                        .monospacedDigit()
                    Text(status.line).font(.dmFixed(13, .medium)).foregroundStyle(lineColor)
                        .lineLimit(1).frame(height: 18)
                }
                .padding(.leading, 12)
                Spacer(minLength: 12)
                LockScreenRing(status: status)
            }
            .frame(height: 56)
            if let b = status.button {
                Link(destination: openURL ?? URL(string: "sora://open")!) {
                    Text(b).font(.dmFixed(17, .semibold)).foregroundStyle(status.coral ? Ink.coralInk : .white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Capsule().fill(status.coral ? Ink.coralWash : Color(0x4A62B5)))
                        .overlay(Capsule().strokeBorder(status.coral ? Ink.coral.opacity(0.3) : .clear, lineWidth: 1))
                }
                .transition(.opacity)
            }
        }
        .padding(14)
        .accessibilityElement(children: .contain)
    }
}

/// The card's 56 pt ring. Walking: I'm OK over the time. Due: a deeper blue that drains, with no
/// words or glyph (the title says Check-in 0:58). Missed: coral, Sound over the time. The sound and
/// the call: a closed coral ring with the speaker. Checked and home: a closed ring with a check.
struct LockScreenRing: View {
    var status: ActivityStatus

    var body: some View {
        let blue = Color(0x5972C3)
        ZStack {
            switch status.kind {
            case .walking:
                ActivityRing(fraction: status.ringFraction, color: blue, track: blue.opacity(0.2), size: 56)
                words("I'm OK", status.ringTime, Ink.navy)
            case .due:
                ActivityRing(fraction: status.ringFraction, color: Color(0x4A62B5), track: blue.opacity(0.2), size: 56)
            case .checked, .home:
                ActivityRing(fraction: 1, color: blue, track: blue.opacity(0.2), size: 56)
                Icon(name: .check, size: 22, color: blue, lineWidth: 1.6)
            case .missed:
                ActivityRing(fraction: status.ringFraction, color: Ink.coral, track: Ink.coral.opacity(0.2), size: 56)
                words("Sound", status.ringTime, Ink.coralInk)
            case .sound, .call:
                ActivityRing(fraction: 1, color: Ink.coral, track: Ink.coral.opacity(0.2), size: 56)
                Icon(name: .sound, size: 22, color: Ink.coralInk, lineWidth: 1.6)
            }
        }
        .frame(width: 56, height: 56)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private func words(_ label: String, _ time: String, _ color: Color) -> some View {
        VStack(spacing: -5) {
            Text(label).font(.dmFixed(11, .semibold)).foregroundStyle(color).frame(height: 13)
            Text(time).font(.dmFixed(20, .semibold)).foregroundStyle(color).monospacedDigit().frame(height: 24)
                .contentTransition(.numericText(countsDown: true))
        }
        .lineLimit(1)
        .fixedSize()
    }

    private var spoken: String {
        switch status.kind {
        case .walking, .due: return "Check-in in \(status.ringTime)"
        case .checked: return "Checked in"
        case .home: return "Home safe"
        case .missed: return "Sound in \(status.ringTime)"
        case .sound, .call: return "Playing a sound"
        }
    }
}

// MARK: - Dynamic Island

enum IslandInk {
    static let blue = Color(0x8FA2FF)
    static let bright = Color(0xAFC0FF)
    static let coral = Color(0xFF8A96)
}

/// The Island's ring: 22 pt in the compact and minimal views, 28 pt expanded. Walking blue, due a
/// brighter blue that drains, missed a coral countdown; from 10:37 a closed coral ring with the speaker.
struct IslandRing: View {
    var status: ActivityStatus
    var size: CGFloat = 22

    var body: some View {
        ZStack {
            switch status.kind {
            case .walking:
                ActivityRing(fraction: status.ringFraction, color: IslandInk.blue, track: IslandInk.blue.opacity(0.2), size: size)
            case .due:
                ActivityRing(fraction: status.ringFraction, color: IslandInk.bright, track: IslandInk.blue.opacity(0.2), size: size)
            case .checked, .home:
                ActivityRing(fraction: 1, color: IslandInk.blue, track: IslandInk.blue.opacity(0.25), size: size)
            case .missed:
                ActivityRing(fraction: status.ringFraction, color: IslandInk.coral, track: IslandInk.coral.opacity(0.2), size: size)
            case .sound, .call:
                ActivityRing(fraction: 1, color: IslandInk.coral, track: IslandInk.coral.opacity(0.25), size: size)
                Icon(name: .sound, size: size / 2, color: IslandInk.coral, lineWidth: 1.3)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Compact, trailing: one short thing, ending 10 pt from the curve and clear of the camera. The
/// minutes, the due or sound countdown, or three bars while the sound plays.
struct IslandCompactTrailing: View {
    var status: ActivityStatus

    var body: some View {
        Group {
            switch status.kind {
            case .walking, .checked, .home:
                minutes
            case .due:
                Text(status.ringTime).font(.dmFixed(15, .semibold)).foregroundStyle(.white).monospacedDigit()
            case .missed:
                Text(status.ringTime).font(.dmFixed(15, .semibold)).foregroundStyle(IslandInk.coral).monospacedDigit()
            case .sound, .call:
                SoundBars()
            }
        }
        .lineLimit(1)
        .fixedSize()
    }

    /// "8 min": the number at 15, "min" at 13.
    private var minutes: some View {
        let parts = status.eta.split(separator: " ", maxSplits: 1).map(String.init)
        let number = parts.first ?? status.eta
        let unit = parts.count > 1 ? " " + parts[1] : ""
        return Text("\(Text(number).font(.dmFixed(15, .semibold)))\(Text(unit).font(.dmFixed(13, .semibold)))")
            .foregroundStyle(.white)
            .monospacedDigit()
    }
}

/// Three bars, 18 x 14, moving while the sound plays.
struct SoundBars: View {
    @State private var on = false

    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            bar(on ? 12 : 8)
            bar(on ? 8 : 14)
            bar(on ? 14 : 10)
        }
        .frame(width: 18, height: 14, alignment: .bottom)
        .onAppear { withAnimation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true)) { on = true } }
        .accessibilityHidden(true)
    }

    private func bar(_ h: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 2).fill(IslandInk.coral).frame(width: 4, height: h)
    }
}

/// Expanded, beside the camera on its centre line: Mom and Lia while walking, the countdown when
/// due, a check once she's checked in, Sound 0:59 at 10:36, then Playing a sound.
struct IslandExpandedTrailing: View {
    var status: ActivityStatus

    var body: some View {
        Group {
            switch status.kind {
            case .walking:
                ActivityFaces(size: 24, ring: 2, ringColor: .black, overlap: 8)
            case .due:
                Text(status.ringTime).font(.custom("Manrope-SemiBold", fixedSize: 20)).foregroundStyle(.white).monospacedDigit()
            case .checked, .home:
                Icon(name: .check, size: 22, color: IslandInk.blue, lineWidth: 1.6)
            case .missed:
                Text("Sound \(status.ringTime)").font(.dmFixed(15, .semibold)).foregroundStyle(IslandInk.coral).monospacedDigit()
            case .sound, .call:
                Text("Playing a sound").font(.dmFixed(13, .semibold)).foregroundStyle(IslandInk.coral)
            }
        }
        .lineLimit(1)
        .fixedSize()
    }
}

/// Expanded, below the camera (y 56 to 100): one job. The minutes and arrival while walking or
/// checked; I'm OK when due and through the missed steps; Open SORA to call at 10:38.
struct IslandExpandedBottom: View {
    var status: ActivityStatus

    var body: some View {
        switch status.kind {
        case .walking, .checked, .home:
            Text("\(status.eta), \(status.homeAt.replacingOccurrences(of: "Home at ", with: "home "))").font(.dmFixed(17, .semibold)).foregroundStyle(.white)
                .monospacedDigit()
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        case .due, .missed, .sound:
            Link(destination: URL(string: "sora://checkin")!) {
                Text("I'm OK").font(.dmFixed(17, .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(Color(0x4A62B5)))
            }
        case .call:
            Link(destination: URL(string: "sora://open")!) {
                Text("Open SORA to call").font(.dmFixed(17, .semibold)).foregroundStyle(Ink.coralInk)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(Ink.coralWash))
            }
        }
    }
}

/// The expanded Island as one 380 x 120 view, for the in-app stage: the ring and the trailing item
/// on the camera's centre line (y 18.3), the bottom region from y 56 to 100, 20 pt margins.
struct IslandExpanded: View {
    var status: ActivityStatus

    var body: some View {
        ZStack(alignment: .topLeading) {
            IslandRing(status: status, size: 28).offset(x: 20, y: 4.33)
            IslandExpandedTrailing(status: status)
                .frame(width: 340, height: 36.67, alignment: .trailing)
                .offset(x: 20, y: 0)
            IslandExpandedBottom(status: status)
                .frame(width: 340, height: 44)
                .offset(x: 20, y: 56)
        }
        .frame(width: 380, height: 120, alignment: .topLeading)
    }
}
