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
        // The demo's walk is chosen before any map is built.
        Route.walk = Launch.walk
        SoraFont.register()
        MainActor.assumeIsolated { StallLog.shared.start() }
    }

    var body: some Scene {
        WindowGroup {
            Root()
        }
    }
}

/// Picks the phone for the demo: Mei's, Mom's, flow 7's stage, Home or Your circle. Without
/// `-demo` it opens on Home, and everything works by hand: Walk me home, the walk, Home safe, Done.
struct Root: View {
    @State private var router = Router()
    @State private var home = HomeModel()
    @State private var walk = WalkModel()
    @State private var mom = MomModel()
    @State private var stage = StageModel()
    @State private var circle = CircleModel()
    @State private var you = YouModel()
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
                HomeCScreen(model: home, onWalk: { walkMeHome(fromUser: true) }, onAna: { openAna(fromUser: true) },
                            onYou: { openYou() })
                    .simultaneousGesture(TapGesture().onEnded { home.takeOver() })
            case .circle:
                CircleScreen(model: circle)
            case .you:
                YouScreen(model: you, midnight: youMidnight)
            case .walker:
                WalkerScreen(model: walk)
                    .simultaneousGesture(TapGesture().onEnded { walk.takeOver() })
            }
        }
        .transition(.opacity)
        .animation(.easeOut(duration: 0.35), value: router.screen)
        // White status bar on the deep glass (Home, her door and Home safe, the fake call).
        .preferredColorScheme(deepGlass || Launch.midnight ? .dark : .light)
        .onAppear(perform: start)
        .onReceive(NotificationCenter.default.publisher(for: .soraStartWalk)) { _ in
            if walk.screen == .pick { walk.startWalk() }
        }
        .onOpenURL { url in
            if url.host == "checkin" { walk.checkIn() }
        }
    }

    /// Home and Home safe are deep glass; so is her door once the glass rises, and the fake call.
    private var deepGlass: Bool {
        switch router.screen {
        case .home: return true
        case .you: return youMidnight
        case .walker:
            return walk.screen == .homeSafe || walk.fakeCallShown || (walk.arrival != .none && walk.arrival != .oneMinute)
        default: return false
        }
    }

    private var youMidnight: Bool { Launch.midnight || demo == "you-midnight" }

    /// Her face on Home opens You. Back goes home; Your circle comes back to You.
    private func openYou() {
        home.takeOver()
        router.screen = .you
    }

    /// Ready for a new walk on the pick sheet, from 72 St.
    private func prepareWalk() {
        walk.screen = .pick
        walk.chromeShown = false
        walk.startPreset = false
        walk.walkStarted = false
        walk.arrival = .none
        walk.homeTextShown = false
        walk.doorSheet = false
        walk.heartFromMom = false
        walk.helpRaised = false
        walk.help = .none
        walk.missed = .none
        walk.words = .none
        walk.report = .none
        walk.homeToast = nil
        walk.progress = Route.atStart
        walk.eta = "13 min"; walk.homeAt = "Home at 10:42"; walk.miles = "0.7 mi"
        walk.turnDistance = "0.1 mi"; walk.turnStreet = "Right on Amsterdam Ave"; walk.turnIsHome = false
        walk.setCountdown(299)
    }

    /// Walk me home (2.0): the walk sheet over the light map.
    private func walkMeHome(fromUser: Bool) {
        if fromUser { home.takeOver(); prepareWalk() }
        router.screen = .walker
    }

    /// Done on Home safe: back on Home, with nothing of the walk on her screen.
    private func backHome() {
        router.screen = .home
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { prepareWalk() }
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
        walk.onDone = { backHome() }
        you.onBack = { router.screen = .home }
        you.onCircle = {
            circle.onBack = { router.screen = .you }
            router.screen = .circle
        }
        circle.onBack = { router.screen = .home }
        circle.onOpenWalk = { openAna(fromUser: true) }
        switch demo {
        case _ where demo.hasPrefix("mom"):
            router.screen = .watcher
            mom.director.run(PhoneDemos.mom(demo, mom))
        case "lockscreen", "lockscreen-checkin", "island":
            router.screen = .stage
            stage.director.run(PhoneDemos.stage(demo, stage))
        case "ana":
            // 9.1: Home, with Ana's walk as a row under the headline.
            home.anaWalking = true
            router.screen = .home
            mom.director.run(PhoneDemos.ana(mom, router: router, open: { openAna(fromUser: false) }))
        case "home", "home-midnight", "home-dating":
            router.screen = .home
            home.director.run(PhoneDemos.home(demo, home))
        case "start":
            walk.director.run(PhoneDemos.start(walk, router: router))
        case "arc":
            walk.director.run(PhoneDemos.arc(walk, home: home, router: router))
        case "circle":
            router.screen = .circle
            circle.director.run(PhoneDemos.circle(circle))
        case "you", "you-midnight":
            router.screen = .you
            you.director.run(PhoneDemos.you(you, midnight: demo == "you-midnight"))
        case "film":
            // By 10:44, back on Home, Ana is walking.
            home.anaWalking = true
            walk.director.run(PhoneDemos.film(walk, mom: mom, router: router, open: { openAna(fromUser: false) }))
        case "":
            prepareWalk()
            router.screen = .home
        default:
            walk.director.run(PhoneDemos.mei(demo.replacingOccurrences(of: "-rm", with: ""), walk))
        }
    }
}

/// Stopping a help alert needs Face ID. If Face ID fails, the alert stays on.
enum FaceIDCheck {
    /// Face ID is set up on this device (not on the Simulator or in a browser).
    @MainActor
    static var available: Bool {
        var error: NSError?
        return LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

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
