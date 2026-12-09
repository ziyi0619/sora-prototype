import AppIntents
import Foundation

/// Starts a walk home from Siri, Shortcuts, Spotlight or the Action button.
struct StartWalkIntent: AppIntent {
    static let title: LocalizedStringResource = "Walk home with Mom & Lia"
    static let description = IntentDescription(
        "Starts a walk home. Mom and Lia can see you until you're home, then sharing ends.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        NotificationCenter.default.post(name: .soraStartWalk, object: nil)
        return .result(dialog: "Walking home with Mom and Lia. They can see you until you're home.")
    }
}

struct SORAShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartWalkIntent(),
            phrases: [
                "Walk home with Mom & Lia in \(.applicationName)",
                "Walk me home with \(.applicationName)",
                "Start a walk in \(.applicationName)",
            ],
            shortTitle: "Walk home",
            systemImageName: "figure.walk")
    }
}
