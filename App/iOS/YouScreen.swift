import SwiftUI

// MARK: - 17 You (Settings)

/// You: her name and when SORA shares her location, then only what she controls: her circle, her
/// modes, check-ins, help and safety. No walk history, no stats. It opens from her face on Home,
/// with a back button and no tab bar.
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

/// Day and Midnight (17.2): the same screen on the deep ground, with glass cards.
private struct YouPalette {
    var midnight: Bool
    var text: Color { midnight ? .white : Ink.navy }
    var secondary: Color { midnight ? Color.white.opacity(0.82) : Ink.body }
    var link: Color { midnight ? Color(0xC9D2FF) : Color(0x4558BF) }
    var chevron: Color { midnight ? Color.white.opacity(0.72) : Ink.meta }
    var rule: Color { midnight ? Color.white.opacity(0.10) : Color(0x1B2A5E, 0.08) }
    var discAlpha: Double { midnight ? 0.22 : 0.30 }
    var switchOn: Color { midnight ? Color(0x6F86D6) : Ink.periwinkle }
}

private extension TextStyle {
    static let youTitle = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let youName = TextStyle(manrope: true, size: 24, lineHeight: 30, tracking: 0, relativeTo: .title)
    static let youLink = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let youRow = TextStyle(manrope: false, weight: .medium, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let youDetail = TextStyle(manrope: false, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let youNote = TextStyle(manrope: false, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let youSegment = TextStyle(manrope: false, weight: .medium, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let youSegmentOn = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let youSignOut = TextStyle(manrope: false, weight: .semibold, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body)
}

struct YouScreen: View {
    @Bindable var model: YouModel
    var midnight = false
    @Bindable private var safety = SafetySettings.shared

    private var p: YouPalette { YouPalette(midnight: midnight) }

    var body: some View {
        ZStack(alignment: .top) {
            if midnight { DeepGlassGround(mode: .midnight) } else { HomeGround() }
            ScrollView {
                content
                    .padding(.horizontal, 24)
                    .padding(.top, 108)
                    .padding(.bottom, 22)
            }
            .ignoresSafeArea()
            .accessibilityHidden(model.sheet != .none)
            topBar
            sheets
            if model.quickExit {
                QuickExitScreen(reopening: model.reopening) { model.reopen() }.zIndex(20)
            }
        }
    }

    // The list scrolls under a near-solid top bar that keeps Back and You in place.
    private var topBar: some View {
        ZStack {
            Text("You").textStyle(.youTitle, p.text).accessibilityAddTraits(.isHeader)
            HStack {
                Button { model.takeOver(); model.onBack?() } label: {
                    Icon(name: .chevron, size: 24, color: p.text, lineWidth: 1.75).rotationEffect(.degrees(180))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("Back")
                Spacer()
            }
            .padding(.leading, 12)
        }
        .frame(height: 44)
        .padding(.top, 56)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [midnight ? Color(0x0F1430, 0.96) : Color(0xE6DEFC, 0.96),
                                    midnight ? Color(0x0F1430, 0.0) : Color(0xE6DEFC, 0.0)],
                           startPoint: .init(x: 0.5, y: 0.78), endPoint: .bottom)
        )
        .ignoresSafeArea()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 28) {
            top
            section("Your circle") {
                Button { model.takeOver(); model.onCircle?() } label: {
                    HStack(spacing: 10) {
                        ZStack(alignment: .leading) {
                            ForEach(Array(["mom", "lia", "ana-close"].enumerated()), id: \.offset) { i, who in
                                Face(name: who, size: 25, ring: 1.5).offset(x: CGFloat(i) * 20)
                            }
                        }
                        .frame(width: 68, height: 28, alignment: .leading)
                        Text("Mom, Lia, Ana and 2 more").textStyle(.youRow, p.text)
                        Spacer(minLength: 0)
                        chevron
                    }
                    .padding(.leading, 16).padding(.trailing, 12)
                    .frame(minHeight: 64)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens Your circle.")
            }
            section("Modes") { modes }
            section("Check-ins") { checkIns }
            section("Hold for help") { holdForHelp }
            card {
                Button(action: notBuilt) {
                    row(icon: .phone, tint: Color(0x5972C3, midnight ? 0.18 : 0.12), ink: p.link, title: "Call me away",
                        lines: ["Pretend call from Lia in 5 seconds · Lia isn't called."], chevron: true)
                }
                .buttonStyle(.plain)
            }
            section("Safety") { safetyCard }
            section("Apple Watch") {
                HStack(spacing: 12) {
                    Text("Mei's Apple Watch").textStyle(.youRow, p.text)
                    Spacer(minLength: 0)
                    Text("Connected").textStyle(.body, p.secondary)
                }
                .padding(.leading, 16).padding(.trailing, 14)
                .frame(minHeight: 56)
                .accessibilityElement(children: .combine)
                rule
                toggle("Double Tap answers a check-in", "Designed for Series 9 and later", $safety.doubleTap)
            }
            section("Lock Screen and Dynamic Island") {
                toggle("Show who walks with you", nil, $safety.showWhoWalks)
            }
            section("Accessibility") {
                Text("Text size, contrast and motion follow your iPhone settings.").textStyle(.body, p.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            section("Help") {
                plainRow("Help center")
                rule
                plainRow("Report what happened")
                rule
                plainRow("Privacy")
                rule
                plainRow("Terms")
            }
            VStack(spacing: 12) {
                card {
                    Button(action: notBuilt) {
                        Text("Sign out").textStyle(.youSignOut, p.text).frame(maxWidth: .infinity, minHeight: 56)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                                    }
                Text("Version 2.4.1 (Build 492)").textStyle(.youDetail, p.secondary).frame(maxWidth: .infinity)
            }
        }
    }

    private var top: some View {
        VStack(spacing: 12) {
            VStack(spacing: 0) {
                Face(name: "mei", size: 79, ring: 4.3)
                    .shadow(color: .black.opacity(0.22), radius: 5, y: 3.5)
                Text("Mei").textStyle(.youName, p.text).padding(.top, 12)
                Button(action: notBuilt) {
                    Text("Edit profile").textStyle(.youLink, p.link).padding(.horizontal, 16).frame(minHeight: 44)
                }
                .buttonStyle(Pressable())
                            }
            .frame(maxWidth: .infinity)
            card {
                HStack(spacing: 12) {
                    disc(.eyeoff, Color(0x5972C3, midnight ? 0.20 : 0.14), p.link, size: 22)
                    Text("SORA shares your location only during a walk you start.").textStyle(.youRow, p.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(16)
                rule
                Button { model.open(.explainer) } label: {
                    HStack(spacing: 4) {
                        Text("How sharing works").textStyle(.youLink, p.link)
                        Icon(name: .chevron, size: 16, color: p.link, lineWidth: 1.17)
                        Spacer(minLength: 0)
                    }
                    .padding(.leading, 16)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var modes: some View {
        VStack(spacing: 0) {
            Button(action: notBuilt) {
                row(icon: .moon, tint: Color(0x8FA2FF, p.discAlpha), ink: Color(0x4558BF), filled: true, title: "Nightwalk",
                    lines: ["Mom & Lia walk with you"], chevron: true)
            }.buttonStyle(.plain)
            ruleInset68
            Button(action: notBuilt) {
                row(icon: .glass, tint: Color(0xF29BBB, p.discAlpha), ink: Color(0xB4477F), filled: true, title: "Night out",
                    lines: ["Lia walks with you · Call me away", "Vibrates instead of playing a sound"], chevron: true)
            }.buttonStyle(.plain)
            ruleInset68
            Button(action: notBuilt) {
                row(icon: .train, tint: Color(0x6FD3BC, p.discAlpha), ink: Color(0x146B52), filled: true, title: "Commute",
                    lines: ["Mom walks with you"], chevron: true)
            }.buttonStyle(.plain)
            ruleInset68
            Button(action: notBuilt) {
                row(icon: .suitcase, tint: Color(0xBBA3F5, p.discAlpha), ink: Color(0x6A4BB8), filled: true, title: "Traveling",
                    lines: ["Lia walks with you"], chevron: true)
            }.buttonStyle(.plain)
            ruleInset68
            Button(action: notBuilt) {
                HStack(spacing: 12) {
                    disc(.plus, Color(0x5972C3, midnight ? 0.18 : 0.12), p.link, size: 20)
                    Text("New mode").textStyle(.youRow, p.link)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 16).padding(.trailing, 14)
                .frame(minHeight: 56)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var checkIns: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Check in every").textStyle(.youRow, p.text)
            HStack(spacing: 0) {
                ForEach([5, 10, 20], id: \.self) { m in
                    let on = safety.checkInMinutes == m
                    Button { model.takeOver(); withAnimation(.easeOut(duration: 0.2)) { safety.checkInMinutes = m } } label: {
                        Text("\(m) min").textStyle(on ? .youSegmentOn : .youSegment, on ? p.text : p.secondary)
                            .frame(maxWidth: .infinity, minHeight: 32)
                            .background {
                                if on {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(midnight ? Color.white.opacity(0.20) : Color.white)
                                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(midnight ? Color(0xC9D2FF) : Color(0x4558BF), lineWidth: 1.5))
                                }
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? [.isSelected] : [])
                }
            }
            .padding(2)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(midnight ? Color.white.opacity(0.08) : Color(0x112E63, 0.06)))
            Text("If you miss one, SORA alerts the people walking with you. At one minute your phone plays a sound, or vibrates in Night out. After 2 minutes, they can call emergency services for you, and you can too.")
                .textStyle(.youNote, p.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
    }

    private var holdForHelp: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                disc(.hand, midnight ? Color(0xFF8FA3, 0.20) : Color(0xFBE9EC), midnight ? Color(0xFFB3C0) : Ink.coralInk, size: 22)
                Text("Hold for 2 seconds to alert the people walking with you.").textStyle(.youRow, p.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(16)
            rule
            Button(action: notBuilt) {
                row(title: "Practice Hold for help", lines: ["A practice run. No one is notified."], chevron: true)
            }
            .buttonStyle(.plain)
        }
    }

    private var safetyCard: some View {
        VStack(spacing: 0) {
            toggle("Home privacy", "When on, people following your walk see an area within 200 m, not your door", $safety.homePrivacy)
            rule
            Button { model.open(.duress) } label: {
                row(title: "Duress PIN",
                    lines: ["A second PIN. Your alert looks canceled, but SORA keeps sending it to the people walking with you."],
                    value: safety.duressPIN ? "On" : "Off", chevron: true)
            }
            .buttonStyle(.plain)
            rule
            Button { model.quickExitNow() } label: {
                row(title: "Quick exit", lines: ["Hides SORA behind a plain screen at once. Your circle keeps its access."], chevron: true)
            }
            .buttonStyle(.plain)
            rule
            Button { model.open(.reset) } label: {
                row(title: "Safety reset", lines: ["Remove everyone, sign out other devices"], chevron: true)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Pieces

    private func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).textStyle(.section, p.text).accessibilityAddTraits(.isHeader)
            card { content() }
        }
    }

    private func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(spacing: 0) { content() }
            .frame(maxWidth: .infinity)
            .background {
                let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
                if midnight {
                    shape.fill(Color.white.opacity(0.08))
                        .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1))
                } else {
                    shape.fill(Color.white.opacity(0.9)).floatShadow()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var rule: some View { Rectangle().fill(p.rule).frame(height: 1).padding(.leading, 16).accessibilityHidden(true) }
    private var ruleInset68: some View { Rectangle().fill(p.rule).frame(height: 1).padding(.leading, 68).accessibilityHidden(true) }
    private var chevron: some View { Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17).accessibilityHidden(true) }

    private func disc(_ icon: IconName, _ fill: Color, _ ink: Color, filled: Bool = false, size: CGFloat) -> some View {
        Circle().fill(fill).frame(width: 40, height: 40)
            .overlay(Icon(name: icon, size: size, color: ink, filled: filled, lineWidth: 1.5))
            .accessibilityHidden(true)
    }

    private func row(icon: IconName? = nil, tint: Color = .clear, ink: Color = .clear, filled: Bool = false,
                     title: String, lines: [String], value: String? = nil, chevron showsChevron: Bool) -> some View {
        HStack(spacing: 12) {
            if let icon { disc(icon, tint, ink, filled: filled, size: 20) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).textStyle(.youRow, p.text)
                ForEach(lines, id: \.self) { line in
                    Text(line).textStyle(.youDetail, p.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            if let value { Text(value).textStyle(.body, p.secondary) }
            if showsChevron { chevron }
        }
        .padding(.leading, 16).padding(.trailing, 14).padding(.vertical, 11)
        .frame(minHeight: 64)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func plainRow(_ title: String) -> some View {
        Button(action: notBuilt) {
            HStack(spacing: 12) {
                Text(title).textStyle(.youRow, p.text)
                Spacer(minLength: 0)
                chevron
            }
            .padding(.leading, 16).padding(.trailing, 14)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// A row whose screen isn't on the boards yet says so for a moment.
    private func notBuilt() {
        model.takeOver()
        PrototypeNote.show()
    }

    private func toggle(_ title: String, _ detail: String?, _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).textStyle(.youRow, p.text)
                if let detail {
                    Text(detail).textStyle(.youDetail, p.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .tint(p.switchOn)
        .padding(.leading, 16).padding(.trailing, 14).padding(.vertical, 11)
        .frame(minHeight: 56)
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
