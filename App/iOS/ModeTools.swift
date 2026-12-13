import SwiftUI
import AVFoundation

// MARK: - Modes with their own tools (5.5): same frame, different tools

private extension TextStyle {
    static let toolTitle = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let toolCardTitle = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let toolSub = TextStyle(manrope: false, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let toolSubMedium = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let toolSubBold = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let barTitle = TextStyle(manrope: true, size: 24, lineHeight: 30, tracking: 0, relativeTo: .title)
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

/// A white tool card: 1 pt hairline, 20 pt corners.
private struct ToolCard: ViewModifier {
    var radius: CGFloat = 20
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color(0x1B2A5E, 0.10), lineWidth: 1))
    }
}

private extension View {
    func toolCard(radius: CGFloat = 20) -> some View { modifier(ToolCard(radius: radius)) }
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

/// N1: at the bar. Check in at 11:00, who she's with, Call me away and Ride home, and the promise
/// that live location starts only when she heads home.
private struct NightAtBar: View {
    var model: WalkModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Check in at \(model.checkInAt)").textStyle(.barTitle, Ink.navy)
                    Text("If you miss it, \(model.circleNames) gets a quiet nudge").textStyle(.barSub, toolSubInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Button { model.tapRing() } label: { CheckInRing(state: model.ring) }
                    .buttonStyle(Pressable())
                    .accessibilityHint("Tap to check in now.")
            }
            .frame(minHeight: 64)
            HStack(spacing: 12) {
                Circle().fill(rose).frame(width: 40, height: 40)
                    .overlay(Text("D").textStyle(.initial, roseInk))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("With David").textStyle(.toolCardTitle, Ink.navy)
                    Text("\(model.circleNames) knows who you're with").textStyle(.toolSub, toolSubInk)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .toolCard()
            .accessibilityElement(children: .combine)
            HStack(alignment: .top, spacing: 10) {
                tile(icon: .phone, title: "Call me away", sub: "Your phone rings in 5 sec",
                     hint: "A pretend call from Lia in 5 seconds. Nothing is dialed.") { model.callMeAway() }
                tile(icon: .sent, title: "Ride home", sub: "Shares your ride with \(model.circleNames) until your door",
                     hint: "SORA's own sharing. It never opens a ride app.") {
                    model.takeOver()
                    PrototypeNote.show("Sharing your ride with \(model.circleNames)")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .top, spacing: 8) {
                Icon(name: .eyeoff, size: 16, color: toolSubInk, lineWidth: 1.2)
                Text("Live location starts when you head home").textStyle(.toolSub, toolSubInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func tile(icon: IconName, title: String, sub: String, hint: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    iconDisc(icon, fill: rose, ink: roseInk)
                    Text(title).textStyle(.toolTitle, Ink.navy).lineLimit(1).minimumScaleFactor(0.85)
                }
                Text(sub).textStyle(.toolSub, toolSubInk).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .topLeading)
            .toolCard()
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(Pressable())
        .accessibilityHint(hint)
    }
}

/// N3: on the way home. Call me away stays one tap away; the check-in line says when the last one
/// was and when the next one comes.
private struct NightHeadingHome: View {
    var model: WalkModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { model.callMeAway() } label: {
                HStack(spacing: 12) {
                    iconDisc(.phone, fill: rose, ink: roseInk, size: 32, glyph: 18)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Call me away").textStyle(.toolTitle, Ink.navy)
                        Text("Your phone rings in 5 sec").textStyle(.toolSub, toolSubInk)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.leading, 12).padding(.trailing, 14).padding(.vertical, 10)
                .frame(minHeight: 60)
                .toolCard(radius: 24)
                .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(Pressable())
            .accessibilityHint("A pretend call from Lia in 5 seconds. Nothing is dialed.")
            if let line = model.checkedInLine {
                HStack(spacing: 8) {
                    Icon(name: .check, size: 16, color: toolSubInk, lineWidth: 1.4)
                    Text(line).textStyle(.toolSub, toolSubInk).fixedSize(horizontal: false, vertical: true)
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
        PrototypeNote.show("Your phone rings in 5 sec")
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            guard let self, self.screen == .walking, !self.fakeCallShown else { return }
            self.showFakeCall(fromUser: false)
        }
    }
}

// MARK: Commute

/// C1 to C3: her usual way, saved on this phone, with its timeline: Bus 11:28 → W 74 St 11:40 →
/// Home 11:53. At the stop, a line says the bus had no signal and SORA picked up again.
private struct CommuteTools: View {
    var model: WalkModel

    private var atStop: Bool { model.tools == .commuteStop || model.tools == .commuteFoot }
    private var off: Bool { model.tools == .commuteOff }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if off {
                // C1b: quiet mode is over. Mom can see her now.
                HStack(spacing: 10) {
                    Icon(name: .people, size: 18, color: Ink.navy, lineWidth: 1.3)
                    Text("Mom can see you until you're home.").textStyle(.sharingNote, Ink.navy)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(0xEAF6F0)))
                .accessibilityElement(children: .combine)
                .transition(.opacity)
            }
            if model.tools == .commuteStop {
                HStack(alignment: .top, spacing: 10) {
                    Icon(name: .clock, size: 16, color: Ink.navy, lineWidth: 1.3)
                    Text("No signal on the bus for 6 min. Back online at W 74 St.").textStyle(.toolSub, Ink.navy)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(0xEAF6F0)))
                .accessibilityElement(children: .combine)
                .transition(.opacity)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("\(Text("Your usual way").font(TextStyle.toolSubBold.font).foregroundStyle(mintInk))\(Text(" · saved on this phone"))")
                    .textStyle(.toolSub, toolSubInk)
                Text("Bus to W 74 St, then 13 min on foot").textStyle(.toolCardTitle, Ink.navy)
                    .fixedSize(horizontal: false, vertical: true)
                if !off {
                    HStack(spacing: 6) {
                        step("Bus 11:28", done: true, current: !atStop)
                        arrow
                        step("W 74 St 11:40", done: atStop, current: atStop)
                        arrow
                        step("Home 11:53", done: false, current: false)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(atStop ? "Bus at 11:28 and W 74 St at 11:40, done. Home at 11:53 next."
                                               : "Bus at 11:28, now. Then W 74 St at 11:40, and home at 11:53.")
                }
                HStack(spacing: 8) {
                    Text("You set this").textStyle(.toolSub, toolSubInk)
                    Spacer(minLength: 0)
                    HStack(spacing: 6) {
                        Icon(name: off ? .turn : .check, size: 13, color: off ? Ink.navy : mintInk, lineWidth: 1.4)
                        Text(off ? "Off your usual way" : "On track").textStyle(.toolSubBold, off ? Ink.navy : mintInk)
                    }
                    .padding(.horizontal, 13).padding(.vertical, 4)
                    .background(Capsule().fill(off ? Color(0xEEF0FB) : Color(0xDDF3EA)))
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .toolCard()
        }
        .animation(.easeInOut(duration: 0.2), value: model.tools)
    }

    private var arrow: some View {
        Text("→").textStyle(.toolSub, toolSubInk).accessibilityHidden(true)
    }

    private func step(_ text: String, done: Bool, current: Bool) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(done ? mintInk : Color.white)
                .overlay(Circle().strokeBorder(mintInk, lineWidth: done ? 0 : 1.5))
                .frame(width: 8, height: 8)
            Text(text).textStyle(current ? .toolSubBold : .toolSubMedium, Ink.navy)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
    }
}

// MARK: Traveling

/// T1: in Tokyo. Mom's break and who gets alerts first, the local numbers, and a help phrase to
/// show someone or play aloud.
private struct TravelTools: View {
    var model: WalkModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Icon(name: .moon, size: 16, color: toolSubInk, lineWidth: 1.2)
                Text("Mom is taking a break until 8 AM.\nAlerts go to Lia first.").textStyle(.toolSub, toolSubInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            HStack(spacing: 10) {
                localNumber(icon: .shield, title: "Police", number: "110")
                localNumber(icon: .plus, title: "Ambulance", number: "119")
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("Show this if you need help").textStyle(.toolSub, toolSubInk)
                    Spacer(minLength: 0)
                    Button { model.showPhrase(true) } label: {
                        HStack(spacing: 4) {
                            Text("Show large").textStyle(.toolTitle, lilac)
                            Icon(name: .chevron, size: 14, color: lilac, lineWidth: 1.4)
                        }
                        .padding(.vertical, 6).padding(.leading, 8)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(Pressable())
                    .accessibilityHint("Shows the phrase large enough to show someone.")
                }
                .frame(height: 32)
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("助けてください").font(.system(size: 22, weight: .bold)).foregroundStyle(Ink.navy)
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .accessibilityLabel("Tasukete kudasai")
                        Text("Please help me").textStyle(.barSub, Ink.navy)
                    }
                    .accessibilityElement(children: .combine)
                    Spacer(minLength: 0)
                    PlayAloudButton(large: false)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(0xF6F2FF)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(lilac.opacity(0.20), lineWidth: 1))
        }
    }

    private func localNumber(icon: IconName, title: String, number: String) -> some View {
        Button {
            model.takeOver()
            PrototypeNote.show("\(title) · \(number) · Nothing is dialed in this prototype")
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    iconDisc(icon, fill: Color(0xE6DDFF), ink: lilac)
                    Text(title).textStyle(.toolTitle, Ink.navy)
                }
                Text("Call \(number)").textStyle(.toolSub, toolSubInk)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 66, alignment: .leading)
            .toolCard()
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(Pressable())
        .accessibilityLabel("\(title), call \(number)")
        .accessibilityHint("In this prototype, nothing is dialed.")
    }
}

/// T2: the help phrase, large enough to show someone, and it plays aloud in Japanese. Back to walk
/// returns to the sheet with both emergency numbers.
private struct HelpPhraseLarge: View {
    var model: WalkModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Show this if you need help").textStyle(.phraseLabel, toolSubInk)
            Text("助けてください").font(.system(size: 40, weight: .bold)).foregroundStyle(Ink.navy)
                .lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityLabel("Tasukete kudasai")
            Text("Please help me").textStyle(.phraseEnglishLarge, Ink.navy)
            VStack(spacing: 10) {
                PlayAloudButton(large: true)
                Button { model.showPhrase(false) } label: {
                    Text("Back to walk").textStyle(.phraseButton, Ink.navy)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Capsule().fill(Color.white))
                        .overlay(Capsule().strokeBorder(Color(0x1B2A5E, 0.15), lineWidth: 1))
                        .contentShape(Capsule())
                }
                .buttonStyle(Pressable())
            }
            .padding(.top, 8)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(0xF6F2FF)))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(lilac.opacity(0.20), lineWidth: 1))
    }
}

/// Play aloud speaks the phrase in Japanese.
struct PlayAloudButton: View {
    var large: Bool

    var body: some View {
        Button { HelpPhraseVoice.speak() } label: {
            HStack(spacing: large ? 8 : 6) {
                Icon(name: .sound, size: large ? 18 : 16, color: large ? .white : lilac, lineWidth: 1.4)
                Text("Play aloud").textStyle(large ? .phraseButton : .toolTitle, large ? .white : lilac)
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: large ? .infinity : nil, minHeight: large ? 48 : 40)
            .background(Capsule().fill(large ? lilac : Color.white))
            .overlay(Capsule().strokeBorder(lilac.opacity(large ? 0 : 0.25), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(Pressable())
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

/// N1: the bar she's at, under her pin: "Dakota Bar · You're here · open till 2 AM".
struct VenueChip: View {
    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(rose).frame(width: 30, height: 30)
                .overlay(Icon(name: .glass, size: 16, color: roseInk, lineWidth: 1.3))
            VStack(alignment: .leading, spacing: 0) {
                Text("Dakota Bar").textStyle(.toolTitle, Ink.navy)
                Text("You're here · open till 2 AM").textStyle(.toolSub, toolSubInk)
            }
        }
        .padding(.leading, 8).padding(.trailing, 20).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.94)))
        .figmaShadow(Color(0x1A295E, 0.12), y: 4, blur: 12)
        .fixedSize()
        .accessibilityHidden(true)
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

// MARK: - New mode

/// New mode, from Home's + New mode: a name, five tints, who walks with you, and the tools. Saving
/// says "Saved" in this prototype.
struct NewModeScreen: View {
    var onClose: () -> Void
    @State private var name = "My late shift"
    @State private var tint = 2
    @State private var checkIns = true
    @State private var every = 10
    @State private var callMeAway = false
    @State private var quietUnless = true
    @State private var localHelp = false
    @State private var openPlaces = true
    @FocusState private var naming: Bool

    private let tints: [(String, UInt32)] = [("Periwinkle", 0xDCE3FF), ("Rose", 0xF9D3E1), ("Mint", 0xD6F0E5),
                                              ("Lilac", 0xE6DDFF), ("Amber", 0xFCE7C8)]

    var body: some View {
        ZStack(alignment: .top) {
            DeepGlassGround(mode: .nightwalk)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    label("Name").padding(.top, 98 - 54)
                    TextField("", text: $name)
                        .font(.dmSans(17, .semibold, relativeTo: .body))
                        .foregroundStyle(.white)
                        .tint(.white)
                        .focused($naming)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 46)
                        .background(glass(24))
                        .padding(.top, 2)
                        .accessibilityLabel("Name")
                    label("Color").padding(.top, 12)
                    HStack(spacing: 20) {
                        ForEach(Array(tints.enumerated()), id: \.offset) { i, t in
                            Button { tint = i; Haptic.tick() } label: {
                                Circle().fill(Color(t.1)).frame(width: 36, height: 36)
                                    .overlay {
                                        if tint == i {
                                            Icon(name: .check, size: 16, color: Color(0x17664F), lineWidth: 1.6)
                                        }
                                    }
                                    .padding(4)
                                    .overlay(Circle().strokeBorder(Color.white, lineWidth: tint == i ? 2 : 0))
                                    .frame(width: 44, height: 44)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(Pressable())
                            .accessibilityLabel(t.0)
                            .accessibilityAddTraits(tint == i ? [.isSelected] : [])
                        }
                    }
                    .padding(.top, 4)
                    .padding(.leading, -2)
                    HStack {
                        label("Who walks with you")
                        Spacer()
                        Button { PrototypeNote.show() } label: {
                            Text("Change").textStyle(.toolTitle, .white).frame(minHeight: 44)
                        }
                        .buttonStyle(Pressable())
                    }
                    .padding(.top, 2)
                    HStack(spacing: 34) {
                        person("mom", "Mom")
                        person("lia", "Lia")
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 56)
                    .background(glass(24))
                    label("Tools").padding(.top, 14)
                    VStack(spacing: 0) {
                        tool(.clock, "Check-ins", nil, $checkIns)
                        if checkIns {
                            HStack(spacing: 0) {
                                ForEach([5, 10, 20], id: \.self) { m in
                                    let on = every == m
                                    Button { every = m } label: {
                                        Text(m == 5 ? "Every 5 min" : "\(m) min").textStyle(.toolSubBold, on ? Ink.navy : .white)
                                            .frame(maxWidth: .infinity, minHeight: 28)
                                            .background(Capsule().fill(on ? Color.white.opacity(0.92) : .clear))
                                            .contentShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityAddTraits(on ? [.isSelected] : [])
                                }
                            }
                            .padding(3)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                            .padding(.leading, 56).padding(.trailing, 14).padding(.bottom, 10)
                        }
                        rule
                        tool(.phone, "Call me away", nil, $callMeAway)
                        rule
                        tool(.moon, "Quiet unless I leave my usual way", "Bus to W 74 St · saved on this phone · Change", $quietUnless)
                        rule
                        tool(.shield, "Local help", "Numbers and a help phrase", $localHelp)
                        rule
                        tool(.store, "Open places on the map", nil, $openPlaces)
                    }
                    .background(glass(24))
                    Text("SORA alerts Mom and Lia if you miss a check-in or leave your usual way.")
                        .textStyle(.toolSub, Color.white.opacity(0.78))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 10)
                    Button {
                        naming = false
                        PrototypeNote.show("Saved")
                        onClose()
                    } label: {
                        Text("Save mode").font(.dmSans(18, .semibold, relativeTo: .headline)).foregroundStyle(Ink.navy)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(Capsule().fill(Color(0xD3DAFF)))
                            .figmaShadow(Color(0x8FA2FF, 0.40), y: 10, blur: 28)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(Pressable())
                    .padding(.top, 14)
                    .padding(.bottom, 34)
                }
                .padding(.horizontal, 24)
                .padding(.top, 54)
            }
            .scrollDismissesKeyboard(.interactively)
            ZStack {
                Text("New mode").font(.dmSans(17, .semibold, relativeTo: .headline)).foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    Button { naming = false; onClose() } label: {
                        Text("Cancel").font(.dmSans(17, .regular, relativeTo: .body)).foregroundStyle(Color.white.opacity(0.8))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(Pressable())
                    Spacer()
                }
                .padding(.horizontal, 24)
            }
            .padding(.top, 52)
            .frame(height: 96, alignment: .bottom)
            .frame(maxWidth: .infinity)
            .background(LinearGradient(colors: [Color(0x1C2063, 0.96), Color(0x1C2063, 0)], startPoint: .init(x: 0.5, y: 0.7), endPoint: .bottom))
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
    }

    private func label(_ s: String) -> some View {
        Text(s).textStyle(.toolSubMedium, .white).opacity(0.78).frame(minHeight: 20, alignment: .bottomLeading)
    }

    private func person(_ who: String, _ name: String) -> some View {
        HStack(spacing: 6) {
            Face(name: who, size: 36, ring: 2)
            Text(name).textStyle(.toolTitle, .white)
        }
        .accessibilityElement(children: .combine)
    }

    private var rule: some View {
        Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1).padding(.leading, 56).accessibilityHidden(true)
    }

    private func glass(_ r: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        return shape.fill(Color.white.opacity(0.08))
            .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
    }

    private func tool(_ icon: IconName, _ title: String, _ sub: String?, _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 12) {
                Circle().fill(Color.white.opacity(0.14)).frame(width: 30, height: 30)
                    .overlay(Icon(name: icon, size: 16, color: .white, lineWidth: 1.4))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).textStyle(.toolTitle, .white).fixedSize(horizontal: false, vertical: true)
                    if let sub {
                        Text(sub).textStyle(.toolSub, Color.white.opacity(0.78)).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .tint(Color(0x8FA2FF))
        .padding(.leading, 14).padding(.trailing, 14).padding(.vertical, 10)
        .frame(minHeight: 52)
    }
}
