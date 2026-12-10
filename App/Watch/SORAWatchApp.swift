import SwiftUI

@main
struct SORAWatchApp: App {
    init() { SoraFont.register() }
    var body: some Scene {
        WindowGroup { WatchRoot() }
    }
}

/// The watch: one grid. Title row with the mode glyph, the ring or the turn in the middle,
/// the main slot at y 118 and Hold for help at y 174, both 178 by 48.
struct WatchRoot: View {
    @State private var model = WalkModel()
    @State private var started = false

    var body: some View {
        WatchFace(model: model)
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

    private var state: WatchState { model.watchState }
    private var alert: Bool { [.missed, .holding, .helpSent].contains(state) }
    private var p: WatchPalette {
        if alert { return .alert }
        if model.theme.midnight { return .night }
        return model.watchMode == .commute ? .commute : .nightwalk
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            p.ground
            Circle()
                .fill(RadialGradient(colors: [p.glow, p.ground.opacity(0)], center: .center, startRadius: 0, endRadius: 130))
                .frame(width: 260, height: 260)
                .offset(x: -26, y: -30)
            titleRow
            content
        }
        .frame(width: 208, height: 248, alignment: .topLeading)
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.3), value: state)
    }

    // MARK: Title row

    @ViewBuilder private var titleRow: some View {
        switch state {
        case .missed:
            title("Are you okay?", x: 15)
            Text("Alert sent").textStyle(.metaTight, Ink.coralDeep).offset(x: 15, y: 40)
        case .holding:
            title("Hold for help", x: 15)
        case .helpSent:
            title("Alert sent", x: 15)
        case .home:
            title("Home safe!", x: 15, ink: p.ink)
        case .replies:
            Face(name: "mom", size: 21, ring: 1, shadow: false).offset(x: 15, y: 20)
            title("Mom", x: 41)
        default:
            Icon(name: model.watchMode == .commute ? .train : .moon, size: 16, color: p.ink, cut: p.ground, filled: true, lineWidth: 1.5)
                .offset(x: 15, y: 21)
            title(model.watchMode == .commute ? "Commute" : "Nightwalk", x: 37)
        }
    }

    private func title(_ text: String, x: CGFloat, ink: Color? = nil) -> some View {
        Text(text).textStyle(.watchTitle, ink ?? (alert ? Ink.coralInk : p.ink)).lineLimit(1).fixedSize()
            .offset(x: x, y: 19)
    }

    // MARK: Middle and the two slots

    @ViewBuilder private var content: some View {
        switch state {
        case .walking, .checked:
            ringBlock(y: 62, faceY: 80.5, faceSize: state == .walking ? 24 : 22)
            line(model.watchMode == .commute ? "12 min · Home at 6:40" : "\(model.eta) · \(model.homeAt)", y: 134)
            holdSlot
        case .turn:
            Circle().fill(Ink.navy).frame(width: 48, height: 48)
                .overlay(Icon(name: .turn, size: 26, color: .white, lineWidth: 1.9))
                .offset(x: 15, y: 83)
            VStack(alignment: .leading, spacing: 2) {
                Text("0.1 mi").textStyle(.watchDistance, p.ink)
                Text("Right on\nW 84th St").textStyle(.watchLine, p.ink).fixedSize()
            }
            .offset(x: 73, y: 76)
            holdSlot
        case .words:
            Face(name: "mom", size: 22, ring: 1, shadow: false).offset(x: 15, y: 60)
            Text("I'm with you 💜 Text me when you're in.").textStyle(.watchLine, p.ink)
                .frame(width: 146, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                .offset(x: 47, y: 58)
            slot(y: 118, fill: .white.opacity(0.85)) { system("Almost home", Ink.navy) } action: { model.sendReply() }
            holdSlot
        case .replies:
            ForEach(Array(["💜", "👋", "Almost home"].enumerated()), id: \.offset) { i, label in
                Button { model.sendReply() } label: {
                    Group {
                        if i < 2 { Text(label).textStyle(.watchEmoji, Ink.navy) } else { system(label, Ink.navy) }
                    }
                    .frame(width: 178, height: 36)
                    .background(Capsule().fill(.white.opacity(0.85)))
                }
                .buttonStyle(.plain)
                .offset(x: 15, y: 44 + CGFloat(i) * 42)
            }
            holdSlot
        case .due:
            ringBlock(y: 44, faceY: 63.5, faceSize: 22, label: "")
            slot(y: 118, fill: Ink.periwinkle) { system("I'm OK", .white) } action: { model.tapRing() }
            holdSlot
        case .missed:
            ringBlock(y: 44, faceY: 63.5, faceSize: 22, label: "Sound", faceX: 42)
            if model.missed == .call {
                slot(y: 118, fill: .white.opacity(0.9), stroke: true) { callLabel } action: {}
                slot(y: 174, fill: Ink.periwinkle) { system("I'm OK", .white) } action: { model.imOK() }
            } else {
                slot(y: 118, fill: Ink.periwinkle) { system("I'm OK", .white) } action: { model.imOK() }
                holdSlot
            }
        case .holding:
            ZStack {
                Circle().stroke(Ink.coral.opacity(0.16), lineWidth: 6)
                Circle().trim(from: 0, to: model.holdFraction).stroke(Ink.coral, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Icon(name: .hand, size: 32, color: Ink.coralInk, lineWidth: 2)
            }
            .frame(width: 78, height: 78)
            .frame(width: 84, height: 84)
            .offset(x: 62, y: 52)
            line(model.hold == .full || model.help == .sending ? "Sending alert" : "Keep holding", y: 144, ink: Ink.coralInk)
            holdSlot
        case .helpSent:
            Text("To Mom & Lia at \(model.helpAt)").textStyle(.watchLine, Ink.coralDeep).offset(x: 15, y: 46)
            slot(y: 118, fill: .white.opacity(0.9), stroke: true) { callLabel } action: {}
            slot(y: 174, fill: Ink.periwinkle) { system("Hold for I'm OK", .white) } action: {}
                .simultaneousGesture(LongPressGesture(minimumDuration: 2).onEnded { _ in model.faceIDResult(true) })
        case .home:
            Face(name: "lia", size: 24, ring: 1.5).opacity(0.8).offset(x: 136, y: 70)
            Face(name: "mom", size: 24, ring: 1.5).opacity(0.8).offset(x: 48, y: 70)
            Face(name: "mei", size: 44, ring: 2).offset(x: 80, y: 60)
            Text("Mom & Lia can't see you now").textStyle(.watchLine, p.ink).multilineTextAlignment(.center)
                .frame(width: 178).offset(x: 15, y: 114)
            slot(y: 174, fill: .white.opacity(0.75)) { system("Done", Ink.navy) } action: {}
        }
    }

    private var callLabel: some View {
        HStack(spacing: 6) {
            Icon(name: .phone, size: 16, color: Ink.coralInk, lineWidth: 1.5)
            system("Call 911", Ink.coralInk)
        }
    }

    private func ringBlock(y: CGFloat, faceY: CGFloat, faceSize: CGFloat, label: String = "I'm OK", faceX: CGFloat = 40) -> some View {
        ZStack(alignment: .topLeading) {
            Face(name: "mom", size: faceSize, ring: 1.5).offset(x: faceX, y: faceY)
            Face(name: "lia", size: faceSize, ring: 1.5).offset(x: 144, y: faceY)
            Button { model.tapRing() } label: {
                CheckInRing(state: model.ring, label: label, palette: p.ring)
            }
            .buttonStyle(.plain)
            .offset(x: 72, y: y)
        }
    }

    private func line(_ text: String, y: CGFloat, ink: Color? = nil) -> some View {
        Text(text).textStyle(.watchLine, ink ?? p.ink).lineLimit(1).fixedSize()
            .frame(width: 208).offset(y: y)
    }

    private func system(_ text: String, _ color: Color) -> some View {
        Text(text).font(.system(size: 15, weight: .semibold)).foregroundStyle(color).lineLimit(1)
    }

    private func slot<L: View>(y: CGFloat, fill: Color, stroke: Bool = false, @ViewBuilder label: () -> L, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label()
                .frame(width: 178, height: 48)
                .background(Capsule().fill(fill))
                .overlay(Capsule().strokeBorder(stroke ? Ink.coral.opacity(0.25) : .clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .offset(x: 15, y: y)
    }

    private var holdSlot: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(p.hold)
            Rectangle().fill(Ink.coral.opacity(0.22)).frame(width: 178 * (model.hold == .holding ? model.holdFraction : 0))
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
        .offset(x: 15, y: 174)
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
            time(0, "10:34")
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
