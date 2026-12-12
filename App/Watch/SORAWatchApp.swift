import SwiftUI

@main
struct SORAWatchApp: App {
    init() { SoraFont.register() }
    var body: some Scene {
        WindowGroup { WatchRoot() }
    }
}

/// The watch in direction C, "Quiet glass". 911 is the system's own top-trailing toolbar item, so
/// watchOS moves its time to the centre; nothing of ours sits under it.
struct WatchRoot: View {
    @State private var model = WalkModel()
    @State private var stage = WatchStage()
    @State private var started = false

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
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.circle)
                        // The board's red, as on the phone's Call 911, with a white label (5.1:1).
                        .tint(Color(0xC8384E))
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
        default:
            time(0, "10:34")
        }
        return cues
    }
}
