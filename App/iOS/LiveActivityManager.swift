import ActivityKit
import Foundation

/// Starts and updates the walk's Live Activity (the widget extension draws it). Demos record the
/// in-app stage instead, because the Simulator can't script the system Lock Screen.
@MainActor
final class LiveActivityManager {
    static let shared = LiveActivityManager()
    private var activity: Activity<WalkActivity>?

    func start(model: WalkModel) {
        guard Launch.demo.isEmpty, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = ActivityStatus(kind: .walking, eta: model.eta, homeAt: model.homeAt)
        activity = try? Activity.request(attributes: WalkActivity(), content: .init(state: state, staleDate: nil))
    }

    func update(_ status: ActivityStatus) {
        guard let activity else { return }
        Task { await activity.update(.init(state: status, staleDate: nil)) }
    }

    func end() {
        guard let activity else { return }
        Task { await activity.end(.init(state: ActivityStatus(kind: .home), staleDate: nil), dismissalPolicy: .default) }
    }
}
