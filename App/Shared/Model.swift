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
    var signalLost = false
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
    var replySent = false
    var toast: Toast?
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

    enum WatchMode { case nightwalk, commute }
    enum WatchPage: Equatable { case ring, turn, words, replies }

    /// "Mom & Lia" or "Mom".
    var circleNames: String {
        let names = circle.map { $0 == "mom" ? "Mom" : ($0 == "lia" ? "Lia" : $0.capitalized) }
        return names.joined(separator: " & ")
    }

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
        AlarmSound.shared.play()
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
        show(Toast(text: "Check-in sent to \(circleNames)"))
    }

    // Hold for help: a 2 s press and hold, letting go cancels.
    func beginHold(fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard hold == .rest, help == .none || missed != .none else { return }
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
        help = .sending
        // The alert is confirmed by the circle's phones a moment later.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self, self.help == .sending, !self.director.isRunning else { return }
            self.confirmHelp()
        }
    }

    func confirmHelp() {
        withAnimation(Motion.sheet) {
            help = .sent
            hold = .rest
            holdFraction = 0
        }
    }

    /// I'm OK on the alert: stopping needs Face ID.
    func askToCancel(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.text) { help = .cancelAsk }
        #if os(iOS)
        if fromUser { FaceIDCheck.run { [weak self] ok in self?.faceIDResult(ok) } }
        #endif
    }

    func showFaceID() { withAnimation(.easeOut(duration: 0.2)) { help = .faceID } }

    func faceIDResult(_ ok: Bool) {
        if ok {
            withAnimation(Motion.sheet) { help = .none; hold = .rest }
            Haptic.success()
            show(Toast(text: "Update sent to \(circleNames)"))
        } else {
            withAnimation(.easeOut(duration: 0.3)) { help = .faceIDFailed }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                guard let self, self.help == .faceIDFailed else { return }
                withAnimation(.easeOut(duration: 0.3)) { self.help = .sent }
            }
        }
    }

    // The sheet and the end of a walk
    func sendReply(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.15)) { replySent = true }
        Haptic.tick()
        show(Toast(text: "Sent to Mom"))
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, !self.director.isRunning else { return }
            withAnimation(.easeOut(duration: 0.3)) { self.replySent = false }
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

    func show(_ t: Toast) {
        withAnimation(Motion.text) { toast = t }
        Haptic.tick()
        let id = t.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, self.toast?.id == id, !self.director.isRunning else { return }
            withAnimation(Motion.text) { self.toast = nil }
        }
    }

    func hideToast() { withAnimation(Motion.text) { toast = nil } }

    // MARK: Arrival

    // Arriving home. The demos call each step on its beat; by hand, `arriveHome` runs them in order.

    /// t = 0: her pin reaches home, and the route ahead retracts into it over 300 ms.
    /// The turn card and today's pill lift away; the place chips fade in 200 ms.
    func arriveAtDoor() {
        AlarmSound.shared.stop()
        if reduceMotion {
            // Reduce Motion: one 250 ms crossfade to her at the door.
            withAnimation(.easeInOut(duration: 0.25)) {
                progress = 1; arrival = .atDoor; doorSheet = true; momFace = .left; liaFace = .left
            }
            Haptic.success()
            return
        }
        withAnimation(.easeOut(duration: 0.3)) { arrival = .atDoor }
        glide(to: 1, duration: 0.3, easeOut: true)
    }

    /// 200 ms: Mom and Lia lift 12 pt and fade, 60 ms apart; the success haptic; the sheet says Home safe.
    func circleLetsGo() {
        guard !reduceMotion else { return }
        Haptic.success()
        withAnimation(Motion.sheet) { doorSheet = true }
        // Both lift on this beat; Lia's lift starts 60 ms after Mom's (WalkerMarker).
        momFace = .left
        liaFace = .left
    }

    /// 500 to 1100 ms: the map loses about 30 % of its colour and folds into Tonight's walk.
    func foldIntoCard() {
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.25)) { arrival = .folded; screen = .homeSafe; homeTextShown = true }
            return
        }
        withAnimation(.easeInOut(duration: 0.6)) { arrival = .folding }
        // The card's words come in as it settles, so it's never an empty box.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            withAnimation(Motion.text) { self?.homeTextShown = true }
        }
    }

    /// 1100 ms: the Home safe content fades in as one block.
    func showHomeSafe() {
        guard !reduceMotion else { return }
        withAnimation(Motion.text) { arrival = .folded; screen = .homeSafe; homeTextShown = true }
    }

    /// The whole arrival, by hand.
    func arriveHome() {
        arriveAtDoor()
        guard !reduceMotion else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.foldIntoCard() }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in self?.circleLetsGo() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.foldIntoCard() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in self?.showHomeSafe() }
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
