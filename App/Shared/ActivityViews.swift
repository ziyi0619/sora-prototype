import SwiftUI
#if os(iOS)
import ActivityKit

/// The walk's Live Activity, shared by the app and its widget extension.
struct WalkActivity: ActivityAttributes {
    typealias ContentState = ActivityStatus
    var walker: String = "Mei"
}
#endif

/// What the Live Activity shows. One status line and the ring; no route strip.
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
        case .walking, .due, .checked: return "\(eta) · \(homeAt)"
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

/// The Lock Screen Live Activity: her face with Mom and Lia, one line, the ring.
/// The button opens SORA; on the Lock Screen nothing is confirmed without opening the app.
struct LiveActivityCard: View {
    var status: ActivityStatus
    var openURL: URL? = URL(string: "sora://open")

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack(alignment: .topLeading) {
                    Image("mei").resizable().scaledToFill().frame(width: 36, height: 36).clipShape(Circle())
                        .padding(2).background(Circle().fill(.white))
                    small("mom").offset(x: 26, y: 20)
                    small("lia").offset(x: 40, y: 20)
                }
                .frame(width: 58, height: 46, alignment: .topLeading)
                .padding(.top, 7)
                .frame(height: status.kind == .due ? 62 : 54, alignment: .top)
                VStack(alignment: .leading, spacing: 2) {
                    Text(status.title).textStyle(.button, status.coral ? Ink.coralDeep : Ink.navy).fixedSize(horizontal: false, vertical: true)
                    Text(status.line).textStyle(.meta, status.coral ? Ink.coralDeep : Ink.body).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                CheckInRing(state: status.ring, size: status.kind == .due ? 62 : 54,
                            label: status.kind == .due ? "Check-in" : (status.coral ? "Sound" : "I'm OK"))
            }
            if let b = status.button {
                Link(destination: openURL ?? URL(string: "sora://open")!) {
                    Text(b).textStyle(.button, status.coral ? Ink.coralInk : .white)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(Capsule().fill(status.coral ? Ink.coralWash : Ink.action))
                        .overlay(Capsule().strokeBorder(status.coral ? Ink.coral.opacity(0.25) : .clear, lineWidth: 1))
                }
            }
        }
        .padding(16)
    }

    private func small(_ name: String) -> some View {
        Image(name).resizable().scaledToFill().frame(width: 18, height: 18).clipShape(Circle())
            .padding(3.5).background(Circle().fill(.white))
    }
}

/// Dynamic Island, compact: the ring on the left, one short status on the right.
struct IslandCompactTrailing: View {
    var status: ActivityStatus
    var body: some View {
        Text(text)
            .textStyle(.islandText, status.coral ? Color(0xFF8A9A) : .white)
            .lineLimit(1)
            .monospacedDigit()
    }
    private var text: String {
        switch status.kind {
        case .walking, .checked: return status.eta
        case .due: return "Check-in \(status.ringTime)"
        case .missed: return "Sound \(status.ringTime)"
        case .sound, .call: return "Playing a sound"
        case .home: return "Home safe!"
        }
    }
}

struct IslandRing: View {
    var status: ActivityStatus
    var size: CGFloat = 24
    var body: some View {
        if status.kind == .sound || status.kind == .call {
            Circle().fill(Color(0xFF8A9A)).frame(width: size, height: size)
                .overlay(Icon(name: .sound, size: size * 13 / 24, color: .black, lineWidth: 1.4))
        } else {
            CheckInRing(state: status.ring, size: size, palette: .islandDark, showsText: false)
        }
    }
}

/// Dynamic Island, expanded: one job per state. Due shows only I'm OK; otherwise the line and the ring.
struct IslandExpanded: View {
    var status: ActivityStatus
    var body: some View {
        if status.kind == .due {
            Link(destination: URL(string: "sora://checkin")!) {
                Text("I'm OK").textStyle(.button, .white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(Ink.action))
            }
        } else {
            HStack {
                Text(status.coral ? status.line : status.title)
                    .textStyle(.button, status.coral ? Color(0xFF8A9A) : .white).lineLimit(1)
                Spacer()
                IslandRing(status: status, size: 32)
            }
        }
    }
}
