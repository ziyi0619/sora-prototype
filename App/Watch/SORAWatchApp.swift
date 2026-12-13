import SwiftUI

@main
struct SORAWatchApp: App {
    init() { SoraFont.register() }
    var body: some Scene {
        WindowGroup { WatchRoot() }
    }
}

/// The watch in direction C, "Quiet glass", on one grid. 911 is the system's own top-trailing toolbar
/// item, so watchOS moves its time to the centre; nothing of ours sits under it.
struct WatchRoot: View {
    @State private var model = WalkModel()
    @State private var stage = WatchStage()
    @State private var started = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                QuietGlassFace(model: model, stage: stage, size: geo.size)
            }
            .ignoresSafeArea()
            .toolbar {
                if model.watchShows911 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { model.takeOver() } label: {
                            Text("911")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        // Red-tinted Liquid Glass (#D8394F at 72 %), a 62 x 36 capsule with a white label,
                        // so the ground shows through (W4.2, W6.1c).
                        .buttonStyle(.glassProminent)
                        .buttonBorderShape(.capsule)
                        .tint(Color(0xD8394F, 0.72))
                        .accessibilityLabel("Call 911")
                    }
                }
            }
        }
        .onAppear {
            guard !started else { return }
            started = true
            model.director.surface = "watch"
            model.director.run(WatchDemos.cues(Launch.demo, model, stage))
        }
        .simultaneousGesture(TapGesture().onEnded { model.takeOver() })
        // Turn taps play only while SORA is the app in front (or in her opt-in walking workout).
        .onChange(of: scenePhase) { _, phase in stage.frontmost = phase != .background }
    }
}

/// The watch demos. Shot names match the board crops (watch C, 576:1786): the recorder saves each
/// as watch-<name>.png, and the 42 mm pass adds -42.
@MainActor
enum WatchDemos {
    static func cues(_ demo: String, _ m: WalkModel, _ stage: WatchStage) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) { at(t) { d.time(s) } }
        // Board C1 at 10:34: 3:37 to the next check-in, so the light sits where the board draws it.
        at(0) { m.eta = "8 min"; m.homeAt = "Home at 10:42"; m.setCountdown(217); m.watchPage = .ring }

        switch demo {
        case "walking":
            time(0, "10:34")
            shot(1.2, "walking")
            // The light lowers toward the check-in.
            at(1.6) { withAnimation(.easeInOut(duration: 1.2)) { m.setCountdown(190) } }
            at(3.4) { m.watchPage = .turn; Haptic.tick() }
            shot(4.2, "turn")
            at(5.6) { m.watchPage = .words; Haptic.tick() }
            shot(6.4, "words")
            at(7.8) { m.watchPage = .replies }
            shot(8.6, "replies")
            at(10.0) { m.watchPage = .ring }
            at(11.2) { d.end() }
        case "checkin":
            time(0, "10:35")
            at(0) { m.eta = "7 min"; m.setCountdown(66) }
            // The last light drains and the empty 7 stretches into the lens, with a light tick.
            at(0.8) { m.setCountdown(58); Haptic.tick() }
            shot(1.8, "due")
            // I'm OK: the lens drops and the light refills to the top.
            at(3.0) { m.checkIn() }
            shot(4.0, "checked")
            at(6.0) { d.end() }
        case "missed":
            time(0, "10:36")
            at(0) { m.missed = .alertSent; m.ring = .missed(fraction: 59 / 60, time: "0:59") }
            shot(1.2, "missed-1036")
            time(2.6, "10:37")
            at(2.8) { m.missed = .sound; m.ring = .sound; Haptic.strong() }
            shot(3.6, "missed-1037")
            time(5.0, "10:38")
            at(5.2) { m.missed = .call }
            shot(6.0, "missed-1038")
            // I'm OK at 10:38: the lens drops back into the numeral, full of light (W6.2).
            at(7.6) { m.eta = "4 min"; m.imOK(fromUser: false) }
            shot(8.8, "missed-ok")
            at(10.0) { d.end() }
        case "help":
            time(0, "10:34")
            at(0.6) { m.hold = .holding; m.holdFraction = 0; Haptic.rise(0) }
            for i in 1...60 {
                let f = Double(i) / 60
                at(0.6 + 2.0 * f) { m.holdFraction = f; if i % 15 == 0 { Haptic.rise(i / 15) } }
            }
            // 60 % of the hold, as board C5 fills the slot (106.8 of 178).
            shot(1.8, "holding")
            at(2.62) { m.hold = .full; m.help = .sending; Haptic.strong() }
            at(3.4) { m.help = .sent; m.hold = .rest; m.holdFraction = 0; Haptic.tick() }
            shot(4.4, "alert-sent")
            // She holds I'm OK: a light runs round the lens over 2 s (C4b at 60 %).
            at(5.4) { stage.okHold = 0; Haptic.tick() }
            for i in 1...60 {
                let f = Double(i) / 60
                at(5.4 + 2.0 * f) { stage.okHold = f }
            }
            shot(6.6, "holding-ok")
            at(7.42) { stage.okHold = 0; m.faceIDResult(true) }
            at(9.4) { d.end() }
        case "arrival", "arrival-rm":
            time(0, "10:42")
            at(0) { m.eta = "1 min"; m.setCountdown(240) }
            // At her door: the number fades, Mom and Lia lift off the glass, Home safe! settles last.
            at(0.8) { m.arrival = .atDoor; Haptic.success() }
            shot(2.4, demo == "arrival" ? "home-safe" : "home-safe-rm")
            at(3.8) { d.end() }
        case "commute":
            // C8: the late-shift walk from the stop at 11:40, 13 min, home 11:53, Mom only, in mint.
            time(0, "11:40")
            at(0) { m.watchMode = .commute; m.circle = ["mom"]; m.eta = "13 min"; m.homeAt = "Home at 11:53"; m.setCountdown(299) }
            shot(1.2, "commute")
            at(3.0) { d.end() }
        case "night":
            // The hero watch shot: the walk on the Night tint.
            time(0, "10:34")
            at(0) { m.theme = .night }
            shot(1.2, "night")
            at(2.8) { withAnimation(.easeInOut(duration: 1.2)) { m.setCountdown(120) } }
            time(4.6, "10:35")
            at(4.8) { m.eta = "7 min"; m.setCountdown(58); Haptic.tick() }
            at(7.0) { m.checkIn() }
            at(9.0) { m.setCountdown(299) }
            time(10.0, "10:42")
            at(10.4) { m.eta = "1 min" }
            at(11.2) { m.arrival = .atDoor; Haptic.success() }
            at(15.0) { d.end() }
        // Watch C with directions (Figma 805:11083). Stills are named after the board's frames.
        case "dir-nightwalk":
            // Nightwalk, 72 St to home, 10:29 to 10:42: one right turn onto W 84th St, then her door.
            time(0, "10:34")
            at(0) { stage.resetTurns(); stage.walk = .nightwalk }
            shot(1.2, "D1")
            time(2.4, "10:39")
            at(2.6) { m.eta = "3 min"; m.setCountdown(205); stage.show(.right(1, "W 84th St", 300), m) }
            shot(3.4, "D2")
            time(4.6, "10:40")
            // About 20 s out, once W 83rd St is behind her: the right-turn tap, once.
            at(4.8) { stage.show(.right(1, "W 84th St", 80), m) }
            shot(5.6, "D3")
            at(6.8) { m.eta = "2 min"; m.setCountdown(216); stage.show(nil, m) }
            shot(7.6, "D4")
            time(8.8, "10:41")
            at(9.0) { m.eta = "1 min"; stage.show(.home(2, 300), m) }
            shot(9.8, "D7")
            time(11.0, "10:42")
            at(11.2) { stage.show(nil, m); m.arrival = .atDoor; Haptic.success() }
            shot(12.8, "D8")
            at(14.2) { d.end() }
        case "dir-corner":
            // The check-in falls due at the corner: I'm OK takes the screen and the turn waits.
            time(0, "10:40")
            at(0) { stage.resetTurns(); m.eta = "3 min"; m.setCountdown(70); stage.show(.right(1, "W 84th St", 120), m) }
            at(0.8) { m.setCountdown(58); Haptic.tick() }
            at(1.4) { stage.show(.right(1, "W 84th St", 70), m) }
            shot(2.0, "D5")
            at(3.0) { stage.show(.right(1, "W 84th St", 50), m) }
            // I'm OK: the card returns with the turn she is at now, still inside 20 s, so it taps once.
            at(3.2) { m.checkIn() }
            shot(4.2, "D6")
            at(5.6) { d.end() }
        case "dir-commute":
            // Commute from the W 74 St stop, 11:40 to 11:53, Mom only.
            time(0, "11:40")
            at(0) {
                stage.resetTurns(); stage.walk = .commute; m.watchMode = .commute; m.circle = ["mom"]
                m.eta = "13 min"; m.homeAt = "Home at 11:53"; m.setCountdown(214)
            }
            shot(1.2, "D16")
            time(2.4, "11:43")
            at(2.6) { m.eta = "10 min"; stage.show(.right(1, "Columbus Ave", 300), m) }
            shot(3.4, "D17")
            time(4.6, "11:51")
            at(4.8) { m.eta = "2 min"; stage.show(.left(2, "W 84th St", 80), m) }
            shot(5.6, "D18")
            at(6.8) { stage.show(nil, m) }
            at(8.0) { d.end() }
        case "dir-nightout":
            // Night out, 11:08 to 11:20, with Lia: inside one block at the start, so the card is up at once.
            time(0, "11:08")
            at(0) {
                stage.resetTurns(); stage.walk = .nightOut; m.circle = ["lia"]
                m.eta = "12 min"; m.homeAt = "Home at 11:20"; m.setCountdown(299)
                stage.show(.left(1, "Broadway", 250), m)
            }
            shot(1.2, "D19")
            time(2.4, "11:14")
            // Missed at 11:14: the check-in takes the screen; the lens says Vibration, not Sound.
            at(2.6) {
                stage.show(.left(2, "W 84th St", 200), m)
                m.missed = .alertSent; m.ring = .missed(fraction: 59 / 60, time: "0:59"); Haptic.warning()
            }
            shot(3.4, "D20")
            // After I'm OK the current turn comes back; its tap waits for the corner.
            at(4.6) { m.eta = "6 min"; m.imOK(fromUser: false) }
            shot(5.6, "D21")
            at(7.0) { d.end() }
        case "dir-tokyo":
            // Tokyo, 9:07 to 9:20, in metres: the card rises only once it really is the next corner.
            time(0, "9:17")
            at(0) {
                stage.resetTurns(); stage.walk = .tokyo; m.circle = ["lia"]
                m.eta = "3 min"; m.homeAt = "Home at 9:20"; m.setCountdown(240)
                stage.show(.right(1, "next corner", 60, metric: true), m)
            }
            shot(1.2, "D22")
            time(2.4, "9:18")
            at(2.6) { stage.show(.right(1, "next corner", 25, metric: true), m) }
            shot(3.4, "D23")
            at(4.8) { d.end() }
        case "dir-midnight":
            time(0, "10:39")
            at(0) { stage.resetTurns(); m.theme = .night; m.eta = "3 min"; stage.show(.right(1, "W 84th St", 300), m) }
            shot(1.2, "D10")
            at(2.6) { d.end() }
        case "dir-edges":
            // The board's edge cases: the longest name, directions paused, Always On, the opaque card,
            // and the card VoiceOver reads.
            time(0, "10:39")
            at(0) { stage.resetTurns(); m.eta = "3 min"; stage.show(.right(1, "Frederick Douglass Blvd", 300), m) }
            shot(1.2, "D14")
            at(2.4) { stage.lastShared = "10:38"; stage.directionsPaused = true; stage.show(.right(1, "W 84th St", 300), m) }
            shot(3.2, "D15")
            time(4.2, "10:34")
            at(4.4) { stage.directionsPaused = false; stage.show(nil, m); m.eta = "8 min"; m.setCountdown(217); stage.forceAlwaysOn = true }
            shot(5.2, "D24")
            time(6.2, "10:39")
            at(6.4) { m.eta = "3 min"; stage.show(.right(1, "W 84th St", 300), m) }
            shot(7.2, "D25")
            at(8.4) { stage.forceAlwaysOn = false; stage.forceOpaque = true }
            shot(9.2, "D26")
            at(10.4) { stage.forceOpaque = false }
            shot(11.2, "D28")
            at(12.6) { d.end() }
        default:
            time(0, "10:34")
        }
        return cues
    }
}
