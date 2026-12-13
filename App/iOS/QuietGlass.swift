import SwiftUI

// MARK: - Quiet glass (Home C)

/// The deep glass's tints (board "C · Quiet glass", 713:9289). By day the ground is deep glass when
/// only she can see herself, and the open light map while her circle walks with her. The words
/// always say who can see her.
enum GlassMode: Equatable {
    case nightwalk, midnight, dating, commute, traveling

    var ground: [Gradient.Stop] {
        switch self {
        case .midnight:
            return [.init(color: Color(0x0F1430), location: 0), .init(color: Color(0x0E1328), location: 0.5),
                    .init(color: Color(0x0D1220), location: 1)]
        case .commute:
            return [.init(color: Color(0x1C2063), location: 0), .init(color: Color(0x262B79), location: 0.5),
                    .init(color: Color(0x2B3A86), location: 1)]
        case .traveling:
            return [.init(color: Color(0x1C2063), location: 0), .init(color: Color(0x29297C), location: 0.5),
                    .init(color: Color(0x3A2F8E), location: 1)]
        case .nightwalk, .dating:
            return [.init(color: Color(0x1C2063), location: 0), .init(color: Color(0x262B79), location: 0.5),
                    .init(color: Color(0x33308A), location: 1)]
        }
    }

    /// The glow at the top left (620 x 560).
    var bloom: Color {
        switch self {
        case .nightwalk: return Color(0x6F7FE0, 0.32)
        case .midnight: return Color(0x4E5DB8, 0.19)
        case .dating: return Color(0xE05C9A, 0.35)
        case .commute: return Color(0x3FBF95, 0.35)
        case .traveling: return Color(0x8E74E8, 0.35)
        }
    }

    /// The softer glow low on the right (460 x 400).
    var secondBloom: Color {
        switch self {
        case .nightwalk: return Color(0x6F7FE0, 0.26)
        case .midnight: return Color(0x7A55B8, 0.10)
        case .dating: return Color(0xE05C9A, 0.28)
        case .commute: return Color(0x3FBF95, 0.28)
        case .traveling: return Color(0x8E74E8, 0.28)
        }
    }

    /// Light at home on Home safe, in the mode's hue (1.3, N5, C5, T3, 1.4M).
    var homeLight: Color {
        switch self {
        case .nightwalk: return Color(0xA9B8FF, 0.36)
        case .midnight: return Color(0x8FA2FF, 0.22)
        case .dating: return Color(0xFF8CBF, 0.42)
        case .commute: return Color(0x7FE0C0, 0.42)
        case .traveling: return Color(0xC4B5FF, 0.42)
        }
    }

    /// Send love back: solid on Nightwalk and Midnight, glass at 70 % in the other modes.
    var primaryIsGlass: Bool { self == .dating || self == .commute || self == .traveling }

    var name: String {
        switch self {
        case .nightwalk, .midnight: return "Nightwalk"
        case .dating: return "Night out"
        case .commute: return "Commute"
        case .traveling: return "Traveling"
        }
    }

    var icon: IconName {
        switch self {
        case .nightwalk, .midnight: return .moon
        case .dating: return .glass
        case .commute: return .train
        case .traveling: return .suitcase
        }
    }

    var iconColor: Color {
        switch self {
        case .nightwalk: return Color(0xB9C4FF)
        case .midnight: return Color(0xAFBDFF)
        case .dating: return Color(0xF6B3CC)
        case .commute: return Color(0x9FEBCB)
        case .traveling: return Color(0xD3C2FF)
        }
    }

    /// The lit words run from white into the mode's tint, with a soft glow of its colour.
    var litTop: Color { self == .midnight ? Color(0xF2F4FF) : .white }

    var litBottom: Color {
        switch self {
        case .nightwalk: return Color(0xD3DAFF)
        case .midnight: return Color(0xBFC8F4)
        case .dating: return Color(0xFFD6E6)
        case .commute: return Color(0xC9F5E4)
        case .traveling: return Color(0xE6D9FF)
        }
    }

    var litGlow: Color {
        switch self {
        case .nightwalk: return Color(0x8FA2FF)
        case .midnight: return Color(0x5B6BE0)
        case .dating: return Color(0xF29BBB)
        case .commute: return Color(0x6FD9B3)
        case .traveling: return Color(0xB79CFF)
        }
    }

    /// The one light button on the glass: Walk me home, Send love back.
    var primaryFill: Color {
        switch self {
        case .nightwalk: return Color(0xD3DAFF)
        case .midnight: return Color(0xAFBDFF)
        case .dating: return Color(0xFFD6E6)
        case .commute: return Color(0xCFF3E5)
        case .traveling: return Color(0xE4DBFF)
        }
    }

    var primaryInk: Color {
        switch self {
        case .nightwalk: return Color(0x1B2A5E)
        case .midnight: return Color(0x0D1220)
        case .dating: return Color(0x3A1640)
        case .commute: return Color(0x0E3A2C)
        case .traveling: return Color(0x2A1A5A)
        }
    }

    /// Light at home, low on Home safe: the warm centre, then the soft edge.
    var homeWarm: Color {
        switch self {
        case .nightwalk: return Color(0xFFD9BD)
        case .midnight: return Color(0xE8C9B4)
        case .dating: return Color(0xFFC9D9)
        case .commute: return Color(0xC9F5E4)
        case .traveling: return Color(0xEBDDFF)
        }
    }

    var homeSoft: Color {
        switch self {
        case .nightwalk: return Color(0xE9B8E0)
        case .midnight: return Color(0x8F7BC9)
        case .dating: return Color(0xE58BC0)
        case .commute: return Color(0x6FD9B3)
        case .traveling: return Color(0xB79CFF)
        }
    }

    /// The "walks with you" ring around a face in her circle, and quiet links.
    var selection: Color { Color(0xAFBDFF) }
    var link: Color { Color(0xC9D2FF) }
}

extension WalkModel {
    /// The glass's tint for this walk.
    var glassMode: GlassMode {
        if dating { return .dating }
        if commute { return .commute }
        if traveling { return .traveling }
        return theme.midnight ? .midnight : .nightwalk
    }
}

extension TextStyle {
    static let glassMode = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let glassHero = TextStyle(manrope: true, extraBold: true, size: 56, lineHeight: 60, tracking: -1.6, relativeTo: .largeTitle)
    static let glassHeroSmall = TextStyle(manrope: true, extraBold: true, size: 44, lineHeight: 48, tracking: -1.6, relativeTo: .largeTitle)
    static let glassHomeSafe = TextStyle(manrope: true, extraBold: true, size: 60, lineHeight: 64, tracking: -1.6, relativeTo: .largeTitle)
    static let glassLine17 = TextStyle(manrope: false, weight: .medium, size: 17, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let glassLine16 = TextStyle(manrope: false, weight: .medium, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let glassLine15 = TextStyle(manrope: false, weight: .medium, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let glassName = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let glassStatus = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let glassRowTitle = TextStyle(manrope: true, size: 18, lineHeight: 24, tracking: 0, relativeTo: .headline)
    static let glassMinutes = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let glassPrimary = TextStyle(manrope: true, extraBold: true, size: 18, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let glassPill = TextStyle(manrope: false, weight: .semibold, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let glassChip = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
}

/// The deep ground: the mode's gradient and its two blooms.
struct DeepGlassGround: View {
    var mode: GlassMode

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: mode.ground, startPoint: .top, endPoint: .bottom)
            Rectangle()
                .fill(EllipticalGradient(colors: [mode.bloom, mode.bloom.opacity(0)], center: .center,
                                         startRadiusFraction: 0, endRadiusFraction: 0.5))
                .frame(width: 620, height: 560)
                .offset(x: -140, y: -40)
            Rectangle()
                .fill(EllipticalGradient(colors: [mode.secondBloom, mode.secondBloom.opacity(0)], center: .center,
                                         startRadiusFraction: 0, endRadiusFraction: 0.5))
                .frame(width: 460, height: 400)
                .offset(x: 110, y: 560)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Light at home: a warm glow low on Home safe (760 x 640 centred at 201, 600; stops 0.38 / 0.14 / 0).
struct HomeLight: View {
    var mode: GlassMode

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(EllipticalGradient(stops: [.init(color: mode.homeLight, location: 0),
                                                 .init(color: mode.homeLight.opacity(0), location: 1)],
                                         center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5))
                .frame(width: 760, height: 640)
                .offset(x: -179, y: 280)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The mode's glyph and name, top left (y 67).
struct ModeHeader: View {
    var mode: GlassMode

    var body: some View {
        HStack(spacing: 6) {
            Icon(name: mode.icon, size: 20, color: mode.iconColor, cut: Color(0x232770), filled: true, lineWidth: 1.46)
            Text(mode.name).textStyle(.glassMode, .white)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The lit words: large type from white into the mode's tint, with a soft glow. One Text per line,
/// so each line keeps the board's line height.
struct LitHeadline: View {
    var lines: [String]
    var style: TextStyle
    var mode: GlassMode

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .foregroundStyle(LinearGradient(colors: [mode.litTop, mode.litBottom], startPoint: .top, endPoint: .bottom))
                    .textStyle(style, .white)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .figmaShadow(mode.litGlow.opacity(0.5), y: 0, blur: 36)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(lines.joined(separator: " "))
        .accessibilityAddTraits(.isHeader)
    }
}

/// Glass on the deep ground: white at 8 to 10 % and a 1 pt edge light (white 22 % into 4 %).
private struct QuietGlassPanel<S: InsettableShape>: ViewModifier {
    var shape: S
    var fill: Double
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let high = contrast == .increased
        content
            .background(shape.fill(Color.white.opacity(high ? fill + 0.08 : fill)))
            .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(high ? 0.5 : 0.22),
                                                                Color.white.opacity(high ? 0.3 : 0.04)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
    }
}

extension View {
    func quietGlass<S: InsettableShape>(_ shape: S, fill: Double = 0.08) -> some View {
        modifier(QuietGlassPanel(shape: shape, fill: fill))
    }
}

/// The one light button on the glass, 60 tall: Walk me home, Send love back.
struct GlassPrimaryButton: View {
    var title: String
    var icon: IconName? = nil
    var mode: GlassMode
    var hint = ""
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    Icon(name: icon, size: 24, color: mode.primaryInk, cut: mode.primaryFill, filled: true, lineWidth: 1.75)
                }
                Text(title)
                    .textStyle(.glassPrimary, mode.primaryInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 30).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 60)
            .modifier(GlassPrimaryFill(mode: mode))
        }
        .buttonStyle(Pressable())
        .accessibilityHint(hint)
    }
}

/// Send love back's capsule: the mode's light fill, as Liquid Glass at 70 % in Night out, Commute
/// and Traveling.
private struct GlassPrimaryFill: ViewModifier {
    var mode: GlassMode

    func body(content: Content) -> some View {
        if mode.primaryIsGlass {
            content.glass(Capsule(), fill: mode.primaryFill.opacity(0.70), interactive: true)
        } else {
            content
                .background(Capsule().fill(mode.primaryFill))
                .overlay(Capsule().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.6), .clear], startPoint: .top, endPoint: .center), lineWidth: 1))
                .figmaShadow(mode.litGlow.opacity(0.40), y: 10, blur: 28)
        }
    }
}

/// Love from her circle on Home safe: 64 pt faces, each name with a heart beside it (1.3, 1.4).
struct LoveFromRow: View {
    var faces: [String]

    var body: some View {
        HStack(alignment: .top, spacing: 40) {
            ForEach(faces, id: \.self) { face in
                VStack(spacing: 8) {
                    Face(name: face, size: 70, ring: 3, shadow: false)
                    HStack(spacing: 8) {
                        Text(WalkModel.displayName(face)).textStyle(.glassName, .white)
                        Circle().fill(Color.white).frame(width: 24, height: 24)
                            .overlay(
                                ZStack {
                                    Icon(name: .heart, size: 14, color: Color(0x1B2A5E), filled: true, lineWidth: 1.2)
                                    Icon(name: .heart, size: 14, color: Color(0xE2508A), lineWidth: 1.2)
                                }
                            )
                            .accessibilityHidden(true)
                    }
                    .frame(height: 24)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(WalkModel.displayName(face)) sent you a heart")
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// "Mom & Lia can't see you now": the eye-off disc and the words, on glass, 48 tall.
struct SeenByPill: View {
    var text: String

    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(Color.white.opacity(0.14)).frame(width: 32, height: 32)
                .overlay(Icon(name: .eyeoff, size: 16, color: Color(0xE6E8FA), lineWidth: 1.17))
            Text(text).textStyle(.glassPill, .white).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 8).padding(.trailing, 24).padding(.vertical, 8)
        .frame(minHeight: 48)
        .quietGlass(Capsule(), fill: 0.10)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - The door and Home safe

/// At her door the light map gives way to deep glass, rising over 600 ms (board 1.2).
struct RisingGlass: View {
    var body: some View {
        LinearGradient(stops: [.init(color: Color(0x1C2063, 0.92), location: 0), .init(color: Color(0x232A78, 0.55), location: 0.30),
                               .init(color: Color(0x262B79, 0.40), location: 0.62), .init(color: Color(0x2B2F86, 0.90), location: 1)],
                       startPoint: .top, endPoint: .bottom)
            .frame(width: 402, height: 874)
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Her face at the door, with a soft white halo, where her pin comes to rest (201, 470).
struct DoorFace: View {
    var model: WalkModel

    var body: some View {
        let lifted = model.momFace == .left
        let faces = model.circle
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color.white.opacity(0.30), Color.white.opacity(0)], center: .center, startRadius: 0, endRadius: 85))
                .frame(width: 170, height: 170)
            // Mom and Lia, 45 pt, either side of her and above the rising glass (board 1.2). At 200 ms
            // they lift 70 pt and fade, Lia 60 ms after Mom, leaving faint rings where they walked,
            // and they're gone before Home safe! settles.
            ForEach(Array(faces.enumerated()), id: \.element) { i, who in
                companion(who, lifted: lifted, delay: i == 0 ? 0 : 0.06)
                    .offset(x: i == 0 ? -59 : 58, y: 26.5)
            }
            Face(name: "mei", size: 54, ring: 2.5)
        }
        .position(x: 201, y: 470)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func companion(_ who: String, lifted: Bool, delay: Double) -> some View {
        // The 1.2 still holds the board's pose (lifted 70 pt, at 60 %); a still freezes the timeline
        // but not the motion.
        let pose = Launch.slowLift
        ZStack {
            Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 1.5)
                .frame(width: 45, height: 45)
                .opacity(lifted ? 1 : 0)
                .animation(pose ? nil : .easeOut(duration: 0.3).delay(delay), value: lifted)
            Face(name: who, size: 40, ring: 2.5)
                .offset(y: lifted ? -70 : 0)
                .animation(pose ? nil : .easeOut(duration: 0.35).delay(delay), value: lifted)
                .opacity(lifted ? (pose ? 0.6 : 0) : 1)
                .animation(pose ? nil : .easeIn(duration: 0.55).delay(delay), value: lifted)
        }
    }
}

/// Home safe (boards 1.3, 1.4, 1.4M, 16.4 and the kit's row): Home safe!, the arrival line, the
/// pill, Report what happened (only after she asked for help), Send love back and Done. No route, no
/// settled faces, nothing of the walk. At the door, before Home safe! settles, only the mode and the
/// pill show; as the words arrive the pill moves down to make room.
struct HomeSafeGlass: View {
    var model: WalkModel
    var settled: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                ScrollView { content.padding(.bottom, 24) }
            } else {
                content
                    .overlay(alignment: .topLeading) {
                        if settled {
                            LoveFromRow(faces: model.circle)
                                .padding(.top, 452)
                                .transition(.opacity)
                        }
                    }
            }
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
    }

    private var content: some View {
        let mode = model.glassMode
        return VStack(alignment: .leading, spacing: 0) {
            ModeHeader(mode: mode).padding(.top, 67)
            if settled {
                VStack(alignment: .leading, spacing: 14) {
                    LitHeadline(lines: ["Home safe!"], style: .glassHomeSafe, mode: mode)
                    Text(model.arrivalLine).textStyle(.glassLine16, Color.white.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 19)
                .transition(.opacity.combined(with: .offset(y: 6)))
            }
            SeenByPill(text: "\(model.circleNames) can't see you now")
                .padding(.top, settled ? 18 : 19)
            Spacer(minLength: 24)
            if settled {
                VStack(spacing: 0) {
                    if model.helpRaised {
                        ReportRow { model.openReport() }
                            .padding(.bottom, 20)
                    }
                    GlassPrimaryButton(title: "Send love back", icon: .heart, mode: mode,
                                       hint: "Sends a heart to \(model.circleNames).") { model.sendLoveBack() }
                    Button { model.done() } label: {
                        Text("Done").textStyle(.glassPill, .white)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(Pressable())
                    .padding(.top, 5)
                    .accessibilityHint("Back to Home.")
                }
                .padding(.bottom, 41)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 24)
    }
}

/// One quiet row on Home safe, only after a walk where she asked for help.
struct ReportRow: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text("Report what happened").textStyle(.glassName, .white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Icon(name: .chevron, size: 16, color: Color(0xC9D2FF), lineWidth: 1.17)
            }
            .padding(.horizontal, 26)
            .frame(minHeight: 52)
            .quietGlass(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityHint("Optional. Nothing is sent unless you choose.")
    }
}

/// When Mom sends love, one heart rises on the glass (1.2 s, ease-out, no haptic).
struct LoveRising: View {
    var shown: Bool

    var body: some View {
        Icon(name: .heart, size: 32, color: Color(0xE2508A), filled: true, lineWidth: 2.33)
            .position(x: 201, y: shown ? 456 : 516)
            .opacity(shown ? 1 : 0)
            .animation(.easeOut(duration: 1.2), value: shown)
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - Flow 14: report what happened

/// The report sheet over Home safe: why, then where, then whether to add the time and place.
/// Nothing is sent unless she chooses; "Something felt unsafe" goes no further in the prototype.
struct ReportSheet: View {
    var model: WalkModel
    /// A street light was out (14.5): the map slides in from the right, over the sheet.
    @State private var streetLight = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(0x1B2A5E, 0.30).ignoresSafeArea()
                .onTapGesture { model.closeReport() }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Capsule().fill(Color(0x1B2A5E, 0.20)).frame(width: 36, height: 5)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .accessibilityHidden(true)
                ZStack(alignment: .topLeading) {
                    switch model.report {
                    case .reasons: reasons.transition(.opacity)
                    case .services(let reason): services(reason).transition(.opacity)
                    case .details(let service, let site): details(service, site).transition(.opacity)
                    case .none: EmptyView()
                    }
                }
                .padding(.top, 22)
                .animation(Motion.content, value: model.report)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 34)
            .frame(width: 402)
            .background(Corners(tl: 32, tr: 32, br: 55, bl: 55).fill(Color.white.opacity(0.97)))
            .figmaShadow(Color(0x1B2A5E, 0.10), y: -8, blur: 32)
            .accessibilityAddTraits(.isModal)
            if streetLight {
                StreetLightScreen(onBack: { withAnimation(.easeOut(duration: 0.3)) { streetLight = false } },
                                  onDone: {
                                      streetLight = false
                                      model.closeReport(fromUser: false)
                                      StreetLightToast.show()
                                  })
                    .transition(.move(edge: .trailing))
                    .zIndex(2)
            }
        }
        .ignoresSafeArea()
    }

    // 14.2
    private var reasons: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Report what happened").textStyle(.title, Ink.navy)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Optional. Nothing is sent unless you choose.").textStyle(.body, Ink.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
            group {
                row("Someone followed me", nil) { model.chooseReason("Someone followed me") }
                hairline
                row("Harassment", nil) { model.chooseReason("Harassment") }
                hairline
                row("Something felt unsafe", nil) { model.chooseReason("Something felt unsafe") }
            }
            .padding(.top, 18)
            // One about her street: a street light that was out (14.5).
            group {
                Button {
                    model.takeOver()
                    withAnimation(.easeOut(duration: 0.3)) { streetLight = true }
                } label: {
                    HStack(spacing: 12) {
                        Circle().fill(Color(0xE9EBF7)).frame(width: 32, height: 32)
                            .overlay(StreetLampGlyph(color: Color(0x4558BF), size: 20))
                        Text("A street light was out").textStyle(.reportChoice, Ink.navy)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Icon(name: .chevron, size: 16, color: Ink.meta, lineWidth: 1.17)
                    }
                    .padding(16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(Pressable())
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Opens a map to mark where the light was out.")
            }
            .padding(.top, 12)
            footer
        }
    }

    // 14.3a, 14.3c and Something felt unsafe: who she can tell. Harassment adds Stop AAPI Hate last.
    private func services(_ reason: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { model.reportBack() } label: {
                HStack(spacing: 2) {
                    Icon(name: .chevron, size: 18, color: Color(0x4558BF), lineWidth: 1.31)
                        .rotationEffect(.degrees(180))
                    Text("Report what happened").textStyle(.bodyMedium, Color(0x4558BF))
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("Back to Report what happened")
            Text(reason).textStyle(.title, Ink.navy)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
                .accessibilityAddTraits(.isHeader)
            DangerCallLine().padding(.top, 14)
            group {
                row("Your NYPD precinct", "Police, not urgent") { model.chooseService("Your NYPD precinct", site: "nyc.gov/nypd") }
                hairline
                row("NYC 311", "Non-emergency city line") { model.chooseService("NYC 311", site: "portal.311.nyc.gov") }
                if reason == "Harassment" {
                    hairline
                    row("Stop AAPI Hate", "Anti-Asian hate, victim or witness") { model.chooseService("Stop AAPI Hate", site: "stopaapihate.org") }
                }
            }
            .padding(.top, 14)
            notNow.padding(.top, 18)
        }
    }

    private var notNow: some View {
        Button { model.closeReport() } label: {
            Text("Not now").textStyle(.button, Color(0x1B2A5E, 0.8))
                .frame(maxWidth: .infinity, minHeight: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
    }

    // 14.3a2
    private func details(_ service: String, _ site: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Add the time and place from tonight's walk?").textStyle(.title, Ink.navy)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("SORA copies the time and the street corner where you asked for help, and nothing else.")
                .textStyle(.body, Ink.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            HStack(spacing: 8) {
                Icon(name: .clock, size: 18, color: Ink.navy, lineWidth: 1.5)
                Text("\(model.helpAt) PM · Amsterdam Ave at W 80th St").textStyle(.bodyMedium, Ink.navy)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 16).padding(.trailing, 12).padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(0x112E63, 0.05)))
            .accessibilityElement(children: .combine)
            .padding(.top, 16)
            Button { model.copyReportDetails(service: service) } label: {
                Text("Copy time and place").textStyle(.button, Color(0x1B2A5E, 0.8))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
            .padding(.top, 20)
            PrimaryButton(title: "Continue without details", height: 54, hint: "Opens \(service) with nothing copied.") {
                model.continueReport(service: service)
            }
            .padding(.top, 8)
        }
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("In an emergency, call 911").textStyle(.meta, Ink.body)
                .frame(maxWidth: .infinity)
            Button { model.closeReport() } label: {
                Text("Not now").textStyle(.button, Color(0x1B2A5E, 0.8))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
        }
        .padding(.top, 18)
    }

    private func group<C: View>(@ViewBuilder _ rows: () -> C) -> some View {
        VStack(spacing: 0) { rows() }
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(0x112E63, 0.05)))
    }

    private var hairline: some View {
        Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1).padding(.leading, 16)
            .accessibilityHidden(true)
    }

    private func row(_ title: String, _ note: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).textStyle(.reportChoice, Ink.navy)
                        .fixedSize(horizontal: false, vertical: true)
                    if let note {
                        Text(note).textStyle(.meta, Ink.meta)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Icon(name: .chevron, size: 16, color: Ink.meta, lineWidth: 1.17)
            }
            .padding(.leading, 16).padding(.trailing, 14).padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

extension TextStyle {
    static let reportChoice = TextStyle(manrope: false, weight: .semibold, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body)
}

// MARK: - Flow 16: Dating & Nights Out

/// 16.2: a simulated incoming call from Lia. Decline or Accept takes her back to the walk.
struct FakeCallScreen: View {
    var name = "Lia"
    var photo = "lia"
    var onEnd: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(stops: [.init(color: Color(0x40333D), location: 0), .init(color: Color(0x1F1C21), location: 0.55),
                                   .init(color: Color(0x121214), location: 1)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                Image(photo).resizable().scaledToFill()
                    .frame(width: 112, height: 112)
                    .clipShape(Circle())
                    .padding(4)
                    .background(Circle().fill(.white))
                    .padding(.top, 176)
                    .accessibilityHidden(true)
                Text(name).font(.system(size: 34)).foregroundStyle(.white)
                    .padding(.top, 20)
                Text("mobile").font(.system(size: 17)).foregroundStyle(Color.white.opacity(0.6))
                    .padding(.top, 3)
                Spacer(minLength: 24)
                HStack(alignment: .top) {
                    callButton("Decline", fill: Color(0xFF3B30), turned: true)
                    Spacer()
                    callButton("Accept", fill: Color(0x34C759), turned: false)
                }
                .padding(.horizontal, 64)
                .padding(.bottom, 68)
            }
            .frame(width: 402)
        }
        .frame(width: 402, height: 874)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Incoming call from \(name), simulated")
    }

    private func callButton(_ label: String, fill: Color, turned: Bool) -> some View {
        Button(action: onEnd) {
            VStack(spacing: 10) {
                Circle().fill(fill).frame(width: 76, height: 76)
                    .overlay(Icon(name: .phone, size: 32, color: .white, lineWidth: 2).rotationEffect(.degrees(turned ? 135 : 0)))
                Text(label).font(.system(size: 15)).foregroundStyle(.white)
            }
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(label)
        .accessibilityHint("Back to your walk.")
    }
}

/// "In danger now? Call 911", in coral above who she can tell. A simulated call: nothing is dialed.
struct DangerCallLine: View {
    @State private var calling = false

    var body: some View {
        Button {
            Haptic.tick()
            calling = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { calling = false }
        } label: {
            HStack(spacing: 8) {
                Icon(name: .phone, size: 16, color: Ink.coralInk, lineWidth: 1.4)
                Text(calling ? "Calling 911…" : "In danger now? Call 911").textStyle(.dangerLine, Ink.coralInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(minHeight: 20)
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityHint("Calls your local emergency number. In this prototype, nothing is dialed.")
    }
}

extension TextStyle {
    static let dangerLine = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0.1, relativeTo: .subheadline)
}
