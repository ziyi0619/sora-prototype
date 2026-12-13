import SwiftUI
import Observation
import WatchKit

/// What the watch shows before any hold for help frosts it. Direction C, "Quiet glass".
enum WatchScreen: Equatable {
    case walking, turn, words, replies, due, checked, missed, alert, home
}

extension WalkModel {
    /// The screen under a hold: holding for help frosts whatever is showing, and only the slot fills.
    var watchScreen: WatchScreen {
        if arrival != .none { return .home }
        switch help {
        case .sent, .cancelAsk, .faceID, .faceIDFailed: return .alert
        default: break
        }
        if missed != .none { return .missed }
        switch ring {
        case .due: return .due
        case .checked: return .checked
        default: break
        }
        switch watchPage {
        case .turn: return .turn
        case .words: return .words
        case .replies: return .replies
        case .ring: return .walking
        }
    }

    /// She is holding for help, or the alert is going out after her hold: the screen stays frosted.
    var watchHolding: Bool { arrival == .none && (hold != .rest || help == .sending) }

    /// 911 sits top-trailing from 10:38 in the ladder, and once an alert she raised is out.
    var watchShows911: Bool {
        switch watchScreen {
        case .alert: return true
        case .missed: return missed == .call
        default: return false
        }
    }

    /// The I'm OK lens: when a check-in is due, through the missed ladder, and on an alert she raised.
    var watchShowsLens: Bool {
        switch watchScreen {
        case .due, .missed, .alert: return true
        default: return false
        }
    }

    /// The numeral: whole minutes home, "8" from "8 min".
    var watchMinutes: String {
        let first = eta.split(separator: " ").first.map(String.init) ?? ""
        return !first.isEmpty && first.allSatisfy({ $0.isNumber }) ? first : "0"
    }

    var watchMinutesUnit: String {
        let parts = eta.split(separator: " ")
        return parts.count > 1 ? String(parts[1]) : "min"
    }

    /// "home 10:42", from "Home at 10:42".
    var watchHomeLine: String { homeAt.replacingOccurrences(of: "Home at", with: "home") }

    /// The light inside the numeral: what's left of the five minutes to the next check-in.
    /// Due, the last light has drained into the lens; checked, it is back at the top.
    var watchLight: Double {
        switch ring {
        case .running(let f, _): return min(1, max(0, f))
        case .due: return 0
        default: return 1
        }
    }

    /// "0:58" on the due lens.
    var watchDueTime: String {
        if case .due(_, let t) = ring { return t }
        return "0:58"
    }

    /// "0:59" in "Sound 0:59": the phone's sound counts down while the alert is out.
    var watchSoundTime: String {
        if case .missed(_, let t) = ring { return t }
        return "1:00"
    }
}

/// Watch-only state the walk model doesn't carry: the light running round the lens while she holds
/// I'm OK (when a demo drives it), and the beats of Home safe.
@MainActor
@Observable
final class WatchStage {
    /// Holding I'm OK on an alert she raised, driven by a demo: how far the light has run, 0 to 1.
    var okHold: Double = 0
    /// Home safe in beats: 1, the number fades; 2, Mom and Lia lift off the glass and fade;
    /// 3, Home safe! settles. 0 before her door.
    var homeStep = 0
    @ObservationIgnored private var homeToken = 0

    // MARK: Directions (watch C with directions)

    /// The walk's mode on the watch: its tint, glyph and units.
    var walk: WatchWalk = .nightwalk
    /// The next turn while she is within about one block of it; nil far from a turn (the numeral).
    var turn: WatchTurn?
    /// Her spot is uncertain: "Directions paused", no arrow and no tap.
    var directionsPaused = false
    var lastShared = "10:38"
    /// The opt-in walking workout that keeps SORA running in the background, so turn taps arrive in
    /// another app. Off by default; only modelled here (no HealthKit).
    var tapsInBackground = false
    /// SORA is the app in front (watchOS keeps it there for a while after she lowers her wrist).
    var frontmost = true
    /// Board stills for Always On (D24, D25) and the opaque card (D26), which a Simulator can't set.
    var forceAlwaysOn = false
    var forceOpaque = false
    /// Turns that have tapped: one tap per turn, never replayed.
    @ObservationIgnored private var tapped: Set<Int> = []

    /// The card is up: a turn within one block, or directions paused.
    var cardUp: Bool { turn != nil || directionsPaused }

    /// Moves her along: a new turn or a new distance to it, then taps if this is the moment.
    func show(_ next: WatchTurn?, _ m: WalkModel) {
        turn = next
        considerTap(m)
    }

    /// The one turn tap: about 20 s before the corner, once per turn, only while SORA is in front
    /// (or during her opt-in walking workout), never while a check-in holds the screen or her spot
    /// is uncertain. A turn whose moment passed is never tapped late.
    func considerTap(_ m: WalkModel) {
        guard let t = turn, t.kind != .home, t.inTapWindow, !directionsPaused, !tapped.contains(t.id) else { return }
        guard frontmost || tapsInBackground else { return }
        switch m.watchScreen {
        case .walking, .checked: break
        default: return
        }
        guard !m.watchHolding else { return }
        tapped.insert(t.id)
        WKInterfaceDevice.current().play(t.kind == .left ? .navigationLeftTurn : .navigationRightTurn)
    }

    /// A walk starts over (a new demo or a new walk): every turn may tap again.
    func resetTurns() {
        tapped.removeAll()
        turn = nil
        directionsPaused = false
    }

    /// At her door: the number fades (0 ms), Mom and Lia lift off and fade (300 ms), then Home safe!
    /// settles (700 to 950 ms). Reduce Motion: one crossfade.
    func runHome(reduceMotion: Bool) {
        homeToken += 1
        let token = homeToken
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.25)) { homeStep = 3 }
            return
        }
        withAnimation(.easeOut(duration: 0.3)) { homeStep = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.homeToken == token else { return }
            withAnimation(.easeOut(duration: 0.3)) { self.homeStep = 2 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
            guard let self, self.homeToken == token else { return }
            withAnimation(.easeOut(duration: 0.25)) { self.homeStep = 3 }
        }
    }

    func leaveHome() {
        homeToken += 1
        homeStep = 0
    }
}
