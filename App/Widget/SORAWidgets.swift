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
            LiveActivityCard(status: context.state)
                .activityBackgroundTint(context.state.coral ? Ink.coralWash.opacity(0.92) : Color.white.opacity(0.7))
                .activitySystemActionForegroundColor(Ink.navy)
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
    }
}
