import SwiftUI
import Observation
#if os(iOS)
import UIKit
#elseif os(watchOS)
import WatchKit
#endif

/// Haptics for phone and watch. Each beat of the hold gets a little stronger.
@MainActor
enum Haptics {
    static func holdBegan() { play(.light) }
    static func holdTick(_ n: Int) { play(n >= 2 ? .heavy : .medium) }
    static func helpSent() { play(.heavy); notify(.success) }
    static func warning() { notify(.warning) }
    static func success() { notify(.success) }
    static func tap() { play(.light) }

    enum Weight { case light, medium, heavy }
    enum Note { case success, warning }

    private static func play(_ weight: Weight) {
        #if os(iOS)
        let style: UIImpactFeedbackGenerator.FeedbackStyle = weight == .light ? .light : (weight == .medium ? .medium : .heavy)
        UIImpactFeedbackGenerator(style: style).impactOccurred()
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(weight == .heavy ? .directionUp : .click)
        #endif
    }

    private static func notify(_ note: Note) {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(note == .success ? .success : .warning)
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(note == .success ? .success : .notification)
        #endif
    }
}

/// Everything Mei's phone and watch show during a walk. The demo timeline and a person's taps
/// both go through the same methods, so a recording and a hands-on try behave the same way.
@MainActor
@Observable
final class WalkStore {
    enum Phase: Equatable { case walking, checkInDue, missed, confirmed, helpSent, arrived, ended }
    /// What a press and hold does: send help, or tell the circle she's safe.
    enum HoldKind: Equatable { case help, ok }
    /// Honest delivery of Hold for help. "Delivered" only once the circle's phones confirm it.
    enum HelpStatus: Equatable { case sending, sent, delivered, failed }

    var phase: Phase = .walking
    var clock: Double = Story.walking
    var countdown: Double = Story.checkInInterval
    var progress: Double = Route.progress(at: Story.walking)
    /// How much of the walked line has been trimmed away after arrival, 0 to 1.
    var trim: Double = 0
    var holdFraction: Double = 0
    var holding: HoldKind?
    var isHolding: Bool { holding != nil }
    var helpStatus: HelpStatus = .sending
    var helpSentAt: Double = Story.walking
    var missedAt: Double = Story.missed
    var okAt: Double = Story.imOK
    var arrivalClock: Double = Story.arrival
    var loveSent = false
    var lastReply: String?
    /// A control the demo is pressing, so the recording shows the press.
    var pressed: String?

    static let holdDuration: Double = 1.5
    static let trimDuration: Double = 1.6

    let mode: DemoMode
    let surface: String // "phone" or "watch", used in screenshot names

    @ObservationIgnored private let director = Director()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastTick = uptime()
    @ObservationIgnored private var holdStarted: Double?
    @ObservationIgnored private var helpStatusAt: Double = 0
    @ObservationIgnored private var holdTicks = 0
    @ObservationIgnored private var arrivedAt: Double?
    @ObservationIgnored private var confirmedAt: Double?
    @ObservationIgnored private var loggedMinute = -1
    @ObservationIgnored private var started = false
    /// The exact story time. `clock` follows it in half-second steps so screens redraw only when needed.
    @ObservationIgnored private var exactClock: Double = Story.walking

    init(mode: DemoMode, surface: String) {
        self.mode = mode
        self.surface = surface
    }

    var isDemoRunning: Bool { director.isRunning }
    /// The demo's own clock while it plays (it freezes for screenshots), real time otherwise.
    private var now: Double { director.isRunning ? director.elapsed : uptime() }

    /// A beat worth a screenshot, named for the recorder.
    func shot(_ name: String) {
        director.shot(surface == "watch" ? "watch-\(name)" : name)
    }
    var minutesToHome: Int { Story.minutes(from: clock, to: arrivalClock) }
    var milesToTurn: Double { Route.milesToTurn(from: progress) }
    var isPastTurn: Bool { Route.isPastTurn(progress) }
    var canHold: Bool { phase == .walking || phase == .checkInDue || phase == .missed }
    var canSayOK: Bool { phase == .checkInDue || phase == .missed || phase == .helpSent }
    /// Seconds since the missed check-in, for the one-minute sound and the two-minute step.
    var secondsSinceMissed: Double { phase == .missed ? max(0, clock - missedAt) : 0 }
    /// Two minutes after a missed check-in the app offers a Call 911 button. It never calls by itself.
    var offersEmergencyCall: Bool { secondsSinceMissed >= 120 }

    // MARK: Running

    func start() {
        guard !started else { return }
        started = true
        BeatLog.shared.write("ready")
        logMinuteIfNeeded()
        let apply: (Keyframe) -> Void = { [weak self] key in
            self?.setClock(key.clock)
            self?.setCountdown(key.countdown)
            self?.setProgress(key.progress)
        }
        let onTime: (Double) -> Void = { [weak self] t in self?.updateHold(t) }
        switch mode {
        case .walker:
            director.run(track: DemoScripts.walkerTrack, cues: DemoScripts.walkerCues(self), apply: apply, onTime: onTime)
        case .help:
            director.run(track: DemoScripts.helpTrack, cues: DemoScripts.helpCues(self), apply: apply, onTime: onTime)
        case .helpfail:
            director.run(track: DemoScripts.helpTrack, cues: DemoScripts.helpFailCues(self), apply: apply, onTime: onTime)
        case .missed:
            director.run(track: DemoScripts.missedTrack, cues: DemoScripts.missedCues(self), apply: apply, onTime: onTime)
        case .mom, .friend, .interactive: break
        }
        lastTick = uptime()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// A person touched the prototype: stop the demo and let time run normally from here.
    func takeOver() {
        if director.isRunning {
            director.stop()
            BeatLog.shared.write("event takeover")
        }
    }

    private func tick() {
        let wall = uptime()
        let dt = min(0.1, wall - lastTick)
        lastTick = wall

        if director.isRunning {
            director.update()
        } else if phase != .arrived && phase != .ended {
            setClock(exactClock + dt)
            if phase == .walking || phase == .checkInDue {
                setCountdown(max(0, exactCountdown - dt))
                if phase == .walking && exactCountdown <= 30 { checkInDue() }
                if exactCountdown <= 0 { miss() }
            }
            if phase != .missed {
                setProgress(min(1, exactProgress + dt / Route.walkSeconds))
                let eta = exactClock + (1 - exactProgress) * Route.walkSeconds
                if abs(eta - arrivalClock) >= 30 { arrivalClock = eta }
                if exactProgress >= 1 { arrive() }
            }
        }
        let t = now
        updateHold(t)
        updateHelpStatus(t)
        updateConfirmation(t)
        updateArrival(t)
        logMinuteIfNeeded()
    }

    // Publish only changes a person could see, so the map and sheet redraw as little as possible.
    @ObservationIgnored private var exactCountdown: Double = Story.checkInInterval
    @ObservationIgnored private var exactProgress: Double = Route.progress(at: Story.walking)

    private func setClock(_ t: Double) {
        exactClock = t
        if abs(t - clock) >= 0.5 { clock = t }
    }

    private func setCountdown(_ c: Double) {
        exactCountdown = c
        if abs(c - countdown) >= 0.25 || (c <= 0 && countdown > 0) { countdown = c }
    }

    private func setProgress(_ p: Double) {
        exactProgress = p
        if abs(p - progress) >= 0.0004 || (p >= 1 && progress < 1) { progress = p }
    }

    private func logMinuteIfNeeded() {
        let upcoming = director.peek(director.statusLead)?.clock ?? exactClock
        let t = max(upcoming, exactClock)
        let minute = Int(t) / 60
        if minute != loggedMinute {
            loggedMinute = minute
            BeatLog.shared.write("time \(Story.clock(t))")
        }
    }

    // MARK: Check-ins

    func checkInDue() {
        guard phase == .walking else { return }
        phase = .checkInDue
        Haptics.tap()
    }

    func miss() {
        guard phase == .walking || phase == .checkInDue else { return }
        missedAt = exactClock
        phase = .missed
        Haptics.warning()
    }

    /// Tells the circle she's safe and stops the alert. In the app it's the end of a press and hold.
    func imOK(fromUser: Bool = false) {
        if fromUser { takeOver() }
        guard canSayOK else { return }
        okAt = exactClock
        setCountdown(Story.checkInInterval)
        endHold()
        phase = .confirmed
        confirmedAt = now
        Haptics.success()
    }

    func resumeWalking() {
        guard phase == .confirmed else { return }
        confirmedAt = nil
        phase = .walking
    }

    private func updateConfirmation(_ t: Double) {
        guard phase == .confirmed, let at = confirmedAt, !director.isRunning else { return }
        if t - at >= 2.2 { resumeWalking() }
    }

    // MARK: Hold for help

    func beginHold(_ kind: HoldKind = .help, fromUser: Bool = false) {
        if fromUser { takeOver() }
        guard holding == nil else { return }
        switch kind {
        case .help: guard canHold else { return }
        case .ok: guard canSayOK else { return }
        }
        holding = kind
        holdStarted = now
        holdTicks = 0
        holdFraction = 0
        Haptics.holdBegan()
    }

    func endHold(fromUser: Bool = false) {
        guard holding != nil else { return }
        holding = nil
        holdStarted = nil
        withAnimation(.easeOut(duration: 0.25)) { holdFraction = 0 }
    }

    private func updateHold(_ t: Double) {
        guard holding != nil, let s = holdStarted else { return }
        let elapsed = t - s
        holdFraction = min(1, elapsed / Self.holdDuration)
        let ticks = Int(elapsed / 0.5)
        if ticks > holdTicks {
            holdTicks = ticks
            Haptics.holdTick(ticks)
        }
        if elapsed >= Self.holdDuration { completeHold() }
    }

    private func completeHold() {
        let kind = holding
        holding = nil
        holdStarted = nil
        holdFraction = 0
        switch kind {
        case .help?:
            phase = .helpSent
            helpSentAt = exactClock
            setHelpStatus(.sending)
            Haptics.helpSent()
            BeatLog.shared.write("event help-sent")
        case .ok?:
            imOK()
        case nil:
            break
        }
    }

    func setHelpStatus(_ status: HelpStatus) {
        withAnimation(.smooth(duration: 0.3)) { helpStatus = status }
        helpStatusAt = now
        if status == .failed { Haptics.warning() }
    }

    /// By hand there is no network, so help goes out and is confirmed a moment later.
    private func updateHelpStatus(_ t: Double) {
        guard phase == .helpSent, !director.isRunning else { return }
        if helpStatus == .sending, t - helpStatusAt >= 0.6 { setHelpStatus(.sent) }
        else if helpStatus == .sent, t - helpStatusAt >= 1.6 { setHelpStatus(.delivered) }
    }

    // MARK: Arrival

    func arrive() {
        guard phase != .arrived && phase != .ended else { return }
        endHold()
        setProgress(1)
        arrivalClock = exactClock
        phase = .arrived
        arrivedAt = now
        Haptics.success()
    }

    func endWalk(fromUser: Bool = false) {
        if fromUser { takeOver() }
        endHold()
        phase = .ended
        arrivedAt = now
    }

    private func updateArrival(_ t: Double) {
        guard let at = arrivedAt, trim < 1 else { return }
        let u = min(1, max(0, t - at - 0.3) / Self.trimDuration)
        // Ease in and out so the line starts and finishes gently.
        trim = u < 0.5 ? 4 * u * u * u : 1 - pow(-2 * u + 2, 3) / 2
    }

    // MARK: Messages

    func sendLove(fromUser: Bool = false) {
        if fromUser { takeOver() }
        guard !loveSent else { return }
        loveSent = true
        Haptics.success()
    }

    func reply(_ text: String, fromUser: Bool = false) {
        if fromUser { takeOver() }
        lastReply = text
        Haptics.tap()
    }

    /// Shows a press on a control for a moment, then runs it. Used by the demo.
    func press(_ id: String, then action: @escaping () -> Void) {
        if director.isSeeking { action(); return }
        withAnimation(.easeOut(duration: 0.12)) { pressed = id }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            MainActor.assumeIsolated {
                withAnimation(.easeOut(duration: 0.2)) { self?.pressed = nil }
                action()
            }
        }
    }

    // MARK: Shortcuts for trying the prototype by hand

    func restart() {
        takeOver()
        phase = .walking
        setClock(Story.walking)
        clock = Story.walking
        setCountdown(Story.checkInInterval)
        setProgress(Route.progress(at: Story.walking))
        arrivalClock = Story.arrival
        trim = 0
        arrivedAt = nil
        loveSent = false
        lastReply = nil
        endHold()
    }

    func skipToCheckIn() {
        takeOver()
        if phase != .walking { restart() }
        setCountdown(3)
    }

    func skipToArrival() {
        takeOver()
        setClock(Story.arrival)
        arrive()
    }
}

/// The deterministic timelines. Times are seconds from the first frame.
@MainActor
enum DemoScripts {
    static let pStart = Route.progress(at: Story.walking)
    static let pDue = Route.progress(at: Story.due)

    static func shot(_ store: WalkStore, _ name: String) -> () -> Void {
        { store.shot(name) }
    }

    // walking 10:32 (4:59) → check-in due 10:36 (0:28) → missed 10:37 → I'm OK 10:38 → home 10:42
    static let walkerTrack = Track(keys: [
        Keyframe(t: 0.0, clock: Story.walking, countdown: 299, progress: pStart),
        Keyframe(t: 3.0, clock: Story.walking, countdown: 299, progress: pStart),
        Keyframe(t: 7.0, clock: Story.walking + 4, countdown: 295, progress: Route.progress(at: Story.walking + 4)),
        Keyframe(t: 9.0, clock: Story.due, countdown: 28, progress: pDue, lapse: true),
        Keyframe(t: 14.0, clock: Story.due + 5, countdown: 23, progress: pDue),
        Keyframe(t: 15.5, clock: Story.missed, countdown: 0, progress: pDue, lapse: true),
        Keyframe(t: 21.0, clock: Story.missed + 5, countdown: 0, progress: pDue),
        Keyframe(t: 22.5, clock: Story.imOK, countdown: 0, progress: pDue, lapse: true),
        Keyframe(t: 22.6, clock: Story.imOK, countdown: 299, progress: pDue),
        Keyframe(t: 26.0, clock: Story.imOK + 3.4, countdown: 295.6, progress: Route.progress(at: Story.imOK + 3.4)),
        Keyframe(t: 38.0, clock: Story.arrival, countdown: 299 - (Story.arrival - Story.imOK), progress: 1, lapse: true),
        Keyframe(t: 60.0, clock: Story.arrival, countdown: 299 - (Story.arrival - Story.imOK), progress: 1),
    ])

    static func walkerCues(_ s: WalkStore) -> [Cue] {
        [
            Cue(t: 2.6, action: shot(s, "walker-1-walking")),
            Cue(t: 9.0, action: { s.checkInDue() }),
            Cue(t: 9.7, action: shot(s, "walker-2-check-in-due")), // 0:28 left
            Cue(t: 15.5, action: { s.miss() }),
            Cue(t: 18.8, action: shot(s, "walker-3-missed")),
            Cue(t: 21.0, action: { s.beginHold(.ok) }), // finishes at 22.5, 10:38
            Cue(t: 24.0, action: shot(s, "walker-4-im-ok")),
            Cue(t: 25.8, action: { s.resumeWalking() }),
            Cue(t: 28.4, action: shot(s, "walker-5-walking-again")),
            Cue(t: 38.0, action: { s.arrive() }),
            Cue(t: 42.4, action: shot(s, "walker-6-home-safe")),
            Cue(t: 44.4, action: { s.press("love") { s.sendLove() } }),
            Cue(t: 46.0, action: shot(s, "walker-7-love-sent")),
            Cue(t: 48.0, action: { BeatLog.shared.write("end") }),
        ]
    }

    // walking 10:32 → press and hold → help sent
    static let helpTrack = Track(keys: [
        Keyframe(t: 0.0, clock: Story.walking, countdown: 299, progress: pStart),
        Keyframe(t: 30.0, clock: Story.walking + 30, countdown: 269, progress: Route.progress(at: Story.walking + 30)),
    ])

    static func helpCues(_ s: WalkStore) -> [Cue] {
        [
            Cue(t: 2.6, action: shot(s, "help-1-walking")),
            Cue(t: 3.4, action: { s.beginHold() }),
            Cue(t: 4.2, action: shot(s, "help-2-holding")),
            Cue(t: 5.5, action: { s.setHelpStatus(.sent) }),
            Cue(t: 6.6, action: shot(s, "help-3-sent")),
            Cue(t: 7.4, action: { s.setHelpStatus(.delivered) }),
            Cue(t: 8.6, action: shot(s, "help-4-delivered")),
            Cue(t: 10.0, action: { BeatLog.shared.write("end") }),
        ]
    }

    // walking 10:32 → press and hold → it can't be sent, the app keeps trying and offers Call 911
    static func helpFailCues(_ s: WalkStore) -> [Cue] {
        [
            Cue(t: 2.6, action: shot(s, "helpfail-1-walking")),
            Cue(t: 3.4, action: { s.beginHold() }),
            Cue(t: 6.2, action: { s.setHelpStatus(.failed) }),
            Cue(t: 7.6, action: shot(s, "helpfail-2-couldnt-send")),
            Cue(t: 9.0, action: { BeatLog.shared.write("end") }),
        ]
    }

    // due 10:36 → missed 10:37 → loud sound 10:38 → Call 911 offered 10:39 → she holds I'm OK
    static let missedTrack = Track(keys: [
        Keyframe(t: 0.0, clock: Story.due, countdown: 28, progress: pDue),
        Keyframe(t: 2.0, clock: Story.due + 2, countdown: 26, progress: pDue),
        Keyframe(t: 3.5, clock: Story.missed, countdown: 0, progress: pDue, lapse: true),
        Keyframe(t: 6.0, clock: Story.missed + 3, countdown: 0, progress: pDue),
        Keyframe(t: 8.0, clock: Story.missed + 62, countdown: 0, progress: pDue, lapse: true),
        Keyframe(t: 11.0, clock: Story.missed + 65, countdown: 0, progress: pDue),
        Keyframe(t: 13.0, clock: Story.missed + 122, countdown: 0, progress: pDue, lapse: true),
        Keyframe(t: 18.0, clock: Story.missed + 127, countdown: 299, progress: pDue),
        Keyframe(t: 30.0, clock: Story.missed + 139, countdown: 287, progress: pDue),
    ])

    static func missedCues(_ s: WalkStore) -> [Cue] {
        [
            Cue(t: 0.0, action: { s.checkInDue() }),
            Cue(t: 3.5, action: { s.miss() }),
            Cue(t: 5.0, action: shot(s, "missed-1-told")),
            Cue(t: 9.6, action: shot(s, "missed-2-loud-sound")),
            Cue(t: 14.6, action: shot(s, "missed-3-call-911")),
            Cue(t: 15.6, action: { s.beginHold(.ok) }),
            Cue(t: 18.6, action: shot(s, "missed-4-safe")),
            Cue(t: 20.0, action: { BeatLog.shared.write("end") }),
        ]
    }
}

/// Mom's phone: the quiet alert, the I'm OK notice, then "Mei is home".
@MainActor
@Observable
final class MomStore {
    enum Phase: Equatable { case locked, missed, ok, home, app }

    var phase: Phase = .locked
    var clock: Double = Story.missed
    var loveSent = false
    var calling = false

    let mode: DemoMode
    @ObservationIgnored private let director = Director()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastTick = uptime()
    @ObservationIgnored private var loggedMinute = -1
    @ObservationIgnored private var started = false

    init(mode: DemoMode) { self.mode = mode }

    func start() {
        guard !started else { return }
        started = true
        BeatLog.shared.write("ready")
        if mode == .mom {
            director.run(track: Self.track, cues: cues()) { [weak self] key in
                // Assign only on change, so a held moment leaves the screen idle.
                if let self, abs(self.clock - key.clock) >= 0.5 { self.clock = key.clock }
            }
        } else {
            phase = .missed
        }
        logMinute()
        lastTick = uptime()
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func takeOver() { director.stop() }

    private func tick() {
        let wall = uptime()
        let dt = min(0.1, wall - lastTick)
        lastTick = wall
        if director.isRunning {
            director.update()
        } else {
            clock += dt
        }
        logMinute()
    }

    private func logMinute() {
        let t = max(director.peek(director.statusLead)?.clock ?? clock, clock)
        let minute = Int(t) / 60
        if minute != loggedMinute {
            loggedMinute = minute
            BeatLog.shared.write("time \(Story.clock(t))")
        }
    }

    func advance(to next: Phase) {
        withAnimation(.smooth(duration: 0.45)) { phase = next }
        if next == .missed { Haptics.warning() } else { Haptics.tap() }
    }

    /// Tapping a notification moves the story on, so the flow works by hand too.
    func tapNotification() {
        takeOver()
        switch phase {
        case .locked: advance(to: .missed)
        case .missed: clock = Story.imOK; advance(to: .ok)
        case .ok: clock = Story.arrival; advance(to: .home)
        case .home: advance(to: .app)
        case .app: break
        }
    }

    func callMei() {
        takeOver()
        calling = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            MainActor.assumeIsolated { self?.calling = false }
        }
    }

    func sendLove() {
        takeOver()
        loveSent = true
        Haptics.success()
    }

    static let track = Track(keys: [
        Keyframe(t: 0, clock: Story.missed, countdown: 0, progress: 0),
        Keyframe(t: 5.6, clock: Story.missed + 5.6, countdown: 0, progress: 0),
        Keyframe(t: 6.6, clock: Story.imOK, countdown: 0, progress: 0, lapse: true),
        Keyframe(t: 12.4, clock: Story.imOK + 5.8, countdown: 0, progress: 0),
        Keyframe(t: 13.6, clock: Story.arrival, countdown: 0, progress: 0, lapse: true),
        Keyframe(t: 40, clock: Story.arrival + 26, countdown: 0, progress: 0),
    ])

    private func cues() -> [Cue] {
        func shot(_ name: String) -> () -> Void { { [weak self] in self?.director.shot(name) } }
        return [
            Cue(t: 1.0, action: { [weak self] in self?.advance(to: .missed) }),
            Cue(t: 3.8, action: shot("mom-1-missed-check-in")),
            Cue(t: 6.6, action: { [weak self] in self?.advance(to: .ok) }),
            Cue(t: 9.4, action: shot("mom-2-mei-tapped-im-ok")),
            Cue(t: 13.6, action: { [weak self] in self?.advance(to: .home) }),
            Cue(t: 16.4, action: shot("mom-3-mei-is-home-notice")),
            Cue(t: 19.0, action: { [weak self] in self?.advance(to: .app) }),
            Cue(t: 22.0, action: shot("mom-4-mei-is-home")),
            Cue(t: 24.0, action: { BeatLog.shared.write("end") }),
        ]
    }
}
