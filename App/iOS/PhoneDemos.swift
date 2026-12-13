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
        func time(_ t: Double, _ s: String) {
            at(max(0, t - Launch.statusLead)) { d.time(s) }
            at(t) { m.clock = s }
        }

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
                m.words = .inSheet
                m.stretchFrom = Route.at1041
                m.arrival = .oneMinute; m.progress = Route.at1041
                m.eta = "1 min"; m.miles = "0.1 mi"; m.turnDistance = "0.1 mi"; m.turnStreet = "Home is on your right"; m.turnIsHome = true
                m.setCountdown(192)
            }
            time(0, "10:41")
            shot(1.2, "1.1")
            time(3.5, "10:42")   // as her pin reaches the door (the glide from 3.2 takes 0.3 s)
            // t = 0: her pin reaches home and the route ahead retracts into it.
            at(3.2) { m.arriveAtDoor() }
            if m.reduceMotion {
                // Reduce Motion: one 250 ms crossfade from the walk to the settled Home safe (1.3R).
                shot(4.0, "1.3R")
                at(5.4) { m.heartArrives() }
                shot(7.0, "1.4")
                at(8.6) { d.end() }
            } else {
                // 200 ms: Mom and Lia lift 12 pt and fade, 60 ms apart; success haptic. A still freezes the
                // timeline but not the motion, so for the 1.2 still the lift runs slowly and is caught mid-way.
                at(3.4) { if Launch.takesStills { Launch.slowLift = true }; m.circleLetsGo() }
                shot(3.5, "1.2")                    // about 300 ms in: the pill at the top, the glass rising, faces lifting
                at(3.8) { Launch.slowLift = false; m.foldIntoCard() }   // 600 ms: the glass has risen
                at(4.2) { m.showHomeSafe() }        // Home safe! settles last: 300 ms, a 6 pt rise
                shot(5.0, "1.3")
                at(6.4) { m.heartArrives() }        // one heart rises over 1.2 s
                shot(8.0, "1.4")
                at(9.6) { d.end() }
            }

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
                at(2.6) { withAnimation(Motion.text) { m.words = .onMap } }
                shot(3.4, "3.2")
                at(6.6) { withAnimation(Motion.sheet) { m.words = .inSheet } }
                shot(7.6, "3.3")
                at(9.2) { m.sendReply("Almost home", fromUser: false) }
                shot(9.6, "3.4")
                at(10.7) { withAnimation(.easeOut(duration: 0.2)) { m.sentReply = nil } }
                at(12.8) { m.askEndWalk(fromUser: false) }
                shot(13.6, "3.5")
                at(15.4) { m.keepWalking(fromUser: false) }
                at(16.6) { m.setSheet(.compact, fromUser: false) }
                shot(17.6, "3.6")
                at(19.2) { m.setSheet(.full, fromUser: false) }
                at(20.4) { d.end() }
            }

        case "help", "helpfail":
            let fail = demo == "helpfail"
            at(0) { walking1034(); m.words = .inSheet }
            time(0, "10:34")
            if fail {
                at(0) { m.help = .sent; m.helpAt = "10:34" }
                shot(1.2, "4.4")
                at(2.4) { m.askToCancel(fromUser: false) }
                shot(3.2, "4.5")
                at(3.6) { m.showFaceID() }
                at(4.8) { m.faceIDResult(false) }
                shot(5.4, "4.5b")
                at(8.0) { d.end() }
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
                // 4.5: two equal choices; she taps Use Face ID.
                at(8.4) { m.askToCancel(fromUser: false) }
                shot(9.2, "4.5")
                at(9.6) { m.showFaceID() }
                time(10.6, "10:35")
                at(10.8) { m.eta = "7 min"; m.faceIDResult(true) }
                shot(11.4, "4.6")
                at(13.8) { m.clearETANote() }
                at(14.6) { d.end() }
            }

        case "duress":
            // 4.5d: she stops the alert with her duress PIN. Her phone shows a normal cancel, with the
            // same words, motion and timing as 4.6; Mom's alert stays on (mom-duress).
            at(0) { walking1034(); m.words = .inSheet; m.help = .sent; m.helpAt = "10:34"; m.helpRaised = true }
            time(0, "10:34")
            at(1.2) { m.askToCancel(fromUser: false) }
            shot(2.0, "4.5")
            at(2.6) { m.usePIN(fromUser: false) }
            shot(3.6, "4.5-pin")
            for t in [4.2, 4.5, 4.8, 5.1] {
                at(t) { m.typePIN("0", fromUser: false) }
            }
            time(5.36, "10:35")
            at(5.36) { m.eta = "7 min" }
            shot(6.4, "4.5d")
            at(8.6) { m.clearETANote() }
            at(9.4) { d.end() }

        case "checkin":
            // Flow 5 is all at 10:35, 7 min from home.
            at(0) { walking1034(); m.eta = "7 min"; m.words = .inSheet; m.setCountdown(72) }
            time(0, "10:35")
            shot(1.2, "5.1")
            at(2.8) { m.setCountdown(58); m.eta = "7 min"; Haptic.tick() }
            shot(3.8, "5.2")
            at(5.4) { m.checkIn() }
            shot(6.0, "5.3")
            at(7.6) { withAnimation(.easeOut(duration: 0.5)) { m.eta = "7 min"; m.setCountdown(299) } }
            shot(8.4, "5.4")
            at(11.0) { d.end() }

        case "missed":
            at(0) { walking1034(); m.words = .inSheet; m.eta = "7 min"; m.setCountdown(3) }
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
            at(10.0) { m.eta = "4 min"; m.miles = "0.2 mi"; m.turnDistance = "0.1 mi"; m.imOK(fromUser: false) }
            shot(10.8, "6.3")
            at(13.0) { m.clearETANote() }
            at(13.8) { d.end() }

        case "commute-10":
            // Flow 10 (5.0, kept for before and after): the late-shift walk home from the bus stop on Central Park West at W 74th St, Mom
            // only, in Commute's mint. Every clock and ETA runs from 11:40 to 11:53.
            at(0) {
                m.commute = true; m.circle = ["mom"]; m.pickedMom = true; m.pickedLia = false
                m.fromLabel = "W 74 St stop"; m.placesNote = "6 places open"; m.homeSafeTime = "11:53 PM"
                m.walkMinutes = "13 min"
                m.screen = .pick; m.chromeShown = false; m.startPreset = false; m.walkStarted = false
                m.progress = Route.atStart
                m.eta = "13 min"; m.homeAt = "Home at 11:53"; m.miles = "0.7 mi"
                m.turnDistance = "0.2 mi"; m.turnStreet = "Right on Columbus Ave"; m.turnIsHome = false
                m.setCountdown(299)
            }
            time(0, "11:40")
            shot(1.2, "10.1")
            at(2.6) { m.startWalk(fromUser: false) }
            shot(4.0, "10.2")
            at(4.4) { m.flashStatus(.opened("mom")) }
            // 11:47: no signal. The card says so once, with when her spot was last shared (11:46).
            time(6.4, "11:47")
            at(6.6) {
                d.bars(0)
                m.startPreset = false; m.progress = Route.commute1147
                m.eta = "6 min"; m.miles = "0.3 mi"; m.turnDistance = "0.3 mi"; m.turnStreet = "Left on W 84th St"
                m.statusEvent = nil
                m.lastShared = "11:46"
                m.signalLost = true
            }
            shot(7.8, "10.3")
            // 11:48: back online, sharing resumed.
            time(9.4, "11:48")
            at(9.6) {
                d.bars(4)
                m.progress = Route.commute1148
                m.eta = "5 min"; m.miles = "0.3 mi"; m.turnDistance = "0.2 mi"
                m.signalBack()
            }
            shot(10.4, "10.3b")
            at(12.6) { m.clearStatus() }
            at(12.8) { m.glide(to: Route.commute1152, duration: 1.6) }
            // 11:52, one minute out: home is on her left, walking west on W 84th St.
            time(14.4, "11:52")
            at(14.4) {
                m.stretchFrom = Route.commute1152
                m.arrival = .oneMinute; m.eta = "1 min"; m.miles = "0.1 mi"
                m.turnDistance = "200 ft"; m.turnStreet = "Home is on your left"; m.turnIsHome = true
            }
            time(16.0, "11:53")
            at(16.0) { m.arriveAtDoor() }
            at(16.2) { m.circleLetsGo() }
            at(16.6) { m.foldIntoCard() }
            at(16.9) { m.showHomeSafe() }
            shot(18.0, "10.4")
            at(19.8) { d.end() }

        case "nightout":
            // Night out (5.5): at the bar Lia is on standby (N1); Call me away rings like a real call
            // (N2); heading home, Lia's face lands and check-ins come every 5 min (N3); a missed
            // check-in vibrates, with a quiet nudge to Lia (N4); Home safe in rose (N5).
            at(0) { m.nightOutAtBar() }
            time(0, "10:40")
            shot(1.4, "N1")
            time(2.4, "10:52")
            at(2.6) { m.showFakeCall(fromUser: false) }
            shot(3.6, "N2")
            at(4.0) { m.answerFakeCall(fromUser: false, secondsAgo: 11) }
            shot(5.2, "P7")
            at(6.2) { m.endFakeCall(fromUser: false) }
            time(7.4, "11:08")
            at(7.4) { m.nightOutHeadingHome(land: true) }
            shot(9.0, "N3")
            time(10.0, "11:13")
            at(10.2) {
                m.progress = Route.dating1114; m.eta = "6 min"; m.miles = "0.3 mi"
                m.turnDistance = "200 ft"; m.turnStreet = "Left on W 84th St"
                m.missCheckIn(at: "11:13")
            }
            at(10.8) { withAnimation(.easeOut(duration: 0.25)) { m.missed = .alertSent; m.ring = .missed(fraction: 59 / 60, time: "0:59") } }
            time(12.0, "11:14")
            at(12.2) { m.playSound() }
            shot(13.0, "N4")
            at(14.2) { m.imOK(fromUser: false) }
            at(15.6) { m.clearETANote() }
            time(16.0, "11:19")
            at(16.0) {
                m.stretchFrom = Route.dating1119
                m.arrival = .oneMinute; m.progress = Route.dating1119
                m.eta = "1 min"; m.miles = "0.1 mi"; m.turnDistance = "200 ft"; m.turnStreet = "Home is on your right"; m.turnIsHome = true
                m.setCountdown(192)
            }
            time(17.7, "11:20")
            at(17.4) { m.arriveAtDoor() }
            at(17.6) { m.circleLetsGo() }
            at(18.0) { m.foldIntoCard() }
            at(18.3) { m.showHomeSafe() }
            shot(19.8, "N5")
            at(21.4) { d.end() }

        case "nightout-midnight":
            // D3: heading home with Lia, at Midnight.
            at(0) { m.nightOutAtBar() }
            time(0, "11:08")
            at(0.2) { m.nightOutHeadingHome(land: true) }
            shot(2.0, "D3")
            at(3.2) { d.end() }

        case "commute-midnight":
            // D4: at W 74 St, back online, at Midnight.
            at(0) { m.commuteOnBus(); m.startPreset = true }
            time(0, "11:40")
            at(0.2) { m.commuteAtStop() }
            shot(2.0, "D4")
            at(3.2) { d.end() }

        case "travel":
            // Traveling (5.5): in Tokyo, Lia can see her until she arrives; local help, the help phrase
            // and Mom's break are in the sheet (T1). Show large (T2). If she holds for help, Lia gets the
            // alert first and Police · Call 110 is right there (T4). Home safe at the hotel (T3).
            at(0) {
                m.travelWalking()
                m.startPreset = false; m.progress = Route.tokyo912
                m.landFaces()
            }
            time(0, "9:12")
            shot(1.4, "T1")
            time(2.4, "9:13")
            at(2.6) { m.statusSecondLine = "It's 7:13 AM for her"; m.showPhrase(true, fromUser: false) }
            shot(3.8, "T2")
            at(5.0) { m.showPhrase(false, fromUser: false) }
            time(6.0, "9:19")
            at(6.0) {
                m.stretchFrom = 0.93
                m.arrival = .oneMinute; m.progress = 0.93
                m.eta = "1 min"; m.miles = "0.1 km"; m.turnDistance = "80 m"; m.turnStreet = "The hotel is on your left"; m.turnIsHome = true
                m.setCountdown(192)
            }
            time(7.7, "9:20")
            at(7.4) { m.arriveAtDoor() }
            at(7.6) { m.circleLetsGo() }
            at(8.0) { m.foldIntoCard() }
            at(8.3) { m.showHomeSafe() }
            shot(9.8, "T3")
            // Then the other branch, back on the walk at 9:13: if she holds for help in Tokyo (T4).
            time(11.2, "9:13")
            at(11.2) {
                m.arrival = .none; m.homeTextShown = false; m.doorSheet = false; m.heartFromMom = false
                m.screen = .walking; m.chromeShown = true; m.walkStarted = true
                m.momFace = .away; m.liaFace = .away
                m.travelWalking()
                m.startPreset = false; m.progress = Route.tokyo912
                m.turnDistance = "380 m"; m.statusSecondLine = nil
                m.landFaces()
                m.helpAt = "9:13"; m.helpRaised = true
                withAnimation(Motion.sheet) { m.help = .sent }
            }
            shot(12.8, "T4")
            at(14.4) { d.end() }

        case "report":
            // Flow 14: Home safe after a walk where she asked for help, then the report sheet.
            at(0) {
                m.helpRaised = true; m.progress = 1; m.arrival = .folded; m.screen = .homeSafe
                m.homeTextShown = true; m.doorSheet = true; m.momFace = .left; m.liaFace = .left
            }
            time(0, "10:44")
            shot(1.2, "14.1")
            at(2.2) { m.openReport(fromUser: false) }
            shot(3.2, "14.2")
            // Something felt unsafe (14.3d) and Harassment (14.3c) on the way; the worked example is
            // Someone followed me, then NYC 311 (flow 14).
            at(4.4) { m.chooseReason("Something felt unsafe", fromUser: false) }
            shot(5.4, "14.3d")
            at(6.4) { m.reportBack(fromUser: false) }
            at(7.2) { m.chooseReason("Harassment", fromUser: false) }
            shot(8.2, "14.3c")
            at(9.2) { m.reportBack(fromUser: false) }
            at(10.0) { m.chooseReason("Someone followed me", fromUser: false) }
            shot(11.0, "14.3a")
            at(12.2) { m.chooseService("NYC 311", site: "portal.311.nyc.gov", fromUser: false) }
            shot(13.2, "14.3a2")
            time(14.2, "10:45")
            at(14.4) { m.copyReportDetails(service: "NYC 311", fromUser: false) }
            shot(15.2, "14.4")
            at(17.2) { withAnimation(Motion.text) { m.homeToast = nil } }
            // And again without copying anything: "Opening NYC 311" (14.4b).
            at(17.8) { m.openReport(fromUser: false) }
            at(18.6) { m.chooseReason("Someone followed me", fromUser: false) }
            at(19.4) { m.chooseService("NYC 311", site: "portal.311.nyc.gov", fromUser: false) }
            at(20.4) { m.continueReport(service: "NYC 311", fromUser: false) }
            shot(21.2, "14.4b")
            at(23.2) { withAnimation(Motion.text) { m.homeToast = nil } }
            at(23.8) { d.end() }

        case "dating":
            // Flow 16: Dating & Nights Out. She leaves a bar near Broadway at 11:08 with Lia, 12 min from
            // home: down Broadway, then left on W 84th St. A quiet Fake call sits on the sheet.
            at(0) {
                m.dating = true; m.circle = ["lia"]; m.pickedMom = false; m.pickedLia = true
                m.screen = .walking; m.chromeShown = true; m.startPreset = false; m.walkStarted = true
                m.progress = Route.atStart; m.words = .none
                m.eta = "12 min"; m.homeAt = "Home at 11:20"; m.miles = "0.5 mi"
                m.turnDistance = "250 ft"; m.turnStreet = "Left on Broadway"; m.turnIsHome = false
                m.walkMinutes = "12 min"; m.homeSafeTime = "11:20 PM"
                m.setCountdown(299)
            }
            time(0, "11:08")
            shot(1.2, "16.1")
            // 11:10: Lia "calls". Nothing is dialed; Decline or Accept takes her back to the walk.
            time(2.2, "11:10")
            at(2.2) {
                m.progress = Route.dating1110; m.eta = "10 min"; m.miles = "0.4 mi"
                m.turnDistance = "0.2 mi"; m.turnStreet = "Left on W 84th St"; m.setCountdown(179)
            }
            at(2.4) { m.showFakeCall(fromUser: false) }
            shot(3.4, "16.2")
            at(4.6) { m.endFakeCall(fromUser: false) }
            // 11:13 the check-in runs out on Broadway; at 11:14, one minute on, her phone vibrates (16.3).
            time(5.6, "11:13")
            at(5.8) {
                m.progress = Route.dating1114; m.eta = "6 min"; m.miles = "0.3 mi"
                m.turnDistance = "200 ft"; m.turnStreet = "Left on W 84th St"
                m.missCheckIn(at: "11:13")
            }
            at(6.6) { withAnimation(.easeOut(duration: 0.25)) { m.missed = .alertSent; m.ring = .missed(fraction: 59 / 60, time: "0:59") } }
            time(8.0, "11:14")
            at(8.2) { m.playSound() }
            shot(9.0, "16.3")
            at(10.2) { m.imOK(fromUser: false) }
            at(11.6) { m.clearETANote() }
            // 11:19, one minute out, then home at 11:20: Home safe with Lia only (16.4).
            time(12.0, "11:19")
            at(12.0) {
                m.stretchFrom = Route.dating1119
                m.arrival = .oneMinute; m.progress = Route.dating1119
                m.eta = "1 min"; m.miles = "0.1 mi"; m.turnDistance = "200 ft"; m.turnStreet = "Home is on your right"; m.turnIsHome = true
                m.setCountdown(192)
            }
            time(13.5, "11:20")
            at(13.2) { m.arriveAtDoor() }
            at(13.4) { m.circleLetsGo() }
            at(13.8) { m.foldIntoCard() }
            at(14.1) { m.showHomeSafe() }
            shot(15.2, "16.4")
            at(16.6) { d.end() }

        case "signal":
            // 4.3c: she held for help while the signal dropped. Alert sent appears only once delivery
            // is confirmed, about 3 s later (4.4).
            at(0) {
                walking1034(); m.words = .none
                m.lastShared = "10:34"; m.helpAt = "10:34"
                m.helpUnconfirmed = true; m.helpRaised = true
                m.help = .sent
            }
            time(0, "10:34")
            shot(1.2, "4.3c")
            at(3.0) { m.confirmDelivery() }
            shot(4.0, "4.4")
            at(5.4) { d.end() }

        case "who":
            // Board 18: at 10:34 the docked card says who can see her (18.1); tapping that line opens
            // Who can see you (18.2); Quick exit hides SORA behind a plain screen at once (18.3).
            at(0) { walking1034(); m.words = .none }
            time(0, "10:34")
            shot(1.2, "18.1")
            at(2.2) { m.openWho(fromUser: false) }
            shot(3.2, "18.2")
            at(4.4) { m.quickExitNow(fromUser: false) }
            shot(5.0, "18.3")
            at(6.2) { m.reopenAfterQuickExit(fromUser: false) }
            at(7.8) { d.end() }

        case "circle-walk":
            // 11.4b: she takes Lia out during a walk. Lia's view ends at once.
            at(0) { walking1034(); m.words = .none }
            time(0, "10:34")
            at(1.4) { m.liaLeaving = true }
            at(2.0) { withAnimation(.easeOut(duration: 0.25)) { m.circle = ["mom"] }; m.flashStatus(.removed("lia")) }
            shot(3.0, "11.4b")
            at(5.0) { d.end() }

        default:
            at(0) { walking1034() }
            time(0, "10:34")
        }
        return cues
    }

    // MARK: Flow 9: Mei keeps Ana company

    static func ana(_ m: MomModel, router: Router, open: @escaping () -> Void) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) { at(max(0, t - Launch.statusLead)) { d.time(s) } }
        at(0) { router.screen = .home }
        time(0, "10:44")
        shot(1.2, "9.1")
        at(2.6) { open() }
        shot(4.0, "9.2")
        at(5.4) { m.sendLove(fromUser: false) }
        shot(6.3, "9.3")
        at(7.5) { m.endLove() }
        time(8.6, "10:50")
        at(8.8) { m.screen = .home; Haptic.tick() }
        shot(10.0, "9.4")
        at(12.0) { d.end() }
        return cues
    }

    // MARK: Flow 11: Only she decides

    /// Board 17: You, from her face on Home. 17.1a, then each safety control's own screen.
    static func you(_ m: YouModel, midnight: Bool) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        at(0) { d.time("10:45") }
        if midnight {
            shot(1.2, "17.2a")
            at(2.4) { d.end() }
            return cues
        }
        shot(1.2, "17.1a")
        // 17.3 Duress PIN, and See what happens: her phone (17.3b), then Mom's (17.3c).
        at(2.2) { m.open(.duress, fromUser: false) }
        shot(3.2, "17.3")
        at(4.2) { m.open(.preview, fromUser: false) }
        shot(6.2, "17.3b")
        at(7.0) { NotificationCenter.default.post(name: .soraPreviewNext, object: nil) }
        shot(8.6, "17.3c")
        at(9.4) { m.close(fromUser: false) }
        // 17.4 Safety reset, then 17.4b when it's only partly done.
        at(10.2) { m.open(.reset, fromUser: false) }
        shot(11.2, "17.4")
        at(12.2) { m.open(.resetPartly, fromUser: false) }
        shot(13.0, "17.4b")
        at(14.2) { m.close(fromUser: false) }
        at(15.0) { d.end() }
        return cues
    }

    static func circle(_ m: CircleModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        at(0) { d.time("10:44") }
        shot(1.2, "11.1")
        // 11.2 Lia's card, 11.3 Remove Lia?, 11.4 the list without her.
        at(2.4) { m.open("lia", fromUser: false) }
        shot(3.4, "11.2")
        at(4.8) { m.askRemove("lia", fromUser: false) }
        shot(5.6, "11.3")
        at(7.0) { m.remove("lia", fromUser: false) }
        shot(8.4, "11.4")
        at(9.6) { withAnimation(.easeIn(duration: 0.25)) { m.toast = nil } }
        // 11.5 How sharing works; then, with Lia back for the board's list, 11.6 Nia's card.
        at(10.0) { m.showExplainer(true, fromUser: false) }
        shot(10.8, "11.5")
        at(11.6) { m.removed = [] }
        at(12.0) { m.showExplainer(false, fromUser: false) }
        at(12.8) { m.open("nia", fromUser: false) }
        shot(13.8, "11.6")
        at(15.2) { d.end() }
        return cues
    }

    // MARK: The film: one continuous walk home, then Ana's

    static func film(_ m: WalkModel, mom: MomModel, router: Router, open: @escaping () -> Void) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func mark(_ t: Double, _ name: String) { at(t) { d.shot("film-" + name) } }
        func time(_ t: Double, _ s: String) {
            at(max(0, t - Launch.statusLead)) { d.time(s) }
            at(t) { m.clock = s }
        }
        // 2.1 to 2.4: she picks Mom and Lia and taps Start.
        at(0) {
            router.screen = .walker
            m.screen = .pick; m.chromeShown = false; m.startPreset = false; m.walkStarted = false
            m.progress = Route.atStart
            m.eta = "13 min"; m.homeAt = "Home at 10:42"; m.miles = "0.7 mi"
            m.turnDistance = "0.1 mi"; m.turnStreet = "Right on Amsterdam Ave"
            m.setCountdown(299)
        }
        time(0, "10:29")
        mark(1.5, "2.1")
        at(3.0) { m.startWalk(fromUser: false) }
        at(5.0) { m.flashStatus(.opened("mom")) }
        at(8.0) { m.clearStatus() }
        at(8.2) { m.flashStatus(.opened("lia")) }
        at(11.2) { m.clearStatus() }
        // She walks up Amsterdam to 10:34: first the camera settles, then her pin glides.
        at(11.6) { m.startPreset = false; m.turnDistance = "0.3 mi"; m.turnStreet = "Right on W 84th St" }
        at(12.3) { m.glide(to: Route.at1034, duration: 3.0) }
        time(13.0, "10:31")
        time(15.3, "10:34")
        at(15.3) { m.eta = "8 min"; m.miles = "0.4 mi" }
        // 3.2 to 3.4: Mom's words beside her face, then in the sheet, and a reply.
        at(16.0) { withAnimation(Motion.text) { m.words = .onMap } }
        at(20.0) { withAnimation(Motion.sheet) { m.words = .inSheet } }
        at(22.0) { m.sendReply("Almost home", fromUser: false) }
        at(23.5) { withAnimation(.easeOut(duration: 0.2)) { m.sentReply = nil } }
        // 5.1 to 5.4: the ring runs down, she checks in.
        at(25.6) { m.setCountdown(72) }
        time(26.4, "10:35")
        at(26.6) { m.setCountdown(58); m.eta = "7 min"; Haptic.tick() }
        at(28.4) { m.checkIn() }
        at(30.0) { withAnimation(.easeOut(duration: 0.5)) { m.setCountdown(299) } }
        // On to the last stretch.
        at(33.4) { withAnimation(Motion.sheet) { m.words = .none } }
        at(33.8) { m.glide(to: Route.at1041, duration: 3.0) }
        time(35.0, "10:38")
        at(35.0) { m.eta = "4 min"; m.miles = "0.2 mi" }
        time(36.8, "10:41")
        at(36.8) {
            m.stretchFrom = Route.at1041
            m.arrival = .oneMinute; m.eta = "1 min"; m.miles = "0.1 mi"
            m.turnDistance = "0.1 mi"; m.turnStreet = "Home is on your right"; m.turnIsHome = true
            m.setCountdown(192)
        }
        // 1.2 to 1.4: her door, the card, a heart from Mom.
        time(39.9, "10:42")   // as her pin reaches the door
        at(39.6) { m.arriveAtDoor() }
        at(39.8) { m.circleLetsGo() }
        at(40.1) { m.foldIntoCard() }
        at(40.7) { m.showHomeSafe() }
        at(42.8) { m.heartArrives() }
        // 9.1 to 9.4: Mei, home, keeps Ana company.
        time(46.6, "10:44")
        // Back on Home with nothing of her walk, and Ana's walk as a strip (B1 · 5).
        at(46.8) { m.anaStrip = .walking; m.onDone?() }
        at(49.8) { open() }
        at(52.6) { mom.sendLove(fromUser: false) }
        at(54.7) { mom.endLove() }
        time(56.6, "10:50")
        at(56.8) { mom.screen = .home; Haptic.tick() }
        at(60.4) { d.end() }
        return cues
    }

    // MARK: Mom

    static func mom(_ demo: String, _ m: MomModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) {
            at(max(0, t - Launch.statusLead)) { d.time(s) }
            at(t) { m.clock = s }
        }

        switch demo {
        case "mom-start":
            at(0) { m.screen = .lockInvite; m.mapPreset = .start; m.progress = Route.atStart; m.eta = "12 min"; m.miles = "0.6 mi" }
            time(0, "10:29")
            shot(1.2, "M2.1")
            time(2.6, "10:30")
            at(2.8) { m.eta = "12 min"; m.miles = "0.6 mi"; m.openWalk(fromUser: false) }
            shot(4.2, "M2.2")
            at(6.0) { d.end() }
        case "mom-help":
            // M4.1: from the start of a Hold for help alert, Call 911 leads and Call Mei sits beside it.
            at(0) { m.screen = .watching; m.eta = "8 min"; m.miles = "0.4 mi"; m.card = .help; Haptic.warning() }
            time(0, "10:34")
            shot(1.2, "M4.1")
            time(3.0, "10:35")
            // M4.2: she's OK; the card fades as the pill says so.
            at(3.2) { m.resolveCard(); m.eta = "7 min"; m.flashPillNote("Mei says she's OK") }
            shot(4.0, "M4.2")
            at(6.2) { m.clearPillNote() }
            at(7.0) { d.end() }
        case "mom-checkin":
            at(0) { m.screen = .watching; m.eta = "7 min"; m.miles = "0.4 mi" }
            time(0, "10:35")
            at(0.8) { m.flashPillNote("Mei checked in") }
            shot(1.6, "M5.1")
            at(3.8) { m.clearPillNote() }
            at(4.6) { d.end() }
        case "mom-duress":
            // M4.5d: Mei "canceled" at 10:35 with her duress PIN. Mom's card updates in place.
            at(0) { m.screen = .watching; m.eta = "8 min"; m.miles = "0.4 mi"; m.card = .help }
            time(0, "10:34")
            time(1.6, "10:35")
            at(1.8) { m.duressAlert() }
            shot(2.8, "M4.5d")
            at(4.4) { d.end() }

        case "mom-privacy":
            // 18.4: another night, Home privacy on. Mom sees an approximate arrival area, not the door.
            at(0) {
                m.screen = .watching; m.mapPreset = .walkingLate; m.progress = Route.commute1146
                m.homePrivacy = true; m.nearHome = "11:53"; m.card = .none
                m.eta = "6 min"; m.homeAt = "Home at 11:53"; m.miles = "0.4 mi"; m.homeTime = "11:53 PM"
            }
            time(0, "11:47")
            shot(1.2, "18.4")
            at(3.0) { d.end() }

        case "mom-offroute":
            // MC1b: Mei left her usual way at 11:33. A calm card, not an alert: where she is now, her
            // live pin, Call Mei and Send love. No Call 911.
            at(0) {
                m.screen = .watching; m.mapPreset = .offRoute; m.progress = Route.atStart
                m.card = .offWay; m.locationStale = false; m.expectedHome = nil
            }
            time(0, "11:33")
            shot(1.2, "MC1b")
            at(3.0) { d.end() }

        case "mom-nosignal":
            // M10.3: on the late-shift walk Mei has no signal. Mom sees her last shared spot (11:46), the
            // route dashed to Mei's home, and no live minutes: "Expected home 11:53". Nothing animates.
            at(0) {
                m.screen = .watching; m.mapPreset = .walkingLate; m.progress = Route.commute1146
                m.locationStale = true; m.lastShared = "11:46"; m.expectedHome = "11:53"; m.card = .none
                m.eta = "6 min"; m.homeAt = "Home at 11:53"; m.miles = "0.4 mi"; m.homeTime = "11:53 PM"
            }
            time(0, "11:47")
            shot(1.2, "M10.3")
            at(3.0) { d.end() }

        case "mom-signal":
            // M4.1c: her location stopped updating. No alert card, no Call 911: none has reached Mom.
            at(0) { m.screen = .watching; m.eta = "8 min"; m.miles = "0.4 mi"; m.card = .none; m.locationStale = true; m.lastShared = "10:34" }
            time(0, "10:34")
            shot(1.2, "M4.1c")
            // The alert gets through: M4.1. Call Mei slides left as Call 911 slides in on the right.
            at(3.0) { m.locationBack(withAlert: .help) }
            shot(4.0, "M4.1")
            at(5.4) { d.end() }

        case "mom-missed":
            // M6.1 at 10:36: Call Mei only.
            at(0) { m.screen = .watching; m.eta = "6 min"; m.miles = "0.3 mi"; m.card = .missed; Haptic.warning() }
            time(0, "10:36")
            shot(1.2, "M6.1")
            // M6.1b at 10:38: two minutes, no answer. Call 911 leads, with Call Mei.
            time(2.6, "10:38")
            at(2.8) { m.escalateCard(); m.eta = "4 min"; m.miles = "0.2 mi" }
            shot(3.8, "M6.1b")
            // M6.2: she checked in; the card fades.
            at(5.2) { m.resolveCard(); m.flashPillNote("Mei checked in") }
            shot(6.0, "M6.2")
            at(8.2) { m.clearPillNote() }
            at(9.0) { d.end() }
        case "mom-arrival":
            at(0) { m.screen = .watching; m.mapPreset = .arrival; m.progress = Route.at1041; m.arriving = true; m.eta = "1 min"; m.miles = "0.1 mi" }
            time(0, "10:41")
            shot(1.2, "M1.1")
            time(2.8, "10:42")
            at(3.0) { m.glide(to: 1, duration: 0.3) }
            at(3.6) { m.screen = .home; Haptic.success() }
            shot(5.0, "M1.2")
            at(7.0) { d.end() }
        default:
            at(0) { m.screen = .watching }
        }
        return cues
    }

    // MARK: Commute (5.5), on both phones

    /// C1 to C5: quiet mode on the bus; the branch where she leaves her usual way (C1b, and Mom's
    /// MC1b); back online at W 74 St; on foot with Mom; Mom's phone when the signal drops (C4); and
    /// Home safe in mint.
    static func commuteModes(_ m: WalkModel, mom: MomModel, router: Router) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) {
            at(max(0, t - Launch.statusLead)) { d.time(s) }
            at(t) { m.clock = s }
        }
        at(0) {
            router.screen = .walker
            m.commuteOnBus()
            m.startPreset = true
        }
        time(0, "11:31")
        shot(1.4, "C1")
        // The branch: at 11:33 she leaves her usual way. Quiet mode ends, Mom can see her now (C1b),
        // and Mom's phone shows a calm card (MC1b).
        time(2.4, "11:33")
        at(2.6) { m.commuteOffWay() }
        shot(4.0, "C1b")
        at(5.0) {
            mom.screen = .watching; mom.mapPreset = .offRoute; mom.progress = Route.atStart
            mom.card = .offWay; mom.locationStale = false; mom.expectedHome = nil
            router.screen = .watcher
        }
        shot(6.4, "MC1b")
        // Back to the usual way: at W 74 St at 11:40 the bus had no signal for 6 min (C2).
        at(7.4) { mom.card = .none; router.screen = .walker }
        time(7.6, "11:40")
        at(7.8) { m.commuteAtStop() }
        shot(9.2, "C2")
        time(10.4, "11:44")
        at(10.6) { m.commuteOnFoot() }
        shot(12.0, "C3")
        // 11:47 on Mom's phone: Mei's location isn't updating; she's expected home at 11:53 (C4).
        time(13.0, "11:47")
        at(13.2) {
            mom.screen = .watching; mom.mapPreset = .walkingLate; mom.progress = Route.commute1146
            mom.card = .none; mom.locationStale = true; mom.lastShared = "11:46"; mom.expectedHome = "11:53"
            mom.eta = "6 min"; mom.homeAt = "Home at 11:53"; mom.miles = "0.4 mi"; mom.homeTime = "11:53 PM"
            router.screen = .watcher
        }
        shot(14.6, "C4")
        at(15.6) {
            mom.locationStale = false; mom.expectedHome = nil
            router.screen = .walker
        }
        time(15.8, "11:52")
        at(15.8) {
            m.stretchFrom = Route.commute1152
            m.progress = Route.commute1152
            m.arrival = .oneMinute; m.eta = "1 min"; m.miles = "0.1 mi"
            m.turnDistance = "200 ft"; m.turnStreet = "Home is on your left"; m.turnIsHome = true
        }
        time(17.4, "11:53")
        at(17.4) { m.arriveAtDoor() }
        at(17.6) { m.circleLetsGo() }
        at(18.0) { m.foldIntoCard() }
        at(18.3) { m.showHomeSafe() }
        shot(19.8, "C5")
        at(21.4) { d.end() }
        return cues
    }

    // MARK: New mode

    /// New mode, from Home's + New mode.
    static func newMode(_ m: WalkModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        at(0) { d.time("6:40") }
        at(0.6) { m.showNewMode(true, fromUser: false) }
        at(2.0) { d.shot("NM") }
        at(3.4) { d.end() }
        return cues
    }

    // MARK: Home, B1 "Choose tonight"

    /// B1: Home before she walks, in each mode's own time and place, with Ana's walk as a strip,
    /// in Midnight, and back on Home after her walk.
    static func home(_ demo: String, _ m: WalkModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) {
            at(max(0, t - Launch.statusLead)) { d.time(s) }
            at(t) { m.clock = s }
        }
        switch demo {
        case "home-nightout":
            at(0) { m.chooseTonight(.nightOut, fromUser: false) }
            time(0, "11:08")
            shot(1.4, "B1-2")
            at(3.0) { d.end() }
        case "home-commute":
            at(0) { m.chooseTonight(.commute, fromUser: false) }
            time(0, "11:40")
            shot(1.4, "B1-3")
            at(3.0) { d.end() }
        case "home-traveling":
            at(0) { m.chooseTonight(.traveling, fromUser: false) }
            time(0, "9:07")
            shot(1.4, "B1-4")
            at(3.0) { d.end() }
        case "home-midnight":
            time(0, "10:29")
            shot(1.4, "B1-6")
            at(3.0) { d.end() }
        default:
            // Before she walks; picking each mode re-tints Home; Ana's walk as a strip at 10:44;
            // then back on Home at 10:48 with no trace of the walk, Ana 2 min from home.
            time(0, "10:29")
            shot(1.4, "B1-1")
            // Pulled up: the sheet turns opaque, the tab bar shrinks to Home and the start moves
            // beside it; then Choose tonight at full height (P1).
            at(1.8) { m.homeScrollTarget = 333 }
            shot(3.0, "Home-full")
            at(3.2) { m.homeScrollTarget = 0 }
            at(3.9) { m.openChooseTonight(fromUser: false) }
            shot(4.8, "P1")
            at(5.0) { m.closeChooseTonight(fromUser: false); m.homeScrollTarget = nil }
            at(5.6) { m.chooseTonight(.nightOut, fromUser: false) }
            at(6.4) { m.chooseTonight(.commute, fromUser: false) }
            at(7.2) { m.chooseTonight(.traveling, fromUser: false) }
            at(8.0) { m.chooseTonight(.nightwalk, fromUser: false) }
            time(9.0, "10:44")
            at(9.2) { withAnimation(.easeInOut(duration: 0.35)) { m.anaStrip = .walking } }
            shot(10.4, "B1-5")
            time(11.6, "10:48")
            at(11.8) {
                withAnimation(.easeInOut(duration: 0.35)) { m.b1Back = true; m.anaStrip = .almostHome; m.progress = 0.93 }
            }
            shot(13.2, "B1-7")
            at(14.4) { d.end() }
        }
        return cues
    }

    /// Flow 2 from Home: 2.0 is Home (B1), and one tap starts the walk in place.
    static func start(_ m: WalkModel, router: Router) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) {
            at(max(0, t - Launch.statusLead)) { d.time(s) }
            at(t) { m.clock = s }
        }
        at(0) { router.screen = .home }
        time(0, "10:29")
        shot(1.2, "2.0")
        // B1's start, in place: the sheet becomes the walk sheet (M2), Mom and Lia land beside her
        // as she taps (M3), then the map eases into the walking zoom (M4).
        // Stepped, so each still catches its moment however long the recorder takes.
        at(2.4) { m.startFromHome(fromUser: false, stepped: true) }
        shot(3.4, "B1-M2")
        at(4.2) { m.b1Step(3) }
        shot(5.0, "B1-M3")
        at(5.8) { m.b1Step(4) }
        shot(6.8, "B1-M4")
        shot(7.2, "2.2")
        // Each opener shows in the card's status row for 3 s, her face ringed, then the row goes back.
        at(8.0) { m.flashStatus(.opened("mom")) }
        shot(8.8, "2.3")
        at(11.0) { m.clearStatus() }
        at(11.2) { m.flashStatus(.opened("lia")) }
        shot(12.0, "2.4")
        at(14.2) { m.clearStatus() }
        shot(15.0, "2.5")
        at(16.2) { d.end() }
        return cues
    }

    /// The whole arc, for the film reel: Home, Walk me home, the walk with Mom's words, the check-in,
    /// and her door, where Home safe! settles. Done goes back to Home.
    static func arc(_ m: WalkModel, router: Router) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func mark(_ t: Double, _ name: String) { at(t) { d.shot("arc-" + name) } }
        func time(_ t: Double, _ s: String) {
            at(max(0, t - Launch.statusLead)) { d.time(s) }
            at(t) { m.clock = s }
        }
        at(0) { router.screen = .home }
        time(0, "10:29")
        mark(1.5, "2.0")
        // Home (B1): one tap, and the walk starts in place.
        at(4.0) { m.startFromHome(fromUser: false) }
        at(8.0) { m.flashStatus(.opened("mom")) }
        at(11.0) { m.clearStatus() }
        at(11.2) { m.flashStatus(.opened("lia")) }
        at(14.2) { m.clearStatus() }
        // She walks up Amsterdam to 10:34: first the camera settles, then her pin glides.
        at(14.6) { m.startPreset = false; m.turnDistance = "0.3 mi"; m.turnStreet = "Right on W 84th St" }
        at(15.3) { m.glide(to: Route.at1034, duration: 3.0) }
        time(16.0, "10:31")
        time(18.3, "10:34")
        at(18.3) { m.eta = "8 min"; m.miles = "0.4 mi" }
        // Mom's words beside her face, then in the sheet, and a reply.
        at(19.0) { withAnimation(Motion.text) { m.words = .onMap } }
        at(23.0) { withAnimation(Motion.sheet) { m.words = .inSheet } }
        at(25.0) { m.sendReply("Almost home", fromUser: false) }
        at(26.5) { withAnimation(.easeOut(duration: 0.2)) { m.sentReply = nil } }
        // The check-in: the ring runs down and she checks in.
        at(28.6) { m.setCountdown(72) }
        time(29.4, "10:35")
        at(29.6) { m.setCountdown(58); m.eta = "7 min"; Haptic.tick() }
        at(31.4) { m.checkIn() }
        at(33.0) { withAnimation(.easeOut(duration: 0.5)) { m.setCountdown(299) } }
        // On to the last stretch.
        at(36.4) { withAnimation(Motion.sheet) { m.words = .none } }
        at(36.8) { m.glide(to: Route.at1041, duration: 3.0) }
        time(38.0, "10:38")
        at(38.0) { m.eta = "4 min"; m.miles = "0.2 mi" }
        time(39.8, "10:41")
        at(39.8) {
            m.stretchFrom = Route.at1041
            m.arrival = .oneMinute; m.eta = "1 min"; m.miles = "0.1 mi"
            m.turnDistance = "0.1 mi"; m.turnStreet = "Home is on your right"; m.turnIsHome = true
            m.setCountdown(192)
        }
        // At her door: the pill swaps first, the glass rises as Mom and Lia lift off, Home safe! settles last.
        time(42.9, "10:42")
        at(42.6) { m.arriveAtDoor() }
        at(42.8) { m.circleLetsGo() }
        at(43.2) { m.foldIntoCard() }
        at(43.5) { m.showHomeSafe() }
        mark(44.5, "1.3")
        at(45.8) { m.heartArrives() }
        // Done: back on Home, where nothing of the walk stays.
        time(49.4, "10:44")
        at(49.6) { m.done(fromUser: false) }
        mark(51.0, "home")
        at(52.6) { d.end() }
        return cues
    }

    // MARK: Flow 7

    static func stage(_ demo: String, _ m: StageModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) {
            at(max(0, t - Launch.statusLead)) { d.time(s) }
            at(t) { m.clock = s }
        }
        func status(_ s: ActivityStatus) { withAnimation(.easeOut(duration: 0.3)) { m.status = s } }

        if demo == "lockscreen" {
            at(0) { m.surface = .lock; m.status = ActivityStatus(kind: .walking) }
            time(0, "10:34")
            shot(1.2, "7.1")
            time(2.6, "10:35")
            at(2.8) { status(ActivityStatus(kind: .walking, eta: "7 min", lineOverride: "Mom: I'm with you 💜")) }
            shot(3.6, "7.2")
            // Due: the title says Check-in 0:58 and the ring drains through the last minute.
            at(5.0) { status(ActivityStatus(kind: .due, eta: "7 min", ringTime: "0:58", ringFraction: 58 / 60)); Haptic.tick() }
            shot(5.8, "7.3")
            time(7.4, "10:36")
            at(7.6) { status(ActivityStatus(kind: .missed, ringTime: "0:59", ringFraction: 59 / 60)); Haptic.warning() }
            shot(8.4, "7.4")
            shot(8.5, "L6.1")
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
        } else if demo == "lockscreen-checkin" {
            // Flow 5 on the Lock Screen: due at 10:35 (L5.1), then checked in from the app, and the
            // card is back to 84 with a check (L5.2).
            at(0) { m.surface = .lock; m.status = ActivityStatus(kind: .due, eta: "7 min", ringTime: "0:58", ringFraction: 58 / 60) }
            time(0, "10:35")
            shot(1.2, "L5.1")
            at(2.6) { status(ActivityStatus(kind: .checked, eta: "7 min")); Haptic.success() }
            shot(3.6, "L5.2")
            at(5.0) { d.end() }
        } else {
            func island(_ i: StageModel.Island) { withAnimation(.spring(duration: 0.4, bounce: 0.15)) { m.island = i } }
            at(0) { m.surface = .island; m.island = .compact; m.status = ActivityStatus(kind: .walking) }
            time(0, "10:34")
            shot(1.2, "7.6")
            at(2.6) { island(.expanded) }
            shot(3.6, "7.7")
            time(5.0, "10:35")
            at(5.2) { island(.compact); status(ActivityStatus(kind: .due, ringTime: "0:58", ringFraction: 58 / 60)); Haptic.tick() }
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
