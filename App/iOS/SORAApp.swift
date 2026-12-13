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

/// Picks the phone for the demo: Mei's, Mom's, flow 7's stage, Home, Your circle or You. Without
/// `-demo` it opens on Home, and everything works by hand: the walk starts in place from Home,
/// then Home safe, and Done comes back to Home.
struct Root: View {
    @State private var router = Router()
    @State private var walk = WalkModel()
    @State private var mom = MomModel()
    @State private var stage = StageModel()
    @State private var circle = CircleModel()
    @State private var you = YouModel()
    @State private var login = LoginModel()
    @State private var protect = ProtectModel()
    @State private var streetLight = StreetLightModel()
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
            case .streetlight:
                // The street light demo: Home safe, then 14.2, 14.5 and the 14.6 toast.
                StreetLightDemoHost(model: streetLight)
            case .login:
                // Sign in goes to Home.
                LoginRoot(model: login) {
                    prepareWalk()
                    router.screen = .home
                }
            case .home, .walker, .protect, .circle, .you:
                // The tabs. Home is the walk's own map, so the walk starts in place, and the tab bar
                // slides away while she walks.
                MainTabs(router: router, walk: walk, midnight: Launch.midnight) {
                    ProtectTab(model: protect, midnight: Launch.midnight)
                } circle: {
                    CircleTab(model: circle, midnight: Launch.midnight)
                } you: {
                    YouScreen(model: you, midnight: youMidnight)
                }
            }
        }
        // "Not in this prototype yet", over every screen.
        .overlay(alignment: .top) { PrototypeNoteToast().ignoresSafeArea() }
        // 14.6: the street light report's toast, from Protect or the report sheet.
        .overlay { StreetLightToastHost() }
        .transition(.opacity)
        .animation(.easeOut(duration: 0.35), value: router.screen)
        // White status bar on the deep glass (Home, her door and Home safe, the fake call).
        .preferredColorScheme(deepGlass || Launch.midnight ? .dark : .light)
        .onAppear(perform: start)
        .onReceive(NotificationCenter.default.publisher(for: .soraStartWalk)) { _ in
            if walk.screen == .pick { walk.homeB1 ? walk.startFromHome() : walk.startWalk() }
        }
        .onOpenURL { url in
            if url.host == "checkin" { walk.checkIn() }
        }
    }

    /// White status text over Home's sky band, the deep glass of her door and Home safe, and the fake call.
    private var deepGlass: Bool {
        switch router.screen {
        case .login: return true
        case .you: return youMidnight
        case .circle, .protect: return Launch.midnight
        case .home, .walker:
            if walk.screen == .pick && walk.homeB1 { return true }
            return walk.screen == .homeSafe || walk.fakeCallShown || (walk.arrival != .none && walk.arrival != .oneMinute)
        default: return false
        }
    }

    private var youMidnight: Bool { Launch.midnight || demo == "you-midnight" }

    /// Her face on Home opens You. Back goes home; Your circle comes back to You.
    private func openYou() {
        walk.takeOver()
        router.screen = .you
    }

    /// Ready for a new walk on Home (B1), from tonight's start. Back on Home after a walk
    /// (B1 · 7), she's at her door and nothing of the walk stays.
    private func prepareWalk(back: Bool = false) {
        walk.homeB1 = true
        walk.b1Back = back
        walk.circle = walk.tonightCircle
        walk.dating = walk.tonight == .nightOut
        walk.commute = walk.tonight == .commute
        walk.alertsOnly = ["ana"]
        walk.sharingStoppedFor = nil
        walk.whoSheet = false
        walk.safetyDetail = .none
        walk.quickExit = false
        walk.momFace = .away
        walk.liaFace = .away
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
        walk.progress = back ? 0.93 : Route.atStart
        walk.eta = "13 min"; walk.homeAt = "Home at 10:42"; walk.miles = "0.7 mi"
        walk.turnDistance = "0.1 mi"; walk.turnStreet = "Right on Amsterdam Ave"; walk.turnIsHome = false
        walk.setCountdown(299)
    }

    /// Done on Home safe: back on Home, with nothing of the walk on her screen (B1 · 7).
    private func backHome() {
        router.screen = .home
        withAnimation(.easeInOut(duration: 0.35)) { prepareWalk(back: true) }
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
        // Home's ways out: her face opens You, See all opens Your people in the Circle tab, Ana's
        // strip her walk. The offer opens 2.1 in place.
        walk.onYou = { openYou() }
        walk.onCircle = {
            circle.path = [.people]
            router.screen = .circle
        }
        walk.onAna = { openAna(fromUser: true) }
        you.onBack = { router.screen = .home }
        you.onCircle = {
            circle.path = [.people]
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
            // 9.1: Home, with Ana's walk as a strip under the pill (B1 · 5).
            prepareWalk()
            walk.anaStrip = .walking
            router.screen = .home
            mom.director.run(PhoneDemos.ana(mom, router: router, open: { openAna(fromUser: false) }))
        case "home", "home-midnight", "home-nightout", "home-commute", "home-traveling":
            prepareWalk()
            router.screen = .home
            walk.director.run(PhoneDemos.home(demo, walk))
        case "start":
            prepareWalk()
            walk.director.run(PhoneDemos.start(walk, router: router))
        case "arc":
            prepareWalk()
            walk.director.run(PhoneDemos.arc(walk, router: router))
        case "circle":
            // 11.1 Your people, pushed in the Circle tab as from See all.
            circle.path = [.people]
            router.screen = .circle
            circle.director.run(PhoneDemos.circle(circle))
        case "circle-tab":
            router.screen = .circle
            circle.director.run(PhoneDemos.circleTab(circle))
        case "login":
            router.screen = .login
            login.director.run(PhoneDemos.login(login))
        case "protect":
            router.screen = .protect
            protect.director.run(PhoneDemos.protect(protect))
        case "streetlight":
            router.screen = .streetlight
            streetLight.director.run(PhoneDemos.streetlight(streetLight))
        case "commute":
            walk.director.run(PhoneDemos.commuteModes(walk, mom: mom, router: router))
        case "newmode":
            prepareWalk()
            router.screen = .home
            walk.director.run(PhoneDemos.newMode(walk))
        case "you", "you-midnight":
            router.screen = .you
            you.director.run(PhoneDemos.you(you, midnight: demo == "you-midnight"))
        case "film":
            walk.director.run(PhoneDemos.film(walk, mom: mom, router: router, open: { openAna(fromUser: false) }))
        case "":
            // A tester starts at the beginning: Login, then Home.
            prepareWalk()
            router.screen = .login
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
