import ActivityKit
import SwiftUI
import WidgetKit

@main
struct SORAWidgets: WidgetBundle {
    init() { SoraFont.register() }
    var body: some Widget { WalkLiveActivity() }
}

/// The walk on the Lock Screen and in the Dynamic Island, on Apple's Live Activity layout (board 7
/// and the Live Activity kit). The button opens SORA; check-ins are confirmed in the app.
struct WalkLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WalkActivity.self) { context in
            LiveActivityCard(status: context.state)
                .overlay(ContainerRelativeShape().strokeBorder(Color.white.opacity(0.5), lineWidth: 1))
                .activityBackgroundTint(Color.white.opacity(0.78))
                .activitySystemActionForegroundColor(Ink.navy)
        } dynamicIsland: { context in
            DynamicIsland {
                // The ring and the trailing item sit beside the camera; the bottom region does one job.
                DynamicIslandExpandedRegion(.leading) {
                    IslandRing(status: context.state, size: 28)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    IslandExpandedTrailing(status: context.state)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    IslandExpandedBottom(status: context.state)
                }
            } compactLeading: {
                IslandRing(status: context.state)
            } compactTrailing: {
                IslandCompactTrailing(status: context.state)
            } minimal: {
                IslandRing(status: context.state)
            }
            .contentMargins(.all, 20, for: .expanded)
            .widgetURL(URL(string: "sora://open"))
        }
    }
}
