import SwiftUI

/// The demo timelines for Mei's phone, Mom's phone and flow 7's stages. Each shot is a board frame;
/// its name is the frame number, so the side-by-sides can pair them.
@MainActor
enum PhoneDemos {
    // MARK: Mei

    static func mei(_ demo: String, _ m: WalkModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) { at(t) { d.time(s); m.clock = s } }

        // Board defaults at 10:34.
        func walking1034() {
            m.screen = .walking; m.startPreset = false; m.chromeShown = true
            m.progress = Route.at1034; m.eta = "8 min"; m.homeAt = "Home at 10:42"; m.miles = "0.4 mi"
            m.turnDistance = "0.3 mi"; m.turnStreet = "Right on W 84th St"; m.turnIsHome = false
            m.setCountdown(299)
        }

        switch demo {
        case "arrival":
            at(0) {
                walking1034()
                m.arrival = .oneMinute; m.progress = Route.at1041
                m.eta = "1 min"; m.miles = "0.1 mi"; m.turnDistance = "0.1 mi"; m.turnStreet = "Home is on your right"; m.turnIsHome = true
                m.setCountdown(192)
            }
            time(0, "10:41")
            shot(1.2, "1.1")
            time(3.0, "10:42")
            at(3.2) { m.arriveAtDoor() }
            shot(4.4, m.reduceMotion ? "1.2R" : "1.2")
            at(6.4) { m.foldIntoCard() }
            shot(7.6, m.reduceMotion ? "1.3R" : "1.3")
            at(9.4) { m.heartArrives() }
            shot(11.0, "1.4")
            at(13.0) { d.end() }

        case "start":
            at(0) {
                m.screen = .pick; m.chromeShown = false; m.startPreset = false; m.walkStarted = false
                m.progress = Route.atStart; m.pickedMom = true; m.pickedLia = true
                m.eta = "13 min"; m.homeAt = "Home at 10:42"; m.miles = "0.7 mi"
                m.turnDistance = "0.1 mi"; m.turnStreet = "Right on Amsterdam Ave"; m.turnIsHome = false
                m.setCountdown(299)
            }
            time(0, "10:29")
            shot(1.2, "2.1")
            at(3.0) {
                m.startPreset = true
                withAnimation(.easeOut(duration: 0.35)) { m.chromeShown = true }
                m.startWalk(fromUser: false)
            }
            shot(4.6, "2.2")
            at(6.2) { m.show(.init(text: "Mom opened your walk", face: "mom")) }
            shot(7.0, "2.3")
            at(9.4) { m.hideToast() }
            shot(10.4, "2.4")
            at(12.0) { d.end() }

        case "walking", "midnight":
            let night = demo == "midnight"
            at(0) { walking1034(); m.theme = night ? .night : .day; m.words = night ? .inSheet : .none }
            time(0, "10:34")
            if night {
                shot(1.2, "3.7")
                at(3.0) { m.setSheet(.compact, fromUser: false) }
                shot(4.0, "3.8")
                at(5.6) { m.setSheet(.full, fromUser: false) }
                at(7.0) { d.end() }
            } else {
                shot(1.2, "3.1")
                at(2.6) { withAnimation(.easeOut(duration: 0.25)) { m.words = .onMap } }
                shot(3.4, "3.2")
                at(6.6) { withAnimation(.easeIn(duration: 0.3)) { m.words = .inSheet } }
                shot(7.6, "3.3")
                at(9.2) { m.sendReply(fromUser: false) }
                shot(9.6, "3.4")
                at(11.0) { m.hideToast(); withAnimation { m.replySent = false } }
                at(12.0) { m.askEndWalk(fromUser: false) }
                shot(12.8, "3.5")
                at(14.6) { m.keepWalking(fromUser: false) }
                at(15.8) { m.setSheet(.compact, fromUser: false) }
                shot(16.8, "3.6")
                at(18.4) { m.setSheet(.full, fromUser: false) }
                at(19.6) { d.end() }
            }

        case "help", "helpfail":
            let fail = demo == "helpfail"
            at(0) { walking1034(); m.words = .none }
            time(0, "10:34")
            if fail {
                at(0) { m.help = .sent; m.helpAt = "10:34" }
                shot(1.2, "4.4")
                at(2.4) { m.askToCancel(fromUser: false) }
                at(2.8) { m.showFaceID() }
                shot(3.6, "4.5")
                at(4.8) { m.faceIDResult(false) }
                shot(5.4, "4.5b")
                at(7.6) { withAnimation(.easeOut(duration: 0.3)) { m.help = .sent } }
                at(9.0) { d.end() }
            } else {
                shot(1.2, "4.1")
                // Her thumb holds for two seconds. The timeline drives the fill, so a still is exact.
                at(2.4) { m.hold = .holding; m.holdFraction = 0; Haptic.rise(0) }
                for i in 1...60 {
                    let f = Double(i) / 60
                    at(2.4 + 2.0 * f) { m.holdFraction = f; if i % 15 == 0 { Haptic.rise(i / 15) } }
                }
                shot(3.5, "4.2")
                at(4.42) { m.hold = .full; m.help = .sending; Haptic.strong() }
                shot(4.8, "4.3")
                at(5.6) { m.confirmHelp() }
                shot(6.6, "4.4")
                at(8.4) { m.askToCancel(fromUser: false) }
                at(8.8) { m.showFaceID() }
                shot(9.6, "4.5")
                time(10.6, "10:35")
                at(10.8) { m.eta = "7 min"; m.faceIDResult(true) }
                shot(11.4, "4.6")
                at(14.0) { d.end() }
            }

        case "checkin":
            at(0) { walking1034(); m.words = .inSheet; m.setCountdown(72) }
            time(0, "10:34")
            shot(1.2, "5.1")
            time(2.6, "10:35")
            at(2.8) { m.setCountdown(58); Haptic.tick() }
            shot(3.8, "5.2")
            at(5.4) { m.checkIn() }
            shot(6.0, "5.3")
            at(7.6) { withAnimation(.easeOut(duration: 0.5)) { m.eta = "7 min"; m.setCountdown(299) }; m.show(.init(text: "Check-in sent to Mom & Lia")) }
            shot(8.4, "5.4")
            at(11.0) { d.end() }

        case "missed":
            at(0) { walking1034(); m.words = .none; m.setCountdown(3) }
            time(0, "10:35")
            time(1.0, "10:36")
            at(1.2) { m.missCheckIn(at: "10:36") }
            at(2.0) { withAnimation(.easeOut(duration: 0.25)) { m.missed = .alertSent; m.ring = .missed(fraction: 59 / 60, time: "0:59") } }
            shot(2.8, "6.1")
            time(4.4, "10:37")
            at(4.6) { m.playSound() }
            shot(5.4, "6.2")
            time(7.2, "10:38")
            at(7.4) { m.offerCall() }
            shot(8.2, "6.2b")
            at(10.0) { m.imOK(fromUser: false) }
            shot(10.8, "6.3")
            at(13.0) { d.end() }

        default:
            at(0) { walking1034() }
            time(0, "10:34")
        }
        return cues
    }

    // MARK: Mom

    static func mom(_ demo: String, _ m: MomModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) { at(t) { d.time(s); m.clock = s } }

        switch demo {
        case "mom-start":
            at(0) { m.screen = .lockInvite; m.mapPreset = .start; m.progress = Route.atStart; m.pillTitle = "Mei · 13 min · home 10:42 PM" }
            time(0, "10:29")
            shot(1.2, "M2.1")
            time(2.6, "10:30")
            at(2.8) { m.openWalk(fromUser: false) }
            shot(4.2, "M2.2")
            at(6.0) { d.end() }
        case "mom-help":
            at(0) { m.screen = .watching; m.pillTitle = "Mei · 8 min · home 10:42 PM"; m.card = .help; Haptic.warning() }
            time(0, "10:34")
            shot(1.2, "M4.1")
            time(3.0, "10:35")
            at(3.2) { withAnimation { m.card = .none }; m.show(.init(text: "Mei says she's OK", face: "mei")) }
            shot(4.0, "M4.2")
            at(6.4) { d.end() }
        case "mom-checkin":
            at(0) { m.screen = .watching; m.pillTitle = "Mei · 8 min · home 10:42 PM" }
            time(0, "10:35")
            at(0.8) { m.show(.init(text: "Mei checked in", face: "mei")) }
            shot(1.6, "M5.1")
            at(4.4) { d.end() }
        case "mom-missed":
            at(0) { m.screen = .watching; m.pillTitle = "Mei · 8 min · home 10:42 PM"; m.card = .missed; Haptic.warning() }
            time(0, "10:36")
            shot(1.2, "M6.1")
            time(3.0, "10:38")
            at(3.2) { withAnimation { m.card = .none }; m.show(.init(text: "Mei checked in", face: "mei")) }
            shot(4.0, "M6.2")
            at(6.4) { d.end() }
        case "mom-arrival":
            at(0) { m.screen = .watching; m.mapPreset = .arrival; m.progress = Route.at1041; m.arriving = true }
            time(0, "10:41")
            shot(1.2, "M1.1")
            time(2.8, "10:42")
            at(3.0) { withAnimation(.easeOut(duration: 0.6)) { m.routeDrawn = 1; m.progress = 1 } }
            at(3.8) { m.screen = .home; Haptic.success() }
            shot(5.0, "M1.2")
            at(7.0) { d.end() }
        default:
            at(0) { m.screen = .watching }
        }
        return cues
    }

    // MARK: Flow 7

    static func stage(_ demo: String, _ m: StageModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) { at(t) { d.time(s); m.clock = s } }
        func status(_ s: ActivityStatus) { withAnimation(.easeOut(duration: 0.3)) { m.status = s } }

        if demo == "lockscreen" {
            at(0) { m.surface = .lock; m.status = ActivityStatus(kind: .walking) }
            time(0, "10:34")
            shot(1.2, "7.1")
            time(2.6, "10:35")
            at(2.8) { status(ActivityStatus(kind: .walking, lineOverride: "Mom: I'm with you 💜")) }
            shot(3.6, "7.2")
            at(5.0) { status(ActivityStatus(kind: .due, eta: "7 min", ringTime: "0:58", ringFraction: 58 / 300)); Haptic.tick() }
            shot(5.8, "7.3")
            time(7.4, "10:36")
            at(7.6) { status(ActivityStatus(kind: .missed, ringTime: "0:59", ringFraction: 59 / 60)); Haptic.warning() }
            shot(8.4, "7.4")
            time(10.0, "10:37")
            at(10.2) { status(ActivityStatus(kind: .sound)); Haptic.strong() }
            shot(11.0, "7.4b")
            time(12.6, "10:38")
            at(12.8) { status(ActivityStatus(kind: .call)) }
            shot(13.6, "7.4c")
            time(15.2, "10:42")
            at(15.4) { status(ActivityStatus(kind: .home)); Haptic.success() }
            shot(16.2, "7.5")
            at(18.4) { d.end() }
        } else {
            func island(_ i: StageModel.Island) { withAnimation(.spring(duration: 0.4, bounce: 0.15)) { m.island = i } }
            at(0) { m.surface = .island; m.island = .compact; m.status = ActivityStatus(kind: .walking) }
            time(0, "10:34")
            shot(1.2, "7.6")
            at(2.6) { island(.expanded) }
            shot(3.6, "7.7")
            time(5.0, "10:35")
            at(5.2) { island(.compact); status(ActivityStatus(kind: .due, ringTime: "0:58", ringFraction: 58 / 300)); Haptic.tick() }
            shot(6.0, "7.8")
            at(7.4) { island(.expanded) }
            shot(8.4, "7.9")
            at(9.8) { status(ActivityStatus(kind: .checked, eta: "7 min")); Haptic.success() }
            shot(10.6, "7.9b")
            time(12.0, "10:36")
            at(12.2) { island(.compact); status(ActivityStatus(kind: .missed, ringTime: "0:59", ringFraction: 59 / 60)); Haptic.warning() }
            shot(13.0, "7.10")
            time(14.4, "10:37")
            at(14.6) { status(ActivityStatus(kind: .sound)); Haptic.strong() }
            shot(15.4, "7.10b")
            at(16.8) { status(ActivityStatus(kind: .walking)); island(.minimal) }
            shot(17.8, "7.11")
            at(19.6) { d.end() }
        }
        return cues
    }
}
