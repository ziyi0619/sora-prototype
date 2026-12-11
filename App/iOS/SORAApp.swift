import SwiftUI
import Combine
import LocalAuthentication
import AVFoundation

extension Notification.Name {
    static let soraStartWalk = Notification.Name("soraStartWalk")
}

@main
struct SORAApp: App {
    init() {
        SoraFont.register()
        MainActor.assumeIsolated { StallLog.shared.start() }
    }

    var body: some Scene {
        WindowGroup {
            Root()
                .preferredColorScheme(Launch.midnight ? .dark : .light)
        }
    }
}

/// Picks the phone for the demo: Mei's, Mom's, flow 7's stage, Home or Your circle. Without
/// `-demo` it opens on Start a walk and everything works by hand.
struct Root: View {
    @State private var router = Router()
    @State private var walk = WalkModel()
    @State private var mom = MomModel()
    @State private var stage = StageModel()
    @State private var circle = CircleModel()
    @State private var started = false
    private let demo = Launch.demo

    var body: some View {
        Group {
            switch router.screen {
            case .watcher:
                MomScreen(model: mom)
                    .simultaneousGesture(TapGesture().onEnded { mom.takeOver() })
            case .stage:
                StageScreen(model: stage)
            case .home:
                HomeScreen { openAna(fromUser: true) }
            case .circle:
                CircleScreen(model: circle)
            case .walker:
                WalkerScreen(model: walk)
                    .simultaneousGesture(TapGesture().onEnded { walk.takeOver() })
            }
        }
        .transition(.opacity)
        .animation(.easeOut(duration: 0.35), value: router.screen)
        .onAppear(perform: start)
        .onReceive(NotificationCenter.default.publisher(for: .soraStartWalk)) { _ in
            if walk.screen == .pick { walk.startWalk() }
        }
        .onOpenURL { url in
            if url.host == "checkin" { walk.checkIn() }
        }
    }

    /// Mei opens Ana's walk from Home (flow 9): Mom's view of a walk, with Ana's face.
    private func openAna(fromUser: Bool) {
        if fromUser { mom.takeOver() }
        mom.watched = "ana-close"; mom.watchedName = "Ana"
        mom.eta = "6 min"; mom.homeAt = "Home at 10:50"; mom.miles = "0.3 mi"; mom.homeTime = "10:50 PM"
        mom.mapPreset = .start; mom.progress = Route.atStart; mom.screen = .watching
        router.screen = .watcher
    }

    private func start() {
        guard !started else { return }
        started = true
        switch demo {
        case _ where demo.hasPrefix("mom"):
            router.screen = .watcher
            mom.director.run(PhoneDemos.mom(demo, mom))
        case "lockscreen", "island":
            router.screen = .stage
            stage.director.run(PhoneDemos.stage(demo, stage))
        case "ana":
            router.screen = .home
            mom.director.run(PhoneDemos.ana(mom, router: router, open: { openAna(fromUser: false) }))
        case "circle":
            router.screen = .circle
            circle.director.run(PhoneDemos.circle(circle))
        case "film":
            walk.director.run(PhoneDemos.film(walk, mom: mom, router: router, open: { openAna(fromUser: false) }))
        case "":
            walk.screen = .pick
            walk.chromeShown = false
            walk.walkStarted = false
            walk.progress = Route.atStart
            walk.eta = "13 min"; walk.miles = "0.7 mi"
            walk.turnDistance = "0.1 mi"; walk.turnStreet = "Right on Amsterdam Ave"
        default:
            walk.director.run(PhoneDemos.mei(demo.replacingOccurrences(of: "-rm", with: ""), walk))
        }
        // The watch Smart Stack spike: the iPhone's Live Activity, started on its own.
        if Launch.startsLiveActivity { LiveActivityManager.shared.start(model: walk) }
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
