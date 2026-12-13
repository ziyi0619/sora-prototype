import SwiftUI

// MARK: - 17 You (Settings)

/// You: her name, privacy, modes, her watch, accessibility and help. No walk history, no stats.
/// The safety sheets stay here for the "you" demo and for Home's face; Protect opens them too.
@MainActor
@Observable
final class YouModel {
    enum Sheet: Equatable { case none, explainer, duress, preview, reset, resetPartly }
    var sheet: Sheet = .none
    var quickExit = false
    var reopening = false
    let director = Director()
    @ObservationIgnored var onBack: (() -> Void)?
    @ObservationIgnored var onCircle: (() -> Void)?

    func takeOver() { director.stop() }

    func open(_ s: Sheet, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(s == .resetPartly ? .easeOut(duration: 0.2) : .easeOut(duration: 0.35)) { sheet = s }
    }

    func close(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { sheet = .none }
    }

    /// Quick exit from You: the same plain screen as during a walk.
    func quickExitNow(fromUser: Bool = true) {
        if fromUser { takeOver() }
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { quickExit = true; sheet = .none }
    }

    func reopen(fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard quickExit, !reopening else { return }
        withAnimation(.easeOut(duration: 0.2)) { reopening = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            guard let self else { return }
            Haptic.success()
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { self.quickExit = false; self.reopening = false }
        }
    }
}

/// Day and Midnight (17.2): the same screen on the deep ground, with see-through cards.
private struct YouPalette {
    var midnight: Bool
    var text: Color { midnight ? .white : Ink.navy }
    var secondary: Color { midnight ? Color.white.opacity(0.82) : Ink.body }
    var link: Color { midnight ? Color(0xC9D2FF) : Color(0x4558BF) }
    var chevron: Color { midnight ? Color.white.opacity(0.72) : Ink.meta }
    var rule: Color { midnight ? Color.white.opacity(0.10) : Color(0x1B2A5E, 0.08) }
    var discAlpha: Double { midnight ? 0.22 : 0.30 }
    var switchOn: Color { midnight ? Color(0x6F86D6) : Ink.periwinkle }
    var version: Color { midnight ? Color.white.opacity(0.72) : Ink.body }
    var tag: Color { midnight ? Color.white.opacity(0.12) : Color(0x1B2A5E, 0.06) }

    /// The tinted discs: periwinkle, rose, mint, violet and slate, each with its glyph's ink.
    enum Tint { case blue, rose, mint, violet, slate }
    func disc(_ t: Tint) -> Color {
        switch t {
        case .blue: return Color(0x8FA2FF, discAlpha)
        case .rose: return Color(0xF29BBB, discAlpha)
        case .mint: return Color(0x6FD3BC, discAlpha)
        case .violet: return Color(0xBBA3F5, discAlpha)
        case .slate: return Color(0x9AA3C7, discAlpha)
        }
    }
    func glyph(_ t: Tint) -> Color {
        switch t {
        case .blue: return midnight ? Color(0xC9D2FF) : Color(0x4558BF)
        case .rose: return midnight ? Color(0xF29BBB) : Color(0xB4477F)
        case .mint: return midnight ? Color(0x6FD3BC) : Color(0x146B52)
        case .violet: return midnight ? Color(0xBBA3F5) : Color(0x6A4BB8)
        case .slate: return midnight ? Color(0x9AA3C7) : Ink.body
        }
    }
}

private extension TextStyle {
    static let youName = TextStyle(manrope: true, size: 22, lineHeight: 28, tracking: 0, relativeTo: .title2)
    static let youLink = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let youSection = TextStyle(manrope: true, size: 20, lineHeight: 24, tracking: 0, relativeTo: .title3)
    static let youRow = TextStyle(manrope: false, weight: .medium, size: 17, lineHeight: 24, tracking: 0, relativeTo: .body)
    static let youValue = TextStyle(manrope: false, size: 17, lineHeight: 24, tracking: 0, relativeTo: .body)
    static let youDetail = TextStyle(manrope: false, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let youTag = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
    static let youVersion = TextStyle(manrope: false, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
    static let youDiscLetter = TextStyle(manrope: true, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
}

/// You (17.1, 17.1a, 17.2): the fourth tab. Her name, privacy, modes, her watch, accessibility and
/// help, one line each. The safety tools moved to Protect. As a tab root it has a large title and
/// no back button; opened from Home's face outside the tabs (`asTab: false`), it keeps Back.
struct YouScreen: View {
    @Bindable var model: YouModel
    var midnight = false
    var asTab = true
    @Bindable private var safety = SafetySettings.shared

    private var p: YouPalette { YouPalette(midnight: midnight) }

    var body: some View {
        ZStack(alignment: .top) {
            if midnight { DeepGlassGround(mode: .midnight) } else { HomeGround() }
            ScrollView {
                content
                    .padding(.horizontal, 24)
                    .padding(.top, asTab ? 100 : 108)
                    .padding(.bottom, asTab ? 128 : 34)
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea()
            .accessibilityHidden(model.sheet != .none)
            if asTab {
                // The page fades out above the floating tab bar.
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    let edge = midnight ? Color(0x0D1220) : Color(0xDFE7FF)
                    LinearGradient(stops: [.init(color: edge.opacity(0), location: 0), .init(color: edge.opacity(0.9), location: 0.12),
                                           .init(color: edge, location: 1)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 100)
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            topBar
            sheets
            if model.quickExit {
                QuickExitScreen(reopening: model.reopening) { model.reopen() }.zIndex(20)
            }
        }
    }

    // The status bar sits on a fixed band; the page scrolls under it. Outside the tabs, Back sits on it.
    private var topBar: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(midnight ? Color(0x0F1430, 0.96) : Color(0xE6DEFC, 0.96))
                .frame(height: asTab ? 54 : 104)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            if !asTab {
                GlassBackButton(midnight: midnight) { model.takeOver(); model.onBack?() }
                    .padding(.leading, 16)
                    .padding(.top, 56)
            }
        }
        .ignoresSafeArea()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("You").textStyle(.tabTitle, p.text).accessibilityAddTraits(.isHeader)
            profile
            section("Privacy") {
                Button { model.open(.explainer) } label: {
                    row(.shield, .blue, filled: true, "How sharing works") { chevron }
                }
                .buttonStyle(.plain)
                rule
                toggleRow(.house, .blue, filled: true, "Home privacy", "When on, viewers see only the area around your door", $safety.homePrivacy)
                rule
                toggleRow(.lock, .blue, filled: false, "Lock Screen status", nil, $safety.showWhoWalks)
            }
            section("Modes") {
                modeRow(.moon, .blue, "Nightwalk", faces: ["mom", "lia"])
                rule
                modeRow(.glass, .rose, "Night out", faces: ["lia"], tag: "Vibrates")
                rule
                modeRow(.train, .mint, "Commute", faces: ["mom"])
                rule
                modeRow(.suitcase, .violet, "Traveling", faces: ["lia"])
                rule
                Button(action: notBuilt) {
                    row(.plus, .slate, filled: false, "New mode", titleInk: p.link) { EmptyView() }
                }
                .buttonStyle(.plain)
            }
            section("Apple Watch") {
                row(.check, .mint, filled: false, "Mei's Apple Watch") {
                    Text("Connected").textStyle(.youValue, p.secondary)
                }
                .accessibilityElement(children: .combine)
                rule
                toggleRow(.hand, .blue, filled: false, "Double Tap for I'm OK", nil, $safety.doubleTap)
            }
            section("Accessibility") {
                letterRow("Aa", "Text size and motion")
            }
            section("Help") {
                letterRow("?", "Help center")
                rule
                Button(action: notBuilt) {
                    row(.shield, .slate, filled: true, "Privacy policy") { chevron }
                }
                .buttonStyle(.plain)
                rule
                letterRow("T", "Terms")
            }
            VStack(spacing: 16) {
                QuietButton(title: "Sign out", height: 54, theme: midnight ? .night : .day) { notBuilt() }
                Text("Version 2.4.1 (Build 492)").textStyle(.youVersion, p.version).frame(maxWidth: .infinity)
            }
        }
    }

    private var profile: some View {
        VStack(spacing: 0) {
            Face(name: "mei", size: 80, ring: 4)
                .shadow(color: .black.opacity(0.22), radius: 5.2, y: 3.5)
            Text("Mei").textStyle(.youName, p.text).padding(.top, 12)
            Button(action: notBuilt) {
                Text("Edit profile").textStyle(.youLink, p.link).padding(.horizontal, 16).frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Pieces

    private func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).textStyle(.youSection, p.text).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { content() }
                .frame(maxWidth: .infinity)
                .tabCard(midnight)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private var rule: some View { Rectangle().fill(p.rule).frame(height: 1).padding(.leading, 60).accessibilityHidden(true) }
    private var chevron: some View { Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17).accessibilityHidden(true) }

    private func disc<G: View>(_ tint: YouPalette.Tint, @ViewBuilder _ glyph: () -> G) -> some View {
        Circle().fill(p.disc(tint)).frame(width: 32, height: 32)
            .overlay(glyph())
            .accessibilityHidden(true)
    }

    /// One 56 pt row: a 32 pt tinted disc, the title, and what sits at the end.
    private func row<Trailing: View>(_ icon: IconName, _ tint: YouPalette.Tint, filled: Bool, _ title: String,
                                     titleInk: Color? = nil, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(spacing: 12) {
            disc(tint) { Icon(name: icon, size: 18, color: p.glyph(tint), filled: filled, lineWidth: 1.4) }
            Text(title).textStyle(.youRow, titleInk ?? p.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            trailing()
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }

    /// Help's rows and Accessibility: a letter in the slate disc ("Aa", "?", "T").
    private func letterRow(_ letter: String, _ title: String) -> some View {
        Button(action: notBuilt) {
            HStack(spacing: 12) {
                disc(.slate) { Text(letter).textStyle(.youDiscLetter, p.glyph(.slate)) }
                Text(title).textStyle(.youRow, p.text).frame(maxWidth: .infinity, alignment: .leading)
                chevron
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private func modeRow(_ icon: IconName, _ tint: YouPalette.Tint, _ title: String, faces: [String], tag: String? = nil) -> some View {
        Button(action: notBuilt) {
            row(icon, tint, filled: true, title) {
                HStack(spacing: 12) {
                    ZStack(alignment: .leading) {
                        ForEach(Array(faces.enumerated()), id: \.offset) { i, who in
                            Face(name: who, size: 21.5, ring: 1.25).offset(x: CGFloat(i) * 16)
                        }
                    }
                    .frame(width: CGFloat(24 + 16 * (faces.count - 1)), height: 24, alignment: .leading)
                    if let tag {
                        Text(tag).textStyle(.youTag, p.secondary)
                            .padding(.horizontal, 8).frame(height: 24)
                            .background(Capsule().fill(p.tag))
                    }
                    chevron
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func toggleRow(_ icon: IconName, _ tint: YouPalette.Tint, filled: Bool, _ title: String, _ detail: String?,
                           _ isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            disc(tint) { Icon(name: icon, size: 18, color: p.glyph(tint), filled: filled, lineWidth: 1.4) }
            Toggle(isOn: isOn) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).textStyle(.youRow, p.text)
                    if let detail {
                        Text(detail).textStyle(.youDetail, p.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .tint(p.switchOn)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(minHeight: 56)
    }

    /// A row whose screen isn't on the boards yet says so for a moment.
    private func notBuilt() {
        model.takeOver()
        PrototypeNote.show()
    }

    // MARK: Sheets

    @ViewBuilder private var sheets: some View {
        switch model.sheet {
        case .none:
            EmptyView()
        case .preview:
            DuressPreview { model.open(.duress) }.transition(.opacity).zIndex(10)
        default:
            ZStack(alignment: .bottom) {
                Color(0x1B2A5E, 0.30).ignoresSafeArea()
                    .onTapGesture { model.close() }
                    .accessibilityHidden(true)
                switch model.sheet {
                case .explainer: HowSharingWorksSheet { model.close() }
                case .duress: DuressPINSheet(onSeeWhatHappens: { model.open(.preview) }, onClose: { model.close() })
                default:
                    SafetyResetSheet(partlyDone: model.sheet == .resetPartly,
                                     onCancel: { model.close() },
                                     onReset: { model.open(.resetPartly) },
                                     onDone: { model.close() })
                }
            }
            .ignoresSafeArea()
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .zIndex(10)
        }
    }
}
