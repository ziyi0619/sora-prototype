import SwiftUI
import Observation
#if os(iOS)
import UIKit
#elseif os(watchOS)
import WatchKit
#endif

/// Haptics carry meaning: a light tick when a check-in is due, success when she checks in,
/// rising taps while she holds for help, one tap on the watch when help is sent.
@MainActor
enum Haptic {
    static func tick() { play(0) }
    static func rise(_ step: Int) { play(step >= 3 ? 2 : (step >= 1 ? 1 : 0)) }
    static func strong() { play(2) }
    static func success() { note(true) }
    static func warning() { note(false) }

    private static func play(_ level: Int) {
        #if os(iOS)
        let style: UIImpactFeedbackGenerator.FeedbackStyle = level == 0 ? .light : (level == 1 ? .medium : .heavy)
        UIImpactFeedbackGenerator(style: style).impactOccurred()
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(level == 2 ? .directionUp : .click)
        #endif
    }

    private static func note(_ success: Bool) {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(success ? .success : .warning)
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(success ? .success : .notification)
        #endif
    }
}

/// Everything Mei's phone and watch show during a walk. The demo scripts and a person's taps
/// go through the same methods, so a recording and a hands-on try behave the same.
@MainActor
@Observable
final class WalkModel {
    // MARK: Screens
    enum Screen: Equatable { case pick, walking, homeSafe }
    enum Sheet: Equatable { case full, compact }
    enum Hold: Equatable { case rest, holding, full }
    /// Hold for help after the hold: the alert goes out, then is confirmed.
    enum Help: Equatable { case none, sending, sent, cancelAsk, faceID, faceIDFailed }
    /// The missed check-in ladder, in place.
    enum Missed: Equatable { case none, sending, alertSent, sound, call }
    enum Arrival: Equatable { case none, oneMinute, atDoor, folding, folded, hearts }
    enum Words: Equatable { case none, onMap, inSheet }
    /// Flow 14: why, then where, then whether to add the time and place.
    enum ReportStep: Equatable { case none, reasons, services(String), details(String, String) }

    var screen: Screen = .walking
    var theme: Theme = Launch.midnight ? .night : .day
    var clock = "10:34"

    // The walk
    var progress: Double = 0.45
    var eta = "8 min"
    var homeAt = "Home at 10:42"
    var miles: String? = "0.4 mi"
    var turnDistance = "0.3 mi"
    var turnStreet = "Right on W 84th St"
    var turnIsHome = false
    var ring: RingState = .running(fraction: 299 / 300, time: "4:59")
    var countdown: Double = 299
    var sheet: Sheet = .full

    // Her circle
    /// Who walks with her tonight. Flow 10 is Mom only.
    var circle: [String] = ["mom", "lia"]
    var liaLeaving = false
    /// Commute: mint in the glow behind her face, a bus-stop pin where the walk begins.
    var commute = false
    /// Dating & Nights Out (flow 16): Lia walks with her, a rose glow, a Fake call on the sheet,
    /// and the one-minute step vibrates instead of playing a sound.
    var dating = false
    /// 16.2: a simulated incoming call from Lia over the walk.
    var fakeCallShown = false
    /// Call me away, answered (P7): when the call started.
    var callAnsweredAt: Date?
    /// She asked for help on this walk, so Home safe offers Report what happened.
    var helpRaised = false
    /// Flow 14's sheet over Home safe.
    var report: ReportStep = .none
    /// A short note on Home safe, where there's no map: "Copied. Opening stopaapihate.org".
    var homeToast: String?
    var walkMinutes = "13 min"
    /// Done on Home safe goes back to Home; the app's root sets this.
    @ObservationIgnored var onDone: (() -> Void)?
    var signalLost = false
    /// 4.3c: her alert is out but its delivery isn't confirmed yet. The sheet says "Couldn't confirm
    /// delivery", and the turn card shows no signal. Alert sent appears only once it's confirmed.
    var helpUnconfirmed = false
    /// 4.5: her SORA PIN on a plain keypad, the other way to stop an alert.
    var pinEntry = false
    var pinDigits = ""
    var pinWrong = false
    /// She stopped the alert with her duress PIN: her phone shows a normal cancel (4.5d), while
    /// Mom and Lia's alert stays on (M4.5d). Nothing on her screen differs.
    var duress = false
    // MARK: Modes with their own tools (5.5)

    /// Same frame, different tools: the docked card, the map and Hold for help stay; the middle of
    /// the sheet carries the mode's tools.
    enum Tools: Equatable {
        case none
        case nightBar, nightHome          // N1 at the bar; N3 on the way home
        case commuteBus, commuteOff       // C1 quiet mode on the bus; C1b off her usual way
        case commuteStop, commuteFoot     // C2 back online at W 74 St; C3 on foot
        case travel, travelPhrase         // T1 in Tokyo; T2 the help phrase, shown large
    }
    var tools: Tools = .none

    /// A card in place of the turn card while there's no turn to give: who's standing by (N1), or
    /// quiet mode on the bus (C1).
    struct DockedNote: Equatable {
        var face: String
        var title: String
        var line: String
        var width: Double
    }
    var dockedNote: DockedNote?
    /// Under who can see her, the time where they are: "It's 7:12 AM for her" (T1).
    var statusSecondLine: String?
    /// "Until you arrive", on a walk to a hotel.
    var untilLine: String?
    /// "Checked in at 11:00 · Next check-in at 11:13" (N3).
    var checkedInLine: String?
    /// The ring's own check-in time at the bar (N1): "Check in at 11:00".
    var checkInAt = "11:00"

    /// Quiet mode on the bus: no check-in ring, no faces on her map, the route ahead faded (C1).
    var quietMode: Bool { tools == .commuteBus }
    var traveling: Bool { Route.walk == .tokyo }
    /// End night, End trip or End walk, on the left of Hold for help.
    var endLabel: String { dating ? "End night" : (commute ? "End trip" : "End walk") }

    /// N1, at the bar at 10:40: Lia is on standby. She knows where Mei is and who she's with, but
    /// not her live location; that starts when she heads home.
    func nightOutAtBar() {
        dating = true; commute = false; circle = ["lia"]
        screen = .walking; chromeShown = true; startPreset = false; walkStarted = true
        progress = Route.atStart; words = .none; arrival = .none
        momFace = .away; liaFace = .away
        tools = .nightBar
        dockedNote = DockedNote(face: "lia", title: "Lia is on standby", line: "", width: 358)
        checkInAt = "11:00"
        eta = "12 min"; homeAt = "Home at 11:20"; miles = "0.5 mi"
        walkMinutes = "12 min"; homeSafeTime = "11:20 PM"
        ring = .running(fraction: 1, time: "20:00")
    }

    /// N3, heading home at 11:08: live sharing starts, Lia's face lands beside her, and check-ins
    /// come every 5 min.
    func nightOutHeadingHome(land: Bool = true) {
        dating = true; commute = false; circle = ["lia"]
        tools = .nightHome
        dockedNote = nil
        progress = Route.atStart
        eta = "12 min"; homeAt = "Home at 11:20"; miles = "0.5 mi"
        turnDistance = "250 ft"; turnStreet = "Left on Broadway"; turnIsHome = false
        checkedInLine = "Checked in at 11:00 · Next check-in at 11:13"
        walkMinutes = "12 min"; homeSafeTime = "11:20 PM"
        setCountdown(299)
        if land { landFace(1) }
    }

    /// C1, on the bus at 11:31: quiet mode. SORA alerts Mom only if she leaves her usual way, so
    /// Mom's face isn't on the map and there's no check-in ring.
    func commuteOnBus() {
        commute = true; dating = false; circle = ["mom"]
        screen = .walking; chromeShown = true; walkStarted = true; arrival = .none
        progress = Route.atStart; words = .none
        momFace = .away; liaFace = .away
        tools = .commuteBus
        dockedNote = DockedNote(face: "mom", title: "Quiet mode", line: "Mom sees you only if you leave your usual way", width: 342)
        eta = "22 min"; homeAt = "Home at 11:53"; miles = "0.7 mi"
        etaNote = "Home at 11:53 · bus, then on foot"
        fromLabel = "W 74 St stop"; walkMinutes = "13 min"; homeSafeTime = "11:53 PM"
        turnDistance = "0.2 mi"; turnStreet = "Right on Columbus Ave"; turnIsHome = false
    }

    /// C1b, 11:33: she left her usual way. Quiet mode ends at once: Mom can see her now, and Mom's
    /// face lands on her map.
    func commuteOffWay() {
        withAnimation(.easeInOut(duration: 0.2)) {
            tools = .commuteOff
            dockedNote = DockedNote(face: "mom", title: "Off your usual way", line: "Mom can see you now", width: 300)
        }
        eta = "14 min"; homeAt = "Home at 11:47"; miles = "0.7 mi"; etaNote = nil
        homeSafeTime = "11:47 PM"
        setCountdown(299)
        landFace(0)
    }

    /// C2, at W 74 St at 11:40: no signal on the bus for 6 min, and back online at the stop. Her
    /// usual way resumes, with Mom walking with her.
    func commuteAtStop() {
        withAnimation(.easeInOut(duration: 0.2)) {
            tools = .commuteStop
            dockedNote = nil
            etaNote = nil
        }
        eta = "13 min"; homeAt = "Home at 11:53"; miles = "0.7 mi"; homeSafeTime = "11:53 PM"
        turnDistance = "0.2 mi"; turnStreet = "Right on Columbus Ave"; turnIsHome = false
        setCountdown(299)
        landFace(0)
    }

    /// C3, on foot at 11:44: Mom can see her until she's home.
    func commuteOnFoot() {
        withAnimation(.easeInOut(duration: 0.2)) { tools = .commuteFoot }
        startPreset = false
        progress = Route.commute1144
        eta = "9 min"; homeAt = "Home at 11:53"; miles = "0.5 mi"
        turnDistance = "0.5 mi"; turnStreet = "Left on W 84th St"; turnIsHome = false
        setCountdown(299)
    }

    /// T1, walking to the hotel in Tokyo at 9:12: Lia can see her until she arrives (it's 7:12 AM for
    /// Lia), Mom is on a break, and local help is in the sheet.
    func travelWalking() {
        dating = false; commute = false; circle = ["lia"]
        screen = .walking; chromeShown = true; walkStarted = true; arrival = .none
        words = .none
        tools = .travel
        dockedNote = nil
        untilLine = "Until you arrive"
        statusSecondLine = "It's 7:12 AM for her"
        eta = "8 min"; homeAt = "Arrive at 9:20"; miles = "0.5 km"
        etaNote = "Arrive at 9:20 · Your hotel"
        turnDistance = "450 m"; turnStreet = "Right at the next corner"; turnIsHome = false
        walkMinutes = "13 min"; homeSafeTime = "9:20 PM"
        setCountdown(299)
    }

    func showPhrase(_ on: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { tools = on ? .travelPhrase : .travel }
    }

    /// New mode, over Home (from + New mode).
    var newModeShown = false

    func showNewMode(_ on: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(on ? Motion.sheet : .easeIn(duration: 0.3)) { newModeShown = on }
    }

    /// Back on the plain walk, for the flows that don't use a mode's tools.
    func clearTools() {
        tools = .none; dockedNote = nil; statusSecondLine = nil; untilLine = nil; checkedInLine = nil
    }

    // MARK: Home, B1 "Choose tonight"

    /// Tonight's mode on Home: it sets who walks with her, the tint and the tools.
    enum Tonight: Equatable, CaseIterable { case nightwalk, nightOut, commute, traveling }
    /// Ana's walk on Home: while she walks (B1 · 5), and almost home after Mei's own walk (B1 · 7).
    enum AnaStrip: Equatable { case none, walking, almostHome }

    /// Home is the walk's own map with B1's offer and sheet over it; the walk starts in place.
    /// Flows that still open on the older walk sheet (2.1, 10.1, the film) leave it off.
    var homeB1 = false
    var tonight: Tonight = .nightwalk
    /// Back on Home after a walk (B1 · 7): "Next walk", from home, with nothing of the walk left.
    var b1Back = false
    var anaStrip: AnaStrip = .none
    /// B1's start: the map holds Home's framing while the route draws from her dot (M2, M3),
    /// then eases into the walking zoom (M4).
    var b1Drawing = false
    /// The recorder steps through the start: it holds at M2 (route drawn, faces not yet landed)
    /// until the demo moves on to M3 and M4.
    var b1Stepped = false
    /// Home's ways out: her face opens You, the offer opens Your circle, Ana's strip opens her walk,
    /// and + New mode opens Modes. The app's root sets these.
    @ObservationIgnored var onYou: (() -> Void)?
    @ObservationIgnored var onCircle: (() -> Void)?
    @ObservationIgnored var onAna: (() -> Void)?

    /// Who walks with her in each mode.
    var tonightCircle: [String] {
        switch tonight {
        case .nightwalk: return ["mom", "lia"]
        case .nightOut, .traveling: return ["lia"]
        case .commute: return ["mom"]
        }
    }

    /// Picking a mode re-tints the sky, the map, the selected tile and the button, and sets who
    /// walks with her. Her place and the time stay.
    func chooseTonight(_ t: Tonight, fromUser: Bool = true) {
        if fromUser { takeOver() }
        Haptic.tick()
        withAnimation(.easeInOut(duration: 0.35)) {
            tonight = t
            circle = tonightCircle
            dating = t == .nightOut
            commute = t == .commute
        }
    }

    /// B1's start, in place: the sheet becomes the walk sheet, Mom and Lia land beside her the
    /// moment she taps, then the map eases into the walking zoom (M2 to M4).
    func startFromHome(fromUser: Bool = true, stepped: Bool = false) {
        b1Stepped = stepped
        circle = pickedCircle ?? tonightCircle
        pickedCircle = nil
        dating = tonight == .nightOut
        commute = tonight == .commute
        b1Back = false
        anaStrip = .none
        // Each mode starts its own walk: Night out heading home from the bar (N3), Commute on the
        // bus in quiet mode (C1), Traveling in Tokyo (T1).
        let walk: Walk = {
            switch self.tonight {
            case .nightwalk: return .nightwalk
            case .nightOut: return .dating
            case .commute: return .commute
            case .traveling: return .tokyo
            }
        }()
        if Route.walk != walk { Route.walk = walk; progress = Route.atStart }
        switch tonight {
        case .nightwalk: clearTools()
        case .nightOut: clearTools(); nightOutHeadingHome(land: false)
        case .commute: clearTools(); commuteOnBus()
        case .traveling: clearTools(); travelWalking(); progress = Route.atStart
        }
        // M2: the route draws from her dot to her door in about 600 ms (the map does the drawing,
        // or crossfades it in with Reduce Motion) while the sheet becomes the walk sheet.
        b1Drawing = true
        startWalk(fromUser: fromUser)
        // M3: the people walking with her land beside her as the route reaches home. In quiet mode
        // on the bus nobody's face is on her map.
        let quiet = quietMode
        guard !stepped else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self else { return }
            if quiet { self.momFace = .away; self.liaFace = .away } else { self.landFaces() }
        }
        // M4: then the map eases into the walking zoom.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) { [weak self] in
            withAnimation(.easeInOut(duration: 0.35)) { self?.b1Drawing = false }
        }
    }

    /// Home's offer opens 2.1 Pick who walks with you over the map; its Start begins the walk
    /// through the same in-place start.
    var pickOpen = false
    /// P1 Choose tonight, at full height: every mode with its people and tools.
    var chooseOpen = false
    /// Who she picked on 2.1, for this walk only.
    var pickedCircle: [String]?
    /// The demo scrolls Home's sheet to here (pulled up, the tab bar minimized).
    var homeScrollTarget: CGFloat?

    func openPick(fromUser: Bool = true) {
        if fromUser { takeOver() }
        pickedMom = tonightCircle.contains("mom"); pickedLia = tonightCircle.contains("lia")
        withAnimation(Motion.sheet) { pickOpen = true }
    }

    func closePick(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { pickOpen = false }
    }

    func startFromPick(fromUser: Bool = true) {
        var who: [String] = []
        if pickedMom { who.append("mom") }
        if pickedLia { who.append("lia") }
        pickedCircle = who.isEmpty ? nil : who
        withAnimation(Motion.sheet) { pickOpen = false }
        startFromHome(fromUser: fromUser)
    }

    func openChooseTonight(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { chooseOpen = true }
    }

    func closeChooseTonight(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { chooseOpen = false }
    }

    /// The recorder's steps after M2: Mom and Lia land (M3), then the walking zoom (M4).
    func b1Step(_ step: Int) {
        if step == 3 { b1Stepped = false; if !quietMode { landFaces() } }
        if step == 4 { b1Stepped = false; withAnimation(.easeInOut(duration: 0.35)) { b1Drawing = false } }
    }

    /// Back on Home, the prototype has one walk per place: its button goes back to tonight's
    /// Home (10:29, from 72 St), and the walk starts from there.
    func restartTonight(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeInOut(duration: 0.35)) {
            b1Back = false
            anaStrip = .none
            progress = Route.atStart
        }
    }

    /// 18.2: who can see her on this walk, from the docked card's status line.
    var whoSheet = false
    /// After Stop sharing with everyone: who could see her, for "Mom & Lia can't see you now".
    var sharingStoppedFor: String?
    /// People who get her alerts but never her location (Ana on this walk).
    var alertsOnly: [String] = ["ana"]
    /// 18.3: Quick exit hid SORA behind a plain screen; reopening asks for Face ID.
    var quickExit = false
    var reopening = false
    /// A safety screen opened from Who can see you: Duress PIN (17.3), See what happens, or Safety
    /// reset (17.4, then 17.4b).
    enum SafetyDetail: Equatable { case none, duress, preview, reset, resetPartly }
    var safetyDetail: SafetyDetail = .none
    /// The prototype's PINs: one stops the alert, the other is her duress PIN.
    static let realPIN = "1234"
    static let duressPIN = "0000"
    var lastShared = "11:46"
    var fromLabel = "72 St"
    var placesNote = "9 places open"
    var homeSafeTime = "10:42 PM"
    var facesLanded = true
    /// Mom's and Lia's faces beside hers.
    var momFace: FaceStage = .landed
    var liaFace: FaceStage = .landed
    /// The sheet says Home safe (200 ms after her door).
    var doorSheet = false
    /// Tonight's walk card and Home safe show their words (from about 900 ms after her door).
    var homeTextShown = false
    var momOpened = true
    var liaOpened = true
    var words: Words = .none { didSet { if words != oldValue { BeatLog.shared.write("event words \(words)") } } }
    /// The reply she tapped turns into a check with "Sent" for 1.5 s, where she acted.
    var sentReply: String?
    var replySent: Bool { sentReply != nil }
    /// The docked card's status row: an event shows there for 3 s, then the row goes back.
    var statusEvent: StatusEvent?
    /// The line under the minutes after she acts (I'm OK sent, Check-in sent), for 3 s.
    var etaNote: String?
    var confirmEnd = false

    // Safety
    var hold: Hold = .rest
    var holdFraction: Double = 0
    var help: Help = .none
    var helpAt = "10:34"
    var missed: Missed = .none
    var missedAt = "10:36"

    // Arrival
    var arrival: Arrival = .none
    var routeDrawn: Double = 0   // the last stretch, 0 to 1
    var stretchFrom: Double = 0.849
    var heartFromMom = false
    var reduceMotion = Launch.reduceMotion

    /// 2.2 to 2.4: the close-in map and the drawn turn arrow just after Start.
    var startPreset = false
    /// The turn card, today's pill and the sheet; hidden behind the pick sheet.
    var chromeShown = true

    // The pick sheet (start a walk)
    var pickedMom = true
    var pickedLia = true
    var walkStarted = true

    // Watch
    var watchMode: WatchMode = .nightwalk
    var watchPage: WatchPage = .ring

    let director = Director()
    @ObservationIgnored private var holdTimer: Timer?
    @ObservationIgnored private var holdStart: Double = 0
    @ObservationIgnored private var holdTicks = 0
    @ObservationIgnored private var countdownTimer: Timer?

    static let holdDuration: Double = 2

    struct Toast: Equatable {
        var text: String
        var face: String?
        var dark = false
        /// Shown just above the sheet, off the route (Back online).
        var low = false
        var id = UUID()
    }

    /// An event in the card's status row. No toasts on a map: an event updates what's already there.
    enum StatusEvent: Equatable { case opened(String), backOnline, removed(String) }
    /// What the card's status row says: who can see her, an event, or that the signal is gone.
    enum StatusRow: Equatable { case sharing, opened(String), noSignal(lastShared: String), backOnline, removed(String) }

    var statusRow: StatusRow {
        if signalLost || helpUnconfirmed { return .noSignal(lastShared: lastShared) }
        switch statusEvent {
        case .opened(let who)?: return .opened(who)
        case .backOnline?: return .backOnline
        case .removed(let who)?: return .removed(who)
        case nil: return .sharing
        }
    }

    enum WatchMode { case nightwalk, commute }
    enum WatchPage: Equatable { case ring, turn, words, replies }

    /// "Mom & Lia" or "Mom".
    var circleNames: String { circleNames(for: circle) }

    func circleNames(for people: [String]) -> String {
        people.map { $0 == "mom" ? "Mom" : ($0 == "lia" ? "Lia" : $0.capitalized) }.joined(separator: " & ")
    }

    /// One person's name from their face: "mom" is Mom, "ana-close" is Ana.
    static func displayName(_ face: String) -> String {
        face == "mom" ? "Mom" : (face == "lia" ? "Lia" : face.replacingOccurrences(of: "-close", with: "").capitalized)
    }

    /// Home safe's line: "10:42 PM, 13 min with Mom & Lia".
    var arrivalLine: String { "\(homeSafeTime), \(walkMinutes) with \(circleNames)" }

    var isMissed: Bool { missed != .none }
    var isHelp: Bool { help != .none }
    /// The coral sheet takes over once the alert is out; while it sends, the walking sheet stays.
    var helpSheetShown: Bool { help != .none && help != .sending }
    var coral: Bool { isMissed || helpSheetShown }

    // MARK: Interactive

    /// A person touched the prototype: stop the demo, carry on by hand.
    func takeOver() { director.stop() }

    func tapRing(fromUser: Bool = true) {
        if fromUser { takeOver() }
        switch ring {
        case .running, .due: checkIn()
        default: break
        }
    }

    func checkIn() {
        ring = .checked
        Haptic.success()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            guard let self, self.ring == .checked, !self.director.isRunning else { return }
            withAnimation(.easeOut(duration: 0.5)) { self.setCountdown(299) }
        }
    }

    func setCountdown(_ seconds: Double) {
        countdown = seconds
        let s = max(0, Int(seconds.rounded(.up)))
        let t = String(format: "%d:%02d", s / 60, s % 60)
        ring = s < 60 ? .due(fraction: seconds / 300, time: t) : .running(fraction: seconds / 300, time: t)
    }

    /// By hand the ring keeps counting down, and a missed check-in climbs the ladder.
    func startCountdownByHand() {
        countdownTimer?.invalidate()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.director.isRunning else { return }
                switch self.ring {
                case .running, .due:
                    let wasDue = self.countdown < 60
                    self.setCountdown(max(0, self.countdown - 1))
                    if !wasDue && self.countdown < 60 { Haptic.tick() }
                    if self.countdown <= 0 { self.missCheckIn() }
                default: break
                }
            }
        }
        RunLoop.main.add(t, forMode: .common)
        countdownTimer = t
    }

    func missCheckIn(at time: String = "10:36") {
        missedAt = time
        withAnimation(Motion.sheet) { missed = .sending; ring = .missed(fraction: 1, time: "1:00") }
        Haptic.warning()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            guard let self, self.missed == .sending, !self.director.isRunning else { return }
            withAnimation(Motion.text) { self.missed = .alertSent }
        }
    }

    func playSound() {
        withAnimation(Motion.text) { missed = .sound; ring = .sound }
        Haptic.strong()
        // On a night out the phone vibrates instead of sounding (16.3).
        if !dating { AlarmSound.shared.play() }
    }

    // MARK: Fake call (flow 16)

    /// A quiet way out of a conversation: a simulated incoming call from Lia. Nothing is dialled.
    func showFakeCall(fromUser: Bool = true) {
        if fromUser { takeOver() }
        Haptic.tick()
        withAnimation(.easeOut(duration: 0.3)) { fakeCallShown = true }
    }

    /// Accept (P7): the call runs, timed from now (the demo starts it a few seconds back).
    func answerFakeCall(fromUser: Bool = true, secondsAgo: Double = 0) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.25)) { callAnsweredAt = Date().addingTimeInterval(-secondsAgo) }
    }

    /// Decline or End: back to the walk.
    func endFakeCall(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.3)) { fakeCallShown = false; callAnsweredAt = nil }
    }

    func offerCall() {
        withAnimation(Motion.sheet) { missed = .call }
    }

    /// I'm OK stops every step of the missed check-in ladder.
    func imOK(fromUser: Bool = true) {
        if fromUser { takeOver() }
        AlarmSound.shared.stop()
        withAnimation(.easeOut(duration: 0.3)) {
            missed = .none
            setCountdown(299)
        }
        Haptic.success()
        // 6.3: the minutes stay, and for 3 s the line under them says what was sent.
        flashETANote("Check-in sent to \(circleNames)")
    }

    // Hold for help: a 2 s press and hold, letting go cancels. On the alert she raised, holding again
    // re-sends it with her current spot and the time now; it never cancels.
    func beginHold(fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard hold == .rest, help == .none || help == .sent || help == .faceIDFailed || missed != .none else { return }
        hold = .holding
        holdFraction = 0
        holdStart = uptime()
        holdTicks = 0
        Haptic.rise(0)
        holdTimer?.invalidate()
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tickHold() }
        }
        RunLoop.main.add(t, forMode: .common)
        holdTimer = t
    }

    func endHold(fromUser: Bool = true) {
        guard hold == .holding else { return }
        holdTimer?.invalidate()
        hold = .rest
        withAnimation(.easeOut(duration: 0.25)) { holdFraction = 0 }
    }

    /// While seeking a demo, finish a hold that would have completed by now.
    func settle() {
        if hold == .holding { tickHold(force: true) }
    }

    private func tickHold(force: Bool = false) {
        let elapsed = force ? Self.holdDuration : uptime() - holdStart
        holdFraction = min(1, elapsed / Self.holdDuration)
        let ticks = Int(elapsed / 0.5)
        if ticks > holdTicks { holdTicks = ticks; Haptic.rise(ticks) }
        guard elapsed >= Self.holdDuration else { return }
        holdTimer?.invalidate()
        hold = .full
        Haptic.strong()
        if help == .sent || help == .faceIDFailed {
            // The alert sheet stays; the button says Sending alert until the circle's phones confirm.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                guard let self, self.hold == .full, !self.director.isRunning else { return }
                self.confirmResend()
            }
            return
        }
        help = .sending
        // The alert is confirmed by the circle's phones a moment later.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self, self.help == .sending, !self.director.isRunning else { return }
            self.confirmHelp()
        }
    }

    func confirmHelp() {
        helpRaised = true
        withAnimation(Motion.sheet) {
            help = .sent
            hold = .rest
            holdFraction = 0
        }
    }

    /// The alert went again, with her current spot: the line shows the new time ("To Mom & Lia at
    /// 10:35"), and a failed Face ID line gives way to it.
    func confirmResend(at time: String? = nil) {
        withAnimation(Motion.text) {
            helpAt = time ?? timeNow
            help = .sent
            hold = .rest
            holdFraction = 0
        }
    }

    /// The time on her status bar: the demo's clock, or the real one by hand.
    private var timeNow: String {
        if director.isRunning { return clock }
        let f = DateFormatter()
        f.dateFormat = "h:mm"
        return f.string(from: Date())
    }

    /// I'm OK on the alert (4.5): "Cancel the alert?" with two equal choices, Use Face ID or Use
    /// PIN. Face ID starts only when she taps it.
    func askToCancel(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.text) { help = .cancelAsk }
    }

    func showFaceID() { withAnimation(.easeOut(duration: 0.2)) { help = .faceID } }

    /// Use Face ID: the system's Face ID where it's set up; elsewhere (the Simulator, a browser) the
    /// board's prompt shows for a moment and accepts, so the flow can be tried by hand.
    func useFaceID(fromUser: Bool = true) {
        if fromUser { takeOver() }
        #if os(iOS)
        if FaceIDCheck.available {
            FaceIDCheck.run { [weak self] ok in self?.faceIDResult(ok) }
            return
        }
        #endif
        showFaceID()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            guard let self, self.help == .faceID, !self.director.isRunning else { return }
            self.faceIDResult(true)
        }
    }

    func faceIDResult(_ ok: Bool) {
        if ok {
            showCancelled()
        } else {
            // 4.5b: the alert stays on, and the alert sheet's own line says so. Nothing floats over the map.
            withAnimation(.easeOut(duration: 0.3)) { help = .faceIDFailed }
            Haptic.warning()
        }
    }

    /// 4.6: back to the walk; the minutes stay and the line under them says I'm OK was sent. A real
    /// cancel and the duress PIN both end here, with the same words, motion and timing.
    private func showCancelled() {
        withAnimation(Motion.sheet) { help = .none; hold = .rest }
        Haptic.success()
        flashETANote("I'm OK sent to \(circleNames)")
    }

    // MARK: Who can see you (18.2 to 18.4)

    func openWho(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.35)) { whoSheet = true }
    }

    func closeWho(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { whoSheet = false }
    }

    /// Remove ends that person's access at once, even mid-walk; their row fades in 200 ms and the
    /// docked card says so for 3 s. SORA doesn't notify them.
    func removeFromWalk(_ who: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.2)) { circle.removeAll { $0 == who } }
        flashStatus(.removed(who))
    }

    func removeAlertsOnly(_ who: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.2)) { alertsOnly.removeAll { $0 == who } }
    }

    /// Everyone stops seeing this walk at once. The walk carries on, and only she can see herself.
    func stopSharingWithEveryone(fromUser: Bool = true) {
        if fromUser { takeOver() }
        sharingStoppedFor = circle.isEmpty ? nil : circleNames
        withAnimation(.easeOut(duration: 0.2)) { circle = []; alertsOnly = [] }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.closeWho(fromUser: false) }
    }

    /// Quick exit: SORA hides at once behind a plain screen. No animation; sharing continues.
    func quickExitNow(fromUser: Bool = true) {
        if fromUser { takeOver() }
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { quickExit = true; whoSheet = false; safetyDetail = .none }
    }

    /// Reopening SORA after Quick exit asks for Face ID first.
    func reopenAfterQuickExit(fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard quickExit, !reopening else { return }
        withAnimation(.easeOut(duration: 0.2)) { reopening = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            guard let self else { return }
            Haptic.success()
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { self.quickExit = false; self.reopening = false }
        }
    }

    func openSafety(_ d: SafetyDetail, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(d == .resetPartly ? .easeOut(duration: 0.2) : .easeOut(duration: 0.35)) { safetyDetail = d }
    }

    func closeSafety(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { safetyDetail = .none }
    }

    /// Safety reset: everyone is removed, so this walk stops sharing too; nobody is told why.
    func safetyReset(fromUser: Bool = true) {
        if fromUser { takeOver() }
        sharingStoppedFor = circle.isEmpty ? nil : circleNames
        withAnimation(.easeOut(duration: 0.2)) { circle = []; alertsOnly = []; safetyDetail = .resetPartly }
    }

    // MARK: Her PIN (4.5) and the duress PIN (4.5d)

    func usePIN(fromUser: Bool = true) {
        if fromUser { takeOver() }
        pinDigits = ""
        pinWrong = false
        withAnimation(Motion.sheet) { pinEntry = true }
    }

    func typePIN(_ digit: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard pinEntry, pinDigits.count < 4 else { return }
        Haptic.tick()
        pinWrong = false
        pinDigits += digit
        guard pinDigits.count == 4 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in self?.checkPIN() }
    }

    func deletePIN(fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard !pinDigits.isEmpty else { return }
        pinDigits.removeLast()
    }

    /// Cancel on the keypad: back to "Cancel the alert?". The alert stays on.
    func closePIN(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { pinEntry = false }
        pinDigits = ""
    }

    private func checkPIN() {
        guard pinEntry, pinDigits.count == 4 else { return }
        let entered = pinDigits
        if entered == Self.realPIN || entered == Self.duressPIN {
            // The duress PIN looks exactly like a real cancel on her phone; only her circle's
            // phones keep the alert on (M4.5d).
            if entered == Self.duressPIN { duress = true }
            withAnimation(Motion.sheet) { pinEntry = false }
            pinDigits = ""
            showCancelled()
        } else {
            Haptic.warning()
            pinWrong = true
            pinDigits = ""
        }
    }

    // The sheet and the end of a walk
    /// Once the reply has gone, the chip she tapped turns into a check with "Sent" for 1.5 s.
    func sendReply(_ label: String = "Almost home", fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.2)) { sentReply = label }
        Haptic.tick()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, self.sentReply == label, !self.director.isRunning else { return }
            withAnimation(.easeOut(duration: 0.2)) { self.sentReply = nil }
        }
    }

    func askEndWalk(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.3)) { confirmEnd = true }
    }

    func keepWalking(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { confirmEnd = false }
    }

    func endWalk(fromUser: Bool = true) {
        if fromUser { takeOver() }
        confirmEnd = false
        arriveHome()
    }

    func setSheet(_ s: Sheet, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { sheet = s }
    }

    // MARK: Events in place (no toasts on a map)

    @ObservationIgnored private var statusToken = UUID()
    @ObservationIgnored private var noteToken = UUID()

    /// "Mom opened your walk" or "Back online": the card's status row crossfades in 200 ms, holds
    /// 3 s, then goes back. In a demo, the timeline puts it back.
    func flashStatus(_ e: StatusEvent) {
        withAnimation(.easeOut(duration: 0.2)) { statusEvent = e }
        if case .opened = e { Haptic.tick() }
        announce(e)
        let token = UUID()
        statusToken = token
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, self.statusToken == token, !self.director.isRunning else { return }
            self.clearStatus()
        }
    }

    func clearStatus() { withAnimation(.easeOut(duration: 0.2)) { statusEvent = nil } }

    /// The signal is back: the row says "Back online · Sharing resumed" for 3 s, then who can see her.
    /// 4.3c to 4.4: delivery is confirmed. Alert sent appears, with one tap.
    func confirmDelivery() {
        Haptic.tick()
        withAnimation(Motion.text) { helpUnconfirmed = false }
    }

    func signalBack() {
        withAnimation(.easeOut(duration: 0.2)) { signalLost = false }
        flashStatus(.backOnline)
    }

    /// Feedback under the minutes, where she acted, for 3 s. The minutes stay.
    func flashETANote(_ s: String) {
        withAnimation(.easeOut(duration: 0.2)) { etaNote = s }
        let token = UUID()
        noteToken = token
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, self.noteToken == token, !self.director.isRunning else { return }
            self.clearETANote()
        }
    }

    func clearETANote() { withAnimation(.easeOut(duration: 0.2)) { etaNote = nil } }

    /// VoiceOver hears an event that changes the row, as a sighted person sees it.
    private func announce(_ e: StatusEvent) {
        #if os(iOS)
        let text: String
        switch e {
        case .opened(let who): text = "\(who == "mom" ? "Mom" : (who == "lia" ? "Lia" : who.capitalized)) opened your walk"
        case .backOnline: text = "Back online. Sharing resumed."
        case .removed(let who): text = "\(who == "mom" ? "Mom" : (who == "lia" ? "Lia" : who.capitalized)) no longer has access"
        }
        UIAccessibility.post(notification: .announcement, argument: text)
        #endif
    }

    // MARK: Arrival

    // Arriving home. The demos call each step on its beat; by hand, `arriveHome` runs them in order.

    /// t = 0 at her door (board 1.2): her pin reaches home and the route ahead retracts into it over
    /// 300 ms. The turn card and the sheet go; "Mom & Lia can't see you now" arrives at the top, and the
    /// light map gives way to deep glass, rising over 600 ms.
    func arriveAtDoor() {
        AlarmSound.shared.stop()
        if reduceMotion {
            // Reduce Motion: one 250 ms crossfade from the walk to the settled Home safe (1.3R).
            withAnimation(.easeInOut(duration: 0.25)) {
                progress = 1; arrival = .folded; doorSheet = true; momFace = .left; liaFace = .left
                screen = .homeSafe; homeTextShown = true
            }
            Haptic.success()
            return
        }
        withAnimation(.easeOut(duration: 0.3)) { arrival = .atDoor }
        glide(to: 1, duration: 0.3, easeOut: true)
    }

    /// 200 ms: Mom and Lia lift 12 pt and fade, 60 ms apart, with the success haptic.
    func circleLetsGo() {
        guard !reduceMotion else { return }
        Haptic.success()
        doorSheet = true
        // Both lift on this beat; Lia's lift starts 60 ms after Mom's (WalkerMarker).
        momFace = .left
        liaFace = .left
    }

    /// 600 ms: the glass has risen; only she can see herself now.
    func foldIntoCard() {
        guard !reduceMotion else { return }
        withAnimation(.easeOut(duration: 0.3)) { arrival = .folding }
    }

    /// Then Home safe! settles last, in 300 ms with a 6 pt rise; the pill moves down to make room.
    func showHomeSafe() {
        guard !reduceMotion else { return }
        withAnimation(.easeOut(duration: 0.3)) { arrival = .folded; screen = .homeSafe; homeTextShown = true }
    }

    /// The whole arrival, by hand.
    func arriveHome() {
        arriveAtDoor()
        guard !reduceMotion else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in self?.circleLetsGo() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.foldIntoCard() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in self?.showHomeSafe() }
    }

    /// Moves her pin along the route at 60 fps. The route ahead follows the pin, so it never trails.
    @ObservationIgnored private let glider = Glide()
    func glide(to target: Double, duration: Double, easeOut: Bool = false) {
        glider.run(from: progress, to: target, duration: duration, easeOut: easeOut) { [weak self] v in self?.progress = v }
    }

    func sendLoveBack(fromUser: Bool = true) {
        if fromUser { takeOver() }
        Haptic.success()
    }

    func done(fromUser: Bool = true) {
        if fromUser { takeOver() }
        onDone?()
    }

    // MARK: Report what happened (flow 14)

    func openReport(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { report = .reasons }
    }

    func chooseReason(_ reason: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.content) { report = .services(reason) }
    }

    func chooseService(_ service: String, site: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.content) { report = .details(service, site) }
    }

    func reportBack(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.content) { report = .reasons }
    }

    func closeReport(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { report = .none }
    }

    /// The service's name in the toast: "NYC 311", "your precinct's page", "Stop AAPI Hate".
    private func toastName(_ service: String) -> String {
        service == "Your NYPD precinct" ? "your precinct's page" : service
    }

    /// She copies the time and the street corner, and nothing else, then their form opens.
    func copyReportDetails(service: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        #if os(iOS)
        UIPasteboard.general.string = "\(helpAt) PM · Amsterdam Ave at W 80th St"
        #endif
        finishReport("Copied. Opening \(toastName(service))")
    }

    func continueReport(service: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        finishReport("Opening \(toastName(service))")
    }

    private func finishReport(_ note: String) {
        Haptic.tick()
        withAnimation(Motion.sheet) { report = .none }
        withAnimation(Motion.text) { homeToast = note }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, self.homeToast == note, !self.director.isRunning else { return }
            withAnimation(Motion.text) { self.homeToast = nil }
        }
    }

    func heartArrives() {
        withAnimation(.easeOut(duration: 1.2)) { heartFromMom = true; arrival = .hearts }
    }

    // MARK: Start a walk

    func togglePick(_ who: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.2)) {
            if who == "mom" { pickedMom.toggle() } else { pickedLia.toggle() }
        }
        Haptic.tick()
    }

    var pickedNames: String {
        switch (pickedMom, pickedLia) {
        case (true, true): return "Mom & Lia"
        case (true, false): return "Mom"
        case (false, true): return "Lia"
        default: return ""
        }
    }

    /// Navigation and sharing start the moment she taps Start.
    /// Mom lands, then Lia 80 ms later, with a light tap each. Runs once per start.
    func landFaces() {
        landFace(0)
        landFace(1)
    }

    /// One face lands (0 Mom, 1 Lia), once per start.
    func landFace(_ index: Int) {
        // Nobody's face is on her map while Lia is on standby at the bar (N1) or in quiet mode on
        // the bus (C1), nor while the recorder holds the start at M2.
        guard !b1Stepped, tools != .nightBar, tools != .commuteBus else { return }
        if index == 0 {
            guard momFace == .away else { return }
            momFace = .landed
            BeatLog.shared.write("event mom lands")
        } else {
            guard liaFace == .away else { return }
            liaFace = .landed
            BeatLog.shared.write("event lia lands (her spring starts 80 ms after Mom's)")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { Haptic.tick() }
            return
        }
        Haptic.tick()
    }

    func startWalk(fromUser: Bool = true) {
        BeatLog.shared.write("event start tap")
        if fromUser { takeOver() }
        momFace = .away
        liaFace = .away
        withAnimation(.easeInOut(duration: 0.35)) {
            screen = .walking
            walkStarted = true
            startPreset = true
        }
        Haptic.tick()
        // The pick sheet goes down, then today's sheet and pills come up as the camera settles.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            withAnimation(Motion.sheet) { self?.chromeShown = true }
        }
        // Faces land 0.65 s into the camera's move (see MapStage); this only catches a start
        // with no camera move.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in self?.landFaces() }
        #if os(iOS)
        LiveActivityManager.shared.start(model: self)
        #endif
        if fromUser { startCountdownByHand() }
    }
}
