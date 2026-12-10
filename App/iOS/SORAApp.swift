import SwiftUI
import Combine
import LocalAuthentication
import AVFoundation

extension Notification.Name {
    static let soraStartWalk = Notification.Name("soraStartWalk")
}

@main
struct SORAApp: App {
    init() { SoraFont.register() }

    var body: some Scene {
        WindowGroup {
            Root()
                .preferredColorScheme(Launch.midnight ? .dark : .light)
        }
    }
}

/// Picks the phone for the demo: Mei's, Mom's, or flow 7's stage. Without `-demo` it opens on
/// Start a walk and everything works by hand.
struct Root: View {
    @State private var walk = WalkModel()
    @State private var mom = MomModel()
    @State private var stage = StageModel()
    @State private var started = false
    private let demo = Launch.demo

    var body: some View {
        Group {
            if demo.hasPrefix("mom") {
                MomScreen(model: mom)
                    .simultaneousGesture(TapGesture().onEnded { mom.takeOver() })
            } else if demo == "lockscreen" || demo == "island" {
                StageScreen(model: stage)
            } else {
                WalkerScreen(model: walk)
                    .simultaneousGesture(TapGesture().onEnded { walk.takeOver() })
            }
        }
        .onAppear(perform: start)
        .onReceive(NotificationCenter.default.publisher(for: .soraStartWalk)) { _ in
            if walk.screen == .pick { walk.startWalk() }
        }
        .onOpenURL { url in
            if url.host == "checkin" { walk.checkIn() }
        }
    }

    private func start() {
        guard !started else { return }
        started = true
        if demo.hasPrefix("mom") {
            mom.director.run(PhoneDemos.mom(demo, mom))
        } else if demo == "lockscreen" || demo == "island" {
            stage.director.run(PhoneDemos.stage(demo, stage))
        } else if demo.isEmpty {
            walk.screen = .pick
            walk.chromeShown = false
            walk.walkStarted = false
            walk.progress = Route.atStart
            walk.eta = "13 min"; walk.miles = "0.7 mi"
            walk.turnDistance = "0.1 mi"; walk.turnStreet = "Right on Amsterdam Ave"
        } else {
            walk.director.run(PhoneDemos.mei(demo.replacingOccurrences(of: "-rm", with: ""), walk))
        }
    }
}

/// Stopping a help alert needs Face ID. If Face ID fails, the alert stays on.
enum FaceIDCheck {
    @MainActor
    static func run(_ done: @escaping @MainActor (Bool) -> Void) {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            // No Face ID enrolled (the Simulator): show the board's prompt and accept, so it can be tried by hand.
            done(true)
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Stop the alert to Mom and Lia") { ok, _ in
            Task { @MainActor in done(ok) }
        }
    }
}
