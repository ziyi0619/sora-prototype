import SwiftUI
import AVFoundation

// MARK: - Modes with their own tools (5.5): same frame, different tools

private extension TextStyle {
    static let toolTitle = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let toolCardTitle = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let toolSub = TextStyle(manrope: false, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let toolSubMedium = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let toolSubBold = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let barTitle = TextStyle(manrope: true, size: 22, lineHeight: 30, tracking: 0, relativeTo: .title2)
    static let homeBy = TextStyle(manrope: true, size: 44, lineHeight: 52, tracking: 0, relativeTo: .largeTitle)
    static let walkLine = TextStyle(manrope: false, size: 17, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let noteLine = TextStyle(manrope: false, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let homePin = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let localNumber = TextStyle(manrope: true, size: 20, lineHeight: 24, tracking: 0, relativeTo: .title3)
    static let barSub = TextStyle(manrope: false, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let initial = TextStyle(manrope: false, weight: .bold, size: 18, lineHeight: 24, tracking: 0, relativeTo: .headline)
    static let phraseLabel = TextStyle(manrope: false, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let phraseEnglishLarge = TextStyle(manrope: false, weight: .semibold, size: 22, lineHeight: 28, tracking: 0, relativeTo: .title2)
    static let sharingNote = TextStyle(manrope: false, weight: .medium, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let phraseButton = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
}

private let toolSubInk = Color(0x5A6180)
private let rose = Color(0xF9D3E1)
private let roseInk = Color(0xA3245A)
private let mintInk = Color(0x17664F)
private let lilac = Color(0x5B3FB5)

/// The mode sheets' inks, by day and at Midnight (D3, D4).
private struct ToolInk {
    var midnight: Bool
    var text: Color { midnight ? Color(0xF2F4FF) : Ink.navy }
    var sub: Color { midnight ? Color(0xAEB4CC) : toolSubInk }
    var chevron: Color { midnight ? Color(0xAEB4CC) : Color(0x6B7290) }
    var card: Color { midnight ? Color(0x222B47) : .white }
    var cardStroke: Color { midnight ? Color.white.opacity(0.14) : Color(0x1B2A5E, 0.10) }
    var hairline: Color { midnight ? Color.white.opacity(0.10) : Color(0x1B2A5E, 0.08) }
    var roseDisc: Color { midnight ? Color(0x5A2E4C) : rose }
    var roseGlyph: Color { midnight ? rose : roseInk }
    var mintText: Color { midnight ? Color(0x7FE0C0) : mintInk }
    var mintPill: Color { midnight ? Color(0x1F4A3C) : Color(0xDDF3EA) }
    var mintDisc: Color { midnight ? Color(0x245244) : Color(0xD6F0E5) }
    var note: Color { midnight ? Color(0x2A3354) : Color(0xEEF0FB) }
    var stepFill: Color { midnight ? Color(0x222B47) : .white }
}

/// A tool card: solid, 1 pt hairline, 20 pt corners.
private struct ToolCard: ViewModifier {
    var ink: ToolInk
    var radius: CGFloat = 20
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(ink.card))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(ink.cardStroke, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

private extension View {
    func toolCard(_ ink: ToolInk, radius: CGFloat = 20) -> some View { modifier(ToolCard(ink: ink, radius: radius)) }
}

private func iconDisc(_ icon: IconName, fill: Color, ink: Color, size: CGFloat = 28, glyph: CGFloat = 16) -> some View {
    Circle().fill(fill).frame(width: size, height: size)
        .overlay(Icon(name: icon, size: glyph, color: ink, lineWidth: 1.4))
        .accessibilityHidden(true)
}

/// The middle of the walking sheet for each mode.
struct ModeTools: View {
    @Bindable var model: WalkModel

    var body: some View {
        switch model.tools {
        case .none: EmptyView()
        case .nightBar: NightAtBar(model: model)
        case .nightHome: NightHeadingHome(model: model)
        case .commuteBus, .commuteOff, .commuteStop, .commuteFoot: CommuteTools(model: model)
        case .travel: TravelTools(model: model)
        case .travelPhrase: HelpPhraseLarge(model: model)
        }
    }
}

// MARK: Night out

/// N1: at the bar. Check in at 11:00, who she's with, Call me away and Ride home in one list, and
/// the promise that live location starts only when she heads home.
private struct NightAtBar: View {
    var model: WalkModel
    private var c: ToolInk { ToolInk(midnight: model.theme.midnight) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Check in at \(model.checkInAt)").textStyle(.barTitle, c.text)
                    Text("If you miss it, \(model.circleNames) gets a quiet nudge").textStyle(.barSub, c.sub)
                        .lineLimit(1).minimumScaleFactor(0.85)
                }
                Spacer(minLength: 0)
                Button { model.tapRing() } label: { BarRing(state: model.ring, midnight: model.theme.midnight) }
                    .buttonStyle(Pressable())
                    .accessibilityHint("Tap to check in now.")
            }
            .frame(minHeight: 64)
            HStack(spacing: 12) {
                Face(name: "david", size: 36, ring: 2, shadow: false)
                VStack(alignment: .leading, spacing: 2) {
                    Text("With David").textStyle(.toolCardTitle, c.text)
                    Text("You told \(model.circleNames)").textStyle(.toolSub, c.sub)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(minHeight: 68)
            .toolCard(c)
            .accessibilityElement(children: .combine)
            VStack(spacing: 0) {
                row(.phone, "Call me away", "Rings in 5 sec", hint: "A pretend call from Lia in 5 seconds. Nothing is dialed.") {
                    model.callMeAway()
                }
                Rectangle().fill(c.hairline).frame(height: 1).accessibilityHidden(true)
                row(.sent, "Ride home", "\(model.circleNames) sees your ride until your door",
                    hint: "SORA's own sharing. It never opens a ride app.") {
                    model.takeOver()
                    PrototypeNote.show("Sharing your ride with \(model.circleNames)")
                }
            }
            .toolCard(c)
            HStack(spacing: 8) {
                Icon(name: .eyeoff, size: 16, color: c.sub, lineWidth: 1.2)
                Text("Live location starts when you head home").textStyle(.toolSub, c.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func row(_ icon: IconName, _ title: String, _ sub: String, hint: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                iconDisc(icon, fill: c.roseDisc, ink: c.roseGlyph, size: 32, glyph: 18)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).textStyle(.toolTitle, c.text)
                    Text(sub).textStyle(.toolSub, c.sub).lineLimit(1).minimumScaleFactor(0.85)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Icon(name: .chevron, size: 14, color: c.chevron, lineWidth: 1.1)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(hint)
    }
}

/// The ring at the bar counts whole minutes ("20m"), in the kit's 15 pt time.
private struct BarRing: View {
    var state: RingState
    var midnight: Bool

    var body: some View {
        switch state {
        case .running(_, let t), .due(_, let t):
            let ink = midnight ? Color(0xF2F4FF) : Ink.navy
            ZStack {
                CheckInRing(state: state, palette: midnight ? .night : .day, showsText: false)
                VStack(spacing: 0) {
                    Text("I'm OK").textStyle(TextStyle.ringLabel.fixedSized(11, 13), isDue ? .white : ink)
                    Text(Self.minutes(t)).textStyle(TextStyle.ringTime.fixedSized(15, 22), isDue ? .white : ink)
                        .monospacedDigit()
                }
                .lineLimit(1)
                .fixedSize()
                .accessibilityHidden(true)
            }
        default:
            CheckInRing(state: state, palette: midnight ? .night : .day)
        }
    }

    private var isDue: Bool { if case .due = state { return true } else { return false } }

    /// "20:00" reads "20m"; "19:59" still reads "20m" until the minute turns.
    static func minutes(_ t: String) -> String {
        let parts = t.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return t }
        return "\(parts[0] + (parts[1] > 0 ? 1 : 0))m"
    }
}

/// N3: on the way home. Call me away stays one tap away; the check-in lines say when the last one
/// was and when the next one comes.
private struct NightHeadingHome: View {
    var model: WalkModel
    private var c: ToolInk { ToolInk(midnight: model.theme.midnight) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { model.callMeAway() } label: {
                HStack(spacing: 12) {
                    iconDisc(.phone, fill: c.roseDisc, ink: c.roseGlyph, size: 32, glyph: 18)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Call me away").textStyle(.toolTitle, c.text)
                        Text("Rings in 5 sec").textStyle(.toolSub, c.sub)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.leading, 12).padding(.trailing, 14).padding(.vertical, 10)
                .frame(minHeight: 60)
                .toolCard(c, radius: 24)
                .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(Pressable())
            .accessibilityHint("A pretend call from Lia in 5 seconds. Nothing is dialed.")
            if let line = model.checkedInLine {
                let lines = line.components(separatedBy: "\n")
                HStack(spacing: 8) {
                    Icon(name: .check, size: 16, color: c.sub, lineWidth: 1.4)
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(lines, id: \.self) { l in
                            Text(l).textStyle(.toolSub, c.sub).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

extension WalkModel {
    /// Call me away: Lia "rings" in 5 seconds, like a real call, so leaving needs no excuse. Nothing
    /// ever dials.
    func callMeAway() {
        takeOver()
        Haptic.tick()
        PrototypeNote.show("Rings in 5 sec")
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            guard let self, self.screen == .walking, !self.fakeCallShown else { return }
            self.showFakeCall(fromUser: false)
        }
    }

    /// The label over her pin on the commute map: on the bus (C1), off it at the stop (C2).
    var commutePinLabel: String? {
        switch tools {
        case .commuteBus: return "On the bus"
        case .commuteStop: return "Off the bus"
        default: return nil
        }
    }
}

// MARK: Commute

/// C1 to C3: when she'll be home, how much walk is left, whether she's on track, the trip from the
/// bus to her door, and her usual way. Off it (C1b), the times change and Mom can see her.
private struct CommuteTools: View {
    var model: WalkModel
    private var c: ToolInk { ToolInk(midnight: model.theme.midnight) }

    private var off: Bool { model.tools == .commuteOff }

    private var homeBy: String { off ? "Home by 11:47" : "Home by 11:53" }
    private var walkLine: String {
        switch model.tools {
        case .commuteOff: return "14 min walk from W 70 St"
        case .commuteFoot: return "9 min walk left"
        default: return "13 min walk from W 74 St"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(homeBy).textStyle(.homeBy, c.text)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .contentTransition(.numericText())
                HStack(spacing: 8) {
                    Text(walkLine).textStyle(.walkLine, c.sub)
                        .lineLimit(1).minimumScaleFactor(0.85)
                    Spacer(minLength: 0)
                    if !off {
                        HStack(spacing: 6) {
                            Icon(name: .check, size: 14, color: c.mintText, lineWidth: 1.5)
                            Text("On track").textStyle(.toolTitle, c.mintText)
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(c.mintPill))
                        .accessibilityElement(children: .combine)
                    }
                }
                .frame(minHeight: off ? 22 : 32)
            }
            TripStepper(state: model.tools, midnight: model.theme.midnight)
            if model.tools == .commuteStop {
                HStack(spacing: 10) {
                    Icon(name: .bell, size: 20, color: c.sub, lineWidth: 1.5)
                    Text("No signal on the bus for 6 min. Back online at W 74 St.").textStyle(.noteLine, c.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 12).padding(.trailing, 14).padding(.vertical, 12)
                .frame(minHeight: 64)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.note))
                .accessibilityElement(children: .combine)
                .transition(.opacity)
            }
            if !off {
                HStack(spacing: 10) {
                    Circle().fill(c.mintDisc).frame(width: 28, height: 28)
                        .overlay(Image(systemName: "bus").font(.system(size: 12, weight: .semibold)).foregroundStyle(c.mintText))
                        .accessibilityHidden(true)
                    Text("Your usual way").textStyle(.toolSubBold, c.mintText)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.tools)
    }
}

/// The trip from the bus to her door: the bus badge, the bus leg, the stop, the dotted walk and
/// home, with where she is now as a green ring.
private struct TripStepper: View {
    var state: WalkModel.Tools
    var midnight: Bool

    private let blue = Color(0x2F6FDB)

    var body: some View {
        let c = ToolInk(midnight: midnight)
        let busLeg = midnight ? Color(0x8DB4FF) : blue
        let walkLeg = midnight ? Color(0x5FD3A8) : Color(0x1F8A6A)
        let now: CGFloat = {
            switch state {
            case .commuteBus: return 51
            case .commuteOff: return 186.4
            case .commuteStop: return 168
            default: return 215.4
            }
        }()
        let mid: (String, String) = {
            switch state {
            case .commuteBus: return ("W 74 St", "Off at 11:40")
            case .commuteOff: return ("W 70 St", "Off the bus")
            case .commuteStop: return ("W 74 St", "Now")
            default: return ("W 74 St", "11:40")
            }
        }()
        let home = state == .commuteOff ? "11:47" : "11:53"
        ZStack(alignment: .topLeading) {
            // The legs, on the line through the badge's centre.
            if state == .commuteBus {
                leg(from: 12, to: 51, color: busLeg)
                leg(from: 51, to: 168, color: busLeg.opacity(0.35))
            } else {
                leg(from: 12, to: 168, color: busLeg)
            }
            Path { p in p.move(to: CGPoint(x: 178, y: 12)); p.addLine(to: CGPoint(x: 313, y: 12)) }
                .stroke(walkLeg, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.01, 7]))
            Circle().fill(blue).frame(width: 24, height: 24)
                .overlay(Image(systemName: "bus").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white))
            // The stop: still ahead (white ring), passed (filled), or where she is (the now ring).
            if state == .commuteBus {
                dot(at: 168, size: 12, fill: c.stepFill, stroke: blue, width: 3)
            } else if state != .commuteStop {
                dot(at: 168, size: 12, fill: blue, stroke: .clear, width: 0)
            }
            dot(at: 321, size: 12, fill: c.stepFill, stroke: Color(0xA0A6BD), width: 2.5)
            dot(at: now, size: 18, fill: c.stepFill, stroke: Color(0x1F8A6A), width: 4)
            label("Bus", "11:28", c).offset(y: 30)
            label(mid.0, mid.1, c).offset(x: 158, y: 30)
            label("Home", home, c, trailing: true).frame(width: 328, alignment: .trailing).offset(y: 30)
        }
        .frame(width: 328, height: 70, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bus at 11:28, \(mid.0) \(mid.1), home at \(home)")
    }

    private func leg(from a: CGFloat, to b: CGFloat, color: Color) -> some View {
        Path { p in p.move(to: CGPoint(x: a, y: 12)); p.addLine(to: CGPoint(x: b, y: 12)) }
            .stroke(color, lineWidth: 3)
    }

    private func dot(at x: CGFloat, size: CGFloat, fill: Color, stroke: Color, width: CGFloat) -> some View {
        Circle().fill(fill)
            .overlay(Circle().strokeBorder(stroke, lineWidth: width))
            .frame(width: size, height: size)
            .offset(x: x - size / 2, y: 12 - size / 2)
    }

    private func label(_ name: String, _ sub: String, _ c: ToolInk, trailing: Bool = false) -> some View {
        VStack(alignment: trailing ? .trailing : .leading, spacing: 2) {
            Text(name).textStyle(.toolTitle, c.text).fixedSize()
            Text(sub).textStyle(.toolSub, c.sub).fixedSize()
        }
    }
}

// MARK: Traveling

/// T1: in Tokyo. Who gets alerts while Mom is on a break, Lia's time, the local numbers, and a help
/// phrase to play aloud or show large.
private struct TravelTools: View {
    var model: WalkModel
    private var c: ToolInk { ToolInk(midnight: model.theme.midnight) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            line(.moon, "Mom's on a break, alerts go to Lia")
            line(.clock, "It's 7:12 AM for Lia")
            HStack(spacing: 10) {
                localNumber(icon: .shield, filled: true, title: "Police", number: "110")
                localNumber(icon: .plus, filled: false, title: "Ambulance", number: "119")
            }
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("助けてください").font(.system(size: 20, weight: .bold)).foregroundStyle(Ink.navy)
                        .frame(height: 28)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .accessibilityLabel("Tasukete kudasai")
                    Text("Please help me").textStyle(.toolSub, toolSubInk)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                PlayAloudButton(large: false)
                Button { model.showPhrase(true) } label: {
                    Icon(name: .chevron, size: 16, color: lilac, lineWidth: 1.4)
                        .frame(width: 36, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("Show large")
                .accessibilityHint("Shows the phrase large enough to show someone.")
            }
            .padding(.leading, 14).padding(.trailing, 10).padding(.vertical, 10)
            .frame(minHeight: 68)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(0xF6F2FF)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(lilac.opacity(0.20), lineWidth: 1))
        }
    }

    private func line(_ icon: IconName, _ text: String) -> some View {
        HStack(spacing: 8) {
            Icon(name: icon, size: 16, color: c.sub, lineWidth: 1.2)
            Text(text).textStyle(.toolSub, c.sub).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func localNumber(icon: IconName, filled: Bool, title: String, number: String) -> some View {
        Button {
            model.takeOver()
            PrototypeNote.show("\(title), \(number). Nothing is dialed in this prototype")
        } label: {
            HStack(spacing: 10) {
                Circle().fill(.white).frame(width: 32, height: 32)
                    .overlay(Icon(name: icon, size: 18, color: Color(0xB22E44), filled: filled, lineWidth: 1.5))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).textStyle(.toolTitle, .white).lineLimit(1).minimumScaleFactor(0.8)
                    Text(number).textStyle(.localNumber, .white).monospacedDigit()
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, 13).padding(.trailing, 12)
            .frame(maxWidth: .infinity, minHeight: 64)
            .inSheetGlass(RoundedRectangle(cornerRadius: 20, style: .continuous), fill: Color(0xB22E44, 0.92))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(KitPress())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), call \(number)")
        .accessibilityHint("In this prototype, nothing is dialed.")
    }
}

/// T2: the help phrase, large enough to show someone, with Play aloud and a close button.
private struct HelpPhraseLarge: View {
    var model: WalkModel

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 8) {
                Text("助けてください").font(.system(size: 34, weight: .bold)).foregroundStyle(Ink.navy)
                    .frame(height: 44)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityLabel("Tasukete kudasai")
                Text("Please help me").textStyle(.phraseEnglishLarge, Ink.navy)
                PlayAloudButton(large: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { model.showPhrase(false) } label: {
                Icon(name: .xmark, size: 18, color: Ink.navy, lineWidth: 1.75)
                    .frame(width: 44, height: 44)
                    .inSheetGlass(Circle(), fill: Kit.secondary(midnight: false).fill)
                    .contentShape(Circle())
            }
            .buttonStyle(KitPress())
            .accessibilityLabel("Close")
            .padding(.top, 12).padding(.trailing, 14)
        }
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(0xF6F2FF)))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(lilac.opacity(0.20), lineWidth: 1))
    }
}

/// T4: in Tokyo the alert sheet offers the police row, with Call 110 as the coral button.
struct TravelPoliceRow: View {
    var body: some View {
        HStack(spacing: 12) {
            Circle().fill(Color(0xFBE9EC)).frame(width: 32, height: 32)
                .overlay(Icon(name: .shield, size: 18, color: Color(0xB22E44), lineWidth: 1.5))
                .accessibilityHidden(true)
            Text("Police").textStyle(.toolCardTitle, Ink.coralDeep)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button { PrototypeNote.show("Police, 110. Nothing is dialed in this prototype") } label: {
                HStack(spacing: 6) {
                    Icon(name: .phone, size: 16, color: .white, lineWidth: 1.5)
                    Text("110").textStyle(.toolCardTitle, .white).monospacedDigit()
                }
                .padding(.horizontal, 17)
                .frame(height: 44)
                .inSheetGlass(Capsule(), fill: Color(0xB22E44, 0.92))
                .contentShape(Capsule())
            }
            .buttonStyle(KitPress())
            .accessibilityLabel("Call 110")
            .accessibilityHint("In this prototype, nothing is dialed.")
        }
        .padding(.leading, 15).padding(.trailing, 7)
        .frame(minHeight: 58)
        .inSheetGlass(RoundedRectangle(cornerRadius: 22, style: .continuous), fill: Color(0xFBE0E5, 0.92))
    }
}

/// Play speaks the phrase in Japanese: "Play" in the phrase card (T1), "Play aloud" shown large (T2).
struct PlayAloudButton: View {
    var large: Bool

    var body: some View {
        Button { HelpPhraseVoice.speak() } label: {
            HStack(spacing: large ? 8 : 6) {
                Icon(name: .sound, size: large ? 18 : 16, color: large ? .white : lilac, lineWidth: 1.4)
                Text(large ? "Play aloud" : "Play").textStyle(large ? .phraseButton : .toolTitle, large ? .white : lilac)
            }
            .padding(.horizontal, large ? 24 : 16)
            .frame(maxWidth: large ? .infinity : nil, minHeight: large ? 48 : 44)
            .background(Capsule().fill(large ? lilac : Color.white))
            .overlay(Capsule().strokeBorder(lilac.opacity(large ? 0 : 0.25), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel("Play aloud")
        .accessibilityHint("Says \"Please help me\" aloud in Japanese.")
    }
}

@MainActor
enum HelpPhraseVoice {
    private static let synth = AVSpeechSynthesizer()

    static func speak() {
        Haptic.tick()
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        let u = AVSpeechUtterance(string: "助けてください")
        u.voice = AVSpeechSynthesisVoice(language: "ja-JP")
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
        synth.speak(u)
    }
}

// MARK: Map pieces

/// N1: the bar she's at, under her pin: Dakota Bar, then "You're here" over "Open till 2 AM", on
/// floating glass.
struct VenueChip: View {
    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(rose).frame(width: 30, height: 30)
                .overlay(Icon(name: .glass, size: 16, color: roseInk, lineWidth: 1.3))
            VStack(alignment: .leading, spacing: 0) {
                Text("Dakota Bar").textStyle(.toolTitle, Ink.navy)
                Text("You're here").textStyle(.toolSub, toolSubInk)
                Text("Open till 2 AM").textStyle(.toolSub, toolSubInk)
            }
        }
        .padding(.leading, 9).padding(.trailing, 20).padding(.vertical, 9)
        .glass(RoundedRectangle(cornerRadius: 22, style: .continuous), fill: Kit.float(midnight: false))
        .fixedSize()
        .accessibilityHidden(true)
    }
}

/// The commute map's home (C1 to C3): a mint glass pill with the house on a white disc and "Home".
/// The house sits on the side away from her route (`houseLeading`).
struct CommuteHomePin: View {
    var houseLeading = true
    var body: some View {
        HStack(spacing: 10) {
            if houseLeading { disc }
            Text("Home").textStyle(.homePin, .white).fixedSize()
            if !houseLeading { disc }
        }
        .padding(.leading, houseLeading ? 16 : 17).padding(.trailing, houseLeading ? 17 : 16)
        .frame(height: 46)
        .glass(Capsule(), fill: Color(0x17664F, 0.90))
        .fixedSize()
        .accessibilityHidden(true)
    }

    private var disc: some View {
        Circle().fill(.white).frame(width: 32, height: 32)
            .overlay(Icon(name: .house, size: 18, color: mintInk, lineWidth: 1.5))
    }
}

/// The commute map's stop (C1, C2): the bus badge and the stop's name on floating glass.
struct CommuteStopChip: View {
    var name: String
    var midnight = false
    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(Color(0x2F6FDB)).frame(width: 22, height: 22)
                .overlay(Image(systemName: "bus").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white))
            Text(name).textStyle(.toolTitle, midnight ? Color(0xF2F4FF) : Ink.navy).fixedSize()
        }
        .padding(.leading, 6).padding(.trailing, 14)
        .frame(height: 34)
        .glass(Capsule(), fill: Kit.float(midnight: midnight))
        .fixedSize()
        .accessibilityHidden(true)
    }
}

/// The label over her pin on the commute map: "On the bus" (C1), "Off the bus" (C2, D4), a glass
/// bubble with a pointer down to her.
struct CommutePinLabel: View {
    var text: String
    var midnight = false
    var body: some View {
        let fill = Kit.float(midnight: midnight)
        VStack(spacing: 0) {
            Text(text).textStyle(.toolTitle, midnight ? Color(0xF2F4FF) : Ink.navy).fixedSize()
                .padding(.horizontal, 13)
                .frame(height: 36)
                .glass(RoundedRectangle(cornerRadius: 18, style: .continuous), fill: fill)
            Triangle().fill(fill).frame(width: 14, height: 8)
        }
        .fixedSize()
        .accessibilityHidden(true)
    }

    private struct Triangle: Shape {
        func path(in r: CGRect) -> Path {
            Path { p in
                p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
                p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.closeSubpath()
            }
        }
    }
}

/// A Safety Station (koban) on Tokyo's map: a mint disc with the store glyph, no chain names or logos.
struct KobanMarker: View {
    var behind = false
    var body: some View {
        Circle().fill(Color.white).frame(width: 28, height: 28)
            .overlay(Circle().fill(Color(0xE3F6EE)).frame(width: 22, height: 22))
            .overlay(Icon(name: .store, size: 15, color: mintInk, lineWidth: 1.2))
            .markerShadow()
            .opacity(behind ? 0.5 : 1)
            .accessibilityHidden(true)
    }
}
