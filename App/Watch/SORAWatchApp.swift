import SwiftUI

@main
struct SORAWatchApp: App {
    init() { SoraFont.register() }
    var body: some Scene {
        WindowGroup {
            // `-demo edge`: the direction B edge-clock spike (HomeInSight.swift).
            if Launch.demo == "edge" { EdgeSpike() } else { WatchRoot() }
        }
    }
}

/// The watch: one grid. Title row with the mode glyph, the ring or the turn in the middle,
/// the main slot at y 118 and Hold for help at y 174, both 178 by 48.
struct WatchRoot: View {
    @State private var model = WalkModel()
    @State private var started = false

    var body: some View {
        let alertBar = model.watchState == .helpSent || (model.watchState == .missed && model.missed == .call)
        NavigationStack {
            WatchFace(model: model)
                .toolbar {
                    // 911 sits top-trailing, as a toolbar button, so watchOS moves its time to the
                    // centre as on the board.
                    if model.watchState == .helpSent || (model.watchState == .missed && model.missed == .call) {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {} label: {
                                Text("911").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
                            }
                            .tint(Ink.coral)
                            .accessibilityLabel("Call 911")
                        }
                    }
                }
        }
        .tint(alertBar ? Ink.coralInk : Ink.periwinkle)
            .onAppear {
                guard !started else { return }
                started = true
                model.director.surface = "watch"
                model.director.run(WatchDemos.cues(Launch.demo, model))
            }
            .simultaneousGesture(TapGesture().onEnded { model.takeOver() })
    }
}

enum WatchState: Equatable {
    case walking, turn, words, replies, due, checked, missed, holding, helpSent, home
}

extension WalkModel {
    var watchState: WatchState {
        if arrival != .none { return .home }
        if help == .sent || help == .cancelAsk || help == .faceID || help == .faceIDFailed { return .helpSent }
        if hold != .rest || help == .sending { return .holding }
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
}

struct WatchPalette {
    var ground: Color
    var glow: Color
    var ink: Color
    var timeInk: Color
    var hold: Color
    var holdInk: Color
    var ring: RingPalette

    static let nightwalk = WatchPalette(ground: Color(0xEEF0FB), glow: Color(0xCDBEF6), ink: Color(0x2B3480), timeInk: Color(0x1A1A1F, 0.9),
                                        hold: Ink.coralWash, holdInk: Ink.coralInk, ring: .day)
    static let commute = WatchPalette(ground: Color(0xF2FBF7), glow: Color(0xBDEBD9), ink: Color(0x17664F), timeInk: Color(0x1A1A1F, 0.9),
                                      hold: Ink.coralWash, holdInk: Ink.coralInk, ring: .commute)
    static let night = WatchPalette(ground: Color(0x1A1F45), glow: Color(0x2E3570), ink: .white, timeInk: .white.opacity(0.9),
                                    hold: Ink.midHoldFill, holdInk: Ink.midHoldInk, ring: .night)
    static let alert = WatchPalette(ground: Ink.coralWash, glow: Color(0xF7C1CB), ink: Ink.coralInk, timeInk: Color(0x1A1A1F, 0.9),
                                    hold: .white.opacity(0.85), holdInk: Ink.coralInk, ring: .day)
}

struct WatchFace: View {
    @Bindable var model: WalkModel
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The title and slot labels grow with the wearer's text size.
    @ScaledMetric(relativeTo: .headline) private var titleSize: CGFloat = 16
    @ScaledMetric(relativeTo: .body) private var slotSize: CGFloat = 15

    private var state: WatchState { model.watchState }
    /// The coral ground: the missed check-in ladder and an alert she raised.
    private var alert: Bool { state == .missed || state == .helpSent }
    private var p: WatchPalette {
        if alert { return .alert }
        if model.theme.midnight { return .night }
        return model.watchMode == .commute ? .commute : .nightwalk
    }
    /// 911 sits top-trailing from 10:38 in the ladder, and once an alert is sent.
    private var shows911: Bool { state == .helpSent || (state == .missed && model.missed == .call) }
    /// With 911 showing, watchOS moves its time to the top centre; the title starts below it.
    private var titleY: CGFloat { shows911 ? 30 : 16 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            p.ground
            Circle()
                .fill(RadialGradient(colors: [p.glow, p.ground.opacity(0)], center: .center, startRadius: 0, endRadius: 130))
                .frame(width: 260, height: 260)
                .offset(x: -26, y: -30)
            if typeSize.isAccessibilitySize && (state == .walking || state == .due || state == .checked) {
                // Larger text: one scroll view, with the bottom slot pinned.
                VStack(alignment: .leading, spacing: 0) {
                    // The title stays put beside the system time; the ring and line scroll.
                    title.frame(maxWidth: 140, alignment: .leading).padding(.leading, 15).padding(.top, 16)
                    ScrollView {
                        VStack(spacing: 10) {
                            ring
                            statusLine.frame(maxWidth: 178)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                    }
                    // The slot stays where it is at every text size: 178 x 48 at y 174.
                    bottomSlot.padding(.leading, 15).padding(.bottom, 26)
                }
                .frame(width: 208, height: 248, alignment: .topLeading)
            } else {
                title.frame(maxWidth: shows911 ? 132 : 178, alignment: .leading).offset(x: 15, y: titleY)
                middle
                statusLine.frame(width: 208).offset(y: 143)
                bottomSlot.offset(x: 15, y: 174)

            }
        }
        .frame(width: 208, height: 248, alignment: .topLeading)
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.3), value: state)
        .animation(.easeOut(duration: 0.3), value: shows911)
    }

    // MARK: Title row: a 16 pt system-style title with the mode glyph

    private func titleText(_ s: String, _ color: Color) -> some View {
        Text(s).font(.system(size: titleSize, weight: .semibold, design: .rounded)).foregroundStyle(color).lineLimit(1)
    }

    @ViewBuilder private var title: some View {
        switch state {
        case .missed: titleText("Are you okay?", Ink.coralInk)
        case .helpSent: titleText("Alert sent", Ink.coralInk)
        case .home: titleText("Home safe!", p.ink)
        case .replies:
            HStack(spacing: 5) {
                Face(name: "mom", size: 18, ring: 1, shadow: false)
                titleText("Mom", p.ink)
            }
        default:
            HStack(spacing: 5) {
                Icon(name: model.watchMode == .commute ? .train : .moon, size: 14, color: p.ink, cut: p.ground, filled: true, lineWidth: 1.4)
                titleText(model.watchMode == .commute ? "Commute" : "Nightwalk", p.ink)
            }
        }
    }

    // MARK: The middle: the ring is I'm OK; the turn; Mom's words

    @ViewBuilder private var middle: some View {
        switch state {
        case .turn:
            Circle().fill(Ink.navy).frame(width: 84, height: 84)
                .overlay {
                    VStack(spacing: 2) {
                        Icon(name: .turn, size: 26, color: .white, lineWidth: 1.9)
                        Text("0.1 mi").font(.dmSans(15, .medium)).foregroundStyle(.white)
                    }
                }
                .offset(x: 62, y: 52)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("In 0.1 miles, right on West 84th Street")
        case .words:
            Face(name: "mom", size: 21, ring: 1, shadow: false).offset(x: 15, y: 52)
            Text("I'm with you 💜 Text me when you're in.").textStyle(.watchLine, p.ink)
                .frame(width: 148, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                .offset(x: 45, y: 50)
            slot(fill: .white.opacity(0.85)) { system("Almost home", Ink.navy) } action: { model.sendReply() }
                .offset(x: 15, y: 118)
        case .replies:
            // Today's three replies, as a plain list.
            ForEach(Array(["💜", "👋", "Almost home"].enumerated()), id: \.offset) { i, label in
                Button { model.sendReply() } label: {
                    Group {
                        if i < 2 { Text(label).font(.system(size: 18)) }
                        else { Text(label).font(.dmSans(17, .medium)).foregroundStyle(p.ink) }
                    }
                    .frame(width: 178, height: 40, alignment: .leading)
                    .padding(.leading, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(x: 15, y: 44 + CGFloat(i) * 41)
                if i < 2 {
                    Rectangle().fill(p.ink.opacity(0.12)).frame(width: 178, height: 1)
                        .offset(x: 15, y: 44 + CGFloat(i) * 41 + 40)
                }
            }
        case .due:
            ringButton.offset(x: 54, y: 44)
        default:
            ring.offset(x: 62, y: 52)
        }
    }

    /// The ring, tappable as I'm OK while walking and when due; status only during the ladder.
    @ViewBuilder private var ring: some View {
        switch state {
        case .walking, .checked, .due: ringButton
        default: WatchRing(state: ringState, palette: p.ring, holdFraction: model.holdFraction)
        }
    }

    private var ringButton: some View {
        Button { model.tapRing() } label: {
            WatchRing(state: ringState, palette: p.ring, holdFraction: model.holdFraction)
        }
        .buttonStyle(.plain)
        .modifier(DoubleTap(on: state == .due))
        .accessibilityHint("Tap to check in.")
    }

    private var ringState: WatchRing.Kind {
        switch state {
        case .due:
            if case .due(_, let t) = model.ring { return .due(t) }
            return .due("0:58")
        case .checked: return .checked
        case .missed:
            if model.missed == .alertSent || model.missed == .sending {
                if case .missed(let f, let t) = model.ring { return .missed(f, t) }
                return .missed(1, "1:00")
            }
            return .sound
        case .holding: return .holding
        case .helpSent: return .alertSent
        case .home: return .complete
        default:
            if case .running(let f, let t) = model.ring { return .walking(f, t) }
            return .walking(299 / 300, "4:59")
        }
    }

    // MARK: One 15 pt status line

    @ViewBuilder private var statusLine: some View {
        switch state {
        case .walking, .checked:
            HStack(spacing: 6) {
                // At larger text the line keeps its words and drops the faces, as on 8.1L.
                if !typeSize.isAccessibilitySize {
                    ZStack(alignment: .leading) {
                        Face(name: "mom", size: 17, ring: 1.5, shadow: false)
                        Face(name: "lia", size: 17, ring: 1.5, shadow: false).offset(x: 14)
                    }
                    .frame(width: 34, height: 20, alignment: .leading)
                }
                Text(model.watchMode == .commute ? "12 min · home 6:40" : "\(model.eta) · \(model.homeAt.replacingOccurrences(of: "Home at", with: "home"))")
                    .textStyle(.watchLine, p.ink).lineLimit(1).minimumScaleFactor(0.75).monospacedDigit()
            }
            .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: false)
        case .turn: line("Right on W 84th St", p.ink)
        case .missed: line(model.missed == .alertSent || model.missed == .sending ? "Alert sent" : "Sound on your phone", Ink.coralInk)
        case .holding: line(model.hold == .full || model.help == .sending ? "Sending alert" : "Keep holding", p.ink)
        case .helpSent: line("Mom & Lia · \(model.helpAt)", Ink.coralInk)
        case .home: line("Mom & Lia can't see you", p.ink)
        default: EmptyView()
        }
    }

    private func line(_ s: String, _ c: Color) -> some View {
        Text(s).textStyle(.watchLine, c).lineLimit(1).fixedSize()
    }

    // MARK: The bottom slot: 178 x 48 at y 174 in every state

    @ViewBuilder private var bottomSlot: some View {
        switch state {
        case .missed:
            slot(fill: Ink.periwinkle) { system("I'm OK", .white) } action: { model.imOK() }
                .modifier(DoubleTap(on: true))
        case .helpSent:
            // Off for Double Tap: she raised this alert herself, so stopping it takes a hold.
            system("Hold for I'm OK", .white)
                .frame(width: 178, height: 48)
                .background(Capsule().fill(Ink.periwinkle))
                .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 2))
                .contentShape(Capsule())
                .onLongPressGesture(minimumDuration: 2) { model.faceIDResult(true) }
                .accessibilityElement()
                .accessibilityLabel("Hold for I'm OK")
                .accessibilityAddTraits(.isButton)
        case .home:
            slot(fill: .white.opacity(0.85)) { system("Done", Ink.navy) } action: {}
        default:
            holdSlot
        }
    }

    private func system(_ text: String, _ color: Color) -> some View {
        Text(text).font(.system(size: slotSize, weight: .semibold, design: .rounded)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.8)
    }

    private func slot<L: View>(fill: Color, @ViewBuilder label: () -> L, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label().frame(width: 178, height: 48).background(Capsule().fill(fill))
        }
        .buttonStyle(.plain)
    }

    private var holdSlot: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(p.hold)
            Rectangle().fill(Ink.coral.opacity(0.24)).frame(width: 178 * (model.hold == .holding ? model.holdFraction : 0))
            HStack(spacing: 6) {
                Icon(name: .hand, size: 16, color: p.holdInk, lineWidth: 1.5)
                system("Hold for help", p.holdInk)
            }
            .frame(width: 178)
        }
        .frame(width: 178, height: 48)
        .clipShape(Capsule())
        .contentShape(Capsule())
        .onLongPressGesture(minimumDuration: WalkModel.holdDuration, maximumDistance: 10) {
        } onPressingChanged: { pressing in
            if pressing { model.beginHold() } else { model.endHold() }
        }
        .accessibilityElement()
        .accessibilityLabel("Hold for help")
        .accessibilityAddTraits(.isButton)
    }
}

/// Double Tap answers I'm OK when a check-in is due and through the missed ladder.
struct DoubleTap: ViewModifier {
    var on: Bool
    func body(content: Content) -> some View {
        if on { content.handGestureShortcut(.primaryAction) } else { content }
    }
}

/// The watch ring from the 5.0 watch kit: 84 pt, or 100 pt when due.
struct WatchRing: View {
    enum Kind: Equatable {
        case walking(Double, String), due(String), checked, missed(Double, String), sound, holding, alertSent, complete
    }
    var state: Kind
    var palette: RingPalette
    var holdFraction: Double = 0

    var body: some View {
        let due: Bool = { if case .due = state { return true } else { return false } }()
        let d: CGFloat = due ? 100 : 84
        ZStack {
            switch state {
            case .walking(let f, let t):
                arc(palette.accent.opacity(0.15), palette.accent, f)
                VStack(spacing: 0) {
                    Text("I'm OK").font(.dmSans(15, .semibold)).foregroundStyle(palette.label)
                    Text(t).font(.manrope(26)).foregroundStyle(palette.time).monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                }
            case .due(let t):
                Circle().fill(Ink.periwinkle)
                arc(.white.opacity(0.3), .white, 58 / 60)
                VStack(spacing: 0) {
                    Text("I'm OK").font(.dmSans(20, .semibold)).foregroundStyle(.white)
                    Text(t).font(.manrope(15)).foregroundStyle(.white).monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                }
            case .checked:
                arc(palette.accent.opacity(0.15), palette.accent, 1)
                Icon(name: .check, size: 28, color: palette.accent, lineWidth: 2)
                    .transition(.scale(scale: 1.06).combined(with: .opacity))
            case .missed(let f, let t):
                Circle().fill(Ink.coral.opacity(0.08))
                arc(Ink.coral.opacity(0.18), Ink.coral, f)
                VStack(spacing: 0) {
                    Text("Sound").font(.dmSans(15, .semibold)).foregroundStyle(Ink.coralInk)
                    Text(t).font(.manrope(26)).foregroundStyle(Ink.coralInk).monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                }
            case .sound:
                Circle().fill(Ink.coral.opacity(0.08))
                arc(Ink.coral.opacity(0.18), Ink.coral, 1)
                Icon(name: .sound, size: 28, color: Ink.coralInk, lineWidth: 2)
            case .holding:
                Circle().fill(Ink.coral.opacity(0.06))
                arc(Ink.coral.opacity(0.16), Ink.coral, holdFraction)
                Icon(name: .hand, size: 28, color: Ink.coralInk, lineWidth: 2)
            case .alertSent:
                Circle().fill(Ink.coral.opacity(0.08))
                arc(Ink.coral.opacity(0.18), Ink.coral, 1)
                Icon(name: .check, size: 28, color: Ink.coralInk, lineWidth: 2)
            case .complete:
                Circle().fill(Ink.periwinkle.opacity(0.08))
                arc(palette.accent.opacity(0.15), palette.accent, 1)
                Icon(name: .house, size: 28, color: palette.accent, cut: Color(0xEEF0FB), filled: true, lineWidth: 2)
            }
        }
        .frame(width: d, height: d)
        // The ring's words grow with the text size, but no larger than the ring can hold.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .figmaShadow(due ? Ink.periwinkle.opacity(0.45) : .clear, y: 0, blur: 16)
        .animation(.easeOut(duration: 0.3), value: state)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private func arc(_ track: Color, _ progress: Color, _ f: Double) -> some View {
        ZStack {
            Circle().stroke(track, lineWidth: 6).padding(3)
            Circle().trim(from: 0, to: min(1, max(0, f)))
                .stroke(progress, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(3)
        }
    }

    private var label: String {
        switch state {
        case .walking(_, let t): return "I'm OK. Check-in in \(t)"
        case .due(let t): return "I'm OK. Check-in due, \(t) left"
        case .checked: return "Checked in"
        case .missed(_, let t): return "Sound in \(t)"
        case .sound: return "Playing a sound on your phone"
        case .holding: return "Keep holding"
        case .alertSent: return "Alert sent"
        case .complete: return "Home safe"
        }
    }
}

@MainActor
enum WatchDemos {
    static func cues(_ demo: String, _ m: WalkModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        func time(_ t: Double, _ s: String) { at(t) { d.time(s) } }
        at(0) { m.eta = "8 min"; m.homeAt = "Home at 10:42"; m.setCountdown(299); m.watchPage = .ring }

        switch demo {
        case "walking":
            time(0, "10:34")
            shot(1.2, "8.1")
            at(2.6) { m.watchPage = .turn; Haptic.tick() }
            shot(3.4, "8.2")
            at(4.8) { m.watchPage = .words; Haptic.tick() }
            shot(5.6, "8.3")
            at(7.0) { m.watchPage = .replies }
            shot(7.8, "8.3b")
            at(9.2) { m.watchPage = .ring }
            at(10.4) { d.end() }
        case "checkin":
            time(0, "10:35")
            at(0) { m.eta = "7 min"; m.setCountdown(58) }
            shot(1.2, "8.4")
            at(2.6) { m.checkIn() }
            shot(3.2, "8.5")
            at(5.0) { d.end() }
        case "missed":
            time(0, "10:36")
            at(0) { m.missed = .alertSent; m.ring = .missed(fraction: 59 / 60, time: "0:59") }
            shot(1.2, "8.6")
            time(2.6, "10:37")
            at(2.8) { m.missed = .sound; m.ring = .sound; Haptic.strong() }
            shot(3.6, "8.6b")
            time(5.0, "10:38")
            at(5.2) { m.missed = .call }
            shot(6.0, "8.6c")
            at(7.6) { m.eta = "4 min"; m.imOK(fromUser: false) }
            at(9.6) { d.end() }
        case "help":
            time(0, "10:34")
            at(0.6) { m.hold = .holding; m.holdFraction = 0; Haptic.rise(0) }
            for i in 1...60 {
                let f = Double(i) / 60
                at(0.6 + 2.0 * f) { m.holdFraction = f; if i % 15 == 0 { Haptic.rise(i / 15) } }
            }
            shot(1.8, "8.7")
            at(2.62) { m.hold = .full; m.help = .sending; Haptic.strong() }
            at(3.4) { m.help = .sent; m.hold = .rest; m.holdFraction = 0; Haptic.tick() }
            shot(4.2, "8.8")
            at(6.0) { d.end() }
        case "arrival":
            time(0, "10:42")
            at(0) { m.arrival = .atDoor; Haptic.success() }
            shot(1.2, "8.9")
            at(3.0) { d.end() }
        case "commute":
            time(0, "6:28")   // board 8.1c: the late shift ends at 6:28
            at(0) { m.watchMode = .commute }
            shot(1.2, "8.1c")
            at(3.0) { d.end() }
        case "night":
            // The hero watch shot: the whole walk on the Midnight watch, where the time reads clearly.
            time(0, "10:34")
            at(0) { m.theme = .night }
            shot(1.2, "8.1n")
            at(2.8) { m.watchPage = .turn; Haptic.tick() }
            at(5.0) { m.watchPage = .words; Haptic.tick() }
            at(7.4) { m.watchPage = .replies }
            at(9.4) { m.watchPage = .ring }
            time(10.4, "10:35")
            at(10.6) { m.eta = "7 min"; m.setCountdown(58); Haptic.tick() }
            at(12.6) { m.checkIn() }
            at(14.6) { m.setCountdown(299) }
            time(15.4, "10:42")
            at(16.2) { m.arrival = .atDoor; Haptic.success() }
            time(17.6, "10:42")
            at(22.0) { d.end() }
        default:
            time(0, "10:34")
        }
        return cues
    }
}
