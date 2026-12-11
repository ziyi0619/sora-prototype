import ActivityKit
import SwiftUI
import WidgetKit

@main
struct SORAWidgets: WidgetBundle {
    init() { SoraFont.register() }
    var body: some Widget { WalkLiveActivity() }
}

/// The walk on the Lock Screen and in the Dynamic Island: one status line and the ring.
/// The button opens SORA; check-ins are confirmed in the app.
struct WalkLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WalkActivity.self) { context in
            WalkActivityContent(status: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    IslandExpanded(status: context.state).padding(.horizontal, 6)
                }
            } compactLeading: {
                IslandRing(status: context.state)
            } compactTrailing: {
                IslandCompactTrailing(status: context.state)
            } minimal: {
                IslandRing(status: context.state, size: 25)
            }
            .widgetURL(URL(string: "sora://open"))
        }
        // On Apple Watch the same Live Activity shows in the Smart Stack, with its own layout.
        .supplementalActivityFamilies([.small])
    }
}

/// The Lock Screen card on iPhone; on Apple Watch, the Smart Stack card (board B10).
struct WalkActivityContent: View {
    @Environment(\.activityFamily) private var family
    var status: ActivityStatus

    var body: some View {
        switch family {
        case .small:
            SmartStackCard(status: status)
                .activityBackgroundTint(Color(0x1B1F45, 0.58))
                .activitySystemActionForegroundColor(.white)
        default:
            LiveActivityCard(status: status)
                .activityBackgroundTint(status.coral ? Ink.coralWash.opacity(0.92) : Color.white.opacity(0.7))
                .activitySystemActionForegroundColor(Ink.navy)
        }
    }
}

/// Board B10: the minutes and her arrival, her face with Mom and Lia, one line to the home disc.
/// When a check-in is due, the card gets an I'm OK button.
struct SmartStackCard: View {
    var status: ActivityStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(status.eta).font(.manrope(22, extraBold: true)).foregroundStyle(.white).fixedSize()
                Spacer(minLength: 4)
                Text(status.kind == .due ? status.ringTime : status.homeAt.replacingOccurrences(of: "Home at", with: "home"))
                    .font(.dmSans(15, .medium)).foregroundStyle(.white.opacity(0.86)).monospacedDigit().fixedSize()
            }
            if status.kind == .due {
                Link(destination: URL(string: "sora://checkin")!) {
                    Text("I'm OK").font(.manrope(17)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(Capsule().fill(Ink.action))
                }
            } else {
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(0xAFC0FF)).frame(height: 4).padding(.leading, 28).padding(.trailing, 12)
                    HStack(spacing: 0) {
                        face("mei", 25, ring: 2.5)
                        Spacer(minLength: 0)
                        Circle().fill(.white).frame(width: 24, height: 24)
                            .overlay(Icon(name: .house, size: 14, color: Ink.navy, cut: .white, filled: true, lineWidth: 1.3))
                    }
                    HStack(spacing: -6) { face("mom", 15, ring: 1.5); face("lia", 15, ring: 1.5) }
                        .offset(x: 34, y: -16)
                }
                .frame(height: 30)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func face(_ name: String, _ d: CGFloat, ring: CGFloat) -> some View {
        Image(name).resizable().scaledToFill().frame(width: d, height: d).clipShape(Circle())
            .padding(ring).background(Circle().fill(.white))
    }
}
